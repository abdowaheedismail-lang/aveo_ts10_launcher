param(
    [string]$Notes = "Aveo Drive TS10 Launcher update"
)

$ErrorActionPreference = "Stop"
Set-Location "F:\Apps\aveo_ts10_launcher"

# 1. Preflight Check (لو فيه أخطاء مش هيكمل ومش هيغيّر الفيرجن)
Write-Host ">>> [1/5] Running flutter pub get & analyze..." -ForegroundColor Cyan
flutter pub get
flutter analyze
if ($LASTEXITCODE -ne 0) {
    Write-Host "[ABORTED] flutter analyze found issues. Version unchanged." -ForegroundColor Red
    exit 1
}

# 2. قراءة pubspec.yaml وحفظ نسخة احتياطية للـ Rollback
$pubspecPath = "pubspec.yaml"
$originalPubspec = Get-Content $pubspecPath -Raw

if ($originalPubspec -notmatch 'version:\s*(\d+)\.(\d+)\.(\d+)\+(\d+)') {
    Write-Host "[ERROR] Could not parse version in pubspec.yaml" -ForegroundColor Red
    exit 1
}

$major = [int]$matches[1]
$minor = [int]$matches[2]
$patch = [int]$matches[3] + 1
$build = [int]$matches[4] + 1
$newVersion = "$major.$minor.$patch+$build"
$tag = "v$major.$minor.$patch"

Write-Host ">>> [2/5] Bumping version to $newVersion ($tag)..." -ForegroundColor Cyan
$updatedPubspec = $originalPubspec -replace 'version:\s*\d+\.\d+\.\d+\+\d+', "version: $newVersion"
Set-Content $pubspecPath $updatedPubspec -Encoding UTF8

function Restore-Version {
    Write-Host "[ROLLBACK] Restoring original version in pubspec.yaml..." -ForegroundColor Yellow
    Set-Content $pubspecPath $originalPubspec -Encoding UTF8
}

# 3. بناء الـ APK مشفر بالكامل (Obfuscated)
Write-Host ">>> [3/5] Building obfuscated release APK..." -ForegroundColor Cyan
$symbolsDir = "build\app\outputs\symbols\$tag"
flutter build apk --release --obfuscate --split-debug-info=$symbolsDir
if ($LASTEXITCODE -ne 0) {
    Restore-Version
    Write-Host "[FAILED] APK build failed. Version reverted." -ForegroundColor Red
    exit 1
}

$apkPath = "build\app\outputs\flutter-apk\app-release.apk"
if (-not (Test-Path $apkPath)) {
    Restore-Version
    Write-Host "[FAILED] app-release.apk not found. Version reverted." -ForegroundColor Red
    exit 1
}

# 4. رفع الـ APK كـ Release على GitHub
Write-Host ">>> [4/5] Uploading $tag to GitHub Releases..." -ForegroundColor Cyan
gh release create $tag $apkPath --repo abdowaheedismail-lang/aveo_ts10_launcher --title "Aveo Drive $tag" --notes $Notes
if ($LASTEXITCODE -ne 0) {
    Restore-Version
    Write-Host "[FAILED] GitHub Release upload failed. Version reverted." -ForegroundColor Red
    exit 1
}

Write-Host ">>> [5/5] SUCCESS! Aveo Drive $newVersion published to GitHub Releases." -ForegroundColor Green
