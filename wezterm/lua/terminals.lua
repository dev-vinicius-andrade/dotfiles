-- Terminal launcher.
--
-- One keybind (LAUNCHER_KEY) opens a selector overlay:
--   1. the default terminal
--   2. the default terminal as administrator (UAC on Windows, sudo elsewhere)
--   3. every other terminal for this OS
--   4. Set default / Add / Remove
-- A selection opens a new WezTerm window running that terminal.
--
-- Terminals come from two places:
--   * BUILTIN below (tracked in git, edit here to change the shipped list)
--   * terminals.user.json in this folder (written by the selector, not tracked):
--       { "default": "<id>", "terminals": [
--         { "id": "...", "label": "...", "args": ["cmd", "arg"],
--           "os": "windows" | "unix" | "any", "admin": false } ] }
--     "admin": true runs that entry elevated (UAC prompt on Windows,
--     `sudo` prefix on Linux/macOS).
--
-- A plain WezTerm launch (taskbar icon, Start menu) uses the default terminal,
-- without elevation: a launch cannot ask for UAC by itself.
--
-- "Open here" launches (Explorer menu, VS Code external terminal) go through
-- wezterm-here.lua, which uses a separate "here" terminal: a plain shell unless
-- you pick another one ("here" key in the JSON, or the selector). They do not
-- open herdr by default and they start in the folder that was clicked.
local wezterm = require 'wezterm'
local act = wezterm.action
local module = {}

-- Physical key, so it does not depend on the keyboard layout.
local LAUNCHER_KEY = { key = 'phys:L', mods = 'CTRL|ALT|SHIFT' }

local IS_WINDOWS = wezterm.target_triple:find('windows') ~= nil
local OS = IS_WINDOWS and 'windows' or 'unix'

local BUILTIN = {
  { id = 'herdr-wsl', label = 'herdr (WSL archlinux)', os = 'windows',
    args = { 'wsl.exe', '-d', 'archlinux', '--cd', '~', '--', 'bash', '-lc', 'herdr' } },
  { id = 'herdr-windows', label = 'herdr (Windows)', os = 'windows', args = { 'herdr.exe' } },
  { id = 'powershell', label = 'PowerShell', os = 'windows', args = { 'powershell.exe', '-NoLogo' } },
  { id = 'wsl-shell', label = 'WSL archlinux shell', os = 'windows',
    args = { 'wsl.exe', '-d', 'archlinux', '--cd', '~' } },
  { id = 'wsl-shell-here', label = 'WSL archlinux shell (current folder)', os = 'windows',
    args = { 'wsl.exe', '-d', 'archlinux' } },
  { id = 'herdr-wsl-here', label = 'herdr (WSL archlinux, current folder)', os = 'windows',
    args = { 'wsl.exe', '-d', 'archlinux', '--', 'bash', '-lc', 'herdr' } },
  { id = 'herdr', label = 'herdr', os = 'unix', args = { 'herdr' } },
  { id = 'shell', label = 'login shell', os = 'unix', args = { os.getenv('SHELL') or 'sh' } },
}

local STATE_FILE = wezterm.config_dir .. '/terminals.user.json'

---------------------------------------------------------------- state ------

local function load_user()
  local f = io.open(STATE_FILE, 'r')
  if not f then return { terminals = {} } end
  local text = f:read('*a')
  f:close()
  local ok, data = pcall(wezterm.json_parse, text)
  if not ok or type(data) ~= 'table' then return { terminals = {} } end
  data.terminals = data.terminals or {}
  return data
end

local function save_user(data)
  local f, err = io.open(STATE_FILE, 'w')
  if not f then
    wezterm.log_error('terminals: cannot write ' .. STATE_FILE .. ': ' .. tostring(err))
    return false
  end
  f:write(wezterm.json_encode(data))
  f:close()
  return true
end

local function applies_here(t)
  return t.os == nil or t.os == 'any' or t.os == OS
end

