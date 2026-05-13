fx_version 'adamant'
game 'gta5'

author 'RX DEV'
description 'ballistic'
version '1.0.0'

lua54 'yes'

client_scripts {
    '@oxmysql/lib/MySQL.lua',
    'config_main.lua',
    'config_job.lua',
    'client/**.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/**.lua'
}

shared_scripts {
    '@es_extended/imports.lua',
    'config_main.lua',
    'config_job.lua'
}

dependencies {
    'es_extended',
    'ox_inventory',
    'es_extended',
    'ox_lib'
}