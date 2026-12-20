-- Pull in the wezterm API
local wezterm = require 'wezterm'
local keybinds = require "lua.keybinds"
local keytables = require "lua.keytables"
local events_handlers = require "lua.events_handlers"
local launch_menu = require "lua.launch_menu"
local herdr = require "lua.herdr"
local config = wezterm.config_builder()
config.color_scheme = 'Vs Code Dark+ (Gogh)'
config.font = wezterm.font('JetBrains Mono')
-- events_handlers.setup()
launch_menu.apply_config(config)
keybinds.apply_config(config)
-- keytables.apply_config(config)
herdr.apply_config(config) -- last: default_prog, no tab bar, no default keys

return config
