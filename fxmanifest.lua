fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'origin_fuel'
author 'Origin Shop (FIVEM READY SCRIPT)'
description 'Modern fuel system with OFP+ loyalty and OriginOS integration'
version '1.0.0'

provide 'LegacyFuel'

shared_script 'config.lua'
client_script 'client/main.lua'
server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua',
    'server/version.lua',
}

ui_page 'html/index.html'
files {
    'html/index.html',
    'html/style.css',
    'html/app.js',
    'html/fonts/*.woff2',
}

dependencies { 'oxmysql', 'es_extended' }
