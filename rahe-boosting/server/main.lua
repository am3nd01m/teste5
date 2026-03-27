-- ==========================================
--  RAHE BOOSTING - SERVER (QBOX)
-- ==========================================

local activeContracts = {}
local shopStock = {}

-- ==========================================
--  UTILIDADES
-- ==========================================

local function GetPlayer(source)
    return exports.qbx_core:GetPlayer(source)
end

local function GetPlayerIdentifier(source)
    local player = GetPlayer(source)
    return player and player.PlayerData.citizenid
end

local function GiveMoney(source, amount)
    local player = GetPlayer(source)
    if player then player.Functions.AddMoney('cash', amount, 'boost-reward') end
end

local function GiveItem(source, item, amount)
    local player = GetPlayer(source)
    if player then
        player.Functions.AddItem(item, amount)
        TriggerClientEvent('inventory:client:ItemBox', source, QBCore.Shared.Items[item], 'add')
    end
end

local function RemoveItem(source, item, amount)
    local player = GetPlayer(source)
    if player then player.Functions.RemoveItem(item, amount) end
end

local function HasItem(source, item, amount)
    amount = amount or 1
    local player = GetPlayer(source)
    if not player then return false end
    local inv = player.Functions.GetItemByName(item)
    return inv and inv.amount >= amount
end

local function HasEnoughMoney(source, amount)
    local player = GetPlayer(source)
    return player and player.Functions.GetMoney('cash') >= amount
end

local function RemoveMoney(source, amount)
    local player = GetPlayer(source)
    if player then player.Functions.RemoveMoney('cash', amount, 'boost-shop') end
end

local function NotifyClient(source, msg, ntype)
    TriggerClientEvent('rahe-boosting:notify', source, msg, ntype or 'info')
end

-- ==========================================
--  INICIO
-- ==========================================

AddEventHandler('onResourceStart', function(res)
    if res ~= GetCurrentResourceName() then return end
    for _, item in ipairs(Config.Shop.items) do
        shopStock[item.name] = item.stock
    end
    print('[rahe-boosting] QBOX - Script iniciado!')
end)

-- ==========================================
--  CONTRATOS
-- ==========================================

