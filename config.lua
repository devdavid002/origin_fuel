Config = {}

Config.Brand = 'Origin Fuel'
Config.Currency = '$'
Config.Account = 'bank'
Config.Phone = 'origin_phone'

Config.GitHub = {
    enabled = true,
    repo = 'devdavid002/origin_fuel',
    intervalHours = 6,
    changelogLines = 5,
    notifyAdmins = true,
    adminGroups = { 'admin', 'superadmin' },
}

Config.Fuels = {
    petrol95  = { label = 'Benzin 95',    short = '95',   price = 27.0, color = '#2fbf71', group = 'petrol' },
    petrol100 = { label = 'Prémium 100',  short = '100',  price = 31.0, color = '#0a84ff', group = 'petrol', boost = true },
    diesel    = { label = 'Dízel',        short = 'D',    price = 29.0, color = '#e5b700', group = 'diesel' },
    electric  = { label = 'Áram',         short = 'kWh',  price = 9.0,  color = '#30d1c4', group = 'electric' },
}

Config.PriceVariance = 0.06
Config.FlowRate = 2.0
Config.ChargeRate = 1.2
Config.RopeLength = 7.0
Config.UseRope = true

Config.Nozzle = {
    bone = 18905,
    offset = vector3(0.13, 0.04, 0.01),
    rotation = vector3(-42.0, -115.0, -63.42),
    pose = 0,
}

Config.NozzleEdit = {
    posStep = 0.005,
    rotStep = 2.0,
    repeatDelay = 350,
    repeatRate = 90,
}

Config.Poses = {
    [1] = { dict = 'cellphone@', name = 'cellphone_text_read_base' },
    [2] = { dict = 'amb@code_human_wander_drinking@male@base', name = 'static' },
    [3] = { dict = 'anim@heists@narcotics@funding@gang_idle', name = 'gang_chatting_idle01' },
}
Config.RandomStart = { 35, 85 }
Config.GlobalConsumption = 6.0
Config.BadFuelLimit = 4.0

Config.Points = {
    name = 'OFP+',
    perLiter = 1,
    value = 1.0,
    tiers = {
        { name = 'Alap',    liters = 0,    discount = 0.00, color = '#8b93a1' },
        { name = 'Ezüst',   liters = 300,  discount = 0.02, color = '#c7ced9' },
        { name = 'Arany',   liters = 1000, discount = 0.04, color = '#e5b700' },
        { name = 'Platina', liters = 3000, discount = 0.06, color = '#7fe3ff' },
    },
}

Config.Jerrycan = {
    enabled = true,
    price = 450,
    liters = 20,
    weapon = 'WEAPON_PETROLCAN',
}

Config.PumpModels = {
    'prop_gas_pump_1a', 'prop_gas_pump_1b', 'prop_gas_pump_1c', 'prop_gas_pump_1d',
    'prop_gas_pump_old2', 'prop_gas_pump_old3', 'prop_vintage_pump',
}

Config.Classes = {
    [0]  = { tank = 45,  use = 1.0 },
    [1]  = { tank = 55,  use = 1.1 },
    [2]  = { tank = 75,  use = 1.4 },
    [3]  = { tank = 55,  use = 1.2 },
    [4]  = { tank = 70,  use = 1.5 },
    [5]  = { tank = 60,  use = 1.3 },
    [6]  = { tank = 65,  use = 1.5 },
    [7]  = { tank = 75,  use = 1.8 },
    [8]  = { tank = 16,  use = 0.6 },
    [9]  = { tank = 80,  use = 1.5 },
    [10] = { tank = 300, use = 2.6 },
    [11] = { tank = 120, use = 1.8 },
    [12] = { tank = 80,  use = 1.5 },
    [13] = { tank = 0,   use = 0.0 },
    [14] = { tank = 200, use = 1.6 },
    [15] = { tank = 400, use = 2.2 },
    [16] = { tank = 600, use = 2.8 },
    [17] = { tank = 200, use = 2.0 },
    [18] = { tank = 80,  use = 1.4 },
    [19] = { tank = 300, use = 2.4 },
    [20] = { tank = 400, use = 2.6 },
    [21] = { tank = 0,   use = 0.0 },
    [22] = { tank = 60,  use = 1.2 },
}

Config.DieselClasses = { [10] = true, [11] = true, [17] = true, [19] = true, [20] = true }

Config.DieselModels = {
    'sandking', 'sandking2', 'rebel', 'rebel2', 'bison', 'bison2', 'bison3', 'sadler', 'sadler2',
    'mesa3', 'dubsta3', 'guardian', 'granger', 'granger2', 'patriot', 'patriot2', 'baller2',
}

Config.ElectricModels = {
    'voltic', 'voltic2', 'raiden', 'cyclone', 'cyclone2', 'tezeract', 'neon', 'imorgon', 'khamelion',
    'surge', 'iwagen', 'omnisegt', 'virtue', 'dilettante', 'dilettante2', 'caddy', 'caddy2', 'caddy3',
    'airtug', 'rcbandito', 'powersurge', 'buffalo5', 'coureur', 'envisage',
}

Config.Stations = {
    vector3(49.42, 2778.79, 58.04),    vector3(263.89, 2606.46, 44.98),   vector3(1039.96, 2671.13, 39.55),
    vector3(1207.26, 2660.18, 37.90),  vector3(2539.69, 2594.19, 37.94),  vector3(2679.86, 3263.95, 55.24),
    vector3(2005.06, 3773.89, 32.40),  vector3(1687.16, 4929.39, 42.08),  vector3(1701.31, 6416.03, 32.76),
    vector3(179.86, 6602.84, 31.87),   vector3(-94.46, 6419.59, 31.49),   vector3(-2555.00, 2334.40, 33.08),
    vector3(-1800.38, 803.66, 138.65), vector3(-1437.62, -276.75, 46.21), vector3(-2096.24, -320.29, 13.17),
    vector3(-724.62, -935.16, 19.21),  vector3(-526.02, -1211.00, 18.18), vector3(-70.21, -1761.79, 29.53),
    vector3(265.65, -1261.31, 29.29),  vector3(819.65, -1028.85, 26.40),  vector3(1208.95, -1402.57, 35.22),
    vector3(1181.38, -330.85, 69.32),  vector3(620.84, 269.10, 103.09),   vector3(2581.32, 362.04, 108.47),
    vector3(176.63, -1562.03, 29.26),  vector3(-319.29, -1471.72, 30.55), vector3(1784.32, 3330.55, 41.25),
}

Config.Blip = { sprite = 361, color = 2, scale = 0.7, label = 'Benzinkút' }
