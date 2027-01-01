fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'nd-pvp-revive'
author 'openlewa'
description 'Hospital respawn and in-place revive without waiting for ambulance'
version '1.0.0'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua',
}

client_script 'client.lua'
server_script 'server.lua'

dependencies {
    'ND_Core',
    'ND_Ambulance',
    'nd-pvp-bridge',
    'ox_lib',
}
