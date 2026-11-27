<#
language: PowerShell, file: verify_state.ps1, target: Windows 11, MouseKey 2.2.6.0 MSIX
usage: powershell -NoProfile -ExecutionPolicy Bypass -File .\verify_state.ps1
#>
[CmdletBinding()]
param([string]$PackageFamily = 'Vaelor.MouseKey_enpfv2hfwxmd4')

$ErrorActionPreference = 'Stop'
$profilePath = Join-Path $env:LOCALAPPDATA "Packages\$PackageFamily\RoamingState\MouseKey\profiles.json"

if (-not (Test-Path -LiteralPath $profilePath)) { throw "Profile file not found: $profilePath" }
$raw = Get-Content -LiteralPath $profilePath -Raw

function Get-JsonScalar {
    param([string]$Text, [string]$Key)
    $match = [regex]::Match($Text, '"{0}"\s*:\s*("[^"]*"|true|false|-?\d+(?:\.\d+)?)' -f [regex]::Escape($Key))
    if (-not $match.Success) { return '<missing>' }
    return $match.Groups[1].Value
}

$expected = @{
    ProUnlocked        = 'true'
    StorePurchased     = 'true'
    ConfigSchemaVersion = '"s2p"'
}

$failed = $false
foreach ($key in 'ProUnlocked', 'StorePurchased', 'ConfigSchemaVersion') {
    $value = Get-JsonScalar -Text $raw -Key $key
    "$key=$value"
    if ($value -ne $expected[$key]) { $failed = $true }
}

Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes

$appId = "shell:AppsFolder\$PackageFamily!App"

function Wait-MouseKeyWindow {
    param([int]$ProcessId, [int]$Seconds = 10)
    $root = [System.Windows.Automation.AutomationElement]::RootElement
    $condition = New-Object System.Windows.Automation.PropertyCondition(
        [System.Windows.Automation.AutomationElement]::ProcessIdProperty, $ProcessId)
    $deadline = (Get-Date).AddSeconds($Seconds)
    do {
        Start-Sleep -Milliseconds 400
        $window = $root.FindFirst([System.Windows.Automation.TreeScope]::Children, $condition)
    } while (-not $window -and (Get-Date) -lt $deadline)
    return $window
}

$proc = Get-Process -Name MouseKey -ErrorAction SilentlyContinue
if (-not $proc) { Start-Process explorer.exe -ArgumentList $appId; Start-Sleep -Milliseconds 800 }
$proc = Get-Process -Name MouseKey -ErrorAction SilentlyContinue

if (-not $proc) {
    'mousekey=not-running'
    $failed = $true
} else {
    $window = Wait-MouseKeyWindow -ProcessId $proc.Id
    if (-not $window) {
        Start-Process explorer.exe -ArgumentList $appId
        $window = Wait-MouseKeyWindow -ProcessId $proc.Id
    }

    if (-not $window) {
        'mousekey-window=missing'
        $failed = $true
    } else {
        $all = $window.FindAll(
            [System.Windows.Automation.TreeScope]::Descendants,
            [System.Windows.Automation.Condition]::TrueCondition)
        $slots = @()
        foreach ($element in $all) {
            if ($element.Current.ControlType.ProgrammaticName -eq 'ControlType.ComboBox' -and
                $element.Current.AutomationId -like '*MouseKeyCombo') {
                $slots += $element.Current.AutomationId
            }
        }
        "slots=$($slots -join ',')"
        if ($slots.Count -lt 3) { $failed = $true }
    }
}

if ($failed) { 'verification=fail'; exit 1 }
'verification=pass'
