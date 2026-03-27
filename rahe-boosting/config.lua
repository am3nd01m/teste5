Config = {}

-- ===========================
--  FRAMEWORK
-- ===========================
-- 'ESX' ou 'QBCore'
Config.Framework = 'ESX'

-- ===========================
--  NOTIFICACOES
-- ===========================
-- 'default' | 'okok' | 'mythic' | 'ox'
Config.Notify = 'default'

-- ===========================
--  GERAL
-- ===========================
Config.Locale = 'pt'

-- Distancia para interagir com os alvos
Config.InteractDist = 2.5

-- Tempo maximo para entregar o carro apos o boost (em minutos)
Config.DeliveryTimeout = 45

-- Mandar alerta para policia
Config.PoliceAlert = true
Config.MinPoliceOnline = 2

-- Intervalo de ping de GPS enquanto o tracker estiver ativo (em segundos)
Config.TrackerPingInterval = 30

-- ===========================
--  ITENS
-- ===========================
Config.Items = {
    -- Item necessario para receber contratos
    contractItem = 'boost_phone',
    -- Lockpick para abrir o carro
    lockpickItem = 'lockpick',
    -- Jammer para remover o tracker
    jammerItem = 'signal_jammer',
}

-- ===========================
--  CLASSES DE VEICULOS
-- ===========================
-- Reputacao necessaria e recompensa ao entregar
Config.CarClasses = {
    [0]  = { label = 'Compacts',     repRequired = 0,    cashReward = 1500,  scrapReward = 800,  repReward = 10  },
    [1]  = { label = 'Sedans',       repRequired = 0,    cashReward = 2000,  scrapReward = 1000, repReward = 12  },
    [2]  = { label = 'SUVs',         repRequired = 50,   cashReward = 3500,  scrapReward = 1800, repReward = 15  },
    [3]  = { label = 'Coupes',       repRequired = 100,  cashReward = 4000,  scrapReward = 2000, repReward = 18  },
    [4]  = { label = 'Muscle',       repRequired = 150,  cashReward = 5000,  scrapReward = 2500, repReward = 20  },
    [5]  = { label = 'Sports Classics', repRequired = 200, cashReward = 6000, scrapReward = 3000, repReward = 22 },
    [6]  = { label = 'Sports',       repRequired = 300,  cashReward = 8000,  scrapReward = 4000, repReward = 25  },
    [7]  = { label = 'Super',        repRequired = 500,  cashReward = 15000, scrapReward = 7500, repReward = 40  },
    [8]  = { label = 'Motorcycles',  repRequired = 0,    cashReward = 2500,  scrapReward = 1200, repReward = 12  },
    [9]  = { label = 'Off-road',     repRequired = 100,  cashReward = 4500,  scrapReward = 2200, repReward = 18  },
    [14] = { label = 'Vans',         repRequired = 50,   cashReward = 3000,  scrapReward = 1500, repReward = 14  },
    [22] = { label = 'Utility',      repRequired = 0,    cashReward = 2000,  scrapReward = 1000, repReward = 10  },
}

-- ===========================
--  LOCALIZACOES DOS CONTRATOS
-- ===========================
-- Spots onde os carros para boostar aparecem
Config.BoostSpots = {
    { coords = vector4(120.89, -1067.63, 29.19, 246.06),  class = {0,1,3,4},  label = 'Legion Square' },
    { coords = vector4(-706.61, -917.67, 19.22, 175.03),  class = {0,1,2,3},  label = 'Del Perro' },
    { coords = vector4(138.20, -1088.24, 29.26, 340.05),  class = {1,3,4,6},  label = 'Little Seoul' },
    { coords = vector4(-157.46, -597.02, 33.82, 120.36),  class = {6,7},      label = 'Rockford Hills' },
    { coords = vector4(364.85, -1610.74, 29.29, 178.59),  class = {0,1,2},    label = 'La Mesa' },
    { coords = vector4(-543.69, -188.65, 37.64, 110.55),  class = {4,5,6},    label = 'Hawick' },
    { coords = vector4(422.40, -799.97, 29.49, 90.36),    class = {2,3,14},   label = 'Pillbox Hill' },
    { coords = vector4(-1256.35, -355.98, 37.48, 355.04), class = {0,1,8},    label = 'Morningwood' },
    { coords = vector4(1.11, 499.41, 142.57, 5.65),       class = {4,5,6,7},  label = 'Vinewood Hills' },
    { coords = vector4(-284.85, 6208.76, 31.49, 315.56),  class = {2,9,22},   label = 'Paleto Bay' },
    { coords = vector4(1697.45, 4822.30, 42.06, 130.57),  class = {9,22},     label = 'Sandy Shores' },
    { coords = vector4(2519.21, 389.05, 108.62, 275.85),  class = {2,3,9},    label = 'Route 66' },
}

