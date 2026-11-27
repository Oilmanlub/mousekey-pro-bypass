<#
language: PowerShell, file: sync_mapping_text.ps1, target: MouseKey 2.2.6.0
usage: powershell -NoProfile -ExecutionPolicy Bypass -File .\sync_mapping_text.ps1
#>
$ErrorActionPreference = 'Stop'
$package = 'Vaelor.MouseKey_enpfv2hfwxmd4'
$path = Join-Path $env:LOCALAPPDATA "Packages\$package\RoamingState\MouseKey\profiles.json"

$proc = Get-Process -Name MouseKey -ErrorAction SilentlyContinue
if ($proc) {
    $null = $proc.CloseMainWindow()
    if (-not $proc.WaitForExit(5000)) { $proc | Stop-Process -Force; $null = $proc.WaitForExit(5000) }
}

Copy-Item -LiteralPath $path -Destination "$path.bak" -Force
$root = Get-Content -LiteralPath $path -Raw | ConvertFrom-Json
$changed = 0

# ponytail: text actions only; add other action shapes when they actually drift.
foreach ($profile in $root.Profiles) {
    foreach ($hotkey in @($profile.CustomHotKeys)) {
        if ($hotkey.ActionJson -match '"\$type"\s*:\s*"text"') {
            $name = ([string]$hotkey.Display).Trim('"')
            $quoted = ConvertTo-Json -InputObject $name -Compress
            $updated = [regex]::Replace($hotkey.ActionJson, '("Text"\s*:\s*)"[^"]*"', [System.Text.RegularExpressions.MatchEvaluator]{
                param($match)
                $match.Groups[1].Value + $quoted
            })
            if ($updated -ne $hotkey.ActionJson) { $hotkey.ActionJson = $updated; $changed++ }
        }
    }
}

[System.IO.File]::WriteAllText($path, ($root | ConvertTo-Json -Depth 100), (New-Object System.Text.UTF8Encoding($false)))
Start-Process explorer.exe -ArgumentList "shell:AppsFolder\$package!App"
"changed=$changed"
"backup=$path.bak"
