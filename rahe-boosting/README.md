# RAHE Boosting

Script de boosting de veiculos para FiveM, inspirado no RAHE Boosting System.

## Funcionalidades

- Sistema de contratos (recebe chamadas via item)
- Lockpick para entrar nos carros
- Minigame de hacking (slider) para remover o tracker
- VIN Scratch para apagar a matricula
- Sistema de reputacao com 7 ranks
- Historico completo de boosts
- Leaderboard (Top 15)
- Loja de items
- Alerta de GPS para a policia
- Timer de entrega (penalidade por timeout)
- Tablet NUI com dashboard, historico, leaderboard e loja
- Suporte ESX e QBCore

## Dependencias

| Script       | Link                                        |
|-------------|---------------------------------------------|
| oxmysql     | https://github.com/overextended/oxmysql     |
| es_extended  | https://github.com/esx-framework/esx_core  |
| qb-core     | https://github.com/qbcore-framework/qb-core |

> So precisas do framework que usas (ESX **ou** QBCore).

## Instalacao

### 1. Base de Dados

Executa o ficheiro `install.sql` na tua base de dados.

Se usas ESX, o `INSERT INTO items` e necessario. Se usas QBCore, adiciona os items manualmente ao `qb-core/shared/items.lua` (comentado no SQL).

### 2. Configurar

Edita `config.lua`:

```lua
Config.Framework = 'ESX'   -- ou 'QBCore'
Config.Notify    = 'default'  -- 'default' | 'okok' | 'mythic' | 'ox'
```

Ajusta os spots, classes, recompensas, peds, loja, etc.

### 3. Iniciar

Adiciona ao `server.cfg`:

```
ensure rahe-boosting
```

## Como Usar (Jogador)

1. Compra um **Boost Phone** na loja (`/boosttablet` ou NPC)
2. Fala com o NPC de contratos (mapa tem blip)
3. Vai ao local do carro alvo (blip no mapa)
4. Usa o **lockpick** para entrar no carro
5. Usa o **Signal Jammer** para remover o tracker (minigame de hacking)
6. Raspa o VIN com o **VIN Scratcher** (opcional)
7. Entrega o carro no **Chop Shop** - escolhe vender ou desmontar

## Comandos

| Comando         | Descricao                        |
|----------------|----------------------------------|
| `/boost`        | Ver estado do contrato ativo     |
| `/boostcancel`  | Cancelar contrato (-25 REP)      |
| `/booststats`   | Abrir tablet com estatisticas    |
| `/boosttablet`  | Abrir tablet completo            |

## Estrutura de Ficheiros

```
rahe-boosting/
├── fxmanifest.lua
├── config.lua
├── install.sql
├── client/
│   ├── main.lua       -- logica principal
│   ├── hacking.lua    -- minigame de hacking (slider + circulo)
│   └── ui.lua         -- NUI e notificacoes
├── server/
│   ├── main.lua       -- logica do servidor, contratos, loja
│   └── database.lua   -- queries SQL (oxmysql)
├── html/
│   ├── index.html
│   ├── style.css
│   └── script.js
└── locales/
    └── pt.json
```

## Ranks

| Rank             | REP Necessario |
|-----------------|---------------|
| Novato          | 0             |
| Aprendiz        | 100           |
| Booster         | 250           |
| Expert          | 500           |
| Profissional    | 1000          |
| Lendario        | 2500          |
| Rei do Boost    | 5000          |
