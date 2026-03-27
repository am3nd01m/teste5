-- ==========================================
--  RAHE BOOSTING - CLIENT MAIN
-- ==========================================

local QBCore, ESX
local PlayerData = {}

-- Estado do jogador
local activeContract   = nil  -- contrato ativo
local targetVehicle    = nil  -- veiculo alvo
local isInBoosting     = false
local trackerActive    = true
local trackerThread    = nil
local deliveryBlip     = nil
local isNUIOpen        = false

-- ==========================================
--  INICIALIZACAO DO FRAMEWORK
-- ==========================================

if Config.Framework == 'QBCore' then
    QBCore = exports['qb-core']:GetCoreObject()
    RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
        PlayerData = QBCore.Functions.GetPlayerData()
    end)
    RegisterNetEvent('QBCore:Player:SetPlayerData', function(val)
        PlayerData = val
    end)
    AddEventHandler('onResourceStart', function(res)
        if res == GetCurrentResourceName() then
            PlayerData = QBCore.Functions.GetPlayerData()
        end
    end)
else
    ESX = exports['es_extended']:getSharedObject()
    AddEventHandler('esx:playerLoaded', function(xPlayer)
        PlayerData = xPlayer
    end)
end

-- ==========================================
--  UTILIDADES
-- ==========================================

local function Notify(msg, ntype)
    ntype = ntype or 'info'
    if Config.Notify == 'okok' then
        exports['okokNotify']:Alert('Boosting', msg, 5000, ntype)
    elseif Config.Notify == 'mythic' then
        exports['mythic_notify']:DoHudText(ntype, msg)
    elseif Config.Notify == 'ox' then
        lib.notify({ title = 'Boosting', description = msg, type = ntype })
    else
        if Config.Framework == 'QBCore' then
            QBCore.Functions.Notify(msg, ntype, 5000)
        else
            ESX.ShowNotification(msg)
        end
    end
end

local function HasItem(item)
    if Config.Framework == 'QBCore' then
        local inv = PlayerData.items
        if not inv then return false end
        for _, v in pairs(inv) do
            if v.name == item and v.amount > 0 then return true end
        end
        return false
    else
        -- ESX
        local hasIt = false
        ESX.TriggerServerCallback('esx:getInventoryItem', function(itm)
            if itm and itm.count > 0 then hasIt = true end
        end, item)
        return hasIt
    end
end

local function GetPlayerRep()
    local rep = 0
    TriggerServerEvent('rahe-boosting:server:getReputation', function(r) rep = r end)
    return rep
end

local function GetVehicleClass(vehicle)
    return GetVehicleClass(vehicle)
end

local function GetRankByRep(rep)
    local rank = Config.Ranks[1]
    for _, r in ipairs(Config.Ranks) do
        if rep >= r.minRep then rank = r end
    end
    return rank
end

-- ==========================================
--  BLIPS
-- ==========================================

local function CreateDeliveryBlip(coords, label)
    if deliveryBlip then RemoveBlip(deliveryBlip) end
    deliveryBlip = AddBlipForCoord(coords.x, coords.y, coords.z)
    SetBlipSprite(deliveryBlip, Config.Blips.delivery.sprite)
    SetBlipColour(deliveryBlip, Config.Blips.delivery.color)
    SetBlipScale(deliveryBlip, Config.Blips.delivery.scale)
    SetBlipAsShortRange(deliveryBlip, false)
    BeginTextCommandSetBlipName("STRING")
    AddTextComponentString(label or 'Chop Shop')
    EndTextCommandSetBlipName(deliveryBlip)
    SetBlipRoute(deliveryBlip, true)
    SetBlipRouteColour(deliveryBlip, 5)
end

local function RemoveDeliveryBlip()
    if deliveryBlip then
        RemoveBlip(deliveryBlip)
        deliveryBlip = nil
    end
end

-- ==========================================
--  TRACKER GPS
-- ==========================================

local function StartTrackerPing()
    trackerActive = true
    if trackerThread then return end
    trackerThread = CreateThread(function()
        while trackerActive do
            Wait(Config.TrackerPingInterval * 1000)
            if not trackerActive then break end
            if targetVehicle and DoesEntityExist(targetVehicle) then
                local pos = GetEntityCoords(targetVehicle)
                TriggerServerEvent('rahe-boosting:server:trackerPing', pos)
                -- Efeito visual de scan
                DrawMarker(1, pos.x, pos.y, pos.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
                    0.5, 0.5, 0.5, 255, 50, 50, 180, false, false, 2, false, nil, nil, false)
            end
        end
        trackerThread = nil
    end)
end

