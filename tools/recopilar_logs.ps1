$ErrorActionPreference = "Stop"

$logDirectory = Join-Path $env:APPDATA "Godot\app_userdata\Jurassic Survival\logs"
if (-not (Test-Path -LiteralPath $logDirectory -PathType Container)) {
    Write-Host "No se encontró la carpeta de registros:" -ForegroundColor Yellow
    Write-Host $logDirectory
    Write-Host "Abre el proyecto una vez y pulsa F11 dentro del juego para crearla."
    exit 1
}

$logFiles = @(Get-ChildItem -LiteralPath $logDirectory -File -Filter "*.log")
if ($logFiles.Count -eq 0) {
    Write-Host "La carpeta existe, pero todavía no contiene archivos .log." -ForegroundColor Yellow
    exit 1
}

$desktop = [Environment]::GetFolderPath("Desktop")
$stamp = Get-Date -Format "yyyyMMdd_HHmmss"
$archive = Join-Path $desktop "JurassicSurvival_logs_$stamp.zip"
Compress-Archive -LiteralPath $logFiles.FullName -DestinationPath $archive -CompressionLevel Optimal
Write-Host "Registros recopilados:" -ForegroundColor Green
Write-Host $archive
