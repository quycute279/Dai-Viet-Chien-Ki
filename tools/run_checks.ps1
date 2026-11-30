param(
    [string]$GodotPath = $env:GODOT_BIN
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
if (-not $GodotPath) {
    $godotCommand = Get-Command godot, godot4 -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($godotCommand) { $GodotPath = $godotCommand.Source }
}
if (-not $GodotPath -or -not (Test-Path -LiteralPath $GodotPath -PathType Leaf)) {
    throw 'Provide -GodotPath with a Godot 4.7.x Stable console executable, or set GODOT_BIN.'
}

Push-Location -LiteralPath $projectRoot
$previousAppData = $env:APPDATA
$previousLocalAppData = $env:LOCALAPPDATA
try {
    New-Item -ItemType Directory -Path '.local' -Force | Out-Null
    Set-Content -LiteralPath '.local/.gdignore' -Value ''
    # Keep editor preferences and user data in this checkout during automated checks.
    $env:APPDATA = Join-Path $projectRoot '.local/appdata'
    $env:LOCALAPPDATA = Join-Path $projectRoot '.local/localappdata'
    New-Item -ItemType Directory -Path $env:APPDATA, $env:LOCALAPPDATA -Force | Out-Null
    function Invoke-GodotCheck([string]$Name, [string[]]$GodotArguments) {
        $logPath = Join-Path $projectRoot ".local/$Name.log"
        $output = @(& $GodotPath --headless --path $projectRoot --log-file $logPath @GodotArguments 2>&1)
        $exitCode = $LASTEXITCODE
        $output | ForEach-Object { Write-Host $_ }
        # Godot can return 0 after script parse/runtime errors. Inspect output too.
        if ($exitCode -ne 0 -or ($output -match 'SCRIPT ERROR:|ERROR:')) {
            throw "$Name failed (exit $exitCode). See $logPath"
        }
        if ($Name -eq 'foundation_tests' -and -not ($output -match 'FOUNDATION: \d+ checks, 0 failures')) {
            throw 'The foundation runner did not report a successful result.'
        }
    }
    Invoke-GodotCheck -Name 'editor_import' -GodotArguments @('--editor', '--import')
    Invoke-GodotCheck -Name 'foundation_tests' -GodotArguments @('--script', 'res://tests/foundation/test_runner.gd')
    $scenePaths = @(
        'res://scenes/bootstrap/main.tscn',
        'res://tests/army_combat/army_combat_sandbox.tscn',
        'res://tests/world_strategy/world_strategy_sandbox.tscn',
        'res://tests/integration/integration_sandbox.tscn'
    )
    for ($index = 0; $index -lt $scenePaths.Count; $index++) {
        Invoke-GodotCheck -Name "scene_$index" -GodotArguments @('--quit-after', '3', $scenePaths[$index])
    }
    git diff --check
    if ($LASTEXITCODE -ne 0) { throw 'git diff --check failed' }
    Write-Host 'All foundation checks passed.'
}
finally {
    $env:APPDATA = $previousAppData
    $env:LOCALAPPDATA = $previousLocalAppData
    Pop-Location
}
