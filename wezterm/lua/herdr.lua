-- herdr is the multiplexer: WezTerm only renders it. No WezTerm tab bar, no
-- WezTerm key bindings, and the image/keyboard protocols herdr plugins need.
-- What runs at startup (herdr or another terminal) is chosen in lua/terminals.lua.
local wezterm = require 'wezterm'
local module = {}

function module.apply_config(config)
  config.enable_tab_bar = false
  config.disable_default_key_bindings = true
  config.keys = {}
  config.window_close_confirmation = 'NeverPrompt'

  -- inline images (herdr plugins such as terminal-browser) and exact modifier
  -- reporting for chords like ctrl+alt+shift+r
  config.enable_kitty_graphics = true
  config.enable_kitty_keyboard = true
  config.term = 'xterm-256color'
end

return module
