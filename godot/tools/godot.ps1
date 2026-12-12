#requires -Version 5.1
<#
.SYNOPSIS
    雾灯町 · 第十三次钟声 —— Godot 工具链入口。

.DESCRIPTION
    定位并校验 Godot 4.7.x，封装导入 / 运行 / 测试 / 导出 / 风格检查。
    引擎解析顺序：$env:GODOT_BIN -> .godot-bin/ -> PATH -> 常见安装目录。

.EXAMPLE
    pwsh godot/tools/godot.ps1 doctor
    pwsh godot/tools/godot.ps1 import
    pwsh godot/tools/godot.ps1 test
    pwsh godot/tools/godot.ps1 export -Preset "Android ARM64"
#>
[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [ValidateSet('doctor', 'version', 'import', 'run', 'editor', 'test', 'export', 'lint', 'clean')]
    [string] $Command = 'doctor',

    [string] $Preset = 'Android',

    [string] $Out,

    [switch] $Force
)

$ErrorActionPreference = 'Stop'
$project = (Resolve-Path -LiteralPath (Split-Path $PSScriptRoot -Parent)).Path
$projectFile = Join-Path $project 'project.godot'

function Get-RequiredMajorMinor {
    $match = Select-String -LiteralPath $projectFile -Pattern 'config/features=PackedStringArray\("([0-9]+\.[0-9]+)' |
        Select-Object -First 1
    if (!$match) { throw 'project.godot 的 config/features 里没有引擎版本号' }
    return $match.Matches[0].Groups[1].Value
}

function Find-GodotBinary {
    $candidates = @()
    if ($env:GODOT_BIN) { $candidates += $env:GODOT_BIN }
    # 项目内固定版本：优先控制台版（能拿到干净的 stdout），其次主程序
    $binDir = Join-Path $project '.godot-bin'
    foreach ($pattern in @('godot.exe', 'godot', '*_console.exe', 'Godot_v*.exe')) {
        $found = Get-ChildItem -Path (Join-Path $binDir $pattern) -ErrorAction SilentlyContinue |
            Sort-Object Name | Select-Object -First 1
        if ($found) { $candidates += $found.FullName }
    }
    $command = Get-Command godot, godot4 -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($command) { $candidates += $command.Source }
    $localAppData = $env:LOCALAPPDATA
    if ($localAppData) {
        $candidates += (Join-Path $localAppData 'Programs\Godot\godot.exe')
    }
    foreach ($candidate in $candidates) {
        if ($candidate -and (Test-Path -LiteralPath $candidate -PathType Leaf)) {
            return (Resolve-Path -LiteralPath $candidate).Path
        }
    }
    $patterns = @()
    if ($localAppData) {
        $patterns += (Join-Path $localAppData 'Programs\Godot\Godot_v*_win64.exe')
        $patterns += (Join-Path $localAppData 'Godot\Godot_v*_win64.exe')
    }
    if ($env:ProgramFiles) {
        $patterns += (Join-Path $env:ProgramFiles 'Godot\Godot_v*_win64.exe')
    }
    $patterns += 'C:\Godot\Godot_v*_win64.exe'
    $patterns += (Join-Path $env:USERPROFILE 'scoop\apps\godot\current\godot.exe')
    $patterns += '/usr/local/bin/godot'
    $patterns += '/usr/bin/godot'
    foreach ($pattern in $patterns) {
        $found = Get-ChildItem -Path $pattern -ErrorAction SilentlyContinue |
            Sort-Object FullName -Descending | Select-Object -First 1
        if ($found) { return $found.FullName }
    }
    return $null
}

function Get-EngineVersion([string] $exe) {
    $raw = (& $exe --version 2>&1 | Out-String).Trim()
    if ($raw -match '([0-9]+)\.([0-9]+)(?:\.([0-9]+))?') {
        return [pscustomobject]@{
            Raw   = $raw
            Major = [int]$Matches[1]
            Minor = [int]$Matches[2]
            Patch = $Matches[3]
        }
    }
    return $null
}

function Resolve-Godot {
    $exe = Find-GodotBinary
    if (!$exe) {
        Write-Host '未找到 Godot 可执行文件。' -ForegroundColor Yellow
        Write-Host '  1) 下载 Godot 4.7.2 标准版（非 .NET）：'
        Write-Host '     https://github.com/godotengine/godot/releases/tag/4.7.2-stable'
        Write-Host '     Windows 选 Godot_v4.7.2-stable_win64.exe.zip'
        Write-Host '  2) 解压到 godot/.godot-bin/godot.exe（已在 .gitignore 中忽略），或设置环境变量：'
        Write-Host '     $env:GODOT_BIN = "C:\path\to\Godot_v4.7.2-stable_win64.exe"'
        throw 'Godot 引擎缺失'
    }
    $version = Get-EngineVersion $exe
    if (!$version) { throw "无法读取版本号：$exe" }
    $required = Get-RequiredMajorMinor
    $actual = "$($version.Major).$($version.Minor)"
    if ($actual -ne $required) {
        throw "引擎版本不匹配：项目要求 $required.x，当前 $($version.Raw)（$exe）。请安装 Godot $required.x 标准版。"
    }
    return [pscustomobject]@{ Path = $exe; Version = $version; Required = $required }
}

