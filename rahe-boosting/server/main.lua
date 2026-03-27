-- ==========================================
--  RAHE BOOSTING - SERVER MAIN
-- ==========================================

local QBCore, ESX
local activeContracts = {}   -- [source] = contractData
local shopStock       = {}   -- estoque da loja

-- ==========================================
--  INICIALIZACAO DO FRAMEWORK
-- ==========================================

if Config.Framework == 'QBCore' then
    QBCore = exports['qb-core']:GetCoreObject()
else
    ESX = exports['es_extended']:getSharedObject()
end

-- ==========================================
--  UTILIDADES DE FRAMEWORK
-- ==========================================

local function GetPlayer(source)
    if Config.Framework == 'QBCore' then
        return QBCore.Functions.GetPlayer(source)
    else
        return ESX.GetPlayerFromId(source)
    end
end

local function GetPlayerIdentifier(source)
    if Config.Framework == 'QBCore' then
        local player = GetPlayer(source)
        return player and player.PlayerData.citizenid
    else
        local player = GetPlayer(source)
        return player and player.identifier
    end
end

local function GiveMoney(source, amount)
    local player = GetPlayer(source)
    if not player then return end

    if Config.Framework == 'QBCore' then
        player.Functions.AddMoney('cash', amount, 'boost-reward')
    else
        player.addMoney(amount)
    end
end

local function GiveItem(source, item, amount)
    local player = GetPlayer(source)
    if not player then return end

    if Config.Framework == 'QBCore' then
        player.Functions.AddItem(item, amount)
        TriggerClientEvent('inventory:client:ItemBox', source, QBCore.Shared.Items[item], 'add')
    else
        player.addInventoryItem(item, amount)
    end
end

local function RemoveItem(source, item, amount)
    local player = GetPlayer(source)
    if not player then return end

    if Config.Framework == 'QBCore' then
        player.Functions.RemoveItem(item, amount)
    else
        player.removeInventoryItem(item, amount)
    end
end

local function HasItem(source, item, amount)
    amount = amount or 1
    local player = GetPlayer(source)
    if not player then return false end

    if Config.Framework == 'QBCore' then
        local inv = player.Functions.GetItemByName(item)
        return inv and inv.amount >= amount
    else
        local inv = player.getInventoryItem(item)
        return inv and inv.count >= amount
    end
end

local function NotifyClient(source, msg, ntype)
    TriggerClientEvent('rahe-boosting:notify', source, msg, ntype or 'info')
end

-- ==========================================
--  INICIALIZAR ESTOQUE DA LOJA
-- ==========================================

AddEventHandler('onResourceStart', function(res)
    if res ~= GetCurrentResourceName() then return end

    -- Inicializar estoque
    for _, item in ipairs(Config.Shop.items) do
        shopStock[item.name] = item.stock
    end

    print('[rahe-boosting] Script iniciado com sucesso!')
end)

-- ==========================================
--  CONTRATOS
-- ==========================================