local function StopTrackerPing()
    trackerActive = false
end

-- ==========================================
--  LOCKPICK / ENTRAR NO CARRO
-- ==========================================

local function LockpickVehicle(vehicle, cb)
    if not HasItem(Config.Items.lockpickItem) then
        Notify('Precisas de um lockpick!', 'error')
        return
    end

    -- Animacao de lockpick
    local ped = PlayerPedId()
    RequestAnimDict('veh@break_in@0h@p_m_one@')
    while not HasAnimDictLoaded('veh@break_in@0h@p_m_one@') do Wait(100) end

    TaskPlayAnim(ped, 'veh@break_in@0h@p_m_one@', 'low_force_entry_ds', 3.0, -3.0, -1, 49, 0, false, false, false)

    -- Minigame circulo (barra de progresso simples)
    Notify('A fazer lockpick...', 'info')

    -- Usar ox_lib progressbar se disponivel, senao simular
    local success = false
    local startTime = GetGameTimer()
    local duration = 5000

    CreateThread(function()
        while GetGameTimer() - startTime < duration do
            Wait(0)
            -- barra de progresso manual
            local progress = (GetGameTimer() - startTime) / duration
            DrawRect(0.5, 0.95, 0.3, 0.02, 30, 30, 30, 180)
            DrawRect(0.5 - 0.15 + (0.3 * progress * 0.5), 0.95, 0.3 * progress, 0.02, 50, 200, 50, 220)
        end
    end)

    Wait(duration)
    ClearPedTasks(ped)

    -- 80% de chance de sucesso base
    if math.random(100) <= 80 then
        success = true
        SetVehicleDoorOpen(vehicle, 0, false, false)
        Notify('Lockpick bem sucedido!', 'success')
        TriggerServerEvent('rahe-boosting:server:removeItem', Config.Items.lockpickItem, 1)
    else
        Notify('Lockpick falhou! Tentativa desperdicada.', 'error')
        TriggerServerEvent('rahe-boosting:server:removeItem', Config.Items.lockpickItem, 1)
    end

    if cb then cb(success) end
end

-- ==========================================
--  VIN SCRATCH
-- ==========================================

local function ScratchVin(vehicle, cb)
    if not Config.VinScratch.enabled then if cb then cb(true) end return end
    if not HasItem(Config.VinScratch.item) then
        Notify('Precisas de um VIN Scratcher!', 'error')
        return
    end

    local ped = PlayerPedId()
    local anim = Config.VinScratch.anim
    RequestAnimDict(anim.dict)
    while not HasAnimDictLoaded(anim.dict) do Wait(100) end
    TaskPlayAnim(ped, anim.dict, anim.anim, 3.0, -3.0, -1, 49, 0, false, false, false)

    Notify('A raspar o VIN...', 'info')
    Wait(Config.VinScratch.duration)
    ClearPedTasks(ped)

    TriggerServerEvent('rahe-boosting:server:removeItem', Config.VinScratch.item, 1)
    Notify('VIN raspado com sucesso!', 'success')

    if cb then cb(true) end
end

-- ==========================================
--  CONTRATO - RECEBER
-- ==========================================

RegisterNetEvent('rahe-boosting:client:receiveContract', function(contractData)
    if isInBoosting then
        Notify('Ja tens um contrato ativo!', 'error')
        return
    end

    activeContract = contractData
    isInBoosting = true

    -- Mostrar blip no mapa para o veiculo alvo
    local spot = Config.BoostSpots[contractData.spotIndex]
    if spot then
        local blip = AddBlipForCoord(spot.coords.x, spot.coords.y, spot.coords.z)
        SetBlipSprite(blip, 225)
        SetBlipColour(blip, 3)
        SetBlipScale(blip, 1.0)
        SetBlipAsShortRange(blip, false)
        SetBlipRoute(blip, true)
        BeginTextCommandSetBlipName("STRING")
        AddTextComponentString('Veiculo Alvo')
        EndTextCommandSetBlipName(blip)
        activeContract.vehicleBlip = blip
    end

    Notify(('Novo contrato: ~y~%s~w~ | Recompensa: ~g~$%d'):format(
        contractData.vehicleLabel, contractData.reward), 'success')
end)

-- ==========================================
--  SPAWN DO VEICULO ALVO
-- ==========================================

RegisterNetEvent('rahe-boosting:client:spawnTargetVehicle', function(spotIndex, vehicleModel, netId)
    -- O servidor spawna o veiculo no lado do servidor, nos apenas rastreamos
    targetVehicle = NetToVeh(netId)
    StartTrackerPing()
end)

-- ==========================================
--  CONTRATO - INTERAGIR COM VEICULO
-- ==========================================

