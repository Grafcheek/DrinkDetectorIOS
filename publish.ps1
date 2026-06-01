# Публикация DrinkDetectorIOS на GitHub (один раз после: gh auth login)
$ErrorActionPreference = "Stop"
$G = "D:\Programs\Git\cmd\git.exe"
$gh = "C:\Program Files\GitHub CLI\gh.exe"
$ROOT = $PSScriptRoot

Set-Location $ROOT

& $gh auth status
if ($LASTEXITCODE -ne 0) {
    Write-Host "Сначала войдите: gh auth login" -ForegroundColor Yellow
    & $gh auth login
}

& $gh repo create DrinkDetectorIOS `
    --public `
    --description "iOS: real-time drink detection from camera (Vision + AVFoundation), TMM homework variant 30" `
    --source . `
    --remote origin `
    --push

& $G push -u origin homework/tmm-26

Write-Host ""
Write-Host "Готово:" -ForegroundColor Green
Write-Host "  https://github.com/Grafcheek/DrinkDetectorIOS"
Write-Host "  main — основная ветка"
Write-Host "  homework/tmm-26 — ветка для сдачи ДЗ"
