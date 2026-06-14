fx_version 'cerulean'
game 'gta5'
resource_manifest_version '77731fab-63ca-442c-a67b-abc70f28dfa5'

description 'Advanced K9 Script V3 Fivem'
Author 'Evo-Develompent'
version '3.3.6'
lua54 'yes'


shared_script {
	'config.lua',
	'client/target.lua',
	'locales.lua',
}

client_scripts {
	'client/function.lua',
    'client/client.lua',
	'client/cage.lua',
	'client/leash.lua',
	'client/target.lua',
	'client/train.lua',

}

server_scripts {
	'server/function.lua',
	'@mysql-async/lib/MySQL.lua',
    'server/server.lua'
}

ui_page('ui/index.html')

files({
    'ui/*',
	'ui/assets/*',
	'ui/assets/icons/*',
	'ui/assets/dogs/*',
	'ui/assets/items/*',
	'ui/assets/sounds/*',
	'ui/assets/texture/*'
})

escrow_ignore {
	'server/function.lua',
	'client/function.lua',
	'client/target.lua',
	'locales.lua',
	'config.lua'
}