local function InteractWithTarget(vehicle)
    if not activeContract then
        Notify('Nao tens contrato ativo!', 'error')
        return
    end

    local vClass = GetVehicleClass(vehicle)
    local classData = Config.CarClasses[vClass]
    if not classData then
        Notify('Esta classe de veiculo nao tem contrato.', 'error')
        return
    end

    -- Verificar reputacao
    TriggerServerCallback('rahe-boosting:server:getReputation', function(rep)
        if rep < classData.repRequired then
            Notify(('Precisas de ~r~%d REP~w~ para boostar esta classe!'):format(classData.repRequired), 'error')
            return
        end

        -- Lockpick
        LockpickVehicle(vehicle, function(lockSuccess)
            if not lockSuccess then return end

            -- Colocar jogador no veiculo
            local ped = PlayerPedId()
            SetPedIntoVehicle(ped, vehicle, -1)

            -- Iniciar hacking para remover tracker
            Wait(500)
            TriggerEvent('rahe-boosting:client:startHacking', vClass, function(hackSuccess)
                if hackSuccess then
                    StopTrackerPing()
                    Notify('Tracker removido! Vai ao Chop Shop.', 'success')

                    -- VIN Scratch opcional
                    ScratchVin(vehicle, function()
                        -- Mostrar blip de entrega
                        local deliverySpot = Config.DeliverySpots[math.random(#Config.DeliverySpots)]
                        CreateDeliveryBlip(deliverySpot.coords, deliverySpot.label)
                        activeContract.deliverySpot = deliverySpot
                        activeContract.deliveryStartTime = GetGameTimer()

                        -- Iniciar timer de entrega
                        TriggerEvent('rahe-boosting:client:startDeliveryTimer')
                    end)
                else
                    Notify('Hacking falhou! Tracker ainda ativo.', 'error')
                    -- Continua com tracker ativo
                    local deliverySpot = Config.DeliverySpots[math.random(#Config.DeliverySpots)]
                    CreateDeliveryBlip(deliverySpot.coords, deliverySpot.label)
                    activeContract.deliverySpot = deliverySpot
                    TriggerEvent('rahe-boosting:client:startDeliveryTimer')
                end
            end)
        end)
    end, 'rahe-boosting:server:getReputation')
end

-- ==========================================
--  TIMER DE ENTREGA
-- ==========================================

AddEventHandler('rahe-boosting:client:startDeliveryTimer', function()
    local timeoutMs = Config.DeliveryTimeout * 60 * 1000
    local startTime = GetGameTimer()

    CreateThread(function()
        while isInBoosting and activeContract do
            Wait(1000)
            local elapsed = GetGameTimer() - startTime
            local remaining = timeoutMs - elapsed

            if remaining <= 0 then
                -- Timeout - penalidade de reputacao
                TriggerServerEvent('rahe-boosting:server:contractTimeout')
                Notify('Tempo esgotado! Perdeste reputacao.', 'error')
                CancelContract()
                break
            end

            -- Aviso a 5 minutos
            if remaining <= 300000 and remaining > 299000 then
                Notify('~r~Aviso:~w~ Apenas 5 minutos para entregar!', 'warning')
            end

            -- HUD timer no ecra
            local mins = math.floor(remaining / 60000)
            local secs = math.floor((remaining % 60000) / 1000)
            DrawText2D(0.90, 0.05, ('~r~%02d:%02d'):format(mins, secs), 0.5)
        end
    end)
end)

-- Funcao auxiliar para texto 2D
function DrawText2D(x, y, text, scale)
    SetTextFont(4)
    SetTextProportional(0)
    SetTextScale(scale, scale)
    SetTextColour(255, 255, 255, 255)
    SetTextDropshadow(0, 0, 0, 0, 255)
    SetTextEdge(1, 0, 0, 0, 255)
    SetTextDropShadow()
    SetTextOutline()
    SetTextEntry("STRING")
    AddTextComponentString(text)
    DrawText(x, y)
end

-- ==========================================
--  ZONA DE ENTREGA
-- ==========================================

CreateThread(function()
    while true do
        Wait(500)
        if isInBoosting and activeContract and activeContract.deliverySpot then
            local ped = PlayerPedId()
            local vehicle = GetVehiclePedIsIn(ped, false)
            if vehicle ~= 0 then
                local vehCoords = GetEntityCoords(vehicle)
                local deliveryCoords = activeContract.deliverySpot.coords
                local dist = #(vehCoords - deliveryCoords)

                if dist < 10.0 then
                    DrawMarker(1, deliveryCoords.x, deliveryCoords.y, deliveryCoords.z,
                        0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
                        8.0, 8.0, 1.0, 50, 200, 50, 180,
                        false, false, 2, false, nil, nil, false)
                end

                if dist < 5.0 then
                    DeliverVehicle(vehicle)
                end
            end
        end
    end
end)

function DeliverVehicle(vehicle)
    if not isInBoosting or not activeContract then return end

    local vClass = GetVehicleClass(vehicle)
    local classData = Config.CarClasses[vClass]
    if not classData then return end

    -- Menu de opcoes: vender ou desmantelar
    local options = {
        {
            header = 'Chop Shop',
            isMenuHeader = true,
        },
        {
            header = ('Vender - ~g~$%d'):format(classData.cashReward),
            txt = 'Vender o carro por dinheiro',
            params = {
                event = 'rahe-boosting:client:deliverOption',
                args = { option = 'sell', vehicle = VehToNet(vehicle) }
            }
        },
        {
            header = ('Desmantelar - ~y~%d Mat.'):format(classData.scrapReward),
            txt = 'Desmantelar por materiais',
            params = {
                event = 'rahe-boosting:client:deliverOption',
                args = { option = 'scrap', vehicle = VehToNet(vehicle) }
            }
        },
    }

    if Config.Framework == 'QBCore' then
        TriggerEvent('qb-menu:client:openMenu', options)
    else
        -- ESX menu simples via NUI ou notificacao
        TriggerEvent('rahe-boosting:client:showDeliveryMenu', classData)
    end
end

RegisterNetEvent('rahe-boosting:client:deliverOption', function(data)
    TriggerServerEvent('rahe-boosting:server:deliverVehicle', data.option, data.vehicle)
end)

-- ==========================================
--  CANCELAR CONTRATO
-- ==========================================

function CancelContract()
    if activeContract and activeContract.vehicleBlip then
        RemoveBlip(activeContract.vehicleBlip)
    end
    RemoveDeliveryBlip()
    StopTrackerPing()
    activeContract = nil
    targetVehicle = nil
    isInBoosting = false
end

RegisterNetEvent('rahe-boosting:client:contractCompleted', function(reward, repGained)
    Notify(('Contrato entregue! +~g~$%d~w~ | +~y~%d REP'):format(reward, repGained), 'success')
    CancelContract()
end)

RegisterNetEvent('rahe-boosting:client:cancelContract', function(reason)
    Notify(reason or 'Contrato cancelado.', 'error')
    CancelContract()
end)

-- ==========================================
--  PEDS / NPCs (spawnar no mundo)
-- ==========================================

CreateThread(function()
    -- NPC de contrato
    local pedData = Config.Peds.contractPed
    RequestModel(GetHashKey(pedData.model))
    while not HasModelLoaded(GetHashKey(pedData.model)) do Wait(100) end

    local ped = CreatePed(4, GetHashKey(pedData.model),
        pedData.coords.x, pedData.coords.y, pedData.coords.z - 1.0,
        pedData.coords.w, false, true)
    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    FreezeEntityPosition(ped, true)
    SetPedCanRagdoll(ped, false)

    -- Blip
    local blip = AddBlipForEntity(ped)
    SetBlipSprite(blip, 480)
    SetBlipColour(blip, 5)
    SetBlipScale(blip, 0.8)
    SetBlipAsShortRange(blip, true)
    BeginTextCommandSetBlipName("STRING")
    AddTextComponentString('Contrato de Boost')
    EndTextCommandSetBlipName(blip)

    -- Loop de interacao
    while true do
        Wait(0)
        local pedPos = GetEntityCoords(PlayerPedId())
        local npcPos = GetEntityCoords(ped)
        local dist = #(pedPos - npcPos)

        if dist < Config.InteractDist then
            DrawText2D(0.5, 0.85, '[~y~E~w~] Falar com o Contratante', 0.45)
            if IsControlJustReleased(0, 38) then -- E
                TriggerEvent('rahe-boosting:client:openContractMenu')
            end
        end
    end
end)

-- NPC da loja
CreateThread(function()
    if not Config.Shop.enabled then return end

    local pedData = Config.Peds.shopPed
    RequestModel(GetHashKey(pedData.model))
    while not HasModelLoaded(GetHashKey(pedData.model)) do Wait(100) end

    local ped = CreatePed(4, GetHashKey(pedData.model),
        pedData.coords.x, pedData.coords.y, pedData.coords.z - 1.0,
        pedData.coords.w, false, true)
    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    FreezeEntityPosition(ped, true)

    while true do
        Wait(0)
        local pedPos = GetEntityCoords(PlayerPedId())
        local npcPos = GetEntityCoords(ped)
        local dist = #(pedPos - npcPos)

        if dist < Config.InteractDist then
            DrawText2D(0.5, 0.85, '[~y~E~w~] Abrir Loja', 0.45)
            if IsControlJustReleased(0, 38) then
                TriggerEvent('rahe-boosting:client:openShop')
            end
        end
    end
end)

-- ==========================================
--  MENU DE CONTRATOS
-- ==========================================

AddEventHandler('rahe-boosting:client:openContractMenu', function()
    if isInBoosting then
        Notify('Ja tens um contrato ativo! Usa o /boost para ver o estado.', 'warning')
        return
    end

    if not HasItem(Config.Items.contractItem) then
        Notify('Precisas de um Boost Phone para receber contratos!', 'error')
        return
    end

    TriggerServerEvent('rahe-boosting:server:requestContract')
end)

-- ==========================================
--  MENU DA LOJA
-- ==========================================

AddEventHandler('rahe-boosting:client:openShop', function()
    if isNUIOpen then return end
    TriggerServerCallback('rahe-boosting:server:getShopStock', function(stock)
        SendNUIMessage({
            action = 'openShop',
            items = Config.Shop.items,
            stock = stock,
        })
        SetNuiFocus(true, true)
        isNUIOpen = true
    end)
end)

-- ==========================================
--  NUI CALLBACKS
-- ==========================================

RegisterNUICallback('buyItem', function(data, cb)
    TriggerServerEvent('rahe-boosting:server:buyItem', data.item, data.quantity or 1)
    cb({ ok = true })
end)

RegisterNUICallback('closeUI', function(_, cb)
    SetNuiFocus(false, false)
    isNUIOpen = false
    cb({ ok = true })
end)

-- ==========================================
--  ESC KEY HANDLER (fallback robusto)
-- ==========================================

CreateThread(function()
    while true do
        Wait(0)
        if isNUIOpen then
            if IsControlJustReleased(0, 200) or IsDisabledControlJustReleased(0, 200) then -- ESC
                SetNuiFocus(false, false)
                isNUIOpen = false
                SendNUIMessage({ action = 'forceClose' })
            end
        else
            Wait(200)
        end
    end
end)

RegisterNUICallback('openHistory', function(_, cb)
    TriggerServerCallback('rahe-boosting:server:getHistory', function(history)
        SendNUIMessage({ action = 'showHistory', history = history })
        cb({ ok = true })
    end)
end)

RegisterNUICallback('openLeaderboard', function(_, cb)
    TriggerServerCallback('rahe-boosting:server:getLeaderboard', function(board)
        SendNUIMessage({ action = 'showLeaderboard', leaderboard = board })
        cb({ ok = true })
    end)
end)

-- ==========================================
--  COMANDOS
-- ==========================================

RegisterCommand('boost', function()
    if isInBoosting and activeContract then
        Notify(('Contrato ativo: ~y~%s~w~ | Destino: ~g~%s'):format(
            activeContract.vehicleLabel or '?',
            activeContract.deliverySpot and activeContract.deliverySpot.label or 'A caminho do alvo'
        ), 'info')
    else
        Notify('Sem contrato ativo. Fala com o contratante.', 'info')
    end
end, false)

RegisterCommand('boostcancel', function()
    if isInBoosting then
        TriggerServerEvent('rahe-boosting:server:playerCancelContract')
        CancelContract()
        Notify('Contrato cancelado. Perdeste reputacao.', 'warning')
    else
        Notify('Nao tens contrato ativo.', 'error')
    end
end, false)

RegisterCommand('booststats', function()
    if isNUIOpen then return end
    TriggerServerCallback('rahe-boosting:server:getStats', function(stats)
        if stats then
            SendNUIMessage({
                action = 'openStats',
                stats = stats,
                ranks = Config.Ranks,
            })
            SetNuiFocus(true, true)
            isNUIOpen = true
        end
    end)
end, false)

-- ==========================================
--  TABLET (abrir com item/comando)
-- ==========================================

RegisterCommand('boosttablet', function()
    if isNUIOpen then return end
    SendNUIMessage({ action = 'openTablet' })
    SetNuiFocus(true, true)
    isNUIOpen = true
end, false)

-- ==========================================
--  SERVER CALLBACKS (ESX compatibilidade)
-- ==========================================

-- Wrapper para TriggerServerCallback ESX/QB
function TriggerServerCallback(name, cb, ...)
    if Config.Framework == 'QBCore' then
        QBCore.Functions.TriggerCallback(name, cb, ...)
    else
        ESX.TriggerServerCallback(name, cb, ...)
    end
end
