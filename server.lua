local QBCore = exports['qb-core']:GetCoreObject()

local function GetAirTaxiLevel(exp)
    local level = 1

    for i = 1, 5 do
        if exp >= Config.Levels[i].needExp then
            level = i
        end
    end

    return level
end

QBCore.Functions.CreateCallback("qb-airtaxi:server:getData", function(source, cb)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return cb(nil) end

    local exp = Player.PlayerData.metadata["airtaxi_exp"] or 0
    local flights = Player.PlayerData.metadata["airtaxi_flights"] or 0
    local level = GetAirTaxiLevel(exp)

    cb({
        exp = exp,
        flights = flights,
        level = level
    })
end)

RegisterNetEvent("qb-airtaxi:server:finishJob", function(level)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    level = tonumber(level)
    if not Config.Levels[level] then return end

    local oldExp = Player.PlayerData.metadata["airtaxi_exp"] or 0
    local oldFlights = Player.PlayerData.metadata["airtaxi_flights"] or 0

    local reward = Config.Levels[level].money
    local addExp = Config.Levels[level].exp

    Player.Functions.AddMoney("cash", reward, "air-taxi-job")
    Player.Functions.SetMetaData("airtaxi_exp", oldExp + addExp)
    Player.Functions.SetMetaData("airtaxi_flights", oldFlights + 1)

    TriggerClientEvent("QBCore:Notify", src, "Bạn nhận được $" .. reward .. " và +" .. addExp .. " EXP", "success")
end)