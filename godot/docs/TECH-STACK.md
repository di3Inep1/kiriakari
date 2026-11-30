# 雾灯町 · 第十三次钟声 — Godot 技术栈基线

> 本文件是 `godot/` 子项目的技术栈唯一说明。改动引擎版本、渲染器、导出目标、数据格式或目录约定时，必须同步更新本文件与 `project.godot`。

## 1. 一句话

Godot **4.7.2 标准版**（非 .NET）+ **GDScript 2.0**，`gl_compatibility` 渲染器，横屏 780×416 的 2D 像素解谜 RPG。单场景、纯代码搭 UI、内容由 `content/world.json` 驱动，导出 ARM64 / x86_64 的 Android APK，完全离线运行。

## 2. 引擎与运行时

证据全部来自 `project.godot`：

| 配置 | 值 | 键 |
| --- | --- | --- |
| 引擎版本 | 4.7（锁定 4.7.x） | `config/features=PackedStringArray("4.7", "GL Compatibility")` |
| 渲染器 | GL Compatibility（桌面与移动端） | `renderer/rendering_method`、`renderer/rendering_method.mobile` |
| 逻辑分辨率 | 780×416（横屏） | `display/window/size/viewport_width` / `viewport_height` |
| 窗口覆盖尺寸 | 780×416 | `window_width_override`、`window_height_override` |
| 拉伸 | `canvas_items` + `expand` | `display/window/stretch/*` |
| 像素风过滤 | 最近邻 | `textures/canvas_textures/default_texture_filter=0` |
| 纹理压缩 | ETC2/ASTC | `textures/vram_compression/import_etc2_astc=true` |
| 横屏锁定 | 手持方向 0（landscape） | `display/window/handheld/orientation=0` |
| 用户目录 | 自定义 `KiriakariGodot` | `application/config/custom_user_dir_name` |
| 主场景 | `res://main.tscn` | `run/main_scene` |
| 版本 | 0.5.1 | `application/config/version` |

## 3. 语言与代码风格

- 语言：**GDScript 2.0**（Godot 4 语法），无 C#、无 GDNative/GDExtension。
- **静态类型优先**：局部变量用 `:=` 推断，参数与返回值写类型注解，例如
  `func add_art(asset: Dictionary, art_name: String) -> void`、`static func point(value: Array) -> Vector2`。
- **无 autoload**：`project.godot` 没有 `[autoload]` 段，全局状态由组合根 `scripts/game.gd` 持有并显式注入。
- **无 `@export`**：不在检查器里配参数，全部常量写在脚本顶部，跨脚本共享靠 `class_name` + `preload`。
- **单场景**：整个游戏只有一个 `main.tscn`（`Node2D` + `game.gd`），HUD、地图、音频节点都在代码里 `new()` 后 `add_child`。
- 缩进用 **Tab**（Godot 默认），UTF-8 无 BOM，中文文案直接写字面量，不引入翻译表。

## 4. 分层结构

| 脚本 | 基类 | 职责 |
| --- | --- | --- |
| `scripts/game.gd` | `Node2D` | 组合根与总控：读档、场景切换、输入分发、对话/背包/图鉴/结局等界面流程 |
| `scripts/map_view.gd` | `Node2D` | 按纵深绘制地面、物件、角色、引灯光晕、雾与水面着色器 |
| `scripts/hud.gd` | `CanvasLayer` | 全部 UI：状态栏、对话框、按钮、CG 展示（`signal action(name: String)`） |
| `scripts/rules.gd` | `RefCounted` | 纯规则：阶段解锁、前方调查格、道具、机关、结局条件 |
| `scripts/story_actions.gd` | `RefCounted` | 调查分支的文案与状态变更 |
| `scripts/puzzle_panel.gd` | `RefCounted` | 四个机关的盘面逻辑（车站日期 / 神社灯序 / 档案编年 / 钟楼钟声） |
| `scripts/player_profile.gd` | `RefCounted` | 存档档案：合并、备份、跨设备导入导出 |
| `scripts/save_file.gd` | `RefCounted` | JSON 读写与校验的底层封装 |
| `scripts/score.gd` | `Node` | 背景乐、回忆变奏、钟声与提示音 |
| `scripts/clock_dial.gd` | `Button` | 钟面转盘控件 |
| `scripts/joystick.gd` | `Control` | 触屏虚拟摇杆（短拨一格 = 一次移动） |
| `scripts/opening_veil.gd` | `Control` | 启动与开场过场遮罩 |
| `scripts/atmosphere.gdshader` | — | 雾/暗角氛围着色器 |
| `scripts/water.gdshader` | — | 水面波纹着色器 |
| `tests/journey.gd` | `SceneTree` | 无头端到端流程测试 |
| `tests/shots.gd` | `SceneTree` | 横屏多场景截图脚本 |

