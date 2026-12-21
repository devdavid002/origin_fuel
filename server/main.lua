local ESX = exports['es_extended']:getSharedObject()
local sessions = {}
local statCool = {}
local P = Config.Points

CreateThread(function()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS origin_fuel_members (
            identifier VARCHAR(80) NOT NULL PRIMARY KEY,
            card VARCHAR(20) NOT NULL,
            points INT NOT NULL DEFAULT 0,
            liters FLOAT NOT NULL DEFAULT 0,
            spent INT NOT NULL DEFAULT 0,
            created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
        ) DEFAULT CHARSET=utf8mb4
    ]])
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS origin_fuel_history (
            id INT AUTO_INCREMENT PRIMARY KEY,
            identifier VARCHAR(80) NOT NULL,
            station INT NOT NULL DEFAULT 0,
            station_name VARCHAR(60) NULL,
            fuel VARCHAR(20) NOT NULL,
            liters FLOAT NOT NULL,
            price FLOAT NOT NULL,
            total INT NOT NULL,
            method VARCHAR(10) NOT NULL,
            points_earned INT NOT NULL DEFAULT 0,
            points_used INT NOT NULL DEFAULT 0,
            plate VARCHAR(12) NULL,
            created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
            INDEX (identifier)
        ) DEFAULT CHARSET=utf8mb4
    ]])
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS origin_fuel_vehicles (
            plate VARCHAR(12) NOT NULL PRIMARY KEY,
            km FLOAT NOT NULL DEFAULT 0,
            liters FLOAT NOT NULL DEFAULT 0,
            fuel_type VARCHAR(20) NULL,
            tank INT NULL,
            updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
        ) DEFAULT CHARSET=utf8mb4
    ]])
end)

local function round(n, d) local m = 10 ^ (d or 2) return math.floor(n * m + 0.5) / m end
local function norm(p) return (tostring(p or ''):gsub('%s', ''):upper()) end

local function stationFactor(id)
    if not id or id <= 0 then return 1.0 end
    local day = tonumber(os.date('%j')) or 1
    local base = ((id * 37) % 13) / 12 * 2 - 1
    local drift = math.sin((day + id * 3) * 0.9) * 0.35
    return 1.0 + (base * 0.65 + drift) * Config.PriceVariance
end

local function priceOf(id, fuel)
    local f = Config.Fuels[fuel]
    if not f then return nil end
    return round(f.price * stationFactor(id), 2)
end

local function pricesOf(id)
    local out = {}
    for k in pairs(Config.Fuels) do out[k] = priceOf(id, k) end
    return out
end

local function tierOf(liters)
    local t, nxt = P.tiers[1], nil
    for i, tr in ipairs(P.tiers) do
        if liters >= tr.liters then t = tr nxt = P.tiers[i + 1] end
    end
    return t, nxt
end

local function member(identifier)
    local m = MySQL.single.await('SELECT card, points, liters, spent FROM origin_fuel_members WHERE identifier = ?', { identifier })
    if not m then
        local card = ('OFP %04d %04d'):format(math.random(1000, 9999), math.random(1000, 9999))
        MySQL.insert.await('INSERT IGNORE INTO origin_fuel_members (identifier, card) VALUES (?, ?)', { identifier, card })
        m = { card = card, points = 0, liters = 0, spent = 0 }
    end
    local t, nxt = tierOf(m.liters or 0)
    return {
        card = m.card, points = m.points or 0, liters = round(m.liters or 0, 1), spent = m.spent or 0,
        tier = t.name, tierColor = t.color, discount = t.discount,
        next = nxt and nxt.name or nil, nextLiters = nxt and nxt.liters or nil, value = P.value, name = P.name,
    }
end

local function hasPhone(src)
    if GetResourceState(Config.Phone) ~= 'started' then return false end
    local ok, r = pcall(function() return exports[Config.Phone]:HasPhone(src) end)
    return ok and r == true
end

local function funds(x, method)
    if method == 'cash' then return x.getMoney() end
    local acc = x.getAccount(Config.Account)
    return acc and acc.money or 0
end

local function charge(x, method, amount)
    if amount <= 0 then return true end
    if funds(x, method) < amount then return false end
    if method == 'cash' then x.removeMoney(amount) else x.removeAccountMoney(Config.Account, amount) end
    return true
end

