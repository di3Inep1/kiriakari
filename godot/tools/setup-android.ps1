<#
.SYNOPSIS
    一键准备 Godot 4.7.x 的 Android 导出环境（Windows）。

.DESCRIPTION
    把三件事放进工作区，不改系统 PATH：
      1. Android SDK（cmdline-tools / platform-tools / build-tools 34.0.0 / platforms/android-35）
         -> <repo>/.android-sdk
      2. Godot 导出模板（只取 android_debug.apk / android_release.apk）
         -> godot/.godot-home/Roaming/Godot/export_templates/<ver>.stable
      3. 调试签名 keystore -> godot/.godot-home/debug.keystore
    已存在的部分会跳过，可重复执行。下载走 Node 的 fetch（Windows 上 curl/schannel 常常连不上 GitHub）。

.EXAMPLE
    pwsh godot/tools/setup-android.ps1
    pwsh godot/tools/setup-android.ps1 -SkipTemplates
.EXAMPLE
    pwsh godot/tools/godot.ps1 export -Preset 'Android ARM64'
#>
[CmdletBinding()]
param(
    [string] $SdkRoot,
    [switch] $SkipTemplates,
    [switch] $Force
)

$ErrorActionPreference = 'Stop'
$project = (Resolve-Path -LiteralPath (Split-Path $PSScriptRoot -Parent)).Path
$repo = Split-Path $project -Parent
$version = (Select-String -LiteralPath (Join-Path $project 'project.godot') -Pattern 'config/features=PackedStringArray\("([0-9]+\.[0-9]+)' |
    Select-Object -First 1).Matches[0].Groups[1].Value
if (!$version) { throw 'project.godot 里读不到引擎版本号' }
$engineVersion = "$version.2"

if (!$SdkRoot) { $SdkRoot = Join-Path $repo '.android-sdk' }
$downloads = Join-Path $repo '.tmp'
$godotHome = Join-Path $project '.godot-home'
$templatesRoot = Join-Path $godotHome "Roaming\Godot\export_templates\$engineVersion.stable"

New-Item -ItemType Directory -Force -Path $downloads, $SdkRoot, $godotHome | Out-Null

$downloader = Join-Path $downloads 'dl.mjs'
if (!(Test-Path $downloader)) {
    $lines = @(
        'import fs from "node:fs";',
        'const [url, out] = process.argv.slice(2);',
        'const r = await fetch(url, { redirect: "follow" });',
        'if (!r.ok) { console.error("HTTP " + r.status); process.exit(1); }',
        'const f = fs.createWriteStream(out);',
        'const body = r.body;',
        'for await (const chunk of body) { if (!f.write(chunk)) { await new Promise(ok => f.once("drain", ok)); } }',
        'await new Promise(ok => f.end(ok));',
        'console.log("OK " + out + " " + fs.statSync(out).size);'
    )
    $lines -join [Environment]::NewLine | Out-File -Encoding utf8 $downloader
}

function Get-Download([string] $url, [string] $path) {
    if ((Test-Path $path) -and !$Force) { return }
    Write-Host ('下载 ' + [System.IO.Path]::GetFileName($path) + ' ...') -ForegroundColor Cyan
    & node $downloader $url $path
    if ($LASTEXITCODE -ne 0) { throw "下载失败：$url" }
}