依赖方向：`game.gd` → 其他全部；`map_view` / `hud` / `score` 只被实例化，不反向调用 `game`；`rules` / `story_actions` / `puzzle_panel` / `player_profile` / `save_file` 不碰节点树，可单独测试。

## 5. 数据与资源管线

- **唯一场景数据源**：`content/world.json`（约 90 KB）
  - `layout`：全局布局参数；
  - `maps`：每个 zone 的 `width/height/solids/gates/lights/water/buildings/scenery/props`；
  - `story`：`zones/clues/memories/endings/sceneryEcho/characters/puzzleNames/hints`。
- **命名约定**（代码里拼字符串加载，必须一致）：
  - 地面：`content/<zone>-ground.png`（`map_view.gd` 用 `state.zone` 拼）；
  - 物件与建筑：`content/<art>.png`，图名来自 `asset.art` / `asset.variant`；
  - CG：`content/<cg id>.png`；立绘：`content/portraits.png`；道具图标：`content/item-icons-48.png`；
  - 字体：`content/KiriakariUI.ttf`（Noto Sans SC 子集，许可证 `content/NotoSansSC-OFL.txt`）。
- **导入产物入库**：`.import` 与 `.uid` 一并提交，新人或 CI 不必先开编辑器即可得到一致资源。
- **生成工具**（都不参与运行时）：
  - `tools/import-web.cjs`：从网页仓库同步场景与素材（Node 22+，本机 Chromium，可用 `CHROME_PATH` 指定）；
  - `tools/generate-audio.cjs`：合成配乐；
  - `tools/subset-font.py`：按项目文本裁中文字库（需 FontTools）；
  - `tools/map-export.js`：导出地图数据。
- 像素基线：`TILE = 32`（`map_view.gd`），逻辑分辨率 780×416 对应 24 格宽 × 13 格高。

## 6. 构建与发布

导出预设（`export_presets.cfg`）：

| 预设 | 包名 | 架构 | 用途 |
| --- | --- | --- | --- |
| Android | `com.kiriakari.thirteenthbell.godot` | arm64 + x86_64 | 测试版，含模拟器 |
| Android ARM64 | `com.kiriakari.thirteenthbell.godot` | arm64 | 测试版，小体积 |
| Android Release | `com.kiriakari.thirteenthbell.mobile` | arm64 + x86_64 | 发布版 |
| Android ARM64 Release | `com.kiriakari.thirteenthbell.mobile` | arm64 | 发布版，小体积 |

- 导出过滤：`export_filter=all_resources`，`include_filter=content/world.json,content/NotoSansSC-OFL.txt`，`exclude_filter=tests/*,tools/*,build/*`，`script_export_mode=2`。
- 工具链：Godot 4.7.2 **导出模板** + **JDK 17** + **Android SDK**（`build-tools;34.0.0`、`platform-tools`、`platforms;android-35`）。
- 工具链全部装在工作区内、由 `pwsh godot/tools/setup-android.ps1` 一键准备（可重复执行，已有则跳过）：

  | 组件 | 位置 |
  | --- | --- |
  | Android SDK | `<repo>/.android-sdk/`（cmdline-tools、platform-tools、build-tools/34.0.0、platforms/android-35） |
  | 导出模板 | `godot/.godot-home/Roaming/Godot/export_templates/4.7.2.stable/`（只取 `android_debug.apk`、`android_release.apk`） |
  | 调试 keystore | `godot/.godot-home/debug.keystore`（alias `androiddebugkey`，口令 `android`） |

