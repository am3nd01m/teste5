-- ==========================================
--  RAHE BOOSTING - MINIGAME DE HACKING
--  Sistema de barra deslizante (slider hack)
--  similar ao RAHE Boosting
-- ==========================================

local hackActive     = false
local hackResult     = nil
local hackCallback   = nil

-- Estado interno do hack
local Hack = {
    stage       = 0,
    maxStages   = 0,
    difficulty  = 'medium',
    zoneSize    = 0.20,
    barPos      = 0.0,        -- posicao atual do indicador (0.0 - 1.0)
    barSpeed    = 0.004,      -- velocidade do indicador
    barDir      = 1,          -- direcao: 1 = direita, -1 = esquerda
    zoneStart   = 0.0,        -- inicio da zona de acerto
    passed      = 0,          -- estagios passados
    failed      = 0,          -- estagios falhados
    maxFails    = 3,          -- falhas maximas antes de quebrar o jammer
}

-- Dimensoes do HUD
local HUD = {
    x      = 0.5,
    y      = 0.75,
    width  = 0.35,
    height = 0.025,
    barW   = 0.004,
}

-- ==========================================
--  INICIAR HACK
-- ==========================================

AddEventHandler('rahe-boosting:client:startHacking', function(vClass, cb)
    if hackActive then return end

    local diff = Config.Hacking.classDifficulty[vClass] or 'medium'
    local zoneSize = Config.Hacking.difficulty[diff] or 0.20
    local stages = Config.Hacking.stages

    hackCallback = cb
    hackActive   = true

    Hack.stage     = 0
    Hack.maxStages = stages
    Hack.difficulty = diff
    Hack.zoneSize  = zoneSize
    Hack.barPos    = 0.0
    Hack.barDir    = 1
    Hack.barSpeed  = (diff == 'easy' and 0.003) or (diff == 'medium' and 0.005) or 0.007
    Hack.passed    = 0
    Hack.failed    = 0

    NextStage()
    StartHackThread()
end)

-- ==========================================
--  PROXIMO ESTAGIO
-- ==========================================

function NextStage()
    Hack.stage = Hack.stage + 1
    -- Zona aleatoria
    Hack.zoneStart = math.random() * (1.0 - Hack.zoneSize - 0.05) + 0.025
    Hack.barPos    = 0.0
    Hack.barDir    = 1
    -- Aumentar velocidade ligeiramente a cada estagio
    Hack.barSpeed  = Hack.barSpeed + 0.0005
end

-- ==========================================
--  THREAD PRINCIPAL DO HACK
-- ==========================================

function StartHackThread()
    CreateThread(function()
        local timeout = Config.Hacking.timePerStage

        while hackActive do
            Wait(0)

            -- Mover barra
            Hack.barPos = Hack.barPos + Hack.barDir * Hack.barSpeed
            if Hack.barPos >= 1.0 then
                Hack.barPos = 1.0
                Hack.barDir = -1
            elseif Hack.barPos <= 0.0 then
                Hack.barPos = 0.0
                Hack.barDir = 1
            end

            -- Desenhar HUD
            DrawHackUI()

            -- Input: ESPACO ou ENTER para tentar
            if IsControlJustReleased(0, 22) or IsControlJustReleased(0, 191) then
                AttemptHack()
            end

            -- ESC para cancelar (perde o jammer)
            if IsControlJustReleased(0, 200) then
                FailHack('Hack cancelado! Jammer inutilizado.')
                break
            end
        end
    end)
end

-- ==========================================
--  TENTAR ACERTAR
-- ==========================================