local function nearStation(src, id)
    if not id or id <= 0 then return true end
    local s = Config.Stations[id]
    if not s then return false end
    return #(GetEntityCoords(GetPlayerPed(src)) - s) <= 90.0
end

local rpc = {}

rpc.info = function(src, d)
    local x = ESX.GetPlayerFromId(src)
    local id = tonumber(d.station) or 0
    local acc = x.getAccount(Config.Account)
    return {
        member = member(x.identifier),
        cash = x.getMoney(),
        bank = acc and acc.money or 0,
        prices = pricesOf(id),
        phone = hasPhone(src),
        jerrycan = Config.Jerrycan.enabled and Config.Jerrycan.price or nil,
    }
end

rpc.begin = function(src, d)
    local x = ESX.GetPlayerFromId(src)
    local id = tonumber(d.station) or 0
    if not nearStation(src, id) then return { error = 'Nem vagy a kútnál.' } end
    local fuel = tostring(d.fuel or '')
    if not Config.Fuels[fuel] then return { error = 'Ismeretlen üzemanyag.' } end
    local method = d.method == 'cash' and 'cash' or (d.method == 'phone' and 'phone' or 'card')
    if method == 'phone' and not hasPhone(src) then return { error = 'Nincs nálad telefon.' } end
    local m = member(x.identifier)
    local price = round(priceOf(id, fuel) * (1 - (m.discount or 0)), 2)
    local credit = d.usePoints and (m.points * P.value) or 0
    local avail = funds(x, method) + credit
    local maxL = math.floor(avail / price * 100) / 100
    if maxL < 0.5 then return { error = method == 'cash' and 'Nincs elég készpénzed.' or 'Nincs elég pénz a számládon.' } end
    local target = tonumber(d.target)
    if target and target > 0 then maxL = math.min(maxL, target) end
    sessions[src] = { station = id, stationName = tostring(d.stationName or ''):sub(1, 60), fuel = fuel, method = method, price = price, usePoints = d.usePoints == true, maxL = maxL, start = GetGameTimer(), plate = norm(d.plate):sub(1, 12), rate = fuel == 'electric' and Config.ChargeRate or Config.FlowRate, can = d.can == true }
    return { ok = true, price = price, maxL = maxL, fuel = fuel, method = method }
end

rpc.finish = function(src, d)
    local s = sessions[src]
    if not s then return { error = 'Nincs folyamatban tankolás.' } end
    sessions[src] = nil
    local x = ESX.GetPlayerFromId(src)
    local elapsed = (GetGameTimer() - s.start) / 1000
    local liters = math.max(0, tonumber(d.liters) or 0)
    liters = math.min(liters, s.maxL, elapsed * s.rate * 1.25 + 0.5)
    liters = round(liters, 2)
    if liters < 0.05 then return { ok = true, liters = 0, total = 0 } end
    local total = math.floor(liters * s.price + 0.5)
    local m = member(x.identifier)
    local used = 0
    if s.usePoints and m.points > 0 then used = math.min(m.points, math.ceil(total / P.value)) end
    local pay = math.max(0, total - math.floor(used * P.value))
    if not charge(x, s.method, pay) then
        local can = funds(x, s.method)
        pay = can
        charge(x, s.method, can)
    end
    local earned = s.can and 0 or math.floor(liters * P.perLiter)
    MySQL.update.await('UPDATE origin_fuel_members SET points = GREATEST(0, points - ? + ?), liters = liters + ?, spent = spent + ? WHERE identifier = ?', { used, earned, s.can and 0 or liters, pay, x.identifier })
    MySQL.insert('INSERT INTO origin_fuel_history (identifier, station, station_name, fuel, liters, price, total, method, points_earned, points_used, plate) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)', { x.identifier, s.station, s.stationName, s.fuel, liters, s.price, pay, s.method, earned, used, s.plate ~= '' and s.plate or nil })
    if s.method == 'phone' then
        pcall(function() exports[Config.Phone]:Notify(src, 'Origin Pay', ('%s · %s%d · %.2f %s'):format(Config.Brand, Config.Currency, pay, liters, s.fuel == 'electric' and 'kWh' or 'L'), 'fuel') end)
    end
    TriggerEvent('origin_fuel:purchase', src, { fuel = s.fuel, liters = liters, total = pay, method = s.method, station = s.station, plate = s.plate })
    local after = member(x.identifier)
    return { ok = true, liters = liters, total = pay, used = used, earned = earned, method = s.method, fuel = s.fuel, points = after.points, tier = after.tier }
