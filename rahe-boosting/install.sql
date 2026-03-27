-- ==========================================
--  RAHE BOOSTING - INSTALACAO SQL
--  Executar no teu servidor de base de dados
-- ==========================================

-- Tabela de jogadores (reputacao)
CREATE TABLE IF NOT EXISTS `boosting_players` (
    `id`         INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `identifier` VARCHAR(60)  NOT NULL,
    `reputation` INT          NOT NULL DEFAULT 0,
    `created_at` TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    UNIQUE KEY `uq_identifier` (`identifier`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Tabela de historico de boosts
CREATE TABLE IF NOT EXISTS `boosting_history` (
    `id`            INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `identifier`    VARCHAR(60)  NOT NULL,
    `vehicle_label` VARCHAR(64)  NOT NULL DEFAULT '',
    `vehicle_class` TINYINT      NOT NULL DEFAULT 0,
    `action_type`   ENUM('sell','scrap') NOT NULL DEFAULT 'sell',
    `reward`        INT          NOT NULL DEFAULT 0,
    `rep_gain`      INT          NOT NULL DEFAULT 0,
    `created_at`    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    KEY `idx_identifier` (`identifier`),
    KEY `idx_created`    (`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ==========================================
--  ITENS (QBCore - adicionar manualmente ao shared/items.lua)
-- ==========================================
/*
    ['boost_phone'] = {
        ['name']        = 'boost_phone',
        ['label']       = 'Boost Phone',
        ['weight']      = 200,
        ['type']        = 'item',
        ['image']       = 'boost_phone.png',
        ['unique']      = false,
        ['useable']     = true,
        ['shouldClose'] = true,
        ['combinable']  = nil,
        ['description'] = 'Recebe contratos de boost'
    },
    ['signal_jammer'] = {
        ['name']        = 'signal_jammer',
        ['label']       = 'Signal Jammer',
        ['weight']      = 500,
        ['type']        = 'item',
        ['image']       = 'signal_jammer.png',
        ['unique']      = false,
        ['useable']     = false,
        ['shouldClose'] = false,
        ['combinable']  = nil,
        ['description'] = 'Remove o tracker do carro (3 usos)'
    },
    ['vin_scratcher'] = {
        ['name']        = 'vin_scratcher',
        ['label']       = 'VIN Scratcher',
        ['weight']      = 100,
        ['type']        = 'item',
        ['image']       = 'vin_scratcher.png',
        ['unique']      = false,
        ['useable']     = false,
        ['shouldClose'] = false,
        ['combinable']  = nil,
        ['description'] = 'Raspa o VIN do veiculo'
    },
    ['boost_cash'] = {
        ['name']        = 'boost_cash',
        ['label']       = 'Boost Cash',
        ['weight']      = 0,
        ['type']        = 'item',
        ['image']       = 'boost_cash.png',
        ['unique']      = false,
        ['useable']     = false,
        ['shouldClose'] = false,
        ['combinable']  = nil,
        ['description'] = 'Moeda do Boost Shop'
    },
*/

-- ==========================================
--  ITENS (ESX - executar no SQL)
-- ==========================================

INSERT IGNORE INTO `items` (`name`, `label`, `weight`) VALUES
    ('boost_phone',   'Boost Phone',   200),
    ('signal_jammer', 'Signal Jammer', 500),
    ('vin_scratcher', 'VIN Scratcher', 100),
    ('boost_cash',    'Boost Cash',    0);
