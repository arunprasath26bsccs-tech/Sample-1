$ErrorActionPreference = 'Stop'

$tools = 'C:\Users\Welcome\AppData\Local\Temp\opencode\tools'
$flutterBin = Join-Path $tools 'flutter\bin'
$flutter = Join-Path $flutterBin 'flutter.bat'
$sdk = Join-Path $tools 'android-sdk'
$backup = 'C:\Users\Welcome\AppData\Local\Temp\opencode\curiocam-scaffold-backup'

if (-not (Test-Path -LiteralPath $flutter)) {
  throw "Flutter not found at $flutter"
}
$jdkRoot = Join-Path $tools 'jdk'
$jdkDir = Get-ChildItem -LiteralPath $jdkRoot -Directory |
  Where-Object { $_.Name -like 'jdk-*' } |
  Select-Object -First 1
if ($null -eq $jdkDir) {
  throw "JDK 17 not found under $jdkRoot"
}

$env:JAVA_HOME = $jdkDir.FullName
$env:ANDROID_HOME = $sdk
$env:ANDROID_SDK_ROOT = $sdk
$env:PATH = "$($jdkDir.FullName)\bin;$flutterBin;$env:PATH"

Set-Location -LiteralPath $PSScriptRoot

Write-Output 'STEP: flutter create'
& $flutter create . --project-name curiocam --org com.example --platforms=android
if ($LASTEXITCODE -ne 0) { throw "flutter create failed: $LASTEXITCODE" }

Write-Output 'STEP: restore scaffold files'
Copy-Item -LiteralPath (Join-Path $backup 'main.dart') -Destination 'lib\main.dart' -Force
Copy-Item -LiteralPath (Join-Path $backup 'pubspec.yaml') -Destination 'pubspec.yaml' -Force
Copy-Item -LiteralPath (Join-Path $backup 'smoke_test.dart') -Destination 'test\smoke_test.dart' -Force

Write-Output 'STEP: configure Android project'
$manifest = 'android\app\src\main\AndroidManifest.xml'
if (Test-Path -LiteralPath $manifest) {
  $content = Get-Content -LiteralPath $manifest -Raw
  $content = $content -replace 'android:label="[^"]*"', 'android:label="CurioCam"'
  Set-Content -LiteralPath $manifest -Value $content -NoNewline
}
Get-ChildItem -LiteralPath 'android\app' -Filter 'build.gradle*' -File | ForEach-Object {
  $content = Get-Content -LiteralPath $_.FullName -Raw
  $content = $content -replace 'minSdkVersion\s+\d+', 'minSdkVersion 24'
  $content = $content -replace 'minSdk\s*=\s*\d+', 'minSdk = 24'
  Set-Content -LiteralPath $_.FullName -Value $content -NoNewline
}

Write-Output 'STEP: flutter pub get'
& $flutter pub get
if ($LASTEXITCODE -ne 0) { throw "flutter pub get failed: $LASTEXITCODE" }

Write-Output 'STEP: flutter analyze'
& $flutter analyze
if ($LASTEXITCODE -ne 0) { throw "flutter analyze failed: $LASTEXITCODE" }

Write-Output 'STEP: flutter test'
& $flutter test
if ($LASTEXITCODE -ne 0) { throw "flutter test failed: $LASTEXITCODE" }

Write-Output 'STEP: flutter build apk --release'
& $flutter build apk --release
if ($LASTEXITCODE -ne 0) { throw "flutter build apk failed: $LASTEXITCODE" }

$apkSource = 'build\app\outputs\flutter-apk\app-release.apk'
if (-not (Test-Path -LiteralPath $apkSource)) {
  throw "Expected APK was not produced at $apkSource"
}
$apkTarget = '..\apk\CurioCam.apk'
Copy-Item -LiteralPath $apkSource -Destination $apkTarget -Force

$item = Get-Item -LiteralPath $apkTarget
"APK=$($item.FullName)"
"LENGTH=$($item.Length)"
"SHA256=$((Get-FileHash -LiteralPath $apkTarget -Algorithm SHA256).Hash)"