function Initialize-Engine {
    try {
        return Resolve-Godot
    } catch {
        Write-Host $_.Exception.Message -ForegroundColor Red
        exit 1
    }
}

function Invoke-Godot([string[]] $arguments) {
    & $engine.Path @arguments
    if ($LASTEXITCODE -ne 0) { throw "Godot 退出码 $LASTEXITCODE：$($arguments -join ' ')" }
}

function Get-ExportTemplates([string] $required) {
    # 返回 @{ Dir = 版本目录; AppData = 运行时应使用的 APPDATA（$null 表示沿用系统默认） }
    $projectRoot = Join-Path $project '.godot-home\Roaming'
    $roots = @(
        @{ Templates = $env:GODOT_TEMPLATES; AppData = $env:GODOT_TEMPLATES_APPDATA },
        @{ Templates = (Join-Path $projectRoot 'Godot\export_templates'); AppData = $projectRoot },
        @{ Templates = (Join-Path $env:APPDATA 'Godot\export_templates'); AppData = $null }
    )
    foreach ($root in $roots) {
        if (!$root.Templates) { continue }
        if (!(Test-Path -LiteralPath $root.Templates)) { continue }
        $prefix = '^' + [regex]::Escape($required) + '(?:\.|$)'
        $dir = Get-ChildItem -LiteralPath $root.Templates -Directory -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match $prefix } | Select-Object -First 1 -ExpandProperty FullName
        if ($dir) { return [pscustomobject]@{ Dir = $dir; AppData = $root.AppData } }
    }
    return $null
}

function Get-AndroidSdk {
    $candidates = @(
        $env:ANDROID_HOME,
        $env:ANDROID_SDK_ROOT,
        (Join-Path $project '.android-sdk'),
        (Join-Path (Split-Path $project -Parent) '.android-sdk'),
        (Join-Path $env:LOCALAPPDATA 'Android\Sdk'),
        'C:\Android\Sdk'
    )
    foreach ($candidate in $candidates) {
        if (!$candidate) { continue }
        if ((Test-Path -LiteralPath (Join-Path $candidate 'platforms')) -or
            (Test-Path -LiteralPath (Join-Path $candidate 'platform-tools'))) {
            return (Resolve-Path -LiteralPath $candidate).Path
        }
    }
    return $null
}

function Get-AndroidComponents([string] $sdk) {
    if (!$sdk) { return @() }
    $parts = @()
    $platforms = Get-ChildItem -LiteralPath (Join-Path $sdk 'platforms') -Directory -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -like 'android-*' } | Select-Object -ExpandProperty Name
    $buildTools = Get-ChildItem -LiteralPath (Join-Path $sdk 'build-tools') -Directory -ErrorAction SilentlyContinue |
        Select-Object -ExpandProperty Name
    if ($platforms) { $parts += ('platforms ' + ($platforms -join '/')) }
    if ($buildTools) { $parts += ('build-tools ' + (($buildTools | Sort-Object -Descending) -join '/')) }
    return $parts
}

function Get-JavaHome {
    if ($env:JAVA_HOME -and (Test-Path -LiteralPath (Join-Path $env:JAVA_HOME 'bin\javac.exe'))) { return $env:JAVA_HOME }
    $command = Get-Command java -ErrorAction SilentlyContinue
    if (!$command) { return $null }
    $home = (& $command.Source -XshowSettings:properties -version 2>&1 |
        Select-String -Pattern '^\s*java\.home = (.+)$' | Select-Object -First 1).Matches.Groups[1].Value
    if ($home -and (Test-Path -LiteralPath (Join-Path $home.Trim() 'bin\javac.exe'))) { return $home.Trim() }
    return $null
}

$engine = $null

