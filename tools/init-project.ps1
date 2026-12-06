#Requires -Version 5.1
<#
.SYNOPSIS
    NeoForge 1.21.1 模组工程模板 —— 初始化脚本（重命名模板为独立工程）。

.DESCRIPTION
    把一份由本模板复制出来的工程，改造成独立模组工程，做这几件事：
      1. 重写 gradle.properties 的 mod_id / mod_name / mod_group_id
      2. 重写 Java 包名、主类名（含 .java 文件名）
      3. 重命名 resources/assets/<modid>、resources/data/<modid>
      4. 同步更新 build.gradle / neoforge.mods.toml / README / docs 里出现的旧名称
      5. 清理 build\ 与 .gradle\ 旧产物，避免旧 jar、旧缓存串味

    默认值全部来自"工程当前的实际情况 + 目录名"，所以最省事的用法就是不传任何参数。

.PARAMETER ModId
    模组 id。小写，必须匹配 ^[a-z][a-z0-9_]{1,63}$。默认取工程目录名（非法字符转下划线）。

.PARAMETER ModName
    模组显示名。默认由 ModId 转换：pokemon_trader -> Pokemon Trader。

.PARAMETER GroupId
    Maven group / Java 包名前缀，默认沿用 gradle.properties 里的 mod_group_id。

.PARAMETER MainClass
    主类名（不含包名），默认 = PascalCase(ModId) + Mod，例如 PokemonTraderMod。

.PARAMETER Dir
    工程根目录，默认当前目录。

.PARAMETER SkipClean
    跳过 build\.gradle 清理（默认会清理）。

.EXAMPLE
    # 最常用：复制模板目录后直接跑，自动用目录名当 mod_id
    .\tools\init-project.ps1

.EXAMPLE
    # 在终端自定义名字
    .\tools\init-project.ps1 -ModId pixel_trader -ModName "Pixel Trader"

.EXAMPLE
    # 只改显示名，包名沿用
    .\tools\init-project.ps1 -ModName "Pokemon Trader"
