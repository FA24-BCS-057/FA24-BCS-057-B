param(
  [Parameter(Mandatory=$true)]
  [string]$RenderApiUrl
)

$ErrorActionPreference = "Stop"
$cleanUrl = $RenderApiUrl.TrimEnd('/')
if (-not $cleanUrl.EndsWith('/api/v1')) {
  $cleanUrl = "$cleanUrl/api/v1"
}

Write-Host "Building VOTEX Production Flutter Web Bundle for Vercel..." -ForegroundColor Cyan
Write-Host "Production Backend API URL: $cleanUrl" -ForegroundColor Green

$env:NO_PROXY = "127.0.0.1,localhost"
$env:HTTP_PROXY = ""
$env:HTTPS_PROXY = ""

Set-Location "$PSScriptRoot\..\mobile"
C:\SC\flutter\bin\flutter.bat build web --release --no-pub --dart-define="VOTEX_API_BASE_URL=$cleanUrl"

# Copy SPA rewrite config directly into build/web for drag-and-drop or GitHub Vercel deploys
Copy-Item "$PSScriptRoot\..\vercel.json" "$PSScriptRoot\..\mobile\build\web\vercel.json" -Force
Write-Host "SUCCESS! Ready to deploy mobile\build\web to Vercel." -ForegroundColor Green
