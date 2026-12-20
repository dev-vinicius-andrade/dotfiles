<#
.SYNOPSIS
  Installs a Nerd Font (the "Mono" family) for the current user, no admin needed.

.DESCRIPTION
  Downloads <Name>.zip from the official ryanoasis/nerd-fonts release, checks it
  against the release's SHA-256.txt, copies the "<Name>NerdFontMono-*.ttf" files to
  %LOCALAPPDATA%\Microsoft\Windows\Fonts, registers them under HKCU and tells
  running programs about them. Does nothing when the font is already installed.
  Restart WezTerm afterwards.

  Called by wezterm/lua/fonts.lua when WezTerm finds the font missing.
#>
[CmdletBinding()]
param(
    [string]$Name = 'JetBrainsMono',
    [string]$Version = 'latest',          # or a tag such as v3.5.1
    [string]$DestDir = (Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts'),
    [switch]$NoRegister,                  # copy only (used by tests)
    [switch]$Force
)
$ErrorActionPreference = 'Stop'

$probe = "${Name}NerdFontMono-Regular.ttf"
$installed = (Test-Path (Join-Path $DestDir $probe)) -or (Test-Path (Join-Path $env:WINDIR "Fonts\$probe"))
if ($installed -and -not $Force) { Write-Host "$Name Nerd Font already installed."; return }

$base = if ($Version -eq 'latest') { 'https://github.com/ryanoasis/nerd-fonts/releases/latest/download' }
        else { "https://github.com/ryanoasis/nerd-fonts/releases/download/$Version" }
$tmp = Join-Path ([IO.Path]::GetTempPath()) ("nerdfont-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory $tmp | Out-Null
try {
    $ProgressPreference = 'SilentlyContinue'   # Invoke-WebRequest is much faster without the bar
    $zip = Join-Path $tmp "$Name.zip"
    Write-Host "Downloading $base/$Name.zip"
    Invoke-WebRequest "$base/$Name.zip" -OutFile $zip -UseBasicParsing

    $sums = (Invoke-WebRequest "$base/SHA-256.txt" -UseBasicParsing).Content
    if ($sums -is [byte[]]) { $sums = [Text.Encoding]::UTF8.GetString($sums) }   # served as octet-stream
    $line = $sums -split "`r?`n" | Where-Object { $_ -match "^([0-9a-fA-F]{64})\s+\*?$([regex]::Escape($Name))\.zip\s*$" } | Select-Object -First 1
    if (-not $line) { throw "SHA-256.txt has no entry for $Name.zip" }
    $expected = ($line -split '\s+')[0]
    $actual = (Get-FileHash $zip -Algorithm SHA256).Hash
    if ($actual -ne $expected.ToUpper()) { throw "checksum mismatch for $Name.zip (expected $expected, got $actual)" }

    $extract = Join-Path $tmp 'x'
    Expand-Archive $zip -DestinationPath $extract
    $files = Get-ChildItem $extract -Filter "${Name}NerdFontMono-*.ttf"
    if (-not $files) { throw "no ${Name}NerdFontMono-*.ttf in the archive" }

    New-Item -ItemType Directory $DestDir -Force | Out-Null
    if (-not $NoRegister) {
        Add-Type -Namespace Fonts -Name Native -MemberDefinition @'
[DllImport("gdi32.dll", CharSet = CharSet.Unicode)] public static extern int AddFontResource(string file);
[DllImport("user32.dll")] public static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint msg, IntPtr w, IntPtr l, uint flags, uint timeout, out IntPtr result);
'@
        $reg = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts'
    }
    foreach ($f in $files) {
        $target = Join-Path $DestDir $f.Name
        Copy-Item $f.FullName $target -Force
        if (-not $NoRegister) {
            New-ItemProperty -Path $reg -Name "$($f.BaseName) (TrueType)" -Value $target -PropertyType String -Force | Out-Null
            [void][Fonts.Native]::AddFontResource($target)
        }
    }
    if (-not $NoRegister) {
        $r = [IntPtr]::Zero
        [void][Fonts.Native]::SendMessageTimeout([IntPtr]0xffff, 0x1D, [IntPtr]::Zero, [IntPtr]::Zero, 2, 2000, [ref]$r)  # WM_FONTCHANGE
    }
    Write-Host "Installed $($files.Count) font files to $DestDir. Restart WezTerm."
}
finally {
    Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