#>
param(
    [string]$ModId,
    [string]$ModName,
    [string]$GroupId,
    [string]$MainClass,
    [string]$Dir = (Get-Location).Path,
    [switch]$SkipClean
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

# ---------------------------------------------------------------- 工具函数
function ConvertTo-Pascal {
    param([string]$Value)
    $parts = $Value -split '[_\-\s\.]+' | Where-Object { $_ }
    $sb = ''
    foreach ($p in $parts) { $sb += $p.Substring(0, 1).ToUpperInvariant() + $p.Substring(1) }
    return $sb
}

function Read-GradleProp {
    param([string]$Path, [string]$Key)
    $m = Select-String -LiteralPath $Path -Pattern "^\s*$Key\s*=\s*(.*)$" | Select-Object -First 1
    if ($null -eq $m) { return $null }
    return $m.Matches[0].Groups[1].Value.Trim()
}

function Write-GradleProp {
    param([string]$Path, [string]$Key, [string]$Value)
    $text = [IO.File]::ReadAllText($Path)
    $pattern = "(?m)^[ \t]*$([regex]::Escape($Key))[ \t]*=.*$"
    $regex = [regex]::new($pattern)
    if (-not $regex.IsMatch($text)) {
        # 没有这个键就追加到文件末尾
        $text = $text.TrimEnd() + "`r`n$Key=$Value`r`n"
    }
    else {
        $text = $regex.Replace($text, ('{0}={1}' -f $Key, ($Value -replace '\$', '$$')), 1)
    }
    [IO.File]::WriteAllText($Path, $text, (New-Object System.Text.UTF8Encoding($false)))
}

# 注意：不能用 [ordered]@{} / Hashtable 存替换表。
# PowerShell 的哈希表键默认【不区分大小写】，"MyMod"（类名前缀）和 "mymod"（mod id）
# 会被当成同一个键而互相覆盖，导致类名替换被静默丢弃。
# 这里改成大小写敏感的有序 (from, to) 列表。
$script:replacePairs = New-Object System.Collections.Generic.List[object]
function Add-Replacement {
    param([string]$From, [string]$To)
    if ([string]::IsNullOrEmpty($From) -or [string]::IsNullOrEmpty($To)) { return }
    if ($From -ceq $To) { return }
    $script:replacePairs.Add(@($From, $To))
}

# ---------------------------------------------------------------- 定位工程
$root = (Resolve-Path -LiteralPath $Dir).Path
$propsPath = Join-Path $root 'gradle.properties'
if (-not (Test-Path -LiteralPath $propsPath)) {
    throw "目录 [$root] 下没有 gradle.properties，不是有效的 NeoForge 模组工程根目录。"
}
$javaRoot = Join-Path $root 'src\main\java'
if (-not (Test-Path -LiteralPath $javaRoot)) {
    throw "目录 [$root] 下没有 src\main\java，工程结构不完整。"
}

# ---------------------------------------------------------------- 读取旧身份
$oldModId = Read-GradleProp -Path $propsPath -Key 'mod_id'
$oldModName = Read-GradleProp -Path $propsPath -Key 'mod_name'
$oldGroup = Read-GradleProp -Path $propsPath -Key 'mod_group_id'
if (-not $oldModId) { throw 'gradle.properties 里没有 mod_id。' }

$mainFile = Get-ChildItem -LiteralPath $javaRoot -Recurse -File -Filter *.java |
    Where-Object { (Get-Content -LiteralPath $_.FullName -Raw) -match 'static\s+final\s+String\s+MODID' } |
    Select-Object -First 1
if (-not $mainFile) { throw '没找到声明 MODID 常量的主类，请确认工程结构。' }

$oldMainClass = [IO.Path]::GetFileNameWithoutExtension($mainFile.Name)
$oldPrefix = $oldMainClass -replace 'Mod$', ''
$oldPackage = (Select-String -LiteralPath $mainFile.FullName -Pattern '^\s*package\s+([\w\.]+);\s*$').Matches[0].Groups[1].Value

Write-Host ''
Write-Host '=== 当前工程身份 ===' -ForegroundColor Cyan
Write-Host ("  目录     : {0}" -f $root)
Write-Host ("  mod_id   : {0}" -f $oldModId)
Write-Host ("  mod_name : {0}" -f $oldModName)
Write-Host ("  group    : {0}" -f $oldGroup)
Write-Host ("  包名     : {0}" -f $oldPackage)
Write-Host ("  主类     : {0}" -f $oldMainClass)

# ---------------------------------------------------------------- 计算新身份
if (-not $ModId) {
    $ModId = (Split-Path -Leaf $root)
    Write-Host ("  -> 未指定 -ModId，默认取目录名：{0}" -f $ModId) -ForegroundColor DarkGray
}
$ModId = $ModId.Trim().ToLowerInvariant() -replace '[^a-z0-9_]', '_'
if ($ModId -notmatch '^[a-z][a-z0-9_]{1,63}$') {
    throw "mod_id [$ModId] 不合法：必须以小写字母开头，只含小写字母/数字/下划线，长度 2-64。"
}

if (-not $ModName) { $ModName = (($ModId -split '_') | Where-Object { $_ } | ForEach-Object { $_.Substring(0, 1).ToUpperInvariant() + $_.Substring(1) }) -join ' ' }
if (-not $GroupId) { $GroupId = $oldGroup }
if (-not $GroupId) { $GroupId = 'com.example' }
if (-not $MainClass) { $MainClass = (ConvertTo-Pascal $ModId) + 'Mod' }

$newPackage = "$GroupId.$ModId"
$newPrefix = $MainClass -replace 'Mod$', ''
$newPkgPath = Join-Path $javaRoot ($newPackage -replace '\.', '\')
$oldPkgPath = Join-Path $javaRoot ($oldPackage -replace '\.', '\')

Write-Host ''
Write-Host '=== 目标工程身份 ===' -ForegroundColor Cyan
Write-Host ("  mod_id   : {0}" -f $ModId) -ForegroundColor Green
Write-Host ("  mod_name : {0}" -f $ModName) -ForegroundColor Green
Write-Host ("  group    : {0}" -f $GroupId) -ForegroundColor Green
Write-Host ("  包名     : {0}" -f $newPackage) -ForegroundColor Green
Write-Host ("  主类     : {0}" -f $MainClass) -ForegroundColor Green

# ---------------------------------------------------------------- 文本替换表
# 顺序很重要：先长后短，先全限定包名，再类名前缀，再显示名 / group / mod id。
Add-Replacement $oldPackage $newPackage
Add-Replacement $oldPrefix $newPrefix
Add-Replacement $oldModName $ModName
Add-Replacement $oldGroup $GroupId
Add-Replacement $oldModId $ModId

$textExtensions = @('.java', '.gradle', '.properties', '.toml', '.json', '.md', '.txt', '.mcmeta', '.cfg', '.yml', '.yaml')
$skipDirPattern = '\\(build|\.gradle|\.git|\.idea|run|run-data|out|tools)\\'

if ($script:replacePairs.Count -gt 0) {
    Write-Host ''
    Write-Host '=== 重写文本引用 ===' -ForegroundColor Cyan
    $changed = 0
    $files = Get-ChildItem -LiteralPath $root -Recurse -File | Where-Object {
        ($textExtensions -contains $_.Extension.ToLowerInvariant()) -and ($_.FullName -notmatch $skipDirPattern)
    }
    foreach ($f in $files) {
        $raw = [IO.File]::ReadAllText($f.FullName)
        $new = $raw
        foreach ($pair in $script:replacePairs) { $new = $new.Replace($pair[0], $pair[1]) }
        if ($new -ne $raw) {
            [IO.File]::WriteAllText($f.FullName, $new, (New-Object System.Text.UTF8Encoding($false)))
            $changed++
            Write-Host ("  改  {0}" -f $f.FullName.Substring($root.Length).TrimStart('\'))
        }
    }
    Write-Host ("  共修改 {0} 个文件" -f $changed) -ForegroundColor Green
}
else {
    Write-Host ''
    Write-Host '=== 文本引用无需改动（新旧身份一致）===' -ForegroundColor DarkGray
}

# ---------------------------------------------------------------- 目录与文件重命名
Write-Host ''
Write-Host '=== 重命名结构与文件 ===' -ForegroundColor Cyan

# 1) Java 包目录
if (Test-Path -LiteralPath $oldPkgPath) {
    if ($oldPkgPath -ne $newPkgPath) {
        New-Item -ItemType Directory -Force -Path $newPkgPath | Out-Null
        Get-ChildItem -LiteralPath $oldPkgPath -File -Recurse | ForEach-Object {
            Move-Item -LiteralPath $_.FullName -Destination (Join-Path $newPkgPath $_.Name) -Force
        }
        Remove-Item -LiteralPath $oldPkgPath -Recurse -Force -ErrorAction SilentlyContinue
        # 向上清理空目录（例如 com\example）
        $cursor = Split-Path -Parent $oldPkgPath
        while ($cursor -and $cursor.Length -gt $javaRoot.Length -and (Test-Path -LiteralPath $cursor)) {
            $hasFile = (Get-ChildItem -LiteralPath $cursor -Recurse -File -ErrorAction SilentlyContinue | Measure-Object).Count
            if ($hasFile -gt 0) { break }
            Remove-Item -LiteralPath $cursor -Recurse -Force -ErrorAction SilentlyContinue
            $cursor = Split-Path -Parent $cursor
        }
        Write-Host ("  目录  {0} -> {1}" -f $oldPkgPath.Substring($root.Length).TrimStart('\'), $newPkgPath.Substring($root.Length).TrimStart('\')) -ForegroundColor Green
    }
}
elseif (-not (Test-Path -LiteralPath $newPkgPath)) {
    New-Item -ItemType Directory -Force -Path $newPkgPath | Out-Null
}

# 2) 主类及同前缀类文件名
if (Test-Path -LiteralPath $newPkgPath) {
    Get-ChildItem -LiteralPath $newPkgPath -File -Filter *.java | ForEach-Object {
        $base = [IO.Path]::GetFileNameWithoutExtension($_.Name)
        if ($oldPrefix -and $oldPrefix -ne $newPrefix -and $base.StartsWith($oldPrefix)) {
            $newBase = $newPrefix + $base.Substring($oldPrefix.Length)
            Rename-Item -LiteralPath $_.FullName -NewName "$newBase.java" -Force
            Write-Host ("  类    {0}.java -> {1}.java" -f $base, $newBase) -ForegroundColor Green
        }
    }
}

# 3) resources/assets|data/<modid>
foreach ($kind in @('assets', 'data')) {
    $oldDir = Join-Path $root "src\main\resources\$kind\$oldModId"
    $newDir = Join-Path $root "src\main\resources\$kind\$ModId"
    if ((Test-Path -LiteralPath $oldDir) -and ($oldDir -ne $newDir)) {
        if (Test-Path -LiteralPath $newDir) { Remove-Item -LiteralPath $newDir -Recurse -Force }
        Move-Item -LiteralPath $oldDir -Destination $newDir -Force
        Write-Host ("  资源  {0}\{1} -> {0}\{2}" -f $kind, $oldModId, $ModId) -ForegroundColor Green
    }
}

# ---------------------------------------------------------------- 写回 gradle.properties
Write-GradleProp -Path $propsPath -Key 'mod_id' -Value $ModId
Write-GradleProp -Path $propsPath -Key 'mod_name' -Value $ModName
Write-GradleProp -Path $propsPath -Key 'mod_group_id' -Value $GroupId
Write-Host ''
Write-Host '=== gradle.properties 已更新 ===' -ForegroundColor Cyan
Write-Host ("  mod_id={0}  mod_name={1}  mod_group_id={2}" -f $ModId, $ModName, $GroupId)

# ---------------------------------------------------------------- 清理旧产物
if (-not $SkipClean) {
    foreach ($d in @('build', '.gradle')) {
        $p = Join-Path $root $d
        if (Test-Path -LiteralPath $p) {
            Remove-Item -LiteralPath $p -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
    Write-Host ''
    Write-Host '=== 已清理 build\ 与 .gradle\ ===' -ForegroundColor Cyan
}

# ---------------------------------------------------------------- 自检
Write-Host ''
Write-Host '=== 一致性自检 ===' -ForegroundColor Cyan
$problems = @()

$checkId = Read-GradleProp -Path $propsPath -Key 'mod_id'
if ($checkId -ne $ModId) { $problems += "gradle.properties 的 mod_id 仍是 $checkId" }

$mainNow = Join-Path $newPkgPath "$MainClass.java"
if (-not (Test-Path -LiteralPath $mainNow)) { $problems += "主类文件不存在：$mainNow" }
else {
    $mainText = [IO.File]::ReadAllText($mainNow)
    if ($mainText -notmatch ('MODID\s*=\s*"' + [regex]::Escape($ModId) + '"')) {
        $problems += "主类 MODID 常量与 mod_id 不一致"
    }
    if ($mainText -notmatch ('package\s+' + [regex]::Escape($newPackage) + ';')) {
        $problems += "主类 package 声明与目标包名不一致"
    }
}

$tomlPath = Join-Path $root 'src\main\templates\META-INF\neoforge.mods.toml'
if (Test-Path -LiteralPath $tomlPath) {
    $toml = [IO.File]::ReadAllText($tomlPath)
    if ($toml -notmatch 'modId="\$\{mod_id\}"') { $problems += 'neoforge.mods.toml 的 modId 不是 ${mod_id} 占位符' }
    if ($toml -match [regex]::Escape($oldModId)) { $problems += "neoforge.mods.toml 里仍残留旧 mod_id" }
}

$langDir = Join-Path $root "src\main\resources\assets\$ModId\lang"
if (-not (Test-Path -LiteralPath $langDir)) { $problems += "资源目录缺失：assets\$ModId\lang" }

if ($problems.Count -eq 0) {
    Write-Host '  全部通过 ✓' -ForegroundColor Green
}
else {
    foreach ($p in $problems) { Write-Host ("  ! {0}" -f $p) -ForegroundColor Yellow }
}

Write-Host ''
Write-Host '=== 下一步 ===' -ForegroundColor Cyan
Write-Host '  1. IDEA 里 File > Reload Gradle Project（或直接跑脚本：.\tools\build.ps1）'
Write-Host '  2. 若这是从模板复制出来的工程，并且带着模板的 .git，请重新初始化：'
Write-Host '       Remove-Item -Recurse -Force .git ; git init'
Write-Host '  3. 校验构建：.\tools\build.ps1'
Write-Host ''

if ($problems.Count -gt 0) { exit 1 }
