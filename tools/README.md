# tools —— 模板工具脚本

这个目录是模板的"脚手架层"，三个脚本覆盖日常 90% 的操作。**脚本本身不含任何项目专属名称**，可以直接跟着模板复制走。

---

## 1. `init-project.ps1` —— 把模板变成独立工程

做六件事：改 `gradle.properties` 的 mod_id / mod_name / mod_group_id、改 Java 包名与主类名（含文件名）、重命名 `assets/<modid>` 与 `data/<modid>`、同步更新 build.gradle / mods.toml / README / docs 里的旧名称、**切换 git 仓库身份**、清掉 `build\` 与 `.gradle\`。

```powershell
# 最常用：clone 模板后直接跑，用「当前目录名」当 mod_id，并切断与模板的 git 联系
.\tools\init-project.ps1

# 终端自定义名称，并直接绑定新仓库
.\tools\init-project.ps1 -ModId pixel_trader -ModName "Pixel Trader" `
    -GitRemote https://github.com/you/pixel_trader.git

# 只换显示名，包名和 git 都不动
.\tools\init-project.ps1 -ModName "宝可梦交易台" -SkipGit

# 想保留模板的提交历史
.\tools\init-project.ps1 -KeepGitHistory
```

参数规则：
- `-ModId` 必须匹配 `^[a-z][a-z0-9_]{1,63}$`，非法字符自动转下划线；
- 不传 `-ModName` 时自动把 `pokemon_trader` 转成 `Pokemon Trader`；
- 不传 `-MainClass` 时按 `PascalCase(ModId)` 生成，已经在 `Mod` 结尾就不重复追加（`demo_mod` → `DemoMod`，`poketrader` → `PoketraderMod`）；
- 包名 = `GroupId.ModId`，主类、配置类、客户端类会跟着一起改名；
- 脚本末尾会做一致性自检（mod_id / 主类 MODID / package / mods.toml 占位符 / 资源目录），有问题会列出并以退出码 1 结束。

### git 处理（防覆盖模板）

`git clone` 模板后，`origin` 指向模板仓库，直接 `commit + push` 会覆盖模板。脚本默认这样处理：

| 场景 | 行为 |
|---|---|
| 默认（有 `.git`） | **删除 `.git` 重新 init** → 提交 `template: <名字> 基线` 到 `main` → 切到 `mod/<modid>` 开发分支 |
| 默认（无 `.git`） | 同上，直接 `git init` 并建立两条分支 |
| `-GitRemote <url>` | 初始化后把 `origin` 设为该地址，并提示首推命令 |
| `-KeepGitHistory` | 不删历史，只创建 `mod/<modid>` 分支；origin 若仍指向模板会黄色告警 |
| `-SkipGit` | 完全不碰 git |

**安全拦截**：如果工作区有未提交改动，默认模式会直接中止（退出码 2），避免删 `.git` 时把改动一起丢掉。确认可以丢弃时加 `-Force`；或者先提交再重跑。

> 注意：`-KeepGitHistory` 不会自动改 origin。若仓库本来就是你自己 fork 的模板，这个模式更合适。

---

## 2. `build.ps1` —— 一键检查 + 构建

```powershell
# 默认：用完缓存就离线构建，然后生成客户端运行类路径
.\tools\build.ps1

# 强制联网（新增依赖、换 NeoForge 补丁版本时用）
.\tools\build.ps1 -Online

# 构建完直接启动客户端
.\tools\build.ps1 -Run

# 构建 + 数据生成
.\tools\build.ps1 -Data
```

脚本执行的检查：

| 检查项 | 处理方式 |
|---|---|
| JDK 21 | 依次探测 `JAVA_HOME`、`E:\jdk21`、`D:\jdk21`、`C:\Program Files\Eclipse Adoptium` 等，命中 21 就临时设置 `JAVA_HOME`；找不到直接报错退出 |
| neoforge 构件缓存 | 校验 `modules-2` 里 6 个必需文件（pom / module / universal / userdev / sources / **moddev-config.json**） |
| Minecraft 资源缓存 | 校验 `neoformruntime\assets\objects` 存在且文件数正常 |
| 构建模式 | 缓存齐 → `--offline`；缓存缺 → 自动转联网并提示缺什么 |

