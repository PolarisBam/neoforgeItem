<#
.SYNOPSIS
    在工程里初始化 .loop\ 交接目录（DSH <-> 豆包 <-> 人 的文件握手）。

.DESCRIPTION
    建出 .loop\README.md、next-task.md、report.md、history\，并把 .loop/ 写进 .gitignore。
    幂等：已存在的 next-task.md / report.md 默认不动，加 -Force 才覆盖。
    不碰 git、不碰源码、不需要联网。

.EXAMPLE
    .\tools\loop-init.ps1

.EXAMPLE
    .\tools\loop-init.ps1 -Dir E:\DSHWork\newmod

.EXAMPLE
    .\tools\loop-init.ps1 -Force
#>
[CmdletBinding()]
param(
    [string]$Dir = ".",
    [switch]$Force
)

$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding($false)

function Write-Utf8 {
    param([string]$Path, [string]$Text)
    [System.IO.File]::WriteAllText($Path, $Text, $utf8)
}

# ---------- 定位工程 ----------
if (-not (Test-Path -LiteralPath $Dir)) {
    Write-Host "[x] 目录不存在: $Dir" -ForegroundColor Red
    exit 1
}
$root = (Resolve-Path -LiteralPath $Dir).Path

if (-not (Test-Path -LiteralPath (Join-Path $root 'build.gradle'))) {
    Write-Host "[x] 这里不像一个 mod 工程（找不到 build.gradle）: $root" -ForegroundColor Red
    Write-Host "    请在工程根目录运行，或用 -Dir 指定工程路径。" -ForegroundColor Yellow
    exit 1
}

$loop = Join-Path $root '.loop'
$history = Join-Path $loop 'history'
if (-not (Test-Path -LiteralPath $history)) {
    New-Item -ItemType Directory -Path $history -Force | Out-Null
}

$created = 0
$skipped = 0

# ---------- 1. README.md ----------
$readmePath = Join-Path $loop 'README.md'
$readmeText = @'
# .loop —— 交接目录（本地，不入库）

三方靠文件说话，不靠复制粘贴聊天记录。

| 文件 | 谁写 | 谁读 |
| --- | --- | --- |
| `next-task.md` | 豆包（架构/验收方） | **DSH 开工第一件事读**。有它就以它为准；没有才回退读 `AGENTS.md` + `DEV-STATE.md` |
| `report.md` | DSH（收工覆盖写） | 豆包。每轮覆盖，不追加 |
| `history/` | DSH（每轮复制一份） | 只在回溯时读 |

## DSH 的义务

1. 开工先读 `next-task.md`；缺失或为空则读 `AGENTS.md` + `DEV-STATE.md`。
2. 只做任务书里列的几件事，不做"顺手优化"。
3. 收工写四段式汇报到 `report.md`：改动 / 验证 / 未验证 / 下一步。
4. 验证必须贴**命令原文 + 原始输出关键行**，没贴就算未验证。
5. 把 `report.md` 复制一份到 `history/<YYYYMMDD-HHmm>-<任务号>.md`。
6. 不 commit、不 push（除非任务书明确授权）。

## 人的义务

1. 给 DSH 一句话：`读 .loop/next-task.md 干活`
2. 给豆包一句话：`它完了`

## 约定

- 本目录已写进 `.gitignore`，不要提交。
- 不放密钥、不放 token，只放任务与汇报。
- 丢失无妨：没有 `next-task.md` 时 DSH 会回退到 `AGENTS.md` + `DEV-STATE.md`。
'@

if ((Test-Path -LiteralPath $readmePath) -and -not $Force) {
    Write-Host "[=] 跳过 .loop\README.md（已存在）" -ForegroundColor DarkGray
    $skipped++
} else {
    Write-Utf8 -Path $readmePath -Text $readmeText
    Write-Host "[+] .loop\README.md" -ForegroundColor Green
    $created++
}

# ---------- 2. next-task.md ----------
$taskPath = Join-Path $loop 'next-task.md'
$taskText = @'
# R-001 · （标题：一句话说清这轮做什么）

> 本文件由豆包维护。DSH：**开工第一件事读这里**，以本文件为准；为空才回退 `AGENTS.md` + `DEV-STATE.md`。

