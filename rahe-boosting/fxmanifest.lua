fx_version 'cerulean'
game 'gta5'

name 'rahe-boosting'
description 'Sistema de Boosting de Veiculos - QBOX'
version '2.0.0'

shared_scripts {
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
    'locales/*.json',
}

lua54 'yes'
