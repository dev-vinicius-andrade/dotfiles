-- Pull in the wezterm API
local wezterm = require 'wezterm'
local keybinds = require "lua.keybinds"
local keytables = require "lua.keytables"
local events_handlers = require "lua.events_handlers"
local launch_menu = require "lua.launch_menu"
local herdr = require "lua.herdr"
local terminals = require "lua.terminals"
local fonts = require "lua.fonts"
local config = wezterm.config_builder()
config.color_scheme = 'Vs Code Dark+ (Gogh)'
fonts.apply_config(config) -- Nerd Font, installed on demand
-- events_handlers.setup()
launch_menu.apply_config(config)
keybinds.apply_config(config)
-- keytables.apply_config(config)
herdr.apply_config(config) -- no tab bar, no default keys (clears config.keys)
terminals.apply_config(config) -- after herdr: default_prog and the launcher key

return config
