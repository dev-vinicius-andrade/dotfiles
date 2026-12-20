<#
.SYNOPSIS
  Adds "Open in WezTerm" to the Explorer right-click menu of folders, folder
  backgrounds and drives (per user, HKCU only).

.DESCRIPTION
  Starts WezTerm with wezterm/wezterm-here.lua, so it opens the "open here"
  terminal (a plain shell by default, not herdr) in the folder you clicked.
  Choose that terminal with the WezTerm launcher (ctrl+alt+shift+L).

  -Remove deletes the entries again.
#>
[CmdletBinding()]
param(
    [switch]$Remove,
    [string]$WezTerm = "$env:ProgramFiles\WezTerm\wezterm-gui.exe",
    [string]$ConfigDir = "$env:USERPROFILE\.config\wezterm"
)
$ErrorActionPreference = 'Stop'

$bases = 'Directory\shell\OpenInWezTerm', 'Directory\Background\shell\OpenInWezTerm', 'Drive\shell\OpenInWezTerm'

if ($Remove) {
    foreach ($b in $bases) { Remove-Item "HKCU:\Software\Classes\$b" -Recurse -ErrorAction SilentlyContinue }
    Write-Host 'Removed "Open in WezTerm" from the Explorer menu.'
    return
}

$here = Join-Path $ConfigDir 'wezterm-here.lua'
if (-not (Test-Path $WezTerm)) { throw "WezTerm not found at $WezTerm" }
if (-not (Test-Path $here)) { throw "$here not found; copy the wezterm folder of the dotfiles first" }

# %V is the clicked folder; the command line carries the full config path.
$command = "`"$WezTerm`" --config-file `"$here`" start --cwd `"%V`""
foreach ($b in $bases) {
    $key = "HKEY_CURRENT_USER\Software\Classes\$b"
    [Microsoft.Win32.Registry]::SetValue($key, '', 'Open in WezTerm')
    [Microsoft.Win32.Registry]::SetValue($key, 'Icon', "`"$WezTerm`",0")
    [Microsoft.Win32.Registry]::SetValue("$key\command", '', $command)
}
Write-Host "Added 'Open in WezTerm' ($($bases.Count) places). Windows 11: under 'Show more options' (Shift+right-click)."
