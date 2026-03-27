-- ==========================================
--  RAHE BOOSTING - DATABASE (oxmysql)
-- ==========================================

-- ==========================================
--  REPUTACAO
-- ==========================================

function GetBoosterRep(identifier)
    local result = MySQL.scalar.await(
        'SELECT reputation FROM boosting_players WHERE identifier = ?',
        { identifier }
    )
    return result or 0
end

function AddBoosterRep(identifier, amount)
    local current = GetBoosterRep(identifier)
    local newRep  = math.max(0, current + amount)

    MySQL.update.await(
        'INSERT INTO boosting_players (identifier, reputation) VALUES (?, ?) ON DUPLICATE KEY UPDATE reputation = ?',
        { identifier, newRep, newRep }
    )

    return newRep
end

-- ==========================================
--  HISTORICO
-- ==========================================

function SaveHistory(identifier, data)
    MySQL.insert.await(
        [[INSERT INTO boosting_history
            (identifier, vehicle_label, vehicle_class, action_type, reward, rep_gain, created_at)
          VALUES (?, ?, ?, ?, ?, ?, ?)
        ]],
        {
            identifier,
            data.vehicleLabel,
            data.vehicleClass,
            data.option,
            data.reward,
            data.repGain,
            os.date('%Y-%m-%d %H:%M:%S', data.timestamp),
        }
    )

    -- Manter apenas os ultimos N registos
    MySQL.query.await(
        [[DELETE FROM boosting_history
          WHERE identifier = ?
          ORDER BY created_at ASC
          LIMIT (
              SELECT GREATEST(0, COUNT(*) - ?)
              FROM (SELECT id FROM boosting_history WHERE identifier = ?) AS tmp
          )
        ]],
        { identifier, Config.History.maxEntries, identifier }
    )
end

function GetHistory(identifier)
    local result = MySQL.query.await(
        [[SELECT vehicle_label, vehicle_class, action_type, reward, rep_gain, created_at
          FROM boosting_history
          WHERE identifier = ?
          ORDER BY created_at DESC
          LIMIT 50
        ]],
        { identifier }
    )
    return result or {}
end

-- ==========================================
--  LEADERBOARD
-- ==========================================

function GetLeaderboard()
    local result = MySQL.query.await(
        [[SELECT
            bp.identifier,
            bp.reputation,
            COALESCE(
                (SELECT COUNT(*) FROM boosting_history bh
                 WHERE bh.identifier = bp.identifier),
                0
            ) AS total_boosts,
            COALESCE(
                (SELECT SUM(bh.reward) FROM boosting_history bh
                 WHERE bh.identifier = bp.identifier AND bh.action_type = 'sell'),
                0
            ) AS total_earned
          FROM boosting_players bp
          ORDER BY bp.reputation DESC
          LIMIT 15
        ]]
    )

    if not result then return {} end

    -- Adicionar rank a cada entrada
    for _, entry in ipairs(result) do
        local rankLabel = Config.Ranks[1].label
        for _, rank in ipairs(Config.Ranks) do
            if entry.reputation >= rank.minRep then
                rankLabel = rank.label
            end
        end
        entry.rank = rankLabel

        -- Tentar obter nome do jogador pela identidade
        entry.name = GetPlayerNameByIdentifier(entry.identifier) or 'Desconhecido'
    end

    return result
end

-- ==========================================
--  ESTATISTICAS DO JOGADOR
-- ==========================================

function GetPlayerStats(identifier)
    local rep = GetBoosterRep(identifier)

    local stats = MySQL.query.await(
        [[SELECT
            COUNT(*) AS total_boosts,
            SUM(CASE WHEN action_type = 'sell' THEN reward ELSE 0 END) AS total_cash,
            SUM(CASE WHEN action_type = 'scrap' THEN reward ELSE 0 END) AS total_scrap,
            SUM(rep_gain) AS total_rep_earned,
            MAX(reward) AS best_reward
          FROM boosting_history
          WHERE identifier = ?
        ]],
        { identifier }
    )

    local s = (stats and stats[1]) or {}

    -- Calcular rank
    local rankLabel = Config.Ranks[1].label
    local nextRank  = nil
    for i, rank in ipairs(Config.Ranks) do
        if rep >= rank.minRep then
            rankLabel = rank.label
            nextRank  = Config.Ranks[i + 1]
        end
    end

    return {
        reputation   = rep,
        rank         = rankLabel,
        nextRank     = nextRank and nextRank.label or 'MAX',
        nextRankRep  = nextRank and nextRank.minRep or rep,
        totalBoosts  = s.total_boosts or 0,
        totalCash    = s.total_cash or 0,
        totalScrap   = s.total_scrap or 0,
        totalRepEarned = s.total_rep_earned or 0,
        bestReward   = s.best_reward or 0,
    }
end

-- ==========================================
--  UTILITARIO: NOME DO JOGADOR
-- ==========================================

function GetPlayerNameByIdentifier(identifier)
    -- Tentar encontrar jogador online
    if Config.Framework == 'QBCore' then
        local players = QBCore.Functions.GetQBPlayers()
        for _, player in pairs(players) do
            if player.PlayerData.citizenid == identifier then
                return player.PlayerData.charinfo and
                    (player.PlayerData.charinfo.firstname .. ' ' .. player.PlayerData.charinfo.lastname)
                    or player.PlayerData.name
            end
        end
    else
        local eplayers = ESX.GetPlayers()
        for _, pid in ipairs(eplayers) do
            local player = ESX.GetPlayerFromId(pid)
            if player and player.identifier == identifier then
                return player.getName and player.getName() or GetPlayerName(pid)
            end
        end
    end

    -- Consultar DB
    local result = MySQL.scalar.await(
        'SELECT name FROM users WHERE identifier = ? LIMIT 1',
        { identifier }
    )
    return result
end
