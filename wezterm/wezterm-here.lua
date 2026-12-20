-- Config used by "open here" launches (Explorer context menu, VS Code external
-- terminal): the normal config, but the "open here" terminal (a plain shell by
-- default) instead of the default terminal (herdr by default).
--   wezterm-gui.exe --config-file <this file> start --cwd <folder>
local wezterm = require 'wezterm'
local config = dofile(wezterm.config_dir .. '/wezterm.lua')
require('lua.terminals').apply_here(config)
return config