RegisterNetEvent('rahe-boosting:server:requestContract', function()
    local src = source
    local identifier = GetPlayerIdentifier(src)
    if not identifier then return end

    if activeContracts[src] then
        NotifyClient(src, 'Ja tens um contrato ativo!', 'error')
        return
    end

    if not HasItem(src, Config.Items.contractItem) then
        NotifyClient(src, 'Precisas de um Boost Phone!', 'error')
        return
    end

    local rep = GetBoosterRep(identifier)

    local availableSpots = {}
    for i, spot in ipairs(Config.BoostSpots) do
        table.insert(availableSpots, { index = i, spot = spot })
    end

    if #availableSpots == 0 then
        NotifyClient(src, 'Sem spots disponiveis!', 'error')
        return
    end

    local chosen = availableSpots[math.random(#availableSpots)]
    local spot   = chosen.spot
    local availableClasses = spot.class
    local vClass = availableClasses[math.random(#availableClasses)]
    local classData = Config.CarClasses[vClass]

    if not classData then
        NotifyClient(src, 'Erro interno: classe invalida.', 'error')
        return
    end

    if rep < classData.repRequired then
        NotifyClient(src, ('Precisas de %d REP!'):format(classData.repRequired), 'error')
        return
    end

    local vehicleModel, vehicleLabel = GetRandomVehicleByClass(vClass)

    local contractData = {
        identifier   = identifier,
        source       = src,
        spotIndex    = chosen.index,
        vehicleClass = vClass,
        vehicleModel = vehicleModel,
        vehicleLabel = vehicleLabel,
        reward       = classData.cashReward + math.random(-500, 500),
        scrapReward  = classData.scrapReward,
        repReward    = classData.repReward,
        createdAt    = os.time(),
    }

    activeContracts[src] = contractData
    SpawnContractVehicle(src, contractData, chosen.spot.coords)
    TriggerClientEvent('rahe-boosting:client:receiveContract', src, contractData)
end)

-- ==========================================
--  SPAWN VEICULO
-- ==========================================

function SpawnContractVehicle(src, contract, coords)
    local model = GetHashKey(contract.vehicleModel)
    local vehicle = CreateVehicle(model, coords.x, coords.y, coords.z, coords.w, true, false)

    CreateThread(function()
        local start = GetGameTimer()
        while not DoesEntityExist(vehicle) and GetGameTimer() - start < 5000 do
            Wait(100)
        end

        if DoesEntityExist(vehicle) then
            local netId = NetworkGetNetworkIdFromEntity(vehicle)
            SetVehicleOnGroundProperly(vehicle)
            SetEntityAsMissionEntity(vehicle, true, true)
            activeContracts[src].vehicleNetId = netId
            activeContracts[src].vehicleEntity = vehicle
            TriggerClientEvent('rahe-boosting:client:spawnTargetVehicle', src, contract.spotIndex, contract.vehicleModel, netId)
        end
    end)
end

-- ==========================================
--  ENTREGAR VEICULO
-- ==========================================

RegisterNetEvent('rahe-boosting:server:deliverVehicle', function(option, vehicleNetId)
    local src = source
    local identifier = GetPlayerIdentifier(src)
    if not identifier then return end

    local contract = activeContracts[src]
    if not contract then NotifyClient(src, 'Nao tens contrato ativo!', 'error') return end

    local vehicle = NetworkGetEntityFromNetworkId(vehicleNetId)
    if not DoesEntityExist(vehicle) then NotifyClient(src, 'Veiculo invalido!', 'error') return end

    local classData = Config.CarClasses[contract.vehicleClass]
    if not classData then return end

    if option == 'sell' then
        GiveMoney(src, contract.reward)
        NotifyClient(src, ('Veiculo vendido! +$%d'):format(contract.reward), 'success')
    elseif option == 'scrap' then
        GiveItem(src, 'metalscrap', contract.scrapReward)
        GiveItem(src, 'aluminum', math.floor(contract.scrapReward * 0.3))
        NotifyClient(src, ('Veiculo desmontado! +%d materiais'):format(contract.scrapReward), 'success')
    end

    local newRep = AddBoosterRep(identifier, contract.repReward)
    NotifyClient(src, ('+%d REP!'):format(contract.repReward), 'info')
    CheckLevelUp(src, identifier, newRep - contract.repReward, newRep)

    SaveHistory(identifier, {
        vehicleLabel = contract.vehicleLabel,
        vehicleClass = contract.vehicleClass,
        option       = option,
        reward       = option == 'sell' and contract.reward or contract.scrapReward,
        repGain      = contract.repReward,
        timestamp    = os.time(),
    })

    if DoesEntityExist(vehicle) then DeleteEntity(vehicle) end
    activeContracts[src] = nil
    TriggerClientEvent('rahe-boosting:client:contractCompleted', src, contract.reward, contract.repReward)
end)

-- ==========================================
--  CANCELAR / TIMEOUT
-- ==========================================

RegisterNetEvent('rahe-boosting:server:playerCancelContract', function()
    local src = source
    local identifier = GetPlayerIdentifier(src)
    if not identifier or not activeContracts[src] then return end

    AddBoosterRep(identifier, -25)
    local contract = activeContracts[src]
    if contract.vehicleEntity and DoesEntityExist(contract.vehicleEntity) then
        DeleteEntity(contract.vehicleEntity)
    end
    activeContracts[src] = nil
    NotifyClient(src, 'Contrato cancelado! -25 REP', 'warning')
end)

RegisterNetEvent('rahe-boosting:server:contractTimeout', function()
    local src = source
    local identifier = GetPlayerIdentifier(src)
    if not identifier or not activeContracts[src] then return end

    AddBoosterRep(identifier, -50)
    local contract = activeContracts[src]
    if contract.vehicleEntity and DoesEntityExist(contract.vehicleEntity) then
        DeleteEntity(contract.vehicleEntity)
    end
    activeContracts[src] = nil
end)

-- ==========================================
--  TRACKER PING (POLICIA)
-- ==========================================

RegisterNetEvent('rahe-boosting:server:trackerPing', function(coords)
    if not Config.PoliceAlert then return end

    local policeCount = 0
    local players = exports.qbx_core:GetQBPlayers()
    for _, player in pairs(players) do
        if player.PlayerData.job and player.PlayerData.job.name == 'police' then
            policeCount = policeCount + 1
        end
    end

    if policeCount >= Config.MinPoliceOnline then
        for _, player in pairs(players) do
            if player.PlayerData.job and player.PlayerData.job.name == 'police' then
                TriggerClientEvent('rahe-boosting:client:policeAlert', player.PlayerData.source, coords)
                TriggerClientEvent('rahe-boosting:notify', player.PlayerData.source, 'Veiculo boosted detetado!', 'warning')
            end
        end
    end
end)

-- ==========================================
--  REMOVER ITEM
-- ==========================================

RegisterNetEvent('rahe-boosting:server:removeItem', function(item, amount)
    RemoveItem(source, item, amount or 1)
end)

-- ==========================================
--  LOJA
-- ==========================================

RegisterNetEvent('rahe-boosting:server:buyItem', function(itemName, quantity)
    local src = source
    local identifier = GetPlayerIdentifier(src)
    if not identifier then return end

    quantity = quantity or 1
    local itemConfig = nil
    for _, item in ipairs(Config.Shop.items) do
        if item.name == itemName then itemConfig = item break end
    end

    if not itemConfig then NotifyClient(src, 'Item invalido!', 'error') return end
    if (shopStock[itemName] or 0) < quantity then NotifyClient(src, 'Sem stock!', 'error') return end

    local totalCost = itemConfig.price * quantity
    if Config.Shop.currency == 'cash' then
        if not HasEnoughMoney(src, totalCost) then
            NotifyClient(src, ('Precisas de $%d!'):format(totalCost), 'error')
            return
        end
        RemoveMoney(src, totalCost)
    else
        if not HasItem(src, Config.Shop.currency, totalCost) then
            NotifyClient(src, ('Precisas de %d %s!'):format(totalCost, Config.Shop.currency), 'error')
            return
        end
        RemoveItem(src, Config.Shop.currency, totalCost)
    end

    GiveItem(src, itemName, quantity)
    shopStock[itemName] = shopStock[itemName] - quantity
    NotifyClient(src, ('Comprado: %s x%d'):format(itemConfig.label, quantity), 'success')
end)

-- ==========================================
--  CALLBACKS (QBOX)
-- ==========================================

exports.qbx_core:CreateCallback('rahe-boosting:server:getReputation', function(source, cb)
    cb(GetBoosterRep(GetPlayerIdentifier(source)))
end)

exports.qbx_core:CreateCallback('rahe-boosting:server:getShopStock', function(source, cb)
    cb(shopStock)
end)

exports.qbx_core:CreateCallback('rahe-boosting:server:getHistory', function(source, cb)
    cb(GetHistory(GetPlayerIdentifier(source)))
end)

exports.qbx_core:CreateCallback('rahe-boosting:server:getLeaderboard', function(source, cb)
    cb(GetLeaderboard())
end)

exports.qbx_core:CreateCallback('rahe-boosting:server:getStats', function(source, cb)
    cb(GetPlayerStats(GetPlayerIdentifier(source)))
end)

-- ==========================================
--  LIMPEZA
-- ==========================================

AddEventHandler('playerDropped', function()
    local src = source
    if activeContracts[src] then
        local contract = activeContracts[src]
        if contract.vehicleEntity and DoesEntityExist(contract.vehicleEntity) then
            DeleteEntity(contract.vehicleEntity)
        end
        activeContracts[src] = nil
    end
end)

-- ==========================================
--  VEICULOS POR CLASSE
-- ==========================================

local VehiclesByClass = {
    [0]  = { { model = 'issi2',    label = 'Issi 2' } },
    [1]  = { { model = 'asea',     label = 'Asea' }, { model = 'premier', label = 'Premier' } },
    [2]  = { { model = 'baller',   label = 'Baller' } },
    [3]  = { { model = 'exemplar', label = 'Exemplar' } },
    [4]  = { { model = 'gauntlet', label = 'Gauntlet' } },
    [5]  = { { model = 'coquette', label = 'Coquette' } },
    [6]  = { { model = 'comet2',   label = 'Comet' }, { model = 'jester', label = 'Jester' } },
    [7]  = { { model = 'adder',    label = 'Adder' }, { model = 't20', label = 'T20' } },
    [8]  = { { model = 'bati',     label = 'Bati 801' } },
    [9]  = { { model = 'bifta',    label = 'Bifta' } },
    [14] = { { model = 'rumpo',    label = 'Rumpo' } },
    [22] = { { model = 'docktug',  label = 'Docktug' } },
}

function GetRandomVehicleByClass(vClass)
    local list = VehiclesByClass[vClass]
    if not list or #list == 0 then return 'sultan', 'Sultan' end
    local c = list[math.random(#list)]
    return c.model, c.label
end

-- ==========================================
--  LEVEL UP
-- ==========================================

function CheckLevelUp(src, identifier, oldRep, newRep)
    local oldRank, newRank
    for _, rank in ipairs(Config.Ranks) do
        if oldRep >= rank.minRep then oldRank = rank end
        if newRep >= rank.minRep then newRank = rank end
    end
    if newRank and oldRank and newRank.label ~= oldRank.label then
        TriggerClientEvent('rahe-boosting:client:levelUp', src, newRank.label)
        NotifyClient(src, ('Novo rank: %s!'):format(newRank.label), 'success')
    end
end