- `export` 会把 `ANDROID_HOME`、`ANDROID_SDK_ROOT`、`JAVA_HOME`、`APPDATA`、`TEMP` 临时指向工作区内路径（无头导出不会因为用户目录不可写而失败），退出后恢复。
- 签名：调试包由 Godot 自带 debug keystore 自签，可直接装（实测 `minSdk 24`、`targetSdk 36`、`arm64-v8a`）。发布包必须另配 release keystore（预设里 `keystore/release`、`keystore/release_user`，口令走 `export_credentials.cfg`），证书与口令**不入库**；当前仓库未配置。
- 权限：`permissions/internet=false`，完全离线。

## 7. 验证

| 检查 | 命令 | 覆盖 |
| --- | --- | --- |
| 环境自检 | `pwsh godot/tools/godot.ps1 doctor` | 引擎版本、导出模板、JDK、Android SDK |
| 数据校验 | `node godot/tools/verify-content.cjs` | world.json 网格 / 素材引用 / 资源导入 |
| 端到端 | `pwsh godot/tools/godot.ps1 test` | 真实移动、调查、存档、九图连通、机关、四种结局 |
| 代码风格（可选） | `pwsh godot/tools/godot.ps1 lint` | 装了 gdtoolkit 时跑 `gdlint` |

## 8. 本地环境

`godot/tools/godot.ps1` 负责定位引擎并封装常用任务，解析顺序：

1. `$env:GODOT_BIN`（显式指定，最优先）；
2. `godot/.godot-bin/` 里解压的固定版本（优先 `*_console.exe`，命令行输出更干净；该目录**不入库**）；
3. `PATH` 里的 `godot` / `godot4`；
4. 常见安装目录（`%LOCALAPPDATA%\Programs\Godot\Godot_v*_win64.exe` 等）。

首次准备：从 [4.7.2-stable](https://github.com/godotengine/godot/releases/tag/4.7.2-stable) 下载 `Godot_v4.7.2-stable_win64.exe.zip`，解压到 `godot/.godot-bin/` 即可，脚本会自己找到它。

Android 出包再补两步：`pwsh godot/tools/setup-android.ps1`（SDK + 导出模板 + 调试 keystore，约 1.5 GB 下载），以及 JDK 17（`JAVA_HOME`）。装完 `doctor` 的 Android 一行会列出 platforms/build-tools 版本。

版本要求从 `project.godot` 的 `config/features` 读取（当前 `4.7`），只校验 major.minor，patch 不限；不匹配直接报错退出。

| 命令 | 作用 |
| --- | --- |
| `doctor` | 打印引擎路径/版本与 Android 工具链状态，缺什么提示怎么补 |
| `version` | 只打印版本 |
| `import` | `--headless --import`，刷新 `.godot/` 与资源索引 |
| `run` | 有窗口启动游戏 |
| `editor` | 打开编辑器 |
| `test` | 用独立用户目录跑 `tests/journey.gd` |
| `export -Preset "Android ARM64"` | 无头导出 APK 到 `build/` |
| `lint` | 可选 gdtoolkit 检查 |
| `clean -Force` | 删除 `.godot/` 缓存 |

## 9. 编辑器

`.vscode/` 提供：`geequlim.godot-tools` 推荐扩展、`.gd` 用 Tab 的缩进规则、任务面板里的 Godot 命令（导入 / 运行 / 测试 / 校验 / 环境检查）。`.editorconfig` 与 `.gitattributes` 保证 GDScript 用 Tab、LF、UTF-8 入库。

## 10. 硬约束（动手前先看）

- 引擎必须是 **4.7.x**。跨大版本升级要同时改 `config/features`、重装对应导出模板、重导 `.import`，并在 README 与本文件记录。
- 渲染器保持 `gl_compatibility`：要照顾老 Android 设备，项目也没用到 Forward+ 专属特性。
- 新增 zone 必须三件套：`world.json` 的 `maps.<zone>`、`story.zones.<zone>`、`content/<zone>-ground.png`，否则 `verify-content.cjs` 会失败。
- 新增素材放进 `content/` 并提交 `.import`；不要手写 `.import`，用 `godot.ps1 import` 生成。
- 提交前的最低门槛：`node godot/tools/verify-content.cjs` 与 `pwsh godot/tools/godot.ps1 test` 都要通过。