-- Builtin and user terminals for this OS. A user entry with a builtin id
-- replaces the builtin one.
local function all_terminals()
  local user = load_user()
  local list, index = {}, {}
  local function put(t, from_user)
    if not applies_here(t) or type(t.args) ~= 'table' or #t.args == 0 then return end
    local entry = { id = t.id, label = t.label or t.id, args = t.args, admin = t.admin == true, user = from_user }
    if index[t.id] then
      list[index[t.id]] = entry
    else
      list[#list + 1] = entry
      index[t.id] = #list
    end
  end
  for _, t in ipairs(BUILTIN) do put(t, false) end
  for _, t in ipairs(user.terminals) do put(t, true) end
  return list, user
end

local function default_terminal()
  local list, user = all_terminals()
  for _, t in ipairs(list) do
    if t.id == user.default then return t, list, user end
  end
  return list[1], list, user
end

-- Terminal for "open here" launches. Plain shell unless the user chose one.
local HERE_FALLBACK = IS_WINDOWS and 'powershell' or 'shell'

local function here_terminal()
  local list, user = all_terminals()
  for _, t in ipairs(list) do
    if t.id == user.here then return t end
  end
  for _, t in ipairs(list) do
    if t.id == HERE_FALLBACK then return t end
  end
  return list[1]
end

---------------------------------------------------------------- launch -----

local function ps_quote(s)
  return "'" .. s:gsub("'", "''") .. "'"
end

local function win_arg(a)
  if a:find('[%s"]') then return '"' .. a:gsub('"', '\\"') .. '"' end
  return a
end

-- Windows: a child of WezTerm cannot be elevated, so start a new elevated
-- WezTerm through PowerShell. Windows shows the UAC prompt.
local function spawn_elevated_windows(args)
  local gui = wezterm.executable_dir .. '\\wezterm-gui.exe'
  local list = { 'start', '--' }
  for _, a in ipairs(args) do list[#list + 1] = win_arg(a) end
  local quoted = {}
  for i, a in ipairs(list) do quoted[i] = ps_quote(a) end
  local cmd = string.format('Start-Process -FilePath %s -ArgumentList @(%s) -Verb RunAs',
    ps_quote(gui), table.concat(quoted, ','))
  wezterm.background_child_process {
    'powershell.exe', '-NoProfile', '-WindowStyle', 'Hidden', '-Command', cmd,
  }
end

local function launch(window, pane, terminal, elevated)
  local args = terminal.args
  if elevated then
    if IS_WINDOWS then
      spawn_elevated_windows(args)
      return
    end
    local with_sudo = { 'sudo' }
    for _, a in ipairs(args) do with_sudo[#with_sudo + 1] = a end
    args = with_sudo
  end
  window:perform_action(act.SpawnCommandInNewWindow { args = args }, pane)
end

---------------------------------------------------------------- menus ------

local ADMIN_WORD = IS_WINDOWS and 'as administrator' or 'with sudo'

local function admin_tag(t)
  if not t.admin then return '' end
  return IS_WINDOWS and '  [admin]' or '  [sudo]'
end

local function find(list, id)
  for _, t in ipairs(list) do
    if t.id == id then return t end
  end
end

local function pick_terminal(window, pane, title, only_user, on_pick)
  local list = all_terminals()
  local choices = {}
  for _, t in ipairs(list) do
    if not only_user or t.user then
      choices[#choices + 1] = { id = t.id, label = t.label .. admin_tag(t) }
    end
  end
  if #choices == 0 then
    window:toast_notification('WezTerm', 'No terminals to choose from.', nil, 3000)
    return
  end
  window:perform_action(act.InputSelector {
    title = title,
    choices = choices,
    fuzzy = true,
    action = wezterm.action_callback(function(w, p, id)
      if id then on_pick(w, p, id) end
    end),
  }, pane)
end

local function slug(s)
  return (s:lower():gsub('[^%w]+', '-'):gsub('^-+', ''):gsub('-+$', ''))
end

local function add_terminal(window, pane)
  window:perform_action(act.PromptInputLine {
    description = 'New terminal: name',
    action = wezterm.action_callback(function(w1, p1, label)
      if not label or label == '' then return end
      w1:perform_action(act.PromptInputLine {
        description = 'Launch command (for example: wsl.exe -d Ubuntu --cd ~)',
        action = wezterm.action_callback(function(w2, p2, line)
          if not line or line == '' then return end
          local args = wezterm.shell_split(line)
          if #args == 0 then return end
          w2:perform_action(act.InputSelector {
            title = 'Run "' .. label .. '" ' .. ADMIN_WORD .. '?',
            choices = { { id = 'no', label = 'No' }, { id = 'yes', label = 'Yes, ' .. ADMIN_WORD } },
            action = wezterm.action_callback(function(w3, p3, answer)
              if not answer then return end
              local user = load_user()
              user.terminals[#user.terminals + 1] = {
                id = slug(label) .. '-' .. os.time(),
                label = label,
                args = args,
                os = OS,
                admin = answer == 'yes',
              }
              if save_user(user) then
                w3:toast_notification('WezTerm', 'Added terminal: ' .. label, nil, 3000)
              end
            end),
          }, p2)
        end),
      }, p1)
    end),
  }, pane)
end

local function open_launcher(window, pane)
  local default, list = default_terminal()
  if not default then
    window:toast_notification('WezTerm', 'No terminal is defined for this OS.', nil, 4000)
    return
  end

  local choices = {
    { id = 'run:' .. default.id, label = '★ ' .. default.label .. admin_tag(default) .. '   (default)' },
    { id = 'admin:' .. default.id, label = '★ ' .. default.label .. '   ' .. ADMIN_WORD },
  }
  for _, t in ipairs(list) do
    if t.id ~= default.id then
      choices[#choices + 1] = { id = 'run:' .. t.id, label = t.label .. admin_tag(t) }
    end
  end
  choices[#choices + 1] = { id = 'set-default', label = '⚙ Set default terminal…' }
  choices[#choices + 1] = { id = 'set-here', label = '⚙ Set "open here" terminal (Explorer, VS Code)…' }
  choices[#choices + 1] = { id = 'add', label = '＋ Add terminal…' }
  choices[#choices + 1] = { id = 'remove', label = '－ Remove a terminal…' }

  window:perform_action(act.InputSelector {
    title = 'Terminals',
    choices = choices,
    fuzzy = true,
    action = wezterm.action_callback(function(w, p, id)
      if not id then return end
      if id == 'add' then return add_terminal(w, p) end
      if id == 'set-default' then
        return pick_terminal(w, p, 'Default terminal', false, function(w2, _, tid)
          local user = load_user()
          user.default = tid
          if save_user(user) then
            w2:toast_notification('WezTerm', 'Default terminal saved. New windows use it.', nil, 3000)
          end
        end)
      end
      if id == 'set-here' then
        return pick_terminal(w, p, 'Terminal for "open here" (Explorer menu, VS Code)', false, function(w2, _, tid)
          local user = load_user()
          user.here = tid
          if save_user(user) then
            w2:toast_notification('WezTerm', '"Open here" terminal saved.', nil, 3000)
          end
        end)
      end
      if id == 'remove' then
        return pick_terminal(w, p, 'Remove terminal', true, function(w2, _, tid)
          local user = load_user()
          local kept = {}
          for _, t in ipairs(user.terminals) do
            if t.id ~= tid then kept[#kept + 1] = t end
          end
          user.terminals = kept
          if user.default == tid then user.default = nil end
          if user.here == tid then user.here = nil end
          save_user(user)
        end)
      end
      local kind, tid = id:match('^(%a+):(.+)$')
      local terminal = find(all_terminals(), tid)
      if not terminal then return end
      if kind == 'admin' then
        launch(w, p, terminal, true)
      else
        launch(w, p, terminal, terminal.admin)
      end
    end),
  }, pane)
end

---------------------------------------------------------------- config -----

function module.apply_config(config)
  local default = default_terminal()
  if default then config.default_prog = default.args end

  -- re-read the default when the selector saves a new one
  wezterm.add_to_config_reload_watch_list(STATE_FILE)

  config.keys = config.keys or {}
  config.keys[#config.keys + 1] = {
    key = LAUNCHER_KEY.key,
    mods = LAUNCHER_KEY.mods,
    action = wezterm.action_callback(open_launcher),
  }
end

-- Called by wezterm-here.lua: same config, but the "here" terminal.
function module.apply_here(config)
  local t = here_terminal()
  if t then config.default_prog = t.args end
end

return module
