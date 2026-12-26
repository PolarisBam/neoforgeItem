# Pokemon Trader

基于 NeoForge 1.21.1（loader 21.1.248）的 Minecraft 模组工程，同时作为本机后续模组开发的**工程模板**使用。

目标功能：把宝可梦的"右键以物换物"交互做成可自动化的方块交易台。

---

## 快速开始

```powershell
# 一键检查 + 构建（缓存齐时全程离线）
.\tools\build.ps1

# 构建并启动客户端
.\tools\build.ps1 -Run

# 强制联网（新增依赖 / 升级 NeoForge 时）
.\tools\build.ps1 -Online
```

离线构建、镜像源、缓存迁移的完整说明见 [`docs/离线构建指南.md`](docs/离线构建指南.md)。

> 给 AI 编码工具（DSH / Claude Code / Cursor）的协作约定写在 [`AGENTS.md`](AGENTS.md)：
> 默认离线构建、不擅自提交、改完必须构建通过。工具会自动读取，人也要读一遍。

---

## 目录结构

```
poketrader/
├─ build.gradle                     构建脚本（仓库已指向 neoforged.forgecdn.net 镜像）
├─ gradle.properties                版本号 + 模组元信息（mod_id / mod_name / mod_group_id）
├─ docs/
│   └─ 离线构建指南.md              无代理环境下如何构建、缓存怎么备份迁移
├─ tools/
│   ├─ init-project.ps1             模板改名脚本（mod_id / 包名 / 主类 / 资源目录）
│   ├─ build.ps1                    一键检查 + 构建脚本
│   └─ README.md                    脚本用法与模板套用流程
└─ src/main/
    ├─ java/com/polarisbam/poketrader/
    │   ├─ PoketraderMod.java        主入口，声明 MODID / LOGGER，挂注册表与配置
    │   ├─ PoketraderModClient.java  仅客户端逻辑入口
    │   └─ PoketraderConfig.java     通用配置（common）
    ├─ resources/assets/poketrader/lang/{en_us,zh_cn}.json
    └─ templates/META-INF/neoforge.mods.toml   模组元数据（用 ${mod_id} 等占位符展开）
```

---

## 命名一致性（改名前必看）

`mod_id` 出现在三处，任何一个不一致都会导致加载失败或资源丢失：

1. `gradle.properties` → `mod_id`
2. `src/main/templates/META-INF/neoforge.mods.toml` → `modId="${mod_id}"`（占位符，不用手改）
3. 主类 `@Mod(...)` 与 `MODID` 常量

手工改很容易漏，建议统一走脚本：

```powershell
.\tools\init-project.ps1 -ModId 新modid -ModName "新显示名" -GroupId com.xxx
```

脚本会自动完成包重命名、主类改名、资源目录改名，并在结尾做一次一致性自检。

---

## 从模板新建工程的流程

```powershell
# ① 克隆模板
git clone https://github.com/PolarisBam/neoforgeItem.git E:\ideaHome\newmod
Set-Location E:\ideaHome\newmod

# ② 一键改名 + 切断与模板的 git 联系
#    默认会删掉指向模板的 .git，重新 init 并切到 mod/newmod 分支
.\tools\init-project.ps1

# ③ 绑定你自己的远端仓库
git remote add origin https://github.com/you/newmod.git
git push -u origin main
git push -u origin mod/newmod

# ④ 构建
.\tools\build.ps1
```

模板母本跑通一次 `-Online` 之后，同一台机器上后续工程都可以纯离线构建。

### 分支约定

```
main            纯模板基线，不写业务代码
mod/<modid>     每个模组的开发分支
```

git 处理细则（`-GitRemote` / `-KeepGitHistory` / `-SkipGit` / `-Force`）见 [`tools/README.md`](tools/README.md)。

---

## 版本要求

| 项 | 版本 |
|---|---|
| JDK | 21 |
| Gradle（wrapper） | 9.2.1 |
| ModDevGradle | 2.0.149 |
| Minecraft | 1.21.1 |
| NeoForge | 21.1.248 |
