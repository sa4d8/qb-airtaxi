Config = {}

Config.MainNPC = {
    model = "s_m_m_pilot_01",
    coords = vector4(1697.22, 3278.85, 41.15, 215.0)
}

Config.DropOffNPC = {
    model = "a_m_m_business_01",
    coords = vector4(1721.94, 3249.72, 41.15, 110.0)
}

Config.PlaneModel = "dodo"
Config.PlaneSpawn = vector4(1717.68, 3256.52, 41.13, 105.0)

Config.PickupPoints = {
    vector4(1414.76, 5535.31, 459.64, 69.29),
    vector4(1414.76, 5535.31, 459.64, 69.29),
    vector4(-1163.88, 3837.45, 485.07, 66.32),
    vector4(-1139.66, 2654.89, 17.0, 179.26),
    vector4(-967.46, 5545.69, 5.09, 130.24),
    vector4(-422.43, 6471.87, 3.42, 299.87),
    vector4(-1831.0, -770.4, 8.16, 294.62),
    vector4(-425.23, 1123.88, 325.85, 150.0),
    vector4(-2468.48, 4148.74, 8.39, 174.01),
    vector4(-706.65, 1355.62, 307.4, 357.54)
}

Config.Levels = {
    [1] = {
        money = 1500,
        exp = 50,
        needExp = 0,
        label = "Level 1"
    },

    [2] = {
        money = 2500,
        exp = 80,
        needExp = 100,
        label = "Level 2"
    },

    [3] = {
        money = 4000,
        exp = 120,
        needExp = 300,
        label = "Level 3"
    },

    [4] = {
        money = 6000,
        exp = 180,
        needExp = 700,
        label = "Level 4"
    },

    [5] = {
        money = 8500,
        exp = 250,
        needExp = 1500,
        label = "Level 5"
    }
}