<#
language: PowerShell, file: MOUSEKEY_pro_bypass.ps1, target: Windows 11, MouseKey 2.2.6.0 MSIX
usage: powershell -NoProfile -ExecutionPolicy Bypass -File .\MOUSEKEY_pro_bypass.ps1
       powershell -NoProfile -ExecutionPolicy Bypass -File .\MOUSEKEY_pro_bypass.ps1 -Restore
#>
[CmdletBinding()]
param([switch]$Restore)

$ErrorActionPreference = 'Stop'

$packageFamily = 'Vaelor.MouseKey_enpfv2hfwxmd4'
$profilePath = Join-Path $env:LOCALAPPDATA "Packages\$packageFamily\RoamingState\MouseKey\profiles.json"
$backupDir = Join-Path $PSScriptRoot 'backups\MouseKey'
$appId = "shell:AppsFolder\$packageFamily!App"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

function Stop-MouseKey {
    $proc = Get-Process -Name MouseKey -ErrorAction SilentlyContinue
    if (-not $proc) { return }
    $null = $proc.CloseMainWindow()
    if (-not $proc.WaitForExit(5000)) {
        $proc | Stop-Process -Force
        $null = $proc.WaitForExit(5000)
    }
}

function Start-MouseKey {
    Start-Process explorer.exe -ArgumentList $appId
    $deadline = (Get-Date).AddSeconds(12)
    do {
        Start-Sleep -Milliseconds 400
        $proc = Get-Process -Name MouseKey -ErrorAction SilentlyContinue
    } while (-not $proc -and (Get-Date) -lt $deadline)
    if (-not $proc) { throw 'MouseKey did not start.' }
}

function Set-JsonScalar {
    param(
        [Parameter(Mandatory)][string]$Text,
        [Parameter(Mandatory)][string]$Key,
        [Parameter(Mandatory)][string]$Value
    )
    $pattern = '(?m)^(\s*"{0}"\s*:\s*)(?:"[^"]*"|true|false|-?\d+(?:\.\d+)?)(?=\s*,?\s*$)' -f [regex]::Escape($Key)
    if (-not [regex]::IsMatch($Text, $pattern)) { throw "JSON key not found: $Key" }
    return [regex]::Replace($Text, $pattern, [System.Text.RegularExpressions.MatchEvaluator]{
        param($match)
        return $match.Groups[1].Value + $Value
    })
}

function Get-JsonScalar {
    param(
        [Parameter(Mandatory)][string]$Text,
        [Parameter(Mandatory)][string]$Key
    )
    $match = [regex]::Match($Text, '"{0}"\s*:\s*("[^"]*"|true|false|-?\d+(?:\.\d+)?)' -f [regex]::Escape($Key))
    if (-not $match.Success) { return '<missing>' }
    return $match.Groups[1].Value
}

if (-not (Test-Path -LiteralPath $profilePath)) { throw "Profile file not found: $profilePath" }
New-Item -ItemType Directory -Force -Path $backupDir | Out-Null

if ($Restore) {
    $latest = Get-ChildItem -LiteralPath $backupDir -Filter 'profiles.*.json' -File -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if (-not $latest) { throw "No backup found in $backupDir" }
    Stop-MouseKey
    Copy-Item -LiteralPath $latest.FullName -Destination $profilePath -Force
    Start-MouseKey
    "restored=$($latest.FullName)"
    return
}

$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$backup = Join-Path $backupDir "profiles.$stamp.json"
Copy-Item -LiteralPath $profilePath -Destination $backup -Force

Stop-MouseKey
$raw = Get-Content -LiteralPath $profilePath -Raw
$raw = Set-JsonScalar -Text $raw -Key 'ProUnlocked' -Value 'true'
$raw = Set-JsonScalar -Text $raw -Key 'StorePurchased' -Value 'true'
$raw = Set-JsonScalar -Text $raw -Key 'ConfigSchemaVersion' -Value '"s2p"'
[System.IO.File]::WriteAllText($profilePath, $raw, $utf8NoBom)
Start-MouseKey

"backup=$backup"
"profile=$profilePath"
$final = Get-Content -LiteralPath $profilePath -Raw
foreach ($key in 'ProUnlocked', 'StorePurchased', 'ConfigSchemaVersion') {
    $value = Get-JsonScalar -Text $final -Key $key
    "$key=$value"
}
