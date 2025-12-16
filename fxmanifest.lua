fx_version 'cerulean'
game 'gta5'

author 'Warni'
version '0.1.0'
lua54 'yes'

dependency 'spawnmanager'

shared_scripts {
  'shared/config.lua'
}

server_scripts {
  '@mysql-async/lib/MySQL.lua',

  -- Core framework
  'server/db.lua',
  'server/identifier.lua',
  'server/core.lua',
  'server/callbacks.lua',
  'server/events.lua',
  

  -- State / spawn
  'server/players.lua',
  'server/spawn.lua',

  -- Jobs system
  'server/job_cache.lua',
  'server/jobs.lua',
  'server/salary.lua',

  -- HUD server
  'hud/server/sv_needs.lua',
  'hud/server/sv_effects.lua',
  'hud/server/item_cache.lua',
  'hud/server/medical.lua'
}

client_scripts {
  -- Client core
  'client/callbacks.lua',
  'client/core.lua',

  -- Spawn (une seule fois)
  'client/spawn.lua',

  -- Job Center (si tu l’ajoutes)
  'client/jobcenter.lua',

  -- Utils/UI
  'utils.lua',
  'minimap.lua',

  -- HUD client
  'hud/client/cl_hud.lua',
  'hud/client/cl_needs.lua',
  'hud/client/cl_effects.lua',
  'hud/client/medicale.lua'
}

ui_page 'hud/html/ui.html'

files {
  'hud/html/ui.html',
  'hud/html/style.css',
  'hud/html/app.js'
}
