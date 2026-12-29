param(
  [Parameter(Mandatory=$true)]
  [string]$RenderApiUrl
)

$ErrorActionPreference = "Stop"
$cleanUrl = $RenderApiUrl.TrimEnd('/')
if (-not $cleanUrl.EndsWith('/api/v1')) {
  $cleanUrl = "$cleanUrl/api/v1"
}

Write-Host "Building VOTEX Production Android Release APK..." -ForegroundColor Cyan
Write-Host "Production Backend API URL: $cleanUrl" -ForegroundColor Green

$env:NO_PROXY = "127.0.0.1,localhost"
$env:HTTP_PROXY = ""
$env:HTTPS_PROXY = ""
$env:JAVA_HOME = "C:\Users\premier\AppData\Local\Android\jdk17\jdk-17.0.21.0.2+1"
$env:ANDROID_HOME = "C:\Users\premier\AppData\Local\Android\Sdk"

Set-Location "$PSScriptRoot\..\mobile"
C:\SC\flutter\bin\flutter.bat build apk --release --no-pub --dart-define="VOTEX_API_BASE_URL=$cleanUrl"
Copy-Item "build\app\outputs\flutter-apk\app-release.apk" "..\VOTEX-Android.apk" -Force

$apk = Get-Item "..\VOTEX-Android.apk"
Write-Host "SUCCESS! Built $($apk.FullName) ($([math]::Round($apk.Length/1MB,2)) MB)" -ForegroundColor Green
