-- ==========================================
--  RAHE BOOSTING - INSTALACAO SQL (QBOX)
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
--  ITENS QBOX - adicionar ao qb-core/shared/items.lua
-- ==========================================
/*
    ['boost_phone'] = {
        name = 'boost_phone',
        label = 'Boost Phone',
        weight = 200,
        type = 'item',
        image = 'boost_phone.png',
        unique = false,
        useable = true,
        shouldClose = true,
        description = 'Recebe contratos de boost'
    },
    ['signal_jammer'] = {
        name = 'signal_jammer',
        label = 'Signal Jammer',
        weight = 500,
        type = 'item',
        image = 'signal_jammer.png',
        unique = false,
        useable = false,
        shouldClose = false,
        description = 'Remove o tracker do carro'
    },
    ['vin_scratcher'] = {
        name = 'vin_scratcher',
        label = 'VIN Scratcher',
        weight = 100,
        type = 'item',
        image = 'vin_scratcher.png',
        unique = false,
        useable = false,
        shouldClose = false,
        description = 'Raspa o VIN do veiculo'
    },
*/