## 只做这几件

1. （文件路径）：（改成什么）
2. 

## 不许做

- 不 commit、不 push
- 不动 `build.gradle` / `gradle.properties` 里的依赖与版本
- 不加新物品 / 新组件 / 新数值（除非上面点名）
- 不碰与本任务无关的目录

## 验收标准（必须贴原始输出）

- `.\tools\build.ps1` → 必须出现 `BUILD SUCCESSFUL`
- 实机：`.\tools\build.ps1 -Run` → （看什么、搜什么、预期看到什么）
- 解包核对：`jar tf build\libs\*.jar` → （应包含什么）

## 完成后

把四段式汇报**覆盖**写到 `.loop\report.md`，再复制一份到 `.loop\history\<YYYYMMDD-HHmm>-R001.md`。
'@

if ((Test-Path -LiteralPath $taskPath) -and -not $Force) {
    Write-Host "[=] 跳过 .loop\next-task.md（已存在，加 -Force 才覆盖）" -ForegroundColor DarkGray
    $skipped++
} else {
    Write-Utf8 -Path $taskPath -Text $taskText
    Write-Host "[+] .loop\next-task.md" -ForegroundColor Green
    $created++
}

# ---------- 3. report.md ----------
$reportPath = Join-Path $loop 'report.md'
$reportText = @'
# 汇报 · R-___（覆盖写，不要追加）

## 改动

（文件 — 改了什么，逐条列；末尾必须写"未 commit、未 push"）

## 验证

（命令 → 原始输出关键行；实机看了什么 → 结论。没贴命令输出的不算验证）

## 未验证

（明确列出没测的部分和原因；确实没有就写"无"）

## 下一步

（建议动作 + 需要人拍板的问题）
'@

if ((Test-Path -LiteralPath $reportPath) -and -not $Force) {
    Write-Host "[=] 跳过 .loop\report.md（已存在，加 -Force 才覆盖）" -ForegroundColor DarkGray
    $skipped++
} else {
    Write-Utf8 -Path $reportPath -Text $reportText
    Write-Host "[+] .loop\report.md" -ForegroundColor Green
    $created++
}

# ---------- 4. .gitignore ----------
$gitignorePath = Join-Path $root '.gitignore'
$ignoreAdded = $false
$ignoreText = ''
if (Test-Path -LiteralPath $gitignorePath) {
    $ignoreText = [System.IO.File]::ReadAllText($gitignorePath)
}
if ($ignoreText -notmatch '(?m)^\s*\.loop/?\s*$') {
    $base = $ignoreText.TrimEnd()
    if ($base.Length -gt 0) { $base = $base + "`r`n`r`n" }
    $block = "### 交接目录（本地，不入库）`r`n.loop/`r`n"
    Write-Utf8 -Path $gitignorePath -Text ($base + $block)
    Write-Host "[+] .gitignore 追加 .loop/" -ForegroundColor Green
    $ignoreAdded = $true
} else {
    Write-Host "[=] .gitignore 已有 .loop/（跳过）" -ForegroundColor DarkGray
}

# ---------- 汇总 ----------
Write-Host ""
Write-Host "工程  : $root" -ForegroundColor Cyan
Write-Host "新建  : $created 个文件；跳过 $skipped 个已存在文件" -ForegroundColor Cyan
if (-not $ignoreAdded) { Write-Host "忽略  : .loop/ 已在 .gitignore 中" -ForegroundColor DarkGray }

$ignored = git -C $root check-ignore -v .loop/report.md 2>$null
if ($LASTEXITCODE -eq 0 -and $ignored) {
    Write-Host "校验  : .loop 已被 git 忽略 ✓" -ForegroundColor Green
} else {
    Write-Host "校验  : 无法确认 .loop 被忽略（可能不是 git 仓库，或忽略规则未生效）" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "接下来：" -ForegroundColor Cyan
Write-Host "  1) 编辑 .loop\next-task.md，写清这一轮唯一要做的事和验收标准"
Write-Host "  2) 对 DSH 说：读 .loop/next-task.md 干活"
Write-Host "  3) DSH 收工后对豆包说：它完了"
Write-Host ""
