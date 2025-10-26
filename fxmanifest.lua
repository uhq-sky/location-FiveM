fx_version 'cerulean'
game 'gta5'

author 'Sky'
description 'Système de location de véhicules avancé'
version '5.2.1'

shared_scripts {
    'config.lua'
}

client_scripts {
    'client/*.lua'
}

server_scripts {
    'server/*.lua'
}

ui_page 'web/index.html'

files {
    'web/index.html',
    'web/css/*.css',
    'web/js/*.js',
    'web/assets/**/*'
}

dependencies {
    'nv_interact'
}

escrow_ignore {
    'config.lua'
}

lua54 'yes'

dependency '/assetpacks'