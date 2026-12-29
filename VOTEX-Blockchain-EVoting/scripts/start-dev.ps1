# VOTEX One-Click Local Development & Verification Script
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot

Write-Host "=== 1. Running Smart Contract Tests ===" -ForegroundColor Cyan
Push-Location (Join-Path $root "contracts")
npx.cmd hardhat test
Pop-Location

Write-Host "`n=== 2. Running Backend Build & Security Tests ===" -ForegroundColor Cyan
Push-Location (Join-Path $root "backend")
npm.cmd run build
npm.cmd test
Pop-Location

Write-Host "`n=== 3. Running Flutter Unit & Responsive Widget Tests ===" -ForegroundColor Cyan
Push-Location (Join-Path $root "mobile")
$env:NO_PROXY = "127.0.0.1,localhost"
flutter test --no-pub
Pop-Location

Write-Host "`nAll VOTEX verification suites passed!" -ForegroundColor Green
