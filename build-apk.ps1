# NinebotDash 一键构建 APK（Windows / PowerShell 7）
# 用法：在 E:\NinebotDash 下执行  pwsh -File .\build-apk.ps1
# 产物：dist\NinebotDash-Android-<version>-build<code>-release.apk 及 .sha256

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $MyInvocation.MyCommand.Path

$env:JAVA_HOME        = "E:\tools\jdk21"
$env:ANDROID_HOME     = "E:\tools\android-sdk"
$env:ANDROID_SDK_ROOT = "E:\tools\android-sdk"
$env:GRADLE_USER_HOME = "E:\tools\gradle-home"
$env:PATH             = "E:\tools\python;E:\tools\jdk21\bin;$env:PATH"

Write-Host "[1/4] 同步 Swift 主题 -> Kotlin 注册表" -ForegroundColor Cyan
python3 "$root\Tools\sync_themes.py"
python3 "$root\Tools\sync_whats_new.py"

Write-Host "[2/4] Gradle 编译 release APK" -ForegroundColor Cyan
Push-Location "$root\AndroidApp"
& "E:\tools\gradle-8.10.2\bin\gradle.bat" :app:assembleRelease --no-daemon --console=plain
$code = $LASTEXITCODE
Pop-Location
if ($code -ne 0) { throw "Gradle 构建失败，退出码 $code" }

Write-Host "[3/4] 归档 APK" -ForegroundColor Cyan
$gradleFile = "$root\AndroidApp\app\build.gradle.kts"
$ver   = (Select-String -Path $gradleFile -Pattern 'versionName = "([^"]+)"').Matches[0].Groups[1].Value
$build = (Select-String -Path $gradleFile -Pattern 'versionCode = (\d+)').Matches[0].Groups[1].Value
$name  = "NinebotDash-Android-$ver-build$build-release.apk"
New-Item -ItemType Directory -Force "$root\dist" | Out-Null
Copy-Item "$root\AndroidApp\app\build\outputs\apk\release\app-release.apk" "$root\dist\$name" -Force

Write-Host "[4/4] 生成 SHA-256" -ForegroundColor Cyan
$hash = (Get-FileHash "$root\dist\$name" -Algorithm SHA256).Hash.ToLower()
"$hash  $name" | Set-Content "$root\dist\$name.sha256" -Encoding ASCII

Write-Host "完成：$root\dist\$name" -ForegroundColor Green
Write-Host "SHA-256: $hash"