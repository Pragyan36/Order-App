param(
  [Parameter(Mandatory = $true)][string]$AppName,
  [Parameter(Mandatory = $true)][string]$PackageName,
  [Parameter(Mandatory = $true)][string]$CompanyId,
  [Parameter(Mandatory = $true)][string]$CompanyCode,
  [Parameter(Mandatory = $true)][string]$LaunchCode,
  [Parameter(Mandatory = $true)][string]$ApiBaseUrl,
  [Parameter(Mandatory = $true)][string]$SocketUrl,
  [Parameter(Mandatory = $true)][string]$FlutterProjectDir,
  [Parameter(Mandatory = $true)][string]$OutputPath
)

$ErrorActionPreference = "Stop"

Write-Host "Building company APK: $AppName ($PackageName)"

$androidDir = Join-Path $FlutterProjectDir "android"
$propsPath = Join-Path $androidDir "company_build.properties"
$defaultApk = Join-Path $FlutterProjectDir "build\app\outputs\flutter-apk\app-release.apk"

try {
  @"
APP_NAME=$AppName
PACKAGE_NAME=$PackageName
"@ | Set-Content -Path $propsPath -Encoding UTF8

  Push-Location $FlutterProjectDir

  $defines = @(
    "COMPANY_ID=$CompanyId",
    "COMPANY_CODE=$CompanyCode",
    "LAUNCH_CODE=$LaunchCode",
    "APP_NAME=$AppName",
    "API_BASE_URL=$ApiBaseUrl",
    "SOCKET_URL=$SocketUrl"
  )

  $defineArgs = @()
  foreach ($define in $defines) {
    $defineArgs += "--dart-define=$define"
  }

  Write-Host "Running flutter build apk..."
  & flutter build apk --release @defineArgs
  if ($LASTEXITCODE -ne 0) {
    throw "flutter build apk failed with exit code $LASTEXITCODE"
  }

  if (-not (Test-Path $defaultApk)) {
    throw "Expected APK not found at $defaultApk"
  }

  $outputDir = Split-Path $OutputPath -Parent
  if (-not (Test-Path $outputDir)) {
    New-Item -ItemType Directory -Path $outputDir -Force | Out-Null
  }

  Copy-Item -Path $defaultApk -Destination $OutputPath -Force
  Write-Host "APK saved to $OutputPath"
}
finally {
  if (Test-Path $propsPath) {
    Remove-Item $propsPath -Force
  }
  Pop-Location
}
