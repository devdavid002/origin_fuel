local seq, pending = 0, {}
local electric, diesel, pumpHashes = {}, {}, {}
for _, m in ipairs(Config.ElectricModels) do electric[GetHashKey(m)] = true end
for _, m in ipairs(Config.DieselModels) do diesel[GetHashKey(m)] = true end
for _, m in ipairs(Config.PumpModels) do pumpHashes[#pumpHashes + 1] = GetHashKey(m) end

local mode = 'idle'
local session = nil
local pump, pumpPos, stationId = nil, nil, 0
local nozzle, rope = nil, nil
local dispensed = 0
local fuelVeh = nil
local panelOpen = false
local prompt = nil
local stats = { plate = nil, km = 0, liters = 0, t = 0 }

local function rpc(name, data)
    seq = seq + 1
    local id = seq
    local p = promise.new()
    pending[id] = p
    TriggerServerEvent('origin_fuel:rpc', id, name, data or {})
    SetTimeout(10000, function() if pending[id] then pending[id] = nil p:resolve(nil) end end)
    return Citizen.Await(p)
end

RegisterNetEvent('origin_fuel:rpc', function(id, res)
    local p = pending[id]
    if p then pending[id] = nil p:resolve(res) end
end)

local function nui(t, d) d = d or {} d.type = t SendNUIMessage(d) end

local function setPrompt(text)
    if prompt == text then return end
    prompt = text
    nui('prompt', { text = text })
end

local function fuelType(veh)
    local m = GetEntityModel(veh)
    if electric[m] then return 'electric' end
    local cls = GetVehicleClass(veh)
    if diesel[m] or Config.DieselClasses[cls] then return 'diesel' end
    return 'petrol'
end

local function tankOf(veh)
    local c = Config.Classes[GetVehicleClass(veh)]
    return c and c.tank or 60
end

local function getFuel(veh)
    if not veh or veh == 0 or not DoesEntityExist(veh) then return 0.0 end
    local s = Entity(veh).state.fuel
    if s then return s + 0.0 end
    return GetVehicleFuelLevel(veh)
end

local function setFuel(veh, v, sync)
    if not veh or veh == 0 or not DoesEntityExist(veh) then return end
    v = math.max(0.0, math.min(100.0, v + 0.0))
    SetVehicleFuelLevel(veh, v)
    if sync ~= false then pcall(function() Entity(veh).state:set('fuel', math.floor(v * 10) / 10, true) end) end
end

local function plateOf(veh) return (GetVehicleNumberPlateText(veh) or ''):gsub('^%s+', ''):gsub('%s+$', '') end

local function modelName(veh)
    local n = GetDisplayNameFromVehicleModel(GetEntityModel(veh))
    local l = GetLabelText(n)
    if l == 'NULL' or l == '' then l = n end
    return l
end

local function capPos(veh)
    for _, b in ipairs({ 'petrolcap', 'petroltank', 'petroltank_l', 'petroltank_r', 'wheel_lr' }) do
        local i = GetEntityBoneIndexByName(veh, b)
        if i ~= -1 then return GetWorldPositionOfEntityBone(veh, i) end
    end
    return GetEntityCoords(veh)
end

local function loadDict(d)
    RequestAnimDict(d)
    local t = GetGameTimer() + 2000
    while not HasAnimDictLoaded(d) and GetGameTimer() < t do Wait(10) end
end

local function stationName(pos)
    return GetLabelText(GetNameOfZone(pos.x, pos.y, pos.z))
end

local function nearestStation(pos)
    local best, bd = 0, 90.0
    for i, s in ipairs(Config.Stations) do
        local d = #(s - pos)
        if d < bd then best, bd = i, d end
    end
    return best
end

CreateThread(function()
    for _, s in ipairs(Config.Stations) do
        local b = AddBlipForCoord(s.x, s.y, s.z)
        SetBlipSprite(b, Config.Blip.sprite)
        SetBlipColour(b, Config.Blip.color)
        SetBlipScale(b, Config.Blip.scale)
        SetBlipAsShortRange(b, true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName(Config.Blip.label)
        EndTextCommandSetBlipName(b)
    end
end)

local function sendStats(force)
    if not stats.plate then return end
    if not force and GetGameTimer() - stats.t < 60000 then return end
    if stats.km > 0.01 or stats.liters > 0.01 then
        TriggerServerEvent('origin_fuel:stats', stats.plate, stats.km, stats.liters, stats.type, stats.tank)
    end
    stats.km, stats.liters, stats.t = 0, 0, GetGameTimer()
end

CreateThread(function()
    local lastVeh, lastSync, lastSent = 0, 0, -1
    while true do
        local ped = PlayerPedId()
        local veh = GetVehiclePedIsIn(ped, false)
        if veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped then
            local cls = GetVehicleClass(veh)
            local c = Config.Classes[cls] or { tank = 60, use = 1.0 }
            if veh ~= lastVeh then
                sendStats(true)
                lastVeh = veh
                if Entity(veh).state.fuel == nil then
                    local f = GetVehicleFuelLevel(veh)
                    if f <= 0.0 then f = math.random(Config.RandomStart[1], Config.RandomStart[2]) + 0.0 end
                    setFuel(veh, f)
                end
                stats = { plate = plateOf(veh), km = 0, liters = 0, t = GetGameTimer(), type = fuelType(veh), tank = c.tank }
            end
            local fuel = getFuel(veh)
            if c.use > 0 and c.tank > 0 then
                if GetIsVehicleEngineRunning(veh) and fuel > 0 then
                    local rpm = GetVehicleCurrentRpm(veh)
                    local lph = c.use * (0.8 + 28.0 * (rpm ^ 2.2)) * Config.GlobalConsumption
                    local used = lph / 3600
                    fuel = fuel - used / c.tank * 100
                    stats.liters = stats.liters + used
                    stats.km = stats.km + GetEntitySpeed(veh) / 1000
                    local bad = Entity(veh).state.badFuel or 0
                    if bad > Config.BadFuelLimit then
                        local hp = GetVehicleEngineHealth(veh)
                        if hp > 250 then SetVehicleEngineHealth(veh, hp - 1.5) end
                        if math.random() < 0.035 then
                            SetVehicleEngineOn(veh, false, true, true)
                            SetTimeout(1800, function() if DoesEntityExist(veh) then SetVehicleEngineOn(veh, true, false, true) end end)
                        end
                    end
                end
                if fuel <= 0 then
                    fuel = 0
                    SetVehicleEngineOn(veh, false, true, true)
                end
                local sync = math.abs(fuel - lastSent) >= 0.5 or GetGameTimer() - lastSync > 15000
                setFuel(veh, fuel, sync)
                if sync then lastSync, lastSent = GetGameTimer(), fuel end
            end
            sendStats(false)
        elseif lastVeh ~= 0 then
            sendStats(true)
            lastVeh = 0
            stats.plate = nil
        end
        Wait(1000)
    end
end)

CreateThread(function()
    while true do
        local veh = GetVehiclePedIsIn(PlayerPedId(), false)
        if veh ~= 0 and getFuel(veh) <= 0.0 and (Config.Classes[GetVehicleClass(veh)] or {}).use ~= 0 then
            DisableControlAction(0, 71, true)
            SetVehicleEngineOn(veh, false, true, true)
            Wait(0)
        else
            Wait(500)
        end
    end
end)

local function findPump(pos)
    local best, bd = nil, 3.2
    for _, h in ipairs(pumpHashes) do
        local o = GetClosestObjectOfType(pos.x, pos.y, pos.z, 3.2, h, false, false, false)
        if o ~= 0 then
            local d = #(GetEntityCoords(o) - pos)
            if d < bd then best, bd = o, d end
        end
    end
    return best
end

local function closestVehicle(pos, max)
    local best, bd = nil, max or 8.0
    for _, v in ipairs(GetGamePool('CVehicle')) do
        local d = #(GetEntityCoords(v) - pos)
        if d < bd then best, bd = v, d end
    end
    return best
end

local function clearNozzle()
    for _, p in pairs(Config.Poses) do StopAnimTask(PlayerPedId(), p.dict, p.name, 2.0) end
    if rope then pcall(DeleteRope, rope) rope = nil end
    if nozzle and DoesEntityExist(nozzle) then DeleteEntity(nozzle) end
    nozzle = nil
    ClearPedTasks(PlayerPedId())
end

local function makeRope(from, toEnt, toPos)
    if not Config.UseRope then return end
    pcall(function()
        RopeLoadTextures()
        local t = GetGameTimer() + 1500
        while not RopeAreTexturesLoaded() and GetGameTimer() < t do Wait(0) end
        local fp = GetEntityCoords(from) + vector3(0.0, 0.0, 1.3)
        rope = AddRope(fp.x, fp.y, fp.z, 0.0, 0.0, 0.0, Config.RopeLength, 1, Config.RopeLength, 1.0, 1.0, false, false, false, 1.0, true)
        AttachEntitiesToRope(rope, from, toEnt, fp.x, fp.y, fp.z, toPos.x, toPos.y, toPos.z, Config.RopeLength, false, false, 0, 0)
        ActivatePhysics(rope)
    end)
end

local nz = { bone = Config.Nozzle.bone, off = Config.Nozzle.offset, rot = Config.Nozzle.rotation, pose = Config.Nozzle.pose or 0 }

local function attachNozzle()
    if not nozzle or not DoesEntityExist(nozzle) then return end
    local ped = PlayerPedId()
    DetachEntity(nozzle, true, false)
    AttachEntityToEntity(nozzle, ped, GetPedBoneIndex(ped, nz.bone), nz.off.x, nz.off.y, nz.off.z, nz.rot.x, nz.rot.y, nz.rot.z, true, true, false, true, 1, true)
end

local function holdPose()
    local ped = PlayerPedId()
    for _, p in pairs(Config.Poses) do StopAnimTask(ped, p.dict, p.name, 2.0) end
    local p = Config.Poses[nz.pose]
    if not p then return end
    loadDict(p.dict)
    TaskPlayAnim(ped, p.dict, p.name, 2.0, 2.0, -1, 49, 0, false, false, false)
end

local function takeNozzle()
    local ped = PlayerPedId()
    local model = GetHashKey('prop_cs_fuel_nozle')
    RequestModel(model)
    local t = GetGameTimer() + 2000
    while not HasModelLoaded(model) and GetGameTimer() < t do Wait(10) end
    local c = GetEntityCoords(ped)
    nozzle = CreateObject(model, c.x, c.y, c.z + 0.2, true, true, false)
    SetModelAsNoLongerNeeded(model)
    attachNozzle()
    makeRope(pump, nozzle, GetEntityCoords(nozzle))
    holdPose()
end

RegisterCommand('fuelnozzle', function()
    if not nozzle or not DoesEntityExist(nozzle) then
        TriggerEvent('chat:addMessage', { args = { 'Origin Fuel', 'Előbb vedd fel a pisztolyt a kútnál.' } })
        return
    end
    CreateThread(function()
        local editing = true
        local held = {}
        while editing and nozzle and DoesEntityExist(nozzle) do
            Wait(0)
            DisableControlAction(0, 172, true) DisableControlAction(0, 173, true) DisableControlAction(0, 174, true) DisableControlAction(0, 175, true)
            DisableControlAction(0, 10, true) DisableControlAction(0, 11, true) DisableControlAction(0, 21, true)
            local rotMode = IsDisabledControlPressed(0, 21)
            local step = rotMode and Config.NozzleEdit.rotStep or Config.NozzleEdit.posStep
            local x, y, z = 0.0, 0.0, 0.0
            local now = GetGameTimer()
            local function key(c)
                if IsDisabledControlJustPressed(0, c) then held[c] = now + Config.NozzleEdit.repeatDelay return true end
                if IsDisabledControlPressed(0, c) and held[c] and now >= held[c] then held[c] = now + Config.NozzleEdit.repeatRate return true end
                if not IsDisabledControlPressed(0, c) then held[c] = nil end
                return false
            end
            if key(175) then x = step end
            if key(174) then x = -step end
            if key(172) then y = step end
            if key(173) then y = -step end
            if key(10) then z = step end
            if key(11) then z = -step end
            if x ~= 0 or y ~= 0 or z ~= 0 then
                if rotMode then nz.rot = nz.rot + vector3(x, y, z) else nz.off = nz.off + vector3(x, y, z) end
                attachNozzle()
            end
            for i, key in ipairs({ 157, 158, 160, 164 }) do
                if IsControlJustPressed(0, key) then nz.pose = i - 1 holdPose() end
            end
            if IsControlJustPressed(0, 47) then nz.bone = nz.bone == 18905 and 57005 or 18905 attachNozzle() end
            BeginTextCommandDisplayHelp('STRING')
            AddTextComponentSubstringPlayerName(('Nyilak/PgUp/PgDn: mozgatás, SHIFT+: forgatás, G: kéz (%s), 1-4: póz (%d), ENTER: mentés\npos %.3f %.3f %.3f  rot %.1f %.1f %.1f'):format(nz.bone == 18905 and 'bal' or 'jobb', nz.pose, nz.off.x, nz.off.y, nz.off.z, nz.rot.x, nz.rot.y, nz.rot.z))
            EndTextCommandDisplayHelp(0, false, false, -1)
            if IsControlJustPressed(0, 191) then
                local line = ('Config.Nozzle = { bone = %d, offset = vector3(%.3f, %.3f, %.3f), rotation = vector3(%.1f, %.1f, %.1f), pose = %d }'):format(nz.bone, nz.off.x, nz.off.y, nz.off.z, nz.rot.x, nz.rot.y, nz.rot.z, nz.pose)
                print(line)
                TriggerEvent('chat:addMessage', { args = { 'Origin Fuel', line } })
                editing = false
            end
            if IsControlJustPressed(0, 177) then editing = false end
        end
    end)
end, false)

local function display(extra)
    local s = session or {}
    local v = fuelVeh
    local d = {
        show = true,
        fuel = s.fuel,
        liters = dispensed,
        price = s.price,
        total = math.floor(dispensed * (s.price or 0) + 0.5),
        pct = v and math.floor(getFuel(v)) or nil,
        max = s.maxL,
        running = mode == 'fueling' or mode == 'charging',
    }
    if extra then for k, val in pairs(extra) do d[k] = val end end
    nui('display', d)
end

local function finish()
    local s = session
    if not s then return end
    local liters = dispensed
    session = nil
    clearNozzle()
    mode = 'idle'
    fuelVeh = nil
    nui('display', { show = false })
    local r = rpc('finish', { liters = liters })
    if r and r.ok and (r.liters or 0) > 0 then
        nui('receipt', r)
    elseif r and r.error then
        nui('toast', { text = r.error })
    end
    dispensed = 0
end

local function vehicleInfo(veh)
    if not veh then return nil end
    local tank = tankOf(veh)
    local pct = getFuel(veh)
    return {
        plate = plateOf(veh),
        name = modelName(veh),
        type = fuelType(veh),
        pct = math.floor(pct),
        tank = tank,
        need = math.max(0, math.floor((100 - pct) / 100 * tank * 100) / 100),
        bad = (Entity(veh).state.badFuel or 0) > 0,
    }
end

local function openPanel()
    local ped = PlayerPedId()
    local pos = GetEntityCoords(ped)
    stationId = nearestStation(pos)
    local info = rpc('info', { station = stationId })
    if not info then return end
    local veh = closestVehicle(pos, 9.0)
    local can = GetSelectedPedWeapon(ped) == GetHashKey(Config.Jerrycan.weapon)
    panelOpen = true
    SetNuiFocus(true, true)
    nui('panel', {
        station = { id = stationId, name = stationName(pumpPos or pos) },
        info = info,
        fuels = Config.Fuels,
        vehicle = vehicleInfo(veh),
        can = can and { ammo = GetAmmoInPedWeapon(ped, GetHashKey(Config.Jerrycan.weapon)), liters = Config.Jerrycan.liters } or nil,
        currency = Config.Currency,
        brand = Config.Brand,
        points = { name = Config.Points.name, value = Config.Points.value },
    })
end

local function closePanel()
    panelOpen = false
    SetNuiFocus(false, false)
    nui('panel', { close = true })
end

RegisterNUICallback('close', function(_, cb) closePanel() cb('ok') end)

RegisterNUICallback('start', function(d, cb)
    local ped = PlayerPedId()
    local veh = closestVehicle(GetEntityCoords(ped), 9.0)
    local r = rpc('begin', { station = stationId, stationName = stationName(pumpPos or GetEntityCoords(ped)), fuel = d.fuel, method = d.method, usePoints = d.usePoints, target = d.target, plate = veh and plateOf(veh) or '', can = d.can })
    cb(r or { error = 'Nincs kapcsolat.' })
    if not r or not r.ok then return end
    closePanel()
    session = r
    session.fuel = d.fuel
    dispensed = 0
    if d.can then
        mode = 'canfill'
        local w = GetHashKey(Config.Jerrycan.weapon)
        local need = r.maxL
        loadDict('timetable@gardener@filling_can')
        TaskPlayAnim(ped, 'timetable@gardener@filling_can', 'gar_ig_5_filling_can', 2.0, 8.0, -1, 50, 0, false, false, false)
        local t0 = GetGameTimer()
        while dispensed < need and mode == 'canfill' do
            Wait(100)
            dispensed = math.min(need, (GetGameTimer() - t0) / 1000 * Config.FlowRate)
            display({ can = true })
        end
        SetPedAmmo(ped, w, 4500)
        finish()
        return
    end
    if d.fuel == 'electric' then
        if not veh then return end
        fuelVeh = veh
        mode = 'charging'
        makeRope(pump, veh, capPos(veh))
        CreateThread(function()
            local tank = tankOf(veh)
            while mode == 'charging' and DoesEntityExist(veh) do
                Wait(200)
                local add = Config.ChargeRate * 0.2
                local pct = getFuel(veh)
                local roomL = (100 - pct) / 100 * tank
                if roomL <= 0.01 or dispensed >= session.maxL then
                    nui('toast', { text = 'A töltés befejeződött.' })
                    finish()
                    return
                end
                add = math.min(add, roomL, session.maxL - dispensed)
                dispensed = dispensed + add
                setFuel(veh, pct + add / tank * 100)
                display()
                if pumpPos and #(GetEntityCoords(veh) - pumpPos) > Config.RopeLength + 3.0 then finish() return end
            end
        end)
        display()
        return
    end
    mode = 'nozzle'
    takeNozzle()
    display({ running = false })
end)

RegisterNUICallback('buyCan', function(d, cb)
    local r = rpc('buyCan', { method = d.method })
    cb(r or { error = 'Nincs kapcsolat.' })
end)

local function startFueling(veh)
    local ped = PlayerPedId()
    local vt = fuelType(veh)
    if vt == 'electric' then nui('toast', { text = 'Ez elektromos jármű, töltőkábel kell hozzá.' }) return end
    fuelVeh = veh
    mode = 'fueling'
    TaskTurnPedToFaceEntity(ped, veh, 600)
    Wait(600)
    loadDict('timetable@gardener@filling_can')
    TaskPlayAnim(ped, 'timetable@gardener@filling_can', 'gar_ig_5_filling_can', 2.0, 8.0, -1, 50, 0, false, false, false)
    local tank = tankOf(veh)
    local group = Config.Fuels[session.fuel] and Config.Fuels[session.fuel].group
    local wrong = group ~= vt
    while mode == 'fueling' and DoesEntityExist(veh) do
        Wait(100)
        local pct = getFuel(veh)
        local roomL = (100 - pct) / 100 * tank
        local add = math.min(Config.FlowRate * 0.1, roomL, session.maxL - dispensed)
        if add <= 0.001 then
            mode = 'nozzle'
            nui('toast', { text = roomL <= 0.01 and 'A tank megtelt.' or 'Elérted a beállított mennyiséget.' })
            break
        end
        dispensed = dispensed + add
        setFuel(veh, pct + add / tank * 100, false)
        if wrong then
            pcall(function() Entity(veh).state:set('badFuel', (Entity(veh).state.badFuel or 0) + add, true) end)
        end
        display()
        if IsControlJustPressed(0, 38) or #(GetEntityCoords(ped) - GetEntityCoords(veh)) > 4.0 then mode = 'nozzle' end
    end
    setFuel(veh, getFuel(veh), true)
    StopAnimTask(ped, 'timetable@gardener@filling_can', 'gar_ig_5_filling_can', 2.0)
    if mode == 'nozzle' then display({ running = false }) holdPose() end
end

local function canRefuel(veh)
    local ped = PlayerPedId()
    local w = GetHashKey(Config.Jerrycan.weapon)
    if fuelType(veh) == 'electric' then nui('toast', { text = 'Elektromos járműbe nem tölthetsz benzint.' }) return end
    local tank = tankOf(veh)
    local perAmmo = Config.Jerrycan.liters / 4500
    TaskTurnPedToFaceEntity(ped, veh, 600)
    Wait(600)
    loadDict('weapon@w_sp_jerrycan')
    TaskPlayAnim(ped, 'weapon@w_sp_jerrycan', 'fire', 2.0, 8.0, -1, 49, 0, false, false, false)
    mode = 'jerry'
    fuelVeh = veh
    local poured = 0
    while mode == 'jerry' do
        Wait(100)
        local ammo = GetAmmoInPedWeapon(ped, w)
        local pct = getFuel(veh)
        local roomL = (100 - pct) / 100 * tank
        local add = math.min(Config.FlowRate * 0.06, roomL, ammo * perAmmo)
        if add <= 0.001 or IsControlJustPressed(0, 38) or #(GetEntityCoords(ped) - GetEntityCoords(veh)) > 4.0 then break end
        poured = poured + add
        SetPedAmmo(ped, w, math.max(0, math.floor(ammo - add / perAmmo)))
        setFuel(veh, pct + add / tank * 100, false)
        nui('display', { show = true, can = true, liters = poured, pct = math.floor(getFuel(veh)), running = true, fuel = 'petrol95', canLeft = math.floor(GetAmmoInPedWeapon(ped, w) * perAmmo * 10) / 10 })
    end
    setFuel(veh, getFuel(veh), true)
    ClearPedTasks(ped)
    mode = 'idle'
    fuelVeh = nil
    SetTimeout(1500, function() if mode == 'idle' then nui('display', { show = false }) end end)
end

CreateThread(function()
    while true do
        local wait = 400
        local ped = PlayerPedId()
        local pos = GetEntityCoords(ped)
        local inVeh = IsPedInAnyVehicle(ped, false)
        local text = nil
        if panelOpen then
            text = nil
        elseif mode == 'idle' and not inVeh then
            local p = findPump(pos)
            if p then
                pump, pumpPos = p, GetEntityCoords(p)
                wait = 0
                text = 'Kút használata'
                if IsControlJustPressed(0, 38) then openPanel() end
            elseif GetSelectedPedWeapon(ped) == GetHashKey(Config.Jerrycan.weapon) then
                local v = closestVehicle(pos, 5.0)
                if v and #(capPos(v) - pos) < 2.6 then
                    wait = 0
                    text = 'Tankolás kannából'
                    if IsControlJustPressed(0, 38) then setPrompt(nil) canRefuel(v) end
                end
            end
        elseif mode == 'nozzle' then
            wait = 0
            if inVeh then finish()
            elseif pumpPos and #(pos - pumpPos) > Config.RopeLength + 1.5 then
                nui('toast', { text = 'A cső nem ér el idáig, a pisztoly visszakerült a kútra.' })
                finish()
            elseif pumpPos and #(pos - pumpPos) < 2.2 then
                text = 'Pisztoly visszahelyezése'
                if IsControlJustPressed(0, 38) then setPrompt(nil) finish() end
            else
                local v = closestVehicle(pos, 6.0)
                if v and #(capPos(v) - pos) < 2.6 then
                    text = dispensed > 0 and 'Tankolás folytatása' or 'Tankolás'
                    if IsControlJustPressed(0, 38) then setPrompt('Leállítás') startFueling(v) end
                end
            end
            DisableControlAction(0, 24, true)
            DisableControlAction(0, 25, true)
            DisableControlAction(0, 140, true)
        elseif mode == 'charging' then
            if pumpPos and #(pos - pumpPos) < 2.5 and not inVeh then
                wait = 0
                text = 'Töltés leállítása'
                if IsControlJustPressed(0, 38) then setPrompt(nil) finish() end
            end
        elseif mode == 'fueling' or mode == 'jerry' then
            wait = 0
            text = 'Leállítás'
        end
        setPrompt(text)
        Wait(wait)
    end
end)

AddEventHandler('onResourceStop', function(r)
    if r ~= GetCurrentResourceName() then return end
    clearNozzle()
    if panelOpen then SetNuiFocus(false, false) end
end)

exports('GetFuel', function(veh) return getFuel(veh) end)
exports('SetFuel', function(veh, v) setFuel(veh, tonumber(v) or 0) end)
exports('GetFuelType', function(veh) return fuelType(veh) end)
exports('GetTank', function(veh) return tankOf(veh) end)
exports('ClearBadFuel', function(veh) pcall(function() Entity(veh).state:set('badFuel', 0, true) end) end)