switch ($Command) {
    'doctor' {
        $failed = $false
        try {
            $engine = Resolve-Godot
            Write-Host ('引擎      OK  ' + $engine.Path) -ForegroundColor Green
            Write-Host ('版本      OK  ' + $engine.Version.Raw + '（要求 ' + $engine.Required + '.x）')
        } catch {
            Write-Host ('引擎      FAIL ' + $_.Exception.Message) -ForegroundColor Red
            $failed = $true
        }
        $required = if ($engine) { $engine.Required } else { Get-RequiredMajorMinor }
        $templates = Get-ExportTemplates $required
        if ($templates) {
            Write-Host ('导出模板  OK  ' + $templates.Dir) -ForegroundColor Green
        } else {
            Write-Host ('导出模板  WARN 缺少 ' + $required + '.x 的导出模板，无法导出 APK（编辑器 -> 管理导出模板）') -ForegroundColor Yellow
        }
        $sdk = Get-AndroidSdk
        if ($sdk) {
            Write-Host ('Android   OK  ' + $sdk + '（' + ((Get-AndroidComponents $sdk) -join '，') + '）') -ForegroundColor Green
        } else {
            Write-Host 'Android   WARN 未找到 Android SDK（设置 ANDROID_HOME，导出 APK 时才需要）' -ForegroundColor Yellow
        }
        $keystore = Join-Path $project '.godot-home\debug.keystore'
        if (Test-Path -LiteralPath $keystore) {
            Write-Host ('调试签名  OK  ' + $keystore) -ForegroundColor Green
        } else {
            Write-Host '调试签名  INFO 没有本地 debug.keystore，导出时由 Godot 自带调试证书兜底' -ForegroundColor DarkGray
        }
        $java = Get-JavaHome
        if ($java) {
            Write-Host ('JDK       OK  ' + $java) -ForegroundColor Green
        } else {
            Write-Host 'JDK       WARN 未找到 JDK 17（导出 APK 时才需要）' -ForegroundColor Yellow
        }
        $node = Get-Command node -ErrorAction SilentlyContinue
        if ($node) {
            Write-Host ('Node      OK  ' + (& $node.Source -v))
        } else {
            Write-Host 'Node      WARN 未安装，内容校验与部分素材工具不可用' -ForegroundColor Yellow
        }
        if ($failed) { exit 1 }
        exit 0
    }
    'version' {
        $engine = Initialize-Engine
        Write-Host $engine.Version.Raw
        exit 0
    }
    'import' {
        $engine = Initialize-Engine
        Invoke-Godot @('--headless', '--path', $project, '--import')
        Write-Host '资源导入完成。' -ForegroundColor Green
        exit 0
    }
    'run' {
        $engine = Initialize-Engine
        Invoke-Godot @('--path', $project)
        exit 0
    }
    'editor' {
        $engine = Initialize-Engine
        Invoke-Godot @('--path', $project, '--editor')
        exit 0
    }
    'test' {
        $engine = Initialize-Engine
        $testRoot = Join-Path $project ('.godot\qa-' + [guid]::NewGuid().ToString('N'))
        $suites = @(
            @{ Name = 'journey'; Script = 'res://tests/journey.gd'; Args = @() },
            @{ Name = 'linear'; Script = 'res://tests/linear_preview.gd'; Args = @() },
            @{ Name = 'linear-touch'; Script = 'res://tests/linear_preview.gd'; Args = @('--', '--skip-notice') },
            @{ Name = 'linear-legacy'; Script = 'res://tests/linear_preview.gd'; Args = @('--', '--legacy') },
            @{ Name = 'linear-dock'; Script = 'res://tests/linear_dock.gd'; Args = @() },
            @{ Name = 'linear-school'; Script = 'res://tests/linear_school.gd'; Args = @() },
            @{ Name = 'chapter-entry'; Script = 'res://tests/chapter_entry.gd'; Args = @() },
            @{ Name = 'chapter-entry-touch'; Script = 'res://tests/chapter_entry.gd'; Args = @('--', '--touch') },
            @{ Name = 'chapter-polish'; Script = 'res://tests/chapter_polish.gd'; Args = @() },
            @{ Name = 'map-framing'; Script = 'res://tests/map_framing.gd'; Args = @() },
            @{ Name = 'map-framing-touch'; Script = 'res://tests/map_framing.gd'; Args = @('--', '--touch') }
        )
        $previousAppData = $env:APPDATA
        $previousXdg = $env:XDG_DATA_HOME
        try {
            foreach ($suite in $suites) {
                $userDir = Join-Path $testRoot $suite.Name
                New-Item -ItemType Directory -Force -Path $userDir | Out-Null
                if ($IsWindows -or $env:OS -eq 'Windows_NT') {
                    $env:APPDATA = $userDir
                } else {
                    $env:XDG_DATA_HOME = $userDir
                }
                Write-Host ('测试：' + $suite.Name)
                Invoke-Godot (@('--headless', '--path', $project, '--script', $suite.Script) + $suite.Args)
            }
        } finally {
            $env:APPDATA = $previousAppData
            $env:XDG_DATA_HOME = $previousXdg
        }
        Write-Host '原版、章节、触屏、旧档、界面、旧校、入口、存档恢复与地图取景测试通过。' -ForegroundColor Green
        exit 0
    }
    'export' {
        $engine = Initialize-Engine
        $presetFile = Join-Path $project 'export_presets.cfg'
        $sections = [regex]::Matches((Get-Content -Raw -LiteralPath $presetFile), '(?ms)^\[preset\.\d+\]\r?\n(.*?)(?=^\[|\z)')
        $presetSection = $sections | Where-Object {
            [regex]::Match($_.Groups[1].Value, '(?m)^name="([^"]+)"').Groups[1].Value -ceq $Preset
        } | Select-Object -First 1
        if (!$presetSection) { throw "不存在导出预设：$Preset" }
        $platform = [regex]::Match($presetSection.Value, '(?m)^platform="([^"]+)"').Groups[1].Value
        if (!$Out) {
            $Out = [regex]::Match($presetSection.Value, '(?m)^export_path="([^"]+)"').Groups[1].Value
        }
        if (!$Out) { throw "预设未配置导出路径：$Preset" }
        $Out = [IO.Path]::GetFullPath($Out, $project)
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $Out) | Out-Null

        $templateVersion = $engine.Required
        if ($engine.Version.Patch) { $templateVersion += '.' + $engine.Version.Patch }
        $templates = Get-ExportTemplates $templateVersion
        if (!$templates) {
            throw "缺少与当前 Godot 版本 ($templateVersion) 匹配的导出模板。请在编辑器管理导出模板后重试。"
        }
        if ($platform -eq 'Android') {
            $sdk = Get-AndroidSdk
            if (!$sdk) { throw '缺少 Android SDK（ANDROID_HOME 或 .android-sdk/），无法导出 APK。' }
            $java = Get-JavaHome
            if (!$java) { throw '缺少 JDK 17（JAVA_HOME），无法签名与生成 APK。' }
        }

        $previous = @{
            APPDATA    = $env:APPDATA
            LOCALAPPDATA = $env:LOCALAPPDATA
            TEMP       = $env:TEMP
            TMP        = $env:TMP
            ANDROID    = $env:ANDROID_HOME
            ANDROID2   = $env:ANDROID_SDK_ROOT
            JAVA_HOME  = $env:JAVA_HOME
        }
        $scratch = Join-Path $project '.godot-home\temp'
        New-Item -ItemType Directory -Force -Path $scratch | Out-Null
        try {
            $env:TEMP = $scratch
            $env:TMP = $scratch
            if ($templates.AppData) { $env:APPDATA = $templates.AppData }
            if ($platform -eq 'Android') {
                $env:ANDROID_HOME = $sdk
                $env:ANDROID_SDK_ROOT = $sdk
                $env:JAVA_HOME = $java
            }
            $mode = if ($platform -eq 'Android' -and $Preset -notlike '*Release*') { '--export-debug' } else { '--export-release' }
            Invoke-Godot @('--headless', '--path', $project, $mode, $Preset, $Out)
        } finally {
            $env:APPDATA = $previous.APPDATA
            $env:LOCALAPPDATA = $previous.LOCALAPPDATA
            $env:TEMP = $previous.TEMP
            $env:TMP = $previous.TMP
            $env:ANDROID_HOME = $previous.ANDROID
            $env:ANDROID_SDK_ROOT = $previous.ANDROID2
            $env:JAVA_HOME = $previous.JAVA_HOME
        }

        if (!(Test-Path -LiteralPath $Out -PathType Leaf) -or (Get-Item -LiteralPath $Out).Length -eq 0) { throw '导出未生成有效文件。' }
        $size = [math]::Round((Get-Item -LiteralPath $Out).Length / 1MB, 2)
        Write-Host ('导出：' + $Out + '（' + $size + ' MB）') -ForegroundColor Green
        exit 0
    }
    'lint' {
        $gdlint = Get-Command gdlint -ErrorAction SilentlyContinue
        if (!$gdlint) {
            Write-Host 'SKIP 未安装 gdtoolkit（pip install gdtoolkit==4.*），跳过 GDScript 风格检查。' -ForegroundColor Yellow
            exit 0
        }
        & $gdlint.Source (Join-Path $project 'scripts')
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
        & $gdlint.Source (Join-Path $project 'tests')
        exit $LASTEXITCODE
    }
    'clean' {
        $cache = Join-Path $project '.godot'
        if (!(Test-Path -LiteralPath $cache)) { Write-Host '没有 .godot 缓存。'; exit 0 }
        if (!$Force) {
            Write-Host '这会删除导入缓存（.godot/），下次打开编辑器需重新导入。确认请加 -Force。' -ForegroundColor Yellow
            exit 1
        }
        Remove-Item -LiteralPath $cache -Recurse -Force
        Write-Host '已删除 .godot/。' -ForegroundColor Green
        exit 0
    }
}
