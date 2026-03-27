-- ==========================================
--  RAHE BOOSTING - CLIENT UI (QBOX)
-- ==========================================

AddEventHandler('rahe-boosting:notify', function(msg, ntype)
    exports.qbx_core:Notify(msg, ntype or 'info')
end)

RegisterNetEvent('rahe-boosting:client:policeAlert', function(coords)
    local blip = AddBlipForCoord(coords.x, coords.y, coords.z)
    SetBlipSprite(blip, 161)
    SetBlipColour(blip, 1)
    SetBlipScale(blip, 1.2)
    SetBlipAsShortRange(blip, false)
    BeginTextCommandSetBlipName("STRING")
    AddTextComponentString('Veiculo Boosted - GPS Ping')
    EndTextCommandSetBlipName(blip)
    CreateThread(function()
        Wait(30000)
        if DoesBlipExist(blip) then RemoveBlip(blip) end
    end)
end)

RegisterNetEvent('rahe-boosting:client:levelUp', function(newRank)
    local ped = PlayerPedId()
    RequestAnimDict('anim@mp_player_intcelebrationmale@air_guitar')
    while not HasAnimDictLoaded('anim@mp_player_intcelebrationmale@air_guitar') do Wait(100) end
    TaskPlayAnim(ped, 'anim@mp_player_intcelebrationmale@air_guitar', 'air_guitar', 3.0, -3.0, 3000, 0, 0, false, false, false)
    SendNUIMessage({ action = 'levelUp', newRank = newRank })
    Wait(3000)
    ClearPedTasks(ped)
end)

CreateThread(function()
    while true do
        Wait(1000)
        if isInBoosting and activeContract then
            SendNUIMessage({
                action        = 'updateBoostHUD',
                active        = true,
                inCar         = GetVehiclePedIsIn(PlayerPedId(), false) ~= 0,
                vehicleLabel  = activeContract.vehicleLabel or '?',
                trackerActive = trackerActive,
            })
        else
            SendNUIMessage({ action = 'updateBoostHUD', active = false })
        end
    end
end)
