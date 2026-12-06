# tools —— 模板工具脚本

这个目录是模板的"脚手架层"，两个脚本覆盖日常 90% 的操作。**脚本本身不含任何项目专属名称**，可以直接跟着模板复制走。

---

## 1. `init-project.ps1` —— 把模板变成独立工程

做五件事：改 `gradle.properties` 的 mod_id / mod_name / mod_group_id、改 Java 包名与主类名（含文件名）、重命名 `assets/<modid>` 与 `data/<modid>`、同步更新 build.gradle / mods.toml / README / docs 里的旧名称、清掉 `build\` 与 `.gradle\`。

```powershell
# 最常用：默认用「当前目录名」当 mod_id
.\tools\init-project.ps1

# 终端自定义名称
.\tools\init-project.ps1 -ModId pixel_trader -ModName "Pixel Trader"

# 只换显示名，包名不动
.\tools\init-project.ps1 -ModName "宝可梦交易台"

# 换 group（会连带重命名整个包路径）
.\tools\init-project.ps1 -ModId poketrader -GroupId com.yourname
```

参数规则：
- `-ModId` 必须匹配 `^[a-z][a-z0-9_]{1,63}$`，非法字符自动转下划线；
- 不传 `-ModName` 时自动把 `pokemon_trader` 转成 `Pokemon Trader`；
- 不传 `-MainClass` 时自动算成 `PascalCase(ModId) + Mod`，例如 `PokemonTraderMod`；
- 包名 = `GroupId.ModId`，主类、配置类、客户端类会跟着一起改名；
- 脚本末尾会做一致性自检（mod_id / 主类 MODID / package / mods.toml 占位符 / 资源目录），有问题会列出并以退出码 1 结束。

> ⚠️ 从模板复制出来的目录如果带着模板的 `.git`，记得自己重来一遍：
> `Remove-Item -Recurse -Force .git ; git init`。脚本不会动 `.git`。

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

## 3. 模板套用完整流程

```powershell
# ① 复制模板（不要动模板母本）
Copy-Item -Recurse E:\ideaHome\poketrader E:\ideaHome\newmod

# ② 清掉模板遗留的版本库与旧产物
Set-Location E:\ideaHome\newmod
Remove-Item -Recurse -Force .git -ErrorAction SilentlyContinue
Remove-Item -Recurse -Force build, .gradle -ErrorAction SilentlyContinue

# ③ 初始化（默认取目录名 newmod 作为 mod_id）
.\tools\init-project.ps1 -ModName "New Mod"

# ④ 一键构建（模板已经把依赖缓存跑热，默认离线）
.\tools\build.ps1

# ⑤ 进 IDEA 打开目录，File > Reload Gradle Project
```

首次在一台机器上用模板，需要先让缓存热起来一次：

```powershell
.\tools\build.ps1 -Online
```

跑通之后，同一台机器上后续所有模组工程都可以纯离线（`--offline`）构建。

---

## 4. 脚本改造约定

- 两个脚本都支持 `-Dir`，可以从任意目录对指定工程执行；
- 文本替换只处理 `.java/.gradle/.properties/.toml/.json/.md/.txt/.yml` 这类文本，跳过 `build`、`.gradle`、`.git`、`.idea`、`run`、`out`、`tools` 目录；
- 脚本内不写死任何项目名（唯一出现 `poketrader` 的地方是 `build.ps1` 里的示例注释）。
