-- ==========================================
--  RAHE BOOSTING - CLIENT (QBOX)
-- ==========================================

local PlayerData = exports.qbx_core:GetPlayerData()

-- Estado
local activeContract = nil
local targetVehicle  = nil
local isInBoosting   = false
local trackerActive  = true
local trackerThread  = nil
local deliveryBlip   = nil
local isNUIOpen      = false

-- ==========================================
--  INICIALIZACAO
-- ==========================================

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    PlayerData = exports.qbx_core:GetPlayerData()
end)

RegisterNetEvent('QBCore:Player:SetPlayerData', function(val)
    PlayerData = val
end)

AddEventHandler('onResourceStart', function(res)
    if res == GetCurrentResourceName() then
        PlayerData = exports.qbx_core:GetPlayerData()
    end
end)

-- ==========================================
--  UTILIDADES
-- ==========================================

local function Notify(msg, ntype)
    exports.qbx_core:Notify(msg, ntype or 'info')
end

local function HasItem(item)
    local inv = PlayerData.items
    if not inv then return false end
    for _, v in pairs(inv) do
        if v.name == item and v.amount > 0 then return true end
    end
    return false
end

local function TriggerServerCallback(name, cb, ...)
    exports.qbx_core:TriggerCallback(name, cb, ...)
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
    if deliveryBlip then RemoveBlip(deliveryBlip) deliveryBlip = nil end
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
                TriggerServerEvent('rahe-boosting:server:trackerPing', GetEntityCoords(targetVehicle))
            end
        end
        trackerThread = nil
    end)
end

local function StopTrackerPing()
    trackerActive = false
end

-- ==========================================
--  LOCKPICK
-- ==========================================

local function LockpickVehicle(vehicle, cb)
    if not HasItem(Config.Items.lockpickItem) then
        Notify('Precisas de um lockpick!', 'error')
        return
    end

    local ped = PlayerPedId()
    RequestAnimDict('veh@break_in@0h@p_m_one@')
    while not HasAnimDictLoaded('veh@break_in@0h@p_m_one@') do Wait(100) end
    TaskPlayAnim(ped, 'veh@break_in@0h@p_m_one@', 'low_force_entry_ds', 3.0, -3.0, -1, 49, 0, false, false, false)

    Notify('A fazer lockpick...', 'info')

    local startTime = GetGameTimer()
    local duration = 5000

    CreateThread(function()
        while GetGameTimer() - startTime < duration do
            Wait(0)
            local progress = (GetGameTimer() - startTime) / duration
            DrawRect(0.5, 0.95, 0.3, 0.02, 30, 30, 30, 180)
            DrawRect(0.5 - 0.15 + (0.3 * progress * 0.5), 0.95, 0.3 * progress, 0.02, 50, 200, 50, 220)
        end
    end)

    Wait(duration)
    ClearPedTasks(ped)

    local success = math.random(100) <= 80
    if success then
        SetVehicleDoorOpen(vehicle, 0, false, false)
        Notify('Lockpick bem sucedido!', 'success')
    else
        Notify('Lockpick falhou!', 'error')
    end
    TriggerServerEvent('rahe-boosting:server:removeItem', Config.Items.lockpickItem, 1)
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
    Notify('VIN raspado!', 'success')
    if cb then cb(true) end
end

-- ==========================================
--  CONTRATO
-- ==========================================

RegisterNetEvent('rahe-boosting:client:receiveContract', function(contractData)
    if isInBoosting then Notify('Ja tens um contrato ativo!', 'error') return end

    activeContract = contractData
    isInBoosting = true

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

    Notify(('Novo contrato: %s | $%d'):format(contractData.vehicleLabel, contractData.reward), 'success')
end)

RegisterNetEvent('rahe-boosting:client:spawnTargetVehicle', function(_, _, netId)
    targetVehicle = NetToVeh(netId)
    StartTrackerPing()
end)

-- ==========================================
--  INTERACAO COM VEICULO
-- ==========================================

