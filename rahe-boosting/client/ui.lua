-- ==========================================
--  RAHE BOOSTING - CLIENT UI
--  Gestao de notificacoes e menus
-- ==========================================

-- ==========================================
--  NOTIFICACOES
-- ==========================================

AddEventHandler('rahe-boosting:notify', function(msg, ntype)
    ntype = ntype or 'info'
    if Config.Framework == 'QBCore' then
        QBCore.Functions.Notify(msg, ntype, 5000)
    elseif Config.Notify == 'okok' then
        exports['okokNotify']:Alert('Boosting', msg, 5000, ntype)
    else
        ESX.ShowNotification(msg)
    end
end)

-- ==========================================
--  MENU DE ENTREGA ESX (fallback)
-- ==========================================

AddEventHandler('rahe-boosting:client:showDeliveryMenu', function(classData)
    local options = {}

    table.insert(options, {
        title  = 'Chop Shop',
        icon   = 'fas fa-car',
        color  = '#ffd700',
    })
    table.insert(options, {
        title  = ('Vender - $%d'):format(classData.cashReward),
        icon   = 'fas fa-dollar-sign',
        color  = '#2ecc71',
        action = function()
            local ped = PlayerPedId()
            local vehicle = GetVehiclePedIsIn(ped, false)
            if vehicle ~= 0 then
                TriggerServerEvent('rahe-boosting:server:deliverVehicle', 'sell', VehToNet(vehicle))
            end
        end,
    })
    table.insert(options, {
        title  = ('Desmantelar - %d Mat.'):format(classData.scrapReward),
        icon   = 'fas fa-tools',
        color  = '#f39c12',
        action = function()
            local ped = PlayerPedId()
            local vehicle = GetVehiclePedIsIn(ped, false)
            if vehicle ~= 0 then
                TriggerServerEvent('rahe-boosting:server:deliverVehicle', 'scrap', VehToNet(vehicle))
            end
        end,
    })

    -- Usar NUI menu integrado
    SendNUIMessage({
        action  = 'openMenu',
        title   = 'Chop Shop',
        options = options,
    })
    SetNuiFocus(true, true)
    isNUIOpen = true
end)

-- ==========================================
--  RECEBER DADOS DE REPUTACAO DO SERVIDOR
-- ==========================================

RegisterNetEvent('rahe-boosting:client:updateRep', function(rep)
    -- Atualizar HUD de reputacao
    SendNUIMessage({
        action = 'updateRep',
        rep    = rep,
        rank   = GetRankLabelByRep(rep),
    })
end)

function GetRankLabelByRep(rep)
    local label = Config.Ranks[1].label
    for _, r in ipairs(Config.Ranks) do
        if rep >= r.minRep then label = r.label end
    end
    return label
end

-- ==========================================
--  ALERTA POLICIA (mostrar blip radar)
-- ==========================================

RegisterNetEvent('rahe-boosting:client:policeAlert', function(coords)
    -- Mostrar marcador no mapa para policia
    local blip = AddBlipForCoord(coords.x, coords.y, coords.z)
    SetBlipSprite(blip, 161)
    SetBlipColour(blip, 1)
    SetBlipScale(blip, 1.2)
    SetBlipAsShortRange(blip, false)
    BeginTextCommandSetBlipName("STRING")
    AddTextComponentString('Veiculo Boosted - GPS Ping')
    EndTextCommandSetBlipName(blip)

    -- Blip desaparece apos 30s
    CreateThread(function()
        Wait(30000)
        if DoesBlipExist(blip) then RemoveBlip(blip) end
    end)
end)

-- ==========================================
--  PROGRESSO DE NIVEL
-- ==========================================

RegisterNetEvent('rahe-boosting:client:levelUp', function(newRank)
    -- Animacao de celebracao
    local ped = PlayerPedId()
    RequestAnimDict('anim@mp_player_intcelebrationmale@air_guitar')
    while not HasAnimDictLoaded('anim@mp_player_intcelebrationmale@air_guitar') do Wait(100) end
    TaskPlayAnim(ped, 'anim@mp_player_intcelebrationmale@air_guitar', 'air_guitar', 3.0, -3.0, 3000, 0, 0, false, false, false)

    -- Notificacao especial
    SendNUIMessage({
        action   = 'levelUp',
        newRank  = newRank,
    })
    SetNuiFocus(false, false)

    Wait(3000)
    ClearPedTasks(ped)
end)

-- ==========================================
--  HISTORICO RAPIDO (tecla H durante boost)
-- ==========================================

CreateThread(function()
    while true do
        Wait(0)
        if IsControlJustReleased(0, 74) then -- H
            if isInBoosting then
                -- Toggle mini HUD
                SendNUIMessage({ action = 'toggleMiniHUD' })
            end
        end
    end
end)

-- ==========================================
--  HUD DO BOOST ATIVO
-- ==========================================

CreateThread(function()
    while true do
        Wait(1000)
        if isInBoosting and activeContract then
            local ped     = PlayerPedId()
            local vehicle = GetVehiclePedIsIn(ped, false)
            local inCar   = vehicle ~= 0

            SendNUIMessage({
                action    = 'updateBoostHUD',
                active    = true,
                inCar     = inCar,
                vehicleLabel = activeContract.vehicleLabel or '?',
                trackerActive = trackerActive,
            })
        else
            SendNUIMessage({ action = 'updateBoostHUD', active = false })
        end
    end
end)
