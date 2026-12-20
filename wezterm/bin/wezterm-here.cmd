@echo off
rem Open WezTerm in the current folder with the "open here" terminal.
rem VS Code: "terminal.external.windowsExec" points at this file.
set "WEZTERM_GUI=%ProgramFiles%\WezTerm\wezterm-gui.exe"
start "" "%WEZTERM_GUI%" --config-file "%~dp0..\wezterm-here.lua" start --cwd "%CD%\."