local function InteractWithTarget(vehicle)
    if not activeContract then Notify('Nao tens contrato ativo!', 'error') return end

    local vClass = GetVehicleClass(vehicle)
    local classData = Config.CarClasses[vClass]
    if not classData then Notify('Classe de veiculo sem contrato.', 'error') return end

    TriggerServerCallback('rahe-boosting:server:getReputation', function(rep)
        if rep < classData.repRequired then
            Notify(('Precisas de %d REP para esta classe!'):format(classData.repRequired), 'error')
            return
        end

        LockpickVehicle(vehicle, function(ok)
            if not ok then return end
            SetPedIntoVehicle(PlayerPedId(), vehicle, -1)
            Wait(500)
            TriggerEvent('rahe-boosting:client:startHacking', vClass, function(hackOk)
                if hackOk then
                    StopTrackerPing()
                    Notify('Tracker removido! Vai ao Chop Shop.', 'success')
                    ScratchVin(vehicle, function()
                        local spot = Config.DeliverySpots[math.random(#Config.DeliverySpots)]
                        CreateDeliveryBlip(spot.coords, spot.label)
                        activeContract.deliverySpot = spot
                        TriggerEvent('rahe-boosting:client:startDeliveryTimer')
                    end)
                else
                    Notify('Hacking falhou! Tracker ativo.', 'error')
                    local spot = Config.DeliverySpots[math.random(#Config.DeliverySpots)]
                    CreateDeliveryBlip(spot.coords, spot.label)
                    activeContract.deliverySpot = spot
                    TriggerEvent('rahe-boosting:client:startDeliveryTimer')
                end
            end)
        end)
    end)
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
            local remaining = timeoutMs - (GetGameTimer() - startTime)

            if remaining <= 0 then
                TriggerServerEvent('rahe-boosting:server:contractTimeout')
                Notify('Tempo esgotado! Perdeste reputacao.', 'error')
                CancelContract()
                break
            end

            if remaining <= 300000 and remaining > 299000 then
                Notify('Aviso: Apenas 5 minutos!', 'warning')
            end

            local mins = math.floor(remaining / 60000)
            local secs = math.floor((remaining % 60000) / 1000)
            DrawText2D(0.90, 0.05, ('%02d:%02d'):format(mins, secs), 0.5)
        end
    end)
end)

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
            local vehicle = GetVehiclePedIsIn(PlayerPedId(), false)
            if vehicle ~= 0 then
                local dist = #(GetEntityCoords(vehicle) - activeContract.deliverySpot.coords)
                if dist < 10.0 then
                    local c = activeContract.deliverySpot.coords
                    DrawMarker(1, c.x, c.y, c.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 8.0, 8.0, 1.0, 50, 200, 50, 180, false, false, 2, false, nil, nil, false)
                end
                if dist < 5.0 then DeliverVehicle(vehicle) end
            end
        end
    end
end)

function DeliverVehicle(vehicle)
    if not isInBoosting or not activeContract then return end
    local vClass = GetVehicleClass(vehicle)
    local classData = Config.CarClasses[vClass]
    if not classData then return end

    TriggerEvent('qb-menu:client:openMenu', {
        { header = 'Chop Shop', isMenuHeader = true },
        {
            header = ('Vender - $%d'):format(classData.cashReward),
            txt = 'Vender o carro por dinheiro',
            params = { event = 'rahe-boosting:client:deliverOption', args = { option = 'sell', vehicle = VehToNet(vehicle) } }
        },
        {
            header = ('Desmantelar - %d Mat.'):format(classData.scrapReward),
            txt = 'Desmantelar por materiais',
            params = { event = 'rahe-boosting:client:deliverOption', args = { option = 'scrap', vehicle = VehToNet(vehicle) } }
        },
    })
end

RegisterNetEvent('rahe-boosting:client:deliverOption', function(data)
    TriggerServerEvent('rahe-boosting:server:deliverVehicle', data.option, data.vehicle)
end)

-- ==========================================
--  CANCELAR / COMPLETAR CONTRATO
-- ==========================================

function CancelContract()
    if activeContract and activeContract.vehicleBlip then RemoveBlip(activeContract.vehicleBlip) end
    RemoveDeliveryBlip()
    StopTrackerPing()
    activeContract = nil
    targetVehicle = nil
    isInBoosting = false
end

RegisterNetEvent('rahe-boosting:client:contractCompleted', function(reward, repGained)
    Notify(('Contrato entregue! +$%d | +%d REP'):format(reward, repGained), 'success')
    CancelContract()
end)

RegisterNetEvent('rahe-boosting:client:cancelContract', function(reason)
    Notify(reason or 'Contrato cancelado.', 'error')
    CancelContract()
end)

-- ==========================================
--  NPCS
-- ==========================================

CreateThread(function()
    local pd = Config.Peds.contractPed
    local hash = GetHashKey(pd.model)
    RequestModel(hash)
    while not HasModelLoaded(hash) do Wait(100) end

    local ped = CreatePed(4, hash, pd.coords.x, pd.coords.y, pd.coords.z - 1.0, pd.coords.w, false, true)
    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    FreezeEntityPosition(ped, true)
    SetPedCanRagdoll(ped, false)

    local blip = AddBlipForEntity(ped)
    SetBlipSprite(blip, 480)
    SetBlipColour(blip, 5)
    SetBlipScale(blip, 0.8)
    SetBlipAsShortRange(blip, true)
    BeginTextCommandSetBlipName("STRING")
    AddTextComponentString('Contrato de Boost')
    EndTextCommandSetBlipName(blip)

    while true do
        Wait(0)
        if #(GetEntityCoords(PlayerPedId()) - GetEntityCoords(ped)) < Config.InteractDist then
            DrawText2D(0.5, 0.85, '[E] Falar com o Contratante', 0.45)
            if IsControlJustReleased(0, 38) then TriggerEvent('rahe-boosting:client:openContractMenu') end
        end
    end
end)

CreateThread(function()
    if not Config.Shop.enabled then return end
    local pd = Config.Peds.shopPed
    local hash = GetHashKey(pd.model)
    RequestModel(hash)
    while not HasModelLoaded(hash) do Wait(100) end

    local ped = CreatePed(4, hash, pd.coords.x, pd.coords.y, pd.coords.z - 1.0, pd.coords.w, false, true)
    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    FreezeEntityPosition(ped, true)

    while true do
        Wait(0)
        if #(GetEntityCoords(PlayerPedId()) - GetEntityCoords(ped)) < Config.InteractDist then
            DrawText2D(0.5, 0.85, '[E] Abrir Loja', 0.45)
            if IsControlJustReleased(0, 38) then TriggerEvent('rahe-boosting:client:openShop') end
        end
    end
end)

-- ==========================================
--  MENU CONTRATO
-- ==========================================

AddEventHandler('rahe-boosting:client:openContractMenu', function()
    if isInBoosting then Notify('Ja tens um contrato ativo!', 'warning') return end
    if not HasItem(Config.Items.contractItem) then Notify('Precisas de um Boost Phone!', 'error') return end
    TriggerServerEvent('rahe-boosting:server:requestContract')
end)

-- ==========================================
--  LOJA (qb-menu)
-- ==========================================

AddEventHandler('rahe-boosting:client:openShop', function()
    TriggerServerCallback('rahe-boosting:server:getShopStock', function(stock)
        local options = { { header = 'Boost Shop', isMenuHeader = true } }
        for _, item in ipairs(Config.Shop.items) do
            local qty = stock[item.name] or 0
            table.insert(options, {
                header = ('%s - $%d (Stock: %d)'):format(item.label, item.price, qty),
                txt = qty > 0 and 'Comprar' or 'Sem stock',
                params = { event = 'rahe-boosting:client:buyItem', args = { item = item.name } }
            })
        end
        TriggerEvent('qb-menu:client:openMenu', options)
    end)
end)

RegisterNetEvent('rahe-boosting:client:buyItem', function(data)
    TriggerServerEvent('rahe-boosting:server:buyItem', data.item, 1)
end)

-- ==========================================
--  TABLET NUI
-- ==========================================

local function OpenTablet()
    if isNUIOpen then return end
    isNUIOpen = true
    SetNuiFocus(true, true)

    TriggerServerCallback('rahe-boosting:server:getStats', function(stats)
        TriggerServerCallback('rahe-boosting:server:getHistory', function(history)
            TriggerServerCallback('rahe-boosting:server:getLeaderboard', function(leaderboard)
                SendNUIMessage({
                    action      = 'openTabletFull',
                    stats       = stats,
                    history     = history or {},
                    leaderboard = leaderboard or {},
                    ranks       = Config.Ranks,
                })
            end)
        end)
    end)
end

local function CloseNUI()
    if not isNUIOpen then return end
    isNUIOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'forceClose' })
end

-- ==========================================
--  FECHAR NUI (ESC + X)
-- ==========================================

RegisterCommand('boostclose', function()
    CloseNUI()
end, false)
RegisterKeyMapping('boostclose', 'Fechar menu Boosting', 'keyboard', 'x')

CreateThread(function()
    while true do
        Wait(0)
        if isNUIOpen then
            DisableControlAction(0, 200, true)
            if IsDisabledControlJustReleased(0, 200) then CloseNUI() end
        else
            Wait(200)
        end
    end
end)

-- ==========================================
--  COMANDOS
-- ==========================================

RegisterCommand('boost', function()
    if isInBoosting and activeContract then
        Notify(('Contrato: %s | Destino: %s'):format(
            activeContract.vehicleLabel or '?',
            activeContract.deliverySpot and activeContract.deliverySpot.label or 'A caminho'
        ), 'info')
    else
        Notify('Sem contrato ativo.', 'info')
    end
end, false)

RegisterCommand('boostcancel', function()
    if isInBoosting then
        TriggerServerEvent('rahe-boosting:server:playerCancelContract')
        CancelContract()
    else
        Notify('Nao tens contrato ativo.', 'error')
    end
end, false)

RegisterCommand('boosttablet', function()
    OpenTablet()
end, false)
