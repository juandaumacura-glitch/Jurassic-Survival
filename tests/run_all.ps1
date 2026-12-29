<#
.SYNOPSIS
Importa el proyecto, ejecuta las pruebas y conserva un registro por prueba.
.PARAMETER Godot
Ruta al ejecutable Godot 4.8 de consola, o godot si está en PATH.
#>
param([string]$Godot = "godot")
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$report = Join-Path $root ("test_reports\" + (Get-Date -Format "yyyyMMdd_HHmmss"))
New-Item -ItemType Directory -Path $report -Force | Out-Null
$pattern = "SCRIPT ERROR:|ERROR:|WARNING:|^FALLO"
$failures = @()

function Run-Check([string]$Name, [string]$Command, [string[]]$Arguments) {
    Write-Host "=== $Name ==="
    $oldPreference = $ErrorActionPreference
    try {
        # PowerShell 5.1 empaqueta stderr nativo como ErrorRecord; no detener
        # antes de guardar la salida y comprobar el código de retorno.
        $ErrorActionPreference = "Continue"
        $lines = @(& $Command @Arguments 2>&1)
        $exit = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $oldPreference
    }
    $text = @($lines | ForEach-Object { "$_" })
    $text | Set-Content -LiteralPath (Join-Path $report "$Name.log") -Encoding UTF8
    $text | ForEach-Object { Write-Host $_ }
    $passed = ($null -ne $exit -and $exit -eq 0 -and -not ($text | Select-String -Pattern $pattern))
    $result = if ($passed) { "OK" } else { "FALLO" }
    Add-Content -LiteralPath (Join-Path $report "resumen.txt") -Value "$result : $Name (exit=$exit)"
    return $passed
}

Push-Location $root
try {
    if (-not (Get-Command $Godot -ErrorAction SilentlyContinue)) { throw "No se encuentra Godot: $Godot" }
    if (-not (Get-Command python -ErrorAction SilentlyContinue)) { throw "No se encuentra Python para las pruebas estáticas." }
    if (-not (Run-Check "import" $Godot @("--headless", "--editor", "--import", "--path", ".", "--quit"))) {
        throw "Importación fallida. Revisa import.log."
    }
    if (-not (Run-Check "static" "python" @("tests/test_project.py"))) { $failures += "static" }
    foreach ($test in @("script_validation_test", "diagnostics_test", "runtime_smoke_test", "dinosaur_loading_test", "arm_physics_test", "weapons_test", "dinosaur_test", "ai_test", "locomotion_test", "ecology_test", "equipment_test", "injury_test", "island_test", "swimming_test", "species_ai_test", "lab_test", "audit_regression_test", "audit_stress_test", "survival_vitals_test", "survival_integration_test", "arm_lifecycle_test", "survival_contact_regression_test", "dynamic_ai_test", "dynamic_ecosystem_test", "dynamic_defense_test", "defensive_retaliation_test", "retaliation_gameplay_test", "relations_ai_test", "dev_workbench_test", "core_stability_test", "ai_transition_stability_test", "ai_encounter_recovery_test")) {
        if (-not (Run-Check $test $Godot @("--headless", "--fixed-fps", "60", "--path", ".", "--script", "res://tests/$test.gd"))) {
            $failures += $test
        }
    }
    if ($failures.Count -gt 0) {
        throw ("Pruebas con fallos: " + ($failures -join ", "))
    }
    Write-Host "Todas las pruebas finalizaron correctamente."
} finally {
    Write-Host "Registros: $report"
    Pop-Location
}