end

rpc.cancel = function(src)
    sessions[src] = nil
    return { ok = true }
end

rpc.buyCan = function(src, d)
    if not Config.Jerrycan.enabled then return { error = 'Nem elérhető.' } end
    local x = ESX.GetPlayerFromId(src)
    local method = d.method == 'cash' and 'cash' or 'card'
    if not charge(x, method, Config.Jerrycan.price) then return { error = 'Nincs elég pénzed.' } end
    if GetResourceState('ox_inventory') == 'started' then
        exports.ox_inventory:AddItem(src, Config.Jerrycan.weapon, 1)
    else
        x.addWeapon(Config.Jerrycan.weapon, 4500)
    end
    return { ok = true }
end

RegisterNetEvent('origin_fuel:rpc', function(id, name, data)
    local src = source
    local fn = rpc[name]
    local res
    if fn and ESX.GetPlayerFromId(src) then
        local ok, r = pcall(fn, src, type(data) == 'table' and data or {})
        if ok then res = r else print(('^1[origin_fuel] %s: %s^0'):format(name, r)) end
    end
    TriggerClientEvent('origin_fuel:rpc', src, id, res)
end)

RegisterNetEvent('origin_fuel:stats', function(plate, km, liters, fuelType, tank)
    local src = source
    if statCool[src] and os.time() - statCool[src] < 20 then return end
    statCool[src] = os.time()
    plate = norm(plate):sub(1, 12)
    km = math.max(0, math.min(tonumber(km) or 0, 60))
    liters = math.max(0, math.min(tonumber(liters) or 0, 60))
    if plate == '' or (km <= 0 and liters <= 0) then return end
    MySQL.query('INSERT INTO origin_fuel_vehicles (plate, km, liters, fuel_type, tank) VALUES (?, ?, ?, ?, ?) ON DUPLICATE KEY UPDATE km = km + VALUES(km), liters = liters + VALUES(liters), fuel_type = VALUES(fuel_type), tank = VALUES(tank)', { plate, km, liters, tostring(fuelType or ''):sub(1, 20), math.floor(tonumber(tank) or 0) })
end)

AddEventHandler('playerDropped', function()
    sessions[source] = nil
    statCool[source] = nil
end)

exports('GetStations', function()
    local out = {}
    for i, s in ipairs(Config.Stations) do out[#out + 1] = { id = i, x = s.x, y = s.y, z = s.z, prices = pricesOf(i) } end
    return out
end)

exports('GetFuels', function()
    local out = {}
    for k, f in pairs(Config.Fuels) do out[k] = { label = f.label, short = f.short, color = f.color } end
    return out
end)

exports('GetPrice', function(station, fuel) return priceOf(tonumber(station) or 0, fuel) end)
exports('GetMember', function(identifier) return member(identifier) end)

exports('GetHistory', function(identifier, limit)
    return MySQL.query.await("SELECT station_name, fuel, liters, price, total, method, points_earned, points_used, plate, DATE_FORMAT(created_at, '%Y.%m.%d. %H:%i') AS at FROM origin_fuel_history WHERE identifier = ? ORDER BY id DESC LIMIT ?", { identifier, math.min(100, tonumber(limit) or 30) }) or {}
end)

exports('GetVehicleStats', function(plate)
    local r = MySQL.single.await('SELECT km, liters, fuel_type, tank FROM origin_fuel_vehicles WHERE REPLACE(plate, " ", "") = ?', { norm(plate) })
    if not r then return nil end
    local avg = (r.km or 0) > 2 and (r.liters / r.km * 100) or nil
    return { km = round(r.km or 0, 1), liters = round(r.liters or 0, 1), avg = avg and round(avg / Config.GlobalConsumption, 1) or nil, realPerKm = avg and (avg / 100) or nil, fuelType = r.fuel_type, tank = r.tank }
end)

exports('AddPoints', function(identifier, amount)
    member(identifier)
    MySQL.update.await('UPDATE origin_fuel_members SET points = GREATEST(0, points + ?) WHERE identifier = ?', { math.floor(tonumber(amount) or 0), identifier })
end)