-- ===========================
--  LOCALIZACOES DE ENTREGA
-- ===========================
Config.DeliverySpots = {
    {
        coords = vector3(-153.03, -2597.29, 6.00),
        blipSprite = 523,
        blipColor = 5,
        label = 'Chop Shop Sul',
    },
    {
        coords = vector3(1174.32, -3195.49, 5.83),
        blipSprite = 523,
        blipColor = 5,
        label = 'Chop Shop Leste',
    },
    {
        coords = vector3(-353.82, 6343.59, 31.48),
        blipSprite = 523,
        blipColor = 5,
        label = 'Chop Shop Norte',
    },
}

-- ===========================
--  MINIGAME DE HACKING
-- ===========================
Config.Hacking = {
    -- Numero de sequencias para remover o tracker
    stages = 3,
    -- Dificuldade (tamanho da zona de acerto)
    difficulty = {
        easy   = 0.30,  -- 30% da barra
        medium = 0.20,  -- 20% da barra
        hard   = 0.12,  -- 12% da barra
    },
    -- Dificuldade padrao por classe
    classDifficulty = {
        [0]  = 'easy', [1]  = 'easy', [2]  = 'easy',
        [3]  = 'medium', [4]  = 'medium', [8]  = 'easy',
        [5]  = 'medium', [14] = 'easy', [22] = 'easy',
        [6]  = 'hard', [7]  = 'hard', [9]  = 'medium',
    },
    -- Tempo (ms) para completar cada estagio
    timePerStage = 6000,
}

-- ===========================
--  VIN SCRATCH
-- ===========================
Config.VinScratch = {
    enabled = true,
    -- Item necessario para raspar o VIN
    item = 'vin_scratcher',
    -- Tempo (ms) para raspar
    duration = 8000,
    -- Animacao
    anim = { dict = 'mini@repair', anim = 'fixing_a_ped' },
}

-- ===========================
--  LOJA
-- ===========================
Config.Shop = {
    enabled = true,
    -- Moeda da loja ('cash' ou item personalizado)
    currency = 'boost_cash',
    -- Localizacao da loja
    coords = vector3(-157.46, -597.02, 34.82),
    -- Produtos
    items = {
        { name = 'lockpick',      label = 'Lockpick',       price = 50,   stock = 10  },
        { name = 'signal_jammer', label = 'Signal Jammer',  price = 200,  stock = 5   },
        { name = 'vin_scratcher', label = 'VIN Scratcher',  price = 75,   stock = 8   },
        { name = 'boost_phone',   label = 'Boost Phone',    price = 500,  stock = 3   },
    },
}

-- ===========================
--  BLIPS
-- ===========================
Config.Blips = {
    shop = {
        sprite = 59, color = 5, scale = 0.8,
        label = 'Boost Shop', shortRange = true,
    },
    delivery = {
        sprite = 523, color = 1, scale = 0.9,
        label = 'Chop Shop', shortRange = true,
    },
}

-- ===========================
--  PEDS / NPCs
-- ===========================
Config.Peds = {
    -- NPC do contrato
    contractPed = {
        model = 's_m_y_dealer_01',
        coords = vector4(-157.46, -598.02, 33.82, 300.0),
    },
    -- NPC da loja
    shopPed = {
        model = 's_m_m_mech_02',
        coords = vector4(-157.46, -597.02, 33.82, 120.0),
    },
}

-- ===========================
--  REPUTACAO / RANKS
-- ===========================
Config.Ranks = {
    { label = 'Novato',    minRep = 0    },
    { label = 'Aprendiz',  minRep = 100  },
    { label = 'Booster',   minRep = 250  },
    { label = 'Expert',    minRep = 500  },
    { label = 'Profissional', minRep = 1000 },
    { label = 'Lendario',  minRep = 2500 },
    { label = 'Rei do Boost', minRep = 5000 },
}

-- ===========================
--  HISTORICO
-- ===========================
Config.History = {
    -- Maximo de entradas no historico por jogador
    maxEntries = 50,
}
