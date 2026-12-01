param(
    [Parameter(Mandatory = $true)][string]$GodotPath,
    [switch]$Benchmark
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$previousAppData = $env:APPDATA
$previousLocalAppData = $env:LOCALAPPDATA
Push-Location -LiteralPath $projectRoot
try {
    & ./tools/run_checks.ps1 -GodotPath $GodotPath
    $env:APPDATA = Join-Path $projectRoot '.local/appdata'
    $env:LOCALAPPDATA = Join-Path $projectRoot '.local/localappdata'
    function Invoke-ArmyRunner([string]$Script, [string]$LogName) {
        $output = @(& $GodotPath --headless --path $projectRoot --log-file ".local/$LogName.log" --script $Script 2>&1)
        $exitCode = $LASTEXITCODE
        $output | ForEach-Object { Write-Host $_ }
        if ($exitCode -ne 0 -or ($output -match 'SCRIPT ERROR:|ERROR:')) {
            throw "Army runner failed: $Script (exit $exitCode)"
        }
        if ($LogName -eq 'army_tests' -and -not ($output -match 'ARMY_COMBAT: \d+ checks, 0 failures')) {
            throw 'Army tests did not report success.'
        }
    }
    Invoke-ArmyRunner 'res://tests/army_combat/test_runner.gd' 'army_tests'
    if ($Benchmark) { Invoke-ArmyRunner 'res://tests/army_combat/benchmark.gd' 'army_benchmark' }
    git diff --check
    if ($LASTEXITCODE -ne 0) { throw 'git diff --check failed' }
    Write-Host 'Army & Combat checks passed.'
}
finally {
    $env:APPDATA = $previousAppData
    $env:LOCALAPPDATA = $previousLocalAppData
    Pop-Location
}