function AttemptHack()
    local inZone = (Hack.barPos >= Hack.zoneStart) and
                   (Hack.barPos <= Hack.zoneStart + Hack.zoneSize)

    if inZone then
        Hack.passed = Hack.passed + 1
        PlaySoundFrontend(-1, 'HACKING_SUCCESS', 'DLC_HEISTS_HACKING_IN_BUS_SOUNDS', true)

        if Hack.passed >= Hack.maxStages then
            -- Sucesso total!
            hackActive = false
            TriggerServerEvent('rahe-boosting:server:removeItem', Config.Items.jammerItem, 1)
            if hackCallback then hackCallback(true) end
            hackCallback = nil
        else
            PlaySoundFrontend(-1, 'CHECKPOINT_NORMAL', 'HUD_MINI_GAME_SOUNDSET', true)
            NextStage()
        end
    else
        Hack.failed = Hack.failed + 1
        PlaySoundFrontend(-1, 'HACKING_FAIL', 'DLC_HEISTS_HACKING_IN_BUS_SOUNDS', true)

        if Hack.failed >= Hack.maxFails then
            FailHack('Jammer destruido! Tracker permanece ativo.')
        else
            -- Dar nova chance, mas reduzir durabilidade
            TriggerServerEvent('rahe-boosting:server:damageJammer', Hack.failed)
            NextStage()
        end
    end
end

-- ==========================================
--  FALHA
-- ==========================================

function FailHack(msg)
    hackActive = false
    TriggerServerEvent('rahe-boosting:server:removeItem', Config.Items.jammerItem, 1)
    if hackCallback then hackCallback(false) end
    hackCallback = nil

    if msg then
        TriggerEvent('rahe-boosting:notify', msg, 'error')
    end
end

-- ==========================================
--  DESENHAR HUD DO HACK
-- ==========================================

function DrawHackUI()
    local x  = HUD.x
    local y  = HUD.y
    local w  = HUD.width
    local h  = HUD.height

    -- Fundo da barra
    DrawRect(x, y, w + 0.01, h + 0.01, 0, 0, 0, 200)
    DrawRect(x, y, w, h, 30, 30, 30, 230)

    -- Zona de acerto (verde)
    local zoneX = (x - w * 0.5) + Hack.zoneStart * w + (Hack.zoneSize * w * 0.5)
    DrawRect(zoneX, y, Hack.zoneSize * w, h, 50, 220, 50, 200)

    -- Indicador (branco)
    local indX = (x - w * 0.5) + Hack.barPos * w
    DrawRect(indX, y, HUD.barW, h + 0.005, 255, 255, 255, 255)

    -- Texto info
    local stageText = ('Estagio: %d/%d  |  Falhas: %d/%d'):format(
        Hack.stage, Hack.maxStages, Hack.failed, Hack.maxFails)

    SetTextFont(4)
    SetTextScale(0.35, 0.35)
    SetTextColour(255, 255, 255, 255)
    SetTextDropShadow()
    SetTextEntry("STRING")
    AddTextComponentString(stageText)
    DrawText(x - 0.07, y - 0.04)

    -- Instrucoes
    SetTextFont(4)
    SetTextScale(0.30, 0.30)
    SetTextColour(200, 200, 200, 255)
    SetTextDropShadow()
    SetTextEntry("STRING")
    AddTextComponentString('[~y~ESPACO~w~] Tentar | [~r~ESC~w~] Cancelar')
    DrawText(x - 0.09, y + 0.03)

    -- Indicadores de progresso (bolinhas)
    local dotSpacing = 0.03
    local totalDots  = Hack.maxStages
    local startDotX  = x - ((totalDots - 1) * dotSpacing * 0.5)

    for i = 1, totalDots do
        local dotX = startDotX + (i - 1) * dotSpacing
        local dotY = y - 0.06
        if i < Hack.stage then
            -- Completado
            DrawRect(dotX, dotY, 0.012, 0.018, 50, 220, 50, 255)
        elseif i == Hack.stage then
            -- Atual
            DrawRect(dotX, dotY, 0.014, 0.020, 255, 255, 0, 255)
        else
            -- Pendente
            DrawRect(dotX, dotY, 0.012, 0.018, 100, 100, 100, 200)
        end
    end

    -- Barra de "durabilidade" do jammer
    local jammerX  = x
    local jammerY  = y - 0.09
    local jammerW  = w * 0.5
    local jammerPct = 1.0 - (Hack.failed / Hack.maxFails)

    DrawRect(jammerX, jammerY, jammerW + 0.005, 0.012, 0, 0, 0, 180)
    local r = math.floor(255 * (1.0 - jammerPct))
    local g = math.floor(255 * jammerPct)
    DrawRect(jammerX - jammerW * 0.5 + (jammerW * jammerPct * 0.5), jammerY,
        jammerW * jammerPct, 0.010, r, g, 0, 200)

    SetTextFont(4)
    SetTextScale(0.28, 0.28)
    SetTextColour(255, 255, 255, 220)
    SetTextDropShadow()
    SetTextEntry("STRING")
    AddTextComponentString('Jammer')
    DrawText(jammerX - 0.025, jammerY - 0.012)
