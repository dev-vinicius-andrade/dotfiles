-- Font setup: JetBrainsMono Nerd Font (icons used by herdr, starship, nvim), with
-- plain JetBrains Mono as a fallback. When the Nerd Font is not installed,
-- download and install it in the background (checksum-verified, per user,
-- no admin): bin/install-nerd-font.ps1 on Windows, bin/install-nerd-font.sh
-- on Linux and macOS. It tries at most once every 12 hours, and only when the
-- font is missing. Restart WezTerm once it has finished.
--
-- Opt out: set the environment variable WEZTERM_NO_FONT_INSTALL=1.
local wezterm = require 'wezterm'
local module = {}

local NAME = 'JetBrainsMono'
local FAMILY = NAME .. ' Nerd Font Mono'
local PROBE = NAME .. 'NerdFontMono-Regular.ttf'
local RETRY_SECONDS = 12 * 60 * 60

local IS_WINDOWS = wezterm.target_triple:find('windows') ~= nil
local ATTEMPT_FILE = wezterm.config_dir .. '/.font-install-attempt'

local function exists(path)
  local f = io.open(path, 'r')
  if f then f:close() end
  return f ~= nil
end

local function installed()
  if IS_WINDOWS then
    local windir = os.getenv('WINDIR') or 'C:\\Windows'
    local local_app = os.getenv('LOCALAPPDATA') or ''
    return exists(windir .. '\\Fonts\\' .. PROBE)
      or exists(local_app .. '\\Microsoft\\Windows\\Fonts\\' .. PROBE)
  end
  local home = os.getenv('HOME') or ''
  for _, pattern in ipairs {
    home .. '/.local/share/fonts/**/' .. PROBE,
    home .. '/.fonts/**/' .. PROBE,
    home .. '/Library/Fonts/' .. PROBE,
    '/Library/Fonts/' .. PROBE,
    '/usr/share/fonts/**/' .. PROBE,
    '/usr/local/share/fonts/**/' .. PROBE,
  } do
    local ok, found = pcall(wezterm.glob, pattern)
    if ok and #found > 0 then return true end
  end
  return false
end

local function recently_tried()
  local f = io.open(ATTEMPT_FILE, 'r')
  if not f then return false end
  local stamp = tonumber(f:read('*a'))
  f:close()
  return stamp ~= nil and (os.time() - stamp) < RETRY_SECONDS
end

local function mark_attempt()
  local f = io.open(ATTEMPT_FILE, 'w')
  if f then
    f:write(tostring(os.time()))
    f:close()
  end
end

local function install_command()
  if IS_WINDOWS then
    return {
      'powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden',
      '-File', wezterm.config_dir .. '\\bin\\install-nerd-font.ps1', '-Name', NAME,
    }
  end
  return { 'sh', wezterm.config_dir .. '/bin/install-nerd-font.sh', NAME }
end

local function ensure_installed()
  if os.getenv('WEZTERM_NO_FONT_INSTALL') or installed() or recently_tried() then return end
  mark_attempt()
  wezterm.GLOBAL.font_install_toast = true
  wezterm.background_child_process(install_command())
end

wezterm.on('window-config-reloaded', function(window)
  if wezterm.GLOBAL.font_install_toast then
    wezterm.GLOBAL.font_install_toast = false
    window:toast_notification('WezTerm',
      FAMILY .. ' is missing: installing it in the background. Restart WezTerm when it is done.', nil, 8000)
  end
end)

function module.apply_config(config)
  config.font = wezterm.font_with_fallback({ FAMILY, 'JetBrains Mono' })
  ensure_installed()
end

return module
