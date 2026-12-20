-- Intentionally empty: herdr owns the keyboard. lua/herdr.lua turns the
-- default WezTerm bindings off. Add bindings here only if you need one back,
-- for example ShowLauncher or copy/paste:
--   { key = 'C', mods = 'CTRL|SHIFT', action = wezterm.action.CopyTo 'Clipboard' },
local module = {}

function module.apply_config(config)
  config.keys = config.keys or {}
end

return module
