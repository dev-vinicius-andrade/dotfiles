# Create or update one envmgr profile per context listed in ~/.envmgr-contexts.
#
#   profiles.ps1 [-DryRun] [-File <path>]
#
# Each line of the file is: name|gcloud-config|credentials-path|kubeconfig-path
# (see contexts.example). The script checks the whole file before it changes
# anything, and it never deletes a profile or a variable.
# It has to stay compatible with Windows PowerShell 5.1.
[CmdletBinding()]
param(
    [string]$File = (Join-Path $HOME '.envmgr-contexts'),
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'

function Stop-WithMessage {
    param([string]$Message)
    [Console]::Error.WriteLine("profiles.ps1: $Message")
    exit 1
}

# Expand a leading ~/ and require the result to be an absolute path to a file.
# Nothing else is expanded: the file's content is never evaluated.
function Resolve-ContextFile {
    param([string]$Path, [string]$What, [string]$Where)
    if ($Path -match '^~[\\/]') {
        $Path = Join-Path $HOME $Path.Substring(2)
    }
    if ($Path -notmatch '^([A-Za-z]:[\\/]|\\\\|/)') {
        Stop-WithMessage "${Where}: the $What path must be absolute or start with ~/"
    }
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        Stop-WithMessage "${Where}: the $What file does not exist: $Path"
    }
    return (Get-Item -LiteralPath $Path -Force).FullName
}

if (-not (Test-Path -LiteralPath $File -PathType Leaf)) {
    Stop-WithMessage "no contexts file at $File (copy contexts.example there and edit it)"
}

$contexts = New-Object System.Collections.ArrayList
$seen = @{}
$number = 0

foreach ($raw in @(Get-Content -LiteralPath $File -Encoding UTF8)) {
    $number++
    $line = $raw.Trim()
    if (-not $line -or $line.StartsWith('#')) { continue }
    $where = "$File line $number"

    $fields = @($line.Split('|') | ForEach-Object { $_.Trim() })
    if ($fields.Count -ne 4) {
        Stop-WithMessage "${where}: expected 4 fields: name|gcloud-config|credentials-path|kubeconfig-path"
    }
    if (@($fields | Where-Object { -not $_ }).Count -gt 0) {
        Stop-WithMessage "${where}: a field is empty; every context sets all three variables"
    }
    $name, $config, $credential, $kubeconfig = $fields

    if ($name -cnotmatch '^[A-Za-z0-9][A-Za-z0-9_.-]{0,63}\z') {
        Stop-WithMessage "${where}: not a valid profile name: $name"
    }
    if ($config -cnotmatch '^[a-z][-a-z0-9]*\z') {
        Stop-WithMessage "${where}: not a valid gcloud configuration name: $config"
    }
    # Hashtable keys ignore case, like profile files on Windows and macOS.
    if ($seen.ContainsKey($name)) {
        Stop-WithMessage "${where}: the context $name is listed twice"
    }
    $seen[$name] = $true

    [void]$contexts.Add([pscustomobject]@{
            Name      = $name
            Variables = [ordered]@{
                CLOUDSDK_ACTIVE_CONFIG_NAME    = $config
                GOOGLE_APPLICATION_CREDENTIALS = Resolve-ContextFile $credential 'credentials' $where
                KUBECONFIG                     = Resolve-ContextFile $kubeconfig 'kubeconfig' $where
            }
        })
}

if ($contexts.Count -eq 0) { Stop-WithMessage "no contexts in $File" }

if (-not $DryRun -and -not (Get-Command envmgr -ErrorAction SilentlyContinue)) {
    Stop-WithMessage 'envmgr is not on PATH'
}

foreach ($context in $contexts) {
    foreach ($variable in $context.Variables.Keys) {
        $value = $context.Variables[$variable]
        if ($DryRun) {
            "envmgr set $($context.Name) $variable '$($value.Replace("'", "''"))'"
            continue
        }
        envmgr set $context.Name $variable $value
        if ($LASTEXITCODE -ne 0) {
            Stop-WithMessage "envmgr set failed for $variable in profile $($context.Name)"
        }
    }
}
