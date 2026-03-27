fx_version 'cerulean'
game 'gta5'

name 'rahe-boosting'
description 'Sistema de Boosting de Veiculos - Inspirado no RAHE Boosting'
version '1.0.0'
author 'RAHE Development'

shared_scripts {
    '@ox_lib/init.lua', -- opcional, remove se nao usar ox_lib
    'config.lua',
}

client_scripts {
    'client/main.lua',
    'client/hacking.lua',
    'client/ui.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/database.lua',
    'server/main.lua',
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/script.js',
    'html/img/*.png',
    'locales/*.json',
}

lua54 'yes'
