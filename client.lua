local QBCore = exports['qb-core']:GetCoreObject()

local onJob = false
local selectedLevel = nil
local plane = nil
local pickupNPC = nil
local dropoffNPC = nil
local currentBlip = nil
local hasPassenger = false

local function LoadModel(model)
    RequestModel(model)
    while not HasModelLoaded(model) do Wait(10) end
end

local function RemoveCurrentBlip()
    if currentBlip then
        RemoveBlip(currentBlip)
        currentBlip = nil
    end
end

local function RemoveZones()
    exports['qb-target']:RemoveZone("airtaxi_pickup")
    exports['qb-target']:RemoveZone("airtaxi_dropoff")
end

local function CreateRouteBlip(coords, label, sprite, colour)
    RemoveCurrentBlip()

    currentBlip = AddBlipForCoord(coords.x, coords.y, coords.z)
    SetBlipSprite(currentBlip, sprite)
    SetBlipDisplay(currentBlip, 4)
    SetBlipScale(currentBlip, 0.8)
    SetBlipColour(currentBlip, colour)
    SetBlipRoute(currentBlip, true)
    SetBlipRouteColour(currentBlip, colour)

    BeginTextCommandSetBlipName("STRING")
    AddTextComponentString(label)
    EndTextCommandSetBlipName(currentBlip)
end

CreateThread(function()
    local blip = AddBlipForCoord(
        Config.MainNPC.coords.x,
        Config.MainNPC.coords.y,
        Config.MainNPC.coords.z
    )

    SetBlipSprite(blip, 307)
    SetBlipDisplay(blip, 4)
    SetBlipScale(blip, 0.9)
    SetBlipColour(blip, 3)
    SetBlipAsShortRange(blip, true)

    BeginTextCommandSetBlipName("STRING")
    AddTextComponentString("Air Taxi")
    EndTextCommandSetBlipName(blip)
end)

CreateThread(function()
    LoadModel(Config.MainNPC.model)

    local npc = CreatePed(
        0,
        Config.MainNPC.model,
        Config.MainNPC.coords.x,
        Config.MainNPC.coords.y,
        Config.MainNPC.coords.z - 1.0,
        Config.MainNPC.coords.w,
        false,
        true
    )

    FreezeEntityPosition(npc, true)
    SetEntityInvincible(npc, true)
    SetBlockingOfNonTemporaryEvents(npc, true)

    exports['qb-target']:AddTargetEntity(npc, {
        options = {
            {
                type = "client",
                event = "qb-airtaxi:client:openJobMenu",
                icon = "fas fa-plane",
                label = "Xem thông tin nghề",
            }
        },
        distance = 3.0
    })
end)

RegisterNetEvent("qb-airtaxi:client:openJobMenu", function()
    QBCore.Functions.TriggerCallback("qb-airtaxi:server:getData", function(data)
        if not data then return end

        local menu = {
            {
                header = "AIR TAXI",
                txt = "Level hiện tại: " .. data.level .. " | EXP: " .. data.exp .. " | Tổng chuyến: " .. data.flights,
                isMenuHeader = true
            }
        }

        for i = 1, 5 do
            local mission = Config.Levels[i]
            local locked = data.level < i

            menu[#menu + 1] = {
                header = mission.label .. (locked and " - Chưa mở" or ""),
                txt = "Thưởng: $" .. mission.money .. " | EXP: +" .. mission.exp .. " | Cần EXP: " .. mission.needExp,
                disabled = locked or onJob,
                params = {
                    event = "qb-airtaxi:client:startJob",
                    args = i
                }
            }
        end

        if onJob then
            menu[#menu + 1] = {
                header = "Hủy nhiệm vụ",
                txt = "Xóa máy bay và kết thúc job",
                params = {
                    event = "qb-airtaxi:client:cancelJob"
                }
            }
        end

        menu[#menu + 1] = {
            header = "Đóng",
            params = {
                event = "qb-menu:closeMenu"
            }
        }

        exports['qb-menu']:openMenu(menu)
    end)
end)