RegisterNetEvent('rahe-boosting:server:requestContract', function()
    local src = source
    local identifier = GetPlayerIdentifier(src)
    if not identifier then return end

    -- Verificar se ja tem contrato ativo
    if activeContracts[src] then
        NotifyClient(src, 'Ja tens um contrato ativo!', 'error')
        return
    end

    -- Verificar item de contrato
    if not HasItem(src, Config.Items.contractItem) then
        NotifyClient(src, 'Precisas de um Boost Phone!', 'error')
        return
    end

    -- Obter reputacao
    local rep = GetBoosterRep(identifier)

    -- Filtrar spots disponiveis para esta reputacao
    local availableSpots = {}
    for i, spot in ipairs(Config.BoostSpots) do
        table.insert(availableSpots, { index = i, spot = spot })
    end

    if #availableSpots == 0 then
        NotifyClient(src, 'Sem spots disponiveis de momento!', 'error')
        return
    end

    -- Escolher spot aleatorio
    local chosen = availableSpots[math.random(#availableSpots)]
    local spot   = chosen.spot

    -- Escolher classe de veiculo disponivel no spot
    local availableClasses = spot.class
    local vClass = availableClasses[math.random(#availableClasses)]
    local classData = Config.CarClasses[vClass]

    if not classData then
        NotifyClient(src, 'Erro interno: classe invalida.', 'error')
        return
    end

    -- Verificar reputacao para a classe
    if rep < classData.repRequired then
        NotifyClient(src, ('Precisas de %d REP para esta classe!'):format(classData.repRequired), 'error')
        return
    end

    -- Escolher veiculo da classe
    local vehicleModel, vehicleLabel = GetRandomVehicleByClass(vClass)

    -- Criar dados do contrato
    local contractData = {
        identifier    = identifier,
        source        = src,
        spotIndex     = chosen.index,
        vehicleClass  = vClass,
        vehicleModel  = vehicleModel,
        vehicleLabel  = vehicleLabel,
        reward        = classData.cashReward + math.random(-500, 500),
        scrapReward   = classData.scrapReward,
        repReward     = classData.repReward,
        createdAt     = os.time(),
    }

    activeContracts[src] = contractData

    -- Spawnar veiculo no servidor (networked)
    SpawnContractVehicle(src, contractData, chosen.spot.coords)

    TriggerClientEvent('rahe-boosting:client:receiveContract', src, contractData)
    print(('[rahe-boosting] Contrato emitido para %s: %s (Classe %d)'):format(
        identifier, vehicleLabel, vClass))
end)

-- ==========================================
--  SPAWN DO VEICULO
-- ==========================================

function SpawnContractVehicle(src, contract, coords)
    local model = GetHashKey(contract.vehicleModel)

    -- Verificar se o modelo existe (nao podemos fazer isso server-side de forma nativa,
    -- mas o cliente vai lidar com isso)
    local vehicle = CreateVehicle(model,
        coords.x, coords.y, coords.z, coords.w,
        true,   -- isNetwork
        false)  -- thisScriptCheck

    -- Aguardar spawn
    local timeout = 5000
    local start   = GetGameTimer()

    CreateThread(function()
        while not DoesEntityExist(vehicle) and GetGameTimer() - start < timeout do
            Wait(100)
        end

        if DoesEntityExist(vehicle) then
            local netId = NetworkGetNetworkIdFromEntity(vehicle)
            SetVehicleOnGroundProperly(vehicle)
            SetEntityAsMissionEntity(vehicle, true, true)

            -- Guardar no contrato
            activeContracts[src].vehicleNetId = netId
            activeContracts[src].vehicleEntity = vehicle

            TriggerClientEvent('rahe-boosting:client:spawnTargetVehicle', src,
                contract.spotIndex, contract.vehicleModel, netId)
        else
            print('[rahe-boosting] ERRO: falha ao spawnar veiculo!')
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
    if not contract then
        NotifyClient(src, 'Nao tens contrato ativo!', 'error')
        return
    end

    -- Verificar se o veiculo entregue e o correto
    local vehicle = NetworkGetEntityFromNetworkId(vehicleNetId)
    if not DoesEntityExist(vehicle) then
        NotifyClient(src, 'Veiculo invalido!', 'error')
        return
    end

    local classData = Config.CarClasses[contract.vehicleClass]
    if not classData then return end

    local reward   = contract.reward
    local repGain  = contract.repReward
    local scrap    = contract.scrapReward

    if option == 'sell' then
        -- Dar dinheiro
        GiveMoney(src, reward)
        NotifyClient(src, ('Veiculo vendido! +$%d'):format(reward), 'success')
    elseif option == 'scrap' then
        -- Dar materiais (metal scrap)
        GiveItem(src, 'metalscrap', scrap)
        GiveItem(src, 'aluminum', math.floor(scrap * 0.3))
        NotifyClient(src, ('Veiculo desmontado! +%d materiais'):format(scrap), 'success')
    end

    -- Adicionar reputacao
    local newRep = AddBoosterRep(identifier, repGain)
    NotifyClient(src, ('+%d REP de Boosting!'):format(repGain), 'info')

    -- Verificar level up
    CheckLevelUp(src, identifier, newRep - repGain, newRep)

    -- Registar historico
    SaveHistory(identifier, {
        vehicleLabel  = contract.vehicleLabel,
        vehicleClass  = contract.vehicleClass,
        option        = option,
        reward        = option == 'sell' and reward or scrap,
        repGain       = repGain,
        timestamp     = os.time(),
    })

    -- Destruir veiculo
    if DoesEntityExist(vehicle) then
        DeleteEntity(vehicle)
    end

    -- Limpar contrato
    activeContracts[src] = nil

    TriggerClientEvent('rahe-boosting:client:contractCompleted', src, reward, repGain)
end)

-- ==========================================
--  CANCELAR CONTRATO
-- ==========================================

RegisterNetEvent('rahe-boosting:server:playerCancelContract', function()
    local src = source
    local identifier = GetPlayerIdentifier(src)
    if not identifier then return end

    if activeContracts[src] then
        -- Penalidade de reputacao
        local penalty = 25
        AddBoosterRep(identifier, -penalty)

        -- Destruir veiculo
        local contract = activeContracts[src]
        if contract.vehicleEntity and DoesEntityExist(contract.vehicleEntity) then
            DeleteEntity(contract.vehicleEntity)
        end

        activeContracts[src] = nil
        NotifyClient(src, ('Contrato cancelado! -%d REP'):format(penalty), 'warning')
    end
end)

-- ==========================================
--  TIMEOUT DE ENTREGA
-- ==========================================

RegisterNetEvent('rahe-boosting:server:contractTimeout', function()
    local src = source
    local identifier = GetPlayerIdentifier(src)
    if not identifier then return end

    if activeContracts[src] then
        local penalty = 50
        AddBoosterRep(identifier, -penalty)

        local contract = activeContracts[src]
        if contract.vehicleEntity and DoesEntityExist(contract.vehicleEntity) then
            DeleteEntity(contract.vehicleEntity)
        end

        activeContracts[src] = nil
    end
end)

-- ==========================================
--  TRACKER PING (avisar policia)
-- ==========================================

RegisterNetEvent('rahe-boosting:server:trackerPing', function(coords)
    local src = source
    if not Config.PoliceAlert then return end

    -- Contar policias online
    local policeCount = 0
    if Config.Framework == 'QBCore' then
        local players = QBCore.Functions.GetQBPlayers()
        for _, player in pairs(players) do
            if player.PlayerData.job and player.PlayerData.job.name == 'police' then
                policeCount = policeCount + 1
            end
        end
    else
        local players = ESX.GetPlayers()
        for _, playerId in ipairs(players) do
            local player = ESX.GetPlayerFromId(playerId)
            if player and player.job and player.job.name == 'police' then
                policeCount = policeCount + 1
            end
        end
    end

    if policeCount >= Config.MinPoliceOnline then
        -- Notificar todos os policias
        local players = Config.Framework == 'QBCore' and
            QBCore.Functions.GetQBPlayers() or nil

        if Config.Framework == 'QBCore' then
            for _, player in pairs(players) do
                if player.PlayerData.job and player.PlayerData.job.name == 'police' then
                    TriggerClientEvent('rahe-boosting:client:policeAlert',
                        player.PlayerData.source, coords)
                    TriggerClientEvent('rahe-boosting:notify',
                        player.PlayerData.source,
                        'Veiculo boosted detetado! Verificar radar.', 'warning')
                end
            end
        else
            local eplayers = ESX.GetPlayers()
            for _, playerId in ipairs(eplayers) do
                local player = ESX.GetPlayerFromId(playerId)
                if player and player.job and player.job.name == 'police' then
                    TriggerClientEvent('rahe-boosting:client:policeAlert', playerId, coords)
                    TriggerClientEvent('rahe-boosting:notify', playerId,
                        'Veiculo boosted detetado! Verificar radar.', 'warning')
                end
            end
        end
    end
end)

-- ==========================================
--  REMOVER ITEM
-- ==========================================

RegisterNetEvent('rahe-boosting:server:removeItem', function(item, amount)
    local src = source
    RemoveItem(src, item, amount or 1)
end)

-- ==========================================
--  DANO AO JAMMER
-- ==========================================

RegisterNetEvent('rahe-boosting:server:damageJammer', function(failCount)
    local src = source
    -- Apenas logar; durabilidade e gerida no cliente
    print(('[rahe-boosting] %s: jammer danificado (%d falhas)'):format(
        GetPlayerIdentifier(src) or src, failCount))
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
        if item.name == itemName then
            itemConfig = item
            break
        end
    end

    if not itemConfig then
        NotifyClient(src, 'Item invalido!', 'error')
        return
    end

    -- Verificar stock
    if (shopStock[itemName] or 0) < quantity then
        NotifyClient(src, 'Sem stock suficiente!', 'error')
        return
    end

    -- Verificar moeda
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

    -- Dar item
    GiveItem(src, itemName, quantity)
    shopStock[itemName] = shopStock[itemName] - quantity

    NotifyClient(src, ('Comprado: %s x%d'):format(itemConfig.label, quantity), 'success')
end)

-- ==========================================
--  CALLBACKS
-- ==========================================

if Config.Framework == 'QBCore' then
    QBCore.Functions.CreateCallback('rahe-boosting:server:getReputation', function(source, cb)
        local identifier = GetPlayerIdentifier(source)
        cb(GetBoosterRep(identifier))
    end)

    QBCore.Functions.CreateCallback('rahe-boosting:server:getShopStock', function(source, cb)
        cb(shopStock)
    end)

    QBCore.Functions.CreateCallback('rahe-boosting:server:getHistory', function(source, cb)
        local identifier = GetPlayerIdentifier(source)
        cb(GetHistory(identifier))
    end)

    QBCore.Functions.CreateCallback('rahe-boosting:server:getLeaderboard', function(source, cb)
        cb(GetLeaderboard())
    end)

    QBCore.Functions.CreateCallback('rahe-boosting:server:getStats', function(source, cb)
        local identifier = GetPlayerIdentifier(source)
        cb(GetPlayerStats(identifier))
    end)
else
    ESX.RegisterServerCallback('rahe-boosting:server:getReputation', function(source, cb)
        local identifier = GetPlayerIdentifier(source)
        cb(GetBoosterRep(identifier))
    end)

    ESX.RegisterServerCallback('rahe-boosting:server:getShopStock', function(source, cb)
        cb(shopStock)
    end)

    ESX.RegisterServerCallback('rahe-boosting:server:getHistory', function(source, cb)
        local identifier = GetPlayerIdentifier(source)
        cb(GetHistory(identifier))
    end)

    ESX.RegisterServerCallback('rahe-boosting:server:getLeaderboard', function(source, cb)
        cb(GetLeaderboard())
    end)

    ESX.RegisterServerCallback('rahe-boosting:server:getStats', function(source, cb)
        local identifier = GetPlayerIdentifier(source)
        cb(GetPlayerStats(identifier))
    end)
end

-- ==========================================
--  LIMPEZA QUANDO JOGADOR SAI
-- ==========================================

AddEventHandler('playerDropped', function(reason)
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
--  UTILIDADES MONETARIAS
-- ==========================================

function HasEnoughMoney(source, amount)
    local player = GetPlayer(source)
    if not player then return false end

    if Config.Framework == 'QBCore' then
        return player.Functions.GetMoney('cash') >= amount
    else
        return player.getMoney() >= amount
    end
end

function RemoveMoney(source, amount)
    local player = GetPlayer(source)
    if not player then return end

    if Config.Framework == 'QBCore' then
        player.Functions.RemoveMoney('cash', amount, 'boost-shop')
    else
        player.removeMoney(amount)
    end
end

-- ==========================================
--  VEICULOS POR CLASSE
-- ==========================================

local VehiclesByClass = {
    [0]  = { { model = 'issi2',    label = 'Issi 2'     }, { model = 'panto',    label = 'Panto'     } },
    [1]  = { { model = 'asea',     label = 'Asea'       }, { model = 'premier',  label = 'Premier'   } },
    [2]  = { { model = 'baller',   label = 'Baller'     }, { model = 'rogue',    label = 'Rogue'     } },
    [3]  = { { model = 'cognoscenti', label = 'Cognoscenti' }, { model = 'exemplar', label = 'Exemplar' } },
    [4]  = { { model = 'gauntlet', label = 'Gauntlet'   }, { model = 'buccaneer', label = 'Buccaneer'} },
    [5]  = { { model = 'coquette', label = 'Coquette'   }, { model = 'feltzer2', label = 'Feltzer'   } },
    [6]  = { { model = 'comet2',   label = 'Comet'      }, { model = 'jester',   label = 'Jester'    } },
    [7]  = { { model = 'adder',    label = 'Adder'      }, { model = 'entityxf', label = 'Entity XF' }, { model = 't20', label = 'T20' } },
    [8]  = { { model = 'bati',     label = 'Bati 801'   }, { model = 'carbon',   label = 'Carbon RS' } },
    [9]  = { { model = 'bfinjection', label = 'BF Injection' }, { model = 'bifta', label = 'Bifta' } },
    [14] = { { model = 'rumpo',    label = 'Rumpo'      }, { model = 'speedo',   label = 'Speedo'    } },
    [22] = { { model = 'utility',  label = 'Utility'    }, { model = 'docktug',  label = 'Docktug'   } },
}

function GetRandomVehicleByClass(vClass)
    local list = VehiclesByClass[vClass]
    if not list or #list == 0 then
        return 'sultan', 'Sultan'
    end
    local chosen = list[math.random(#list)]
    return chosen.model, chosen.label
end

-- ==========================================
--  CHECK LEVEL UP
-- ==========================================

function CheckLevelUp(src, identifier, oldRep, newRep)
    local oldRank = nil
    local newRank = nil

    for _, rank in ipairs(Config.Ranks) do
        if oldRep >= rank.minRep then oldRank = rank end
        if newRep >= rank.minRep then newRank = rank end
    end

    if newRank and oldRank and newRank.label ~= oldRank.label then
        TriggerClientEvent('rahe-boosting:client:levelUp', src, newRank.label)
        NotifyClient(src, ('Novo rank: ~y~%s~w~!'):format(newRank.label), 'success')
    end
end