输出：`build\libs\<mod_id>-<version>.jar`，并打印耗时。

---

## 3. `loop-init.ps1` —— 初始化 `.loop\` 交接目录

给"DSH 写代码 / 豆包定任务 / 人拍板"这套流程打地基。只建文件，不碰源码、不碰 git、不需要联网。

```powershell
# 在工程根目录
.\tools\loop-init.ps1

# 对别的工程执行
.\tools\loop-init.ps1 -Dir E:\ideaHome\newmod

# 重置任务书和汇报模板（会覆盖已写内容）
.\tools\loop-init.ps1 -Force
```

生成的东西：

| 路径 | 内容 |
|---|---|
| `.loop\README.md` | 三方义务约定（DSH 读 / 豆包读 / 人看） |
| `.loop\next-task.md` | 任务书模板（豆包填：只做什么、不许做什么、验收标准） |
| `.loop\report.md` | 四段式汇报模板（DSH 每轮覆盖写） |
| `.loop\history\` | 历史汇报存档目录 |
| `.gitignore` | 追加 `.loop/`（已存在则跳过） |

行为约定：

- **幂等**：已有的 `next-task.md` / `report.md` 默认**不覆盖**，要重置加 `-Force`；
- **校验**：要求目录里有 `build.gradle`，否则报错退出（退出码 1），防止在错误目录生成；
- **自检**：结束时用 `git check-ignore` 确认 `.loop` 已被忽略，不是 git 仓库时给黄色提示；
- **编码**：脚本带 UTF-8 BOM，Windows PowerShell 5.1 下中文不乱码。

配套的读取侧（豆包用，不在仓库里）：`loop-read.mjs` 直接解析 DSH 会话日志，DSH 忘写汇报时兜底。协议全文见知识库 `03-知识库\MC开发\08-AI协作工作流.md`。

---

## 4. 模板套用完整流程

### 方式 A：clone（推荐，模板在 GitHub 上）

```powershell
# ① 克隆模板到新项目目录（目录名会成为默认 mod_id）
git clone https://github.com/PolarisBam/neoforgeItem.git E:\ideaHome\newmod
Set-Location E:\ideaHome\newmod

# ② 初始化：自动切断与模板仓库的 git 联系，切到 mod/newmod 分支
.\tools\init-project.ps1 -ModName "New Mod"

# ③ 新建你自己的远端仓库后，绑定并首推
git remote add origin https://github.com/you/newmod.git
git push -u origin main
git push -u origin mod/newmod

# ④ 一键构建（缓存已热，默认离线）
.\tools\build.ps1

# ⑤ 初始化 .loop\ 交接目录（用 AI 协作流程时才有意义）
.\tools\loop-init.ps1
```

### 方式 B：本地复制目录

```powershell
Copy-Item -Recurse E:\ideaHome\poketrader E:\ideaHome\newmod
Set-Location E:\ideaHome\newmod
.\tools\init-project.ps1 -ModName "New Mod"   # 自带 .git 时会自动重来一遍
.\tools\build.ps1
```

首次在一台机器上用模板，需要先让缓存热起来一次：

```powershell
.\tools\build.ps1 -Online
```

跑通之后，同一台机器上后续所有模组工程都可以纯离线（`--offline`）构建。

---

## 5. 分支约定

```
main              纯模板基线，不写业务代码
mod/<modid>       每个模组的开发分支
```

- 模板改进（`tools/`、`build.gradle` 等公共文件）回 `main` 后，用 `git checkout main -- tools/` 单独同步到各开发分支，**不要整分支 merge**（改名差异会导致全仓库冲突）；
- 每个模组建议一个独立克隆目录，这样目录名 = modid，`init-project.ps1` 零参数即可。

---

## 6. 脚本改造约定

- 三个脚本都支持 `-Dir`，可以从任意目录对指定工程执行；
- 文本替换只处理 `.java/.gradle/.properties/.toml/.json/.md/.txt/.yml` 这类文本，跳过 `build`、`.gradle`、`.git`、`.idea`、`run`、`out`、`tools` 目录；
- 脚本内不写死任何项目名（唯一出现 `poketrader` 的地方是 `build.ps1` 里的示例注释）。