RegisterNetEvent("qb-airtaxi:client:startJob", function(level)
    if onJob then
        QBCore.Functions.Notify("Bạn đang làm nhiệm vụ rồi", "error")
        return
    end

    RemoveZones()

    selectedLevel = level
    local randomPickup = Config.PickupPoints[math.random(1, #Config.PickupPoints)]

    QBCore.Functions.SpawnVehicle(Config.PlaneModel, function(vehicle)
        plane = vehicle

        SetVehicleNumberPlateText(vehicle, "AIR" .. math.random(100, 999))
        SetEntityHeading(vehicle, Config.PlaneSpawn.w)
        SetVehicleEngineOn(vehicle, true, true)
        TaskWarpPedIntoVehicle(PlayerPedId(), vehicle, -1)

        TriggerEvent("vehiclekeys:client:SetOwner", QBCore.Functions.GetPlate(vehicle))

        onJob = true
        hasPassenger = false

        SpawnPickupNPC(randomPickup)
        CreateRouteBlip(randomPickup, "Điểm đón khách", 280, 5)

        QBCore.Functions.Notify("Hãy bay tới điểm đón khách", "success")
    end, Config.PlaneSpawn, true)
end)

function SpawnPickupNPC(coords)
    LoadModel("a_m_y_business_01")

    pickupNPC = CreatePed(
        0,
        "a_m_y_business_01",
        coords.x,
        coords.y,
        coords.z - 1.0,
        coords.w,
        false,
        true
    )

    FreezeEntityPosition(pickupNPC, true)
    SetEntityInvincible(pickupNPC, true)
    SetBlockingOfNonTemporaryEvents(pickupNPC, true)

    exports['qb-target']:AddCircleZone("airtaxi_pickup", vector3(coords.x, coords.y, coords.z), 35.0, {
        name = "airtaxi_pickup",
        debugPoly = false,
    }, {
        options = {
            {
                type = "client",
                event = "qb-airtaxi:client:pickupPassenger",
                icon = "fas fa-user",
                label = "Đón khách",
            }
        },
        distance = 35.0
    })
end

RegisterNetEvent("qb-airtaxi:client:pickupPassenger", function()
    if not onJob then return end

    if hasPassenger then
        QBCore.Functions.Notify("Bạn đã đón khách rồi", "error")
        return
    end

    if not pickupNPC or not DoesEntityExist(pickupNPC) then
        QBCore.Functions.Notify("Chưa có khách để đón", "error")
        return
    end

    if not plane or not DoesEntityExist(plane) then
        QBCore.Functions.Notify("Không tìm thấy máy bay", "error")
        return
    end

    local ped = PlayerPedId()
    local npcCoords = GetEntityCoords(pickupNPC)
    local planeCoords = GetEntityCoords(plane)

    if GetVehiclePedIsIn(ped, false) ~= plane then
        QBCore.Functions.Notify("Bạn phải ngồi trong máy bay job", "error")
        return
    end

    if #(planeCoords - npcCoords) > 45.0 then
        QBCore.Functions.Notify("Bạn cần đưa máy bay lại gần khách hơn", "error")
        return
    end

    hasPassenger = true
    exports['qb-target']:RemoveZone("airtaxi_pickup")

    FreezeEntityPosition(pickupNPC, false)
    ClearPedTasksImmediately(pickupNPC)

    QBCore.Functions.Notify("Khách đang lên máy bay...", "primary")

    TaskEnterVehicle(pickupNPC, plane, 10000, 1, 1.0, 1, 0)

    Wait(5000)

    if pickupNPC and DoesEntityExist(pickupNPC) then
        if not IsPedInVehicle(pickupNPC, plane, false) then
            TaskWarpPedIntoVehicle(pickupNPC, plane, 1)
        end
    end

    SpawnDropoffNPC()
    CreateRouteBlip(Config.DropOffNPC.coords, "Điểm trả khách", 280, 2)

    QBCore.Functions.Notify("Khách đã lên máy bay. Hãy bay về sân bay.", "success")
end)

function SpawnDropoffNPC()
    LoadModel(Config.DropOffNPC.model)

    dropoffNPC = CreatePed(
        0,
        Config.DropOffNPC.model,
        Config.DropOffNPC.coords.x,
        Config.DropOffNPC.coords.y,
        Config.DropOffNPC.coords.z - 1.0,
        Config.DropOffNPC.coords.w,
        false,
        true
    )

    FreezeEntityPosition(dropoffNPC, true)
    SetEntityInvincible(dropoffNPC, true)
    SetBlockingOfNonTemporaryEvents(dropoffNPC, true)

    exports['qb-target']:AddCircleZone("airtaxi_dropoff", vector3(
        Config.DropOffNPC.coords.x,
        Config.DropOffNPC.coords.y,
        Config.DropOffNPC.coords.z
    ), 50.0, {
        name = "airtaxi_dropoff",
        debugPoly = false,
    }, {
        options = {
            {
                type = "client",
                event = "qb-airtaxi:client:dropPassenger",
                icon = "fas fa-user-check",
                label = "Trả khách",
            }
        },
        distance = 50.0
    })
end

RegisterNetEvent("qb-airtaxi:client:dropPassenger", function()
    if not onJob then return end

    if not hasPassenger then
        QBCore.Functions.Notify("Bạn chưa đón khách", "error")
        return
    end

    if not plane or not DoesEntityExist(plane) then
        QBCore.Functions.Notify("Không tìm thấy máy bay", "error")
        return
    end

    local ped = PlayerPedId()
    local dropCoords = vector3(
        Config.DropOffNPC.coords.x,
        Config.DropOffNPC.coords.y,
        Config.DropOffNPC.coords.z
    )

    local planeCoords = GetEntityCoords(plane)

    if GetVehiclePedIsIn(ped, false) ~= plane then
        QBCore.Functions.Notify("Bạn phải ngồi trong máy bay job", "error")
        return
    end

    if #(planeCoords - dropCoords) > 60.0 then
        QBCore.Functions.Notify("Bạn cần đưa máy bay lại gần điểm trả khách hơn", "error")
        return
    end

    exports['qb-target']:RemoveZone("airtaxi_dropoff")

    if pickupNPC and DoesEntityExist(pickupNPC) then
        TaskLeaveVehicle(pickupNPC, plane, 0)
        Wait(2500)
        DeleteEntity(pickupNPC)
        pickupNPC = nil
    end

    if dropoffNPC and DoesEntityExist(dropoffNPC) then
        DeleteEntity(dropoffNPC)
        dropoffNPC = nil
    end

    TriggerServerEvent("qb-airtaxi:server:finishJob", selectedLevel)

    if plane and DoesEntityExist(plane) then
        DeleteVehicle(plane)
    end

    RemoveCurrentBlip()
    RemoveZones()

    onJob = false
    selectedLevel = nil
    plane = nil
    pickupNPC = nil
    dropoffNPC = nil
    hasPassenger = false

    QBCore.Functions.Notify("Hoàn thành chuyến bay Air Taxi", "success")
end)

RegisterNetEvent("qb-airtaxi:client:cancelJob", function()
    if plane and DoesEntityExist(plane) then
        DeleteVehicle(plane)
    end

    if pickupNPC and DoesEntityExist(pickupNPC) then
        DeleteEntity(pickupNPC)
    end

    if dropoffNPC and DoesEntityExist(dropoffNPC) then
        DeleteEntity(dropoffNPC)
    end

    RemoveCurrentBlip()
    RemoveZones()

    onJob = false
    selectedLevel = nil
    plane = nil
    pickupNPC = nil
    dropoffNPC = nil
    hasPassenger = false

    QBCore.Functions.Notify("Đã hủy nhiệm vụ Air Taxi", "error")
end)