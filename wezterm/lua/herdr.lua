-- herdr is the multiplexer: WezTerm only renders it. No WezTerm tab bar, no
-- WezTerm key bindings, and the image/keyboard protocols herdr plugins need.
local wezterm = require 'wezterm'
local module = {}

local is_windows = wezterm.target_triple:find('windows') ~= nil

-- Windows runs herdr inside WSL (archlinux); Linux and macOS run it directly.
local function herdr_args()
  if is_windows then
    return { 'wsl.exe', '-d', 'archlinux', '--cd', '~', '--', 'bash', '-lc', 'herdr' }
  end
  return { 'herdr' }
end

function module.apply_config(config)
  config.default_prog = herdr_args()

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