function Install-Zip([string] $zip, [string] $dest, [string] $expectedInner) {
    if (((Test-Path $dest) -and !$Force) -or !(Test-Path $zip)) { return }
    $staging = Join-Path $downloads ('x-' + [System.IO.Path]::GetFileNameWithoutExtension($zip))
    if (Test-Path $staging) { Remove-Item $staging -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $staging | Out-Null
    tar -xf $zip -C $staging
    $inner = Get-ChildItem $staging -Directory | Where-Object { $_.Name -eq $expectedInner } | Select-Object -First 1
    if (!$inner) { $inner = Get-ChildItem $staging -Directory | Select-Object -First 1 }
    if (!$inner) { throw "压缩包结构异常：$zip" }
    if (Test-Path $dest) { Remove-Item $dest -Recurse -Force }
    New-Item -ItemType Directory -Force -Path (Split-Path $dest) | Out-Null
    Move-Item $inner.FullName $dest
    Remove-Item $staging -Recurse -Force
    Write-Host ('已安装 ' + $dest) -ForegroundColor Green
}

$repository = 'https://dl.google.com/android/repository/'

Write-Host '== 1/4 cmdline-tools ==' -ForegroundColor Yellow
$cmdlineZip = Join-Path $downloads 'cmdline-tools.zip'
$cmdlineDest = Join-Path $SdkRoot 'cmdline-tools\latest'
if (!(Test-Path (Join-Path $cmdlineDest 'bin\sdkmanager.bat'))) {
    Get-Download ($repository + 'commandlinetools-win-11076708_latest.zip') $cmdlineZip
    $staging = Join-Path $downloads 'x-cmdline'
    if (Test-Path $staging) { Remove-Item $staging -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $staging | Out-Null
    tar -xf $cmdlineZip -C $staging
    $inner = Get-ChildItem $staging -Directory | Select-Object -First 1
    if (Test-Path $cmdlineDest) { Remove-Item $cmdlineDest -Recurse -Force }
    New-Item -ItemType Directory -Force -Path (Split-Path $cmdlineDest) | Out-Null
    Move-Item $inner.FullName $cmdlineDest
    Remove-Item $staging -Recurse -Force
    Write-Host ('已安装 ' + $cmdlineDest) -ForegroundColor Green
} else { Write-Host '已存在，跳过' }

Write-Host '== 2/4 platform-tools / build-tools / platforms ==' -ForegroundColor Yellow
if (!(Test-Path (Join-Path $SdkRoot 'platform-tools\adb.exe')) -or $Force) {
    Get-Download ($repository + 'platform-tools_r37.0.3-win.zip') (Join-Path $downloads 'platform-tools.zip')
    Install-Zip (Join-Path $downloads 'platform-tools.zip') (Join-Path $SdkRoot 'platform-tools') 'platform-tools'
} else { Write-Host 'platform-tools 已存在，跳过' }
if (!(Test-Path (Join-Path $SdkRoot 'build-tools\34.0.0\apksigner.bat')) -or $Force) {
    Get-Download ($repository + 'build-tools_r34-windows.zip') (Join-Path $downloads 'build-tools.zip')
    Install-Zip (Join-Path $downloads 'build-tools.zip') (Join-Path $SdkRoot 'build-tools\34.0.0') 'android-14'
} else { Write-Host 'build-tools 34.0.0 已存在，跳过' }
if (!(Test-Path (Join-Path $SdkRoot 'platforms\android-35')) -or $Force) {
    Get-Download ($repository + 'platform-35_r01.zip') (Join-Path $downloads 'platform.zip')
    Install-Zip (Join-Path $downloads 'platform.zip') (Join-Path $SdkRoot 'platforms\android-35') 'android-35'
} else { Write-Host 'platforms/android-35 已存在，跳过' }

Write-Host '== 3/4 导出模板 ==' -ForegroundColor Yellow
if (!$SkipTemplates) {
    $tpz = Join-Path $downloads 'templates.tpz'
    New-Item -ItemType Directory -Force -Path $templatesRoot | Out-Null
    if (!(Test-Path (Join-Path $templatesRoot 'android_debug.apk')) -or $Force) {
        Get-Download ("https://github.com/godotengine/godot/releases/download/$engineVersion-stable/Godot_v$engineVersion-stable_export_templates.tpz") $tpz
        $staging = Join-Path $downloads 'x-templates'
        if (Test-Path $staging) { Remove-Item $staging -Recurse -Force }
        New-Item -ItemType Directory -Force -Path $staging | Out-Null
        tar -xf $tpz -C $staging 'templates/android_debug.apk' 'templates/android_release.apk' 'templates/version.txt'
        Get-ChildItem (Join-Path $staging 'templates') | ForEach-Object {
            Move-Item $_.FullName (Join-Path $templatesRoot $_.Name) -Force
        }
        Remove-Item $staging -Recurse -Force
        Write-Host ('已安装导出模板 ' + $templatesRoot) -ForegroundColor Green
    } else { Write-Host '已存在，跳过' }
} else { Write-Host '按参数跳过' }

Write-Host '== 4/4 调试 keystore ==' -ForegroundColor Yellow
$keystore = Join-Path $godotHome 'debug.keystore'
if (!(Test-Path $keystore)) {
    $keytool = Join-Path $env:JAVA_HOME 'bin\keytool.exe'
    if (!(Test-Path $keytool)) { $keytool = 'keytool' }
    & $keytool -genkeypair -keystore $keystore -storepass android -keypass android -alias androiddebugkey -dname 'CN=Android Debug,O=Android,C=US' -keyalg RSA -keysize 2048 -validity 10000 2>&1 | Out-Null
    if (Test-Path $keystore) { Write-Host ('已生成 ' + $keystore) -ForegroundColor Green }
} else { Write-Host '已存在，跳过' }

Write-Host ''
Write-Host 'Android 环境就绪：'
Write-Host ('  SDK   ' + $SdkRoot)
Write-Host ('  模板  ' + $templatesRoot)
Write-Host '  导出  pwsh godot/tools/godot.ps1 export -Preset "Android ARM64"'
