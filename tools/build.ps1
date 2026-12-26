#Requires -Version 5.1
<#
.SYNOPSIS
    NeoForge 1.21.1 模组工程模板 —— 一键检查 + 构建脚本。

.DESCRIPTION
    做三件事，然后按需构建：
      1. 检查 JDK 21（找不到就明确报错，不会偷偷用 JDK 8/17）
      2. 检查离线构建所需的本地缓存是否齐全
         - %USERPROFILE%\.gradle\caches\modules-2 里的 neoforge 全套构件
         - %USERPROFILE%\.gradle\caches\neoformruntime\assets 里的资源
         缺东西时自动放弃 --offline，改走联网（并提示还缺什么）
      3. 依次执行 build -> prepareClientRun，打印产物 jar 路径

    缓存齐全时默认全程 --offline，不需要代理、不需要外网。

.PARAMETER Online
    强制联网构建（默认：缓存齐全就离线）。

.PARAMETER Run
    构建完成后启动客户端（runClient）。

.PARAMETER Data
    构建完成后执行数据生成（runData）。

.PARAMETER Dir
    工程根目录，默认当前目录。

.EXAMPLE
    .\tools\build.ps1
    .\tools\build.ps1 -Online -Run
#>
param(
    [switch]$Online,
    [switch]$Run,
    [switch]$Data,
    [string]$Dir = (Get-Location).Path
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

function Write-Step([string]$Text) { Write-Host ''; Write-Host "=== $Text ===" -ForegroundColor Cyan }
function Write-Ok([string]$Text) { Write-Host "  [OK]   $Text" -ForegroundColor Green }
function Write-Warn2([string]$Text) { Write-Host "  [WARN] $Text" -ForegroundColor Yellow }
function Write-Err([string]$Text) { Write-Host "  [FAIL] $Text" -ForegroundColor Red }

function Read-GradleProp {
    param([string]$Path, [string]$Key)
    $m = Select-String -LiteralPath $Path -Pattern "^\s*$Key\s*=\s*(.*)$" | Select-Object -First 1
    if ($null -eq $m) { return $null }
    return $m.Matches[0].Groups[1].Value.Trim()
}

function Find-Jdk21 {
    $candidates = New-Object System.Collections.Generic.List[string]
    if ($env:JAVA_HOME) { $candidates.Add($env:JAVA_HOME) }
    $searchRoots = @(
        'E:\jdk21', 'D:\jdk21', 'C:\jdk21',
        'C:\Program Files\Eclipse Adoptium',
        'C:\Program Files\Java',
        'C:\Program Files\Microsoft'
    )
    foreach ($r in $searchRoots) {
        if (-not (Test-Path -LiteralPath $r)) { continue }
        $candidates.Add($r)
        Get-ChildItem -LiteralPath $r -Directory -ErrorAction SilentlyContinue | ForEach-Object { $candidates.Add($_.FullName) }
    }
    foreach ($c in $candidates) {
        $java = Join-Path $c 'bin\java.exe'
        if (-not (Test-Path -LiteralPath $java)) { continue }
        try {
            # java -version 写到 stderr；Windows PowerShell 5.1 下 2>&1 会生成 ErrorRecord，
            # 在 ErrorActionPreference=Stop 时会被误判为异常，所以这里临时放宽。
            # java -version writes to stderr; with Windows PowerShell 5.1, 2>&1 emits an ErrorRecord,
            # which ErrorActionPreference=Stop would misread as a failure, so relax it locally.
            $previousErrorActionPreference = $ErrorActionPreference
            try {
                $ErrorActionPreference = 'Continue'
                $out = & $java -version 2>&1 | Out-String
            }
            finally {
                $ErrorActionPreference = $previousErrorActionPreference
            }
            if ($out -match '"21\.') { return $c }
        }
        catch { continue }
    }
    return $null
}

# ---------------------------------------------------------------- 定位工程
$root = (Resolve-Path -LiteralPath $Dir).Path
$propsPath = Join-Path $root 'gradle.properties'
$gradlew = Join-Path $root 'gradlew.bat'
if (-not (Test-Path -LiteralPath $propsPath)) { throw "目录 [$root] 下没有 gradle.properties，不是有效的工程根目录。" }
if (-not (Test-Path -LiteralPath $gradlew)) { throw "目录 [$root] 下没有 gradlew.bat，wrapper 不完整。" }

$modId = Read-GradleProp -Path $propsPath -Key 'mod_id'
$neoVersion = Read-GradleProp -Path $propsPath -Key 'neo_version'
$mcVersion = Read-GradleProp -Path $propsPath -Key 'minecraft_version'

Write-Step '工程信息'
Write-Host ("  目录      : {0}" -f $root)
Write-Host ("  mod_id    : {0}" -f $modId)
Write-Host ("  MC / Neo  : {0} / {1}" -f $mcVersion, $neoVersion)

# ---------------------------------------------------------------- 1. JDK 检查
Write-Step 'JDK 检查'
$jdk = Find-Jdk21
if ($jdk) {
    $env:JAVA_HOME = $jdk
    Write-Ok ("JDK 21: {0}" -f $jdk)
}
else {
    Write-Err '没有找到 JDK 21。请安装 JDK 21 并设置 JAVA_HOME 后重试。'
    exit 1
}

# ---------------------------------------------------------------- 2. 离线缓存检查
Write-Step '离线缓存检查'
$cacheRoot = Join-Path $env:USERPROFILE '.gradle\caches'
$missing = New-Object System.Collections.Generic.List[string]

$neoDir = Join-Path $cacheRoot ("modules-2\files-2.1\net.neoforged\neoforge\{0}" -f $neoVersion)
if (-not (Test-Path -LiteralPath $neoDir)) {
    $missing.Add("neoforge 构件缓存目录不存在：$neoDir")
}
else {
    $names = (Get-ChildItem -LiteralPath $neoDir -Recurse -File | Select-Object -ExpandProperty Name)
    foreach ($need in @(
            "neoforge-$neoVersion.pom",
            "neoforge-$neoVersion.module",
            "neoforge-$neoVersion-universal.jar",
            "neoforge-$neoVersion-userdev.jar",
            "neoforge-$neoVersion-sources.jar",
            "neoforge-$neoVersion-moddev-config.json")) {
        if (-not ($names -contains $need)) { $missing.Add("缺少构件：$need") }
    }
}

$assetObjects = Join-Path $cacheRoot 'neoformruntime\assets\objects'
if (-not (Test-Path -LiteralPath $assetObjects)) {
    $missing.Add("缺少 Minecraft 资源缓存：$assetObjects")
}
else {
    $assetCount = (Get-ChildItem -LiteralPath $assetObjects -Recurse -File -ErrorAction SilentlyContinue | Measure-Object).Count
    if ($assetCount -lt 100) { $missing.Add("Minecraft 资源缓存文件过少（$assetCount 个），可能不完整") }
}

$useOffline = -not $Online
if ($missing.Count -eq 0) {
    Write-Ok '依赖与资源缓存齐全，可以全程离线构建'
}
else {
    foreach ($m in $missing) { Write-Warn2 $m }
    if ($useOffline) {
        Write-Warn2 '缓存不完整，本次自动改用联网构建（构建成功后即可离线）'
        $useOffline = $false
    }
}

# ---------------------------------------------------------------- 3. 构建
Push-Location $root
try {
    $baseArgs = @()
    if ($useOffline) { $baseArgs += '--offline' }
    $mode = if ($useOffline) { '离线' } else { '联网' }

    Write-Step ("执行 build（{0}模式）" -f $mode)
    $sw = [Diagnostics.Stopwatch]::StartNew()
    & $gradlew @baseArgs 'build'
    if ($LASTEXITCODE -ne 0) { Write-Err 'build 失败'; exit $LASTEXITCODE }

    Write-Step '执行 prepareClientRun（生成客户端运行类路径）'
    & $gradlew @baseArgs 'prepareClientRun'
    if ($LASTEXITCODE -ne 0) { Write-Err 'prepareClientRun 失败'; exit $LASTEXITCODE }
    $sw.Stop()

    Write-Step '构建产物'
    $libs = Join-Path $root 'build\libs'
    if (Test-Path -LiteralPath $libs) {
        Get-ChildItem -LiteralPath $libs -File -Filter *.jar |
            Sort-Object LastWriteTime -Descending |
            ForEach-Object { Write-Ok ("{0}  ({1} KB)" -f $_.Name, [math]::Round($_.Length / 1KB, 1)) }
    }
    Write-Host ''
    Write-Host ("  构建完成，耗时 {0:N1} 秒" -f $sw.Elapsed.TotalSeconds) -ForegroundColor Green

    if ($Data) {
        Write-Step '执行 runData（数据生成）'
        & $gradlew @baseArgs 'runData'
        if ($LASTEXITCODE -ne 0) { Write-Err 'runData 失败'; exit $LASTEXITCODE }
    }

    if ($Run) {
        Write-Step '启动客户端 runClient'
        & $gradlew @baseArgs 'runClient'
        if ($LASTEXITCODE -ne 0) { Write-Err 'runClient 异常退出'; exit $LASTEXITCODE }
    }
}
finally {
    Pop-Location
}

Write-Host ''
Write-Host '  完成。' -ForegroundColor Green