end

-- ==========================================
--  HACK DE LOCKPICK (circulo)
--  Minigame alternativo para lockpick
-- ==========================================

local lockpickHack = {
    active   = false,
    angle    = 0.0,
    speed    = 2.5,
    zones    = {},
    cb       = nil,
}

function StartLockpickHack(difficulty, cb)
    if lockpickHack.active then return end

    lockpickHack.active = true
    lockpickHack.angle  = 0.0
    lockpickHack.cb     = cb

    -- Gerar zonas de acerto
    lockpickHack.zones = {}
    local numZones = (difficulty == 'easy' and 1) or (difficulty == 'medium' and 2) or 3
    local zoneArc  = (difficulty == 'easy' and 60) or (difficulty == 'medium' and 40) or 25

    for i = 1, numZones do
        local start = math.random(0, 360 - zoneArc)
        table.insert(lockpickHack.zones, { start = start, size = zoneArc })
    end

    lockpickHack.speed = (difficulty == 'easy' and 1.5) or
                        (difficulty == 'medium' and 2.5) or 3.5

    CreateThread(function()
        while lockpickHack.active do
            Wait(0)
            lockpickHack.angle = (lockpickHack.angle + lockpickHack.speed) % 360

            -- Desenhar circulo
            DrawLockpickUI()

            if IsControlJustReleased(0, 22) then
                -- Verificar se esta numa zona
                local inZone = false
                for _, zone in ipairs(lockpickHack.zones) do
                    if lockpickHack.angle >= zone.start and
                       lockpickHack.angle <= zone.start + zone.size then
                        inZone = true
                        break
                    end
                end

                lockpickHack.active = false
                if lockpickHack.cb then
                    lockpickHack.cb(inZone)
                    lockpickHack.cb = nil
                end
            end

            if IsControlJustReleased(0, 200) then
                lockpickHack.active = false
                if lockpickHack.cb then
                    lockpickHack.cb(false)
                    lockpickHack.cb = nil
                end
            end
        end
    end)
end

function DrawLockpickUI()
    local cx = 0.5
    local cy = 0.5
    local r  = 0.08
    local segs = 64

    -- Desenhar arco de fundo
    for i = 0, segs - 1 do
        local a1 = math.rad(i / segs * 360)
        local a2 = math.rad((i + 1) / segs * 360)
        DrawLine(
            cx + math.cos(a1) * r * (16/9), cy + math.sin(a1) * r,
            0.0,
            cx + math.cos(a2) * r * (16/9), cy + math.sin(a2) * r,
            0.0,
            50, 50, 50, 200
        )
    end

    -- Zonas de acerto
    for _, zone in ipairs(lockpickHack.zones) do
        for i = zone.start, zone.start + zone.size, 2 do
            local a = math.rad(i)
            DrawLine(
                cx, cy, 0.0,
                cx + math.cos(a) * r * (16/9), cy + math.sin(a) * r, 0.0,
                50, 200, 50, 150
            )
        end
    end

    -- Indicador
    local ia = math.rad(lockpickHack.angle)
    DrawLine(
        cx, cy, 0.0,
        cx + math.cos(ia) * r * (16/9), cy + math.sin(ia) * r, 0.0,
        255, 255, 255, 255
    )

    SetTextFont(4)
    SetTextScale(0.40, 0.40)
    SetTextColour(255, 255, 255, 255)
    SetTextDropShadow()
    SetTextEntry("STRING")
    AddTextComponentString('[~y~ESPACO~w~] Lockpick | [~r~ESC~w~] Cancelar')
    DrawText(0.38, 0.62)
end
