# 《雾灯町：第十三次钟声》完成度评估

> 评估对象：`E:\jrpg`（kiriakari-the-thirteenth-bell v1.0.0）
> 评估口径：以宿主内置 **Game Studio 插件**（精灵素材流程 / 试玩流程 / 界面规范 / 架构规范 / 发布流程）为参照，同时按"作品本体"独立打分。
> 评估时间：2026-11；初评基线：`626a23c`。
> 后续更新（2026-11-30）：Web 版已扩充至 9 处场景（新增 `tower-trail` 钟楼山道与 3 张新 CG）、47 项单测全绿、构建期源图外置到 `art-src/`；仓库确立 **GitHub Pages（Web）+ Godot 4.7.2（Android）** 双端并行路线，移除早期 Android WebView 壳。

---

## 0. 结论摘要

| 视角 | 完成度 | 一句话结论 |
| --- | --- | --- |
| **作品本体**（可玩、可通关、可发布） | **≈ 90%** | 内容完整、可四结局通关、已上线，只差"打磨型"工作 |
| **工程与架构**（分层、规则可测、零依赖） | **≈ 92%** | 规则与表现分离得很干净，12 模块职责清晰 |
| **质量保障**（单测 + 端到端） | **≈ 85%** | 43 项规则测试全绿，E2E 脚本齐备但未在 CI 常态化 |
| **发布与运维** | **≈ 90%** | dist 构建 + Pages 工作流 + 版本戳校验齐备 |
| **Game Studio 插件流水线** | **≈ 15%** | 未登记：无 `game.json`、无 `.studio/`、无 `__gameState` 契约 |

**核心判断**：这是一款**已完成度很高的作品**，而不是一个半成品。它没有被 Game Studio 登记，但 Game Studio 在 `docs/history/GAME-STUDIO-ASSESSMENT.md` 里被明确定位为**制作与验收规范**，其"玩法状态留在规则模块、渲染器只管表现、素材固定索引"的架构要求，本项目逐条满足。

---

## 1. 项目速览

| 项 | 数值 |
| --- | --- |
| 运行时模块 | 12 个 UMD（`window.Kiri*`，Node 可 require） |
| 源码规模 | 3,174 行；JS 182,789 B；CSS 49,341 B |
| 最大文件 | `game.js` 631 行 / 62,260 B（主循环 + UI + 存档 + 输入） |
| 美术 | `assets/` 53 张 PNG，62 MB，全部 image_gen 生成，运行时不请求远程资源 |
| 文档 | `docs/` 22 篇 Markdown |
| 截图 | 根目录 50 张 `preview-*.png` |
| 依赖 | **零运行时依赖**，Node ≥ 18（仅开发期） |

---

## 2. 内容完成度：100%

- **章节**：序章 + 四章 + 终章，四结局全部可达成（I 始发列车 / II 永夜的守灯人 / III 无名之晨 / IV 与你重逢的黎明）。
- **区域**：8 个可进入场景 —— 雾灯车站、灯见街、月见神社、旧校书库、十三刻钟楼、渡灯桥，外加两处室内（站房候车室、凪家制灯铺，含 `parent`/`returnAt` 回位）。
- **互动点**：`data.js` 中 50 处 `action`（调查 / 人物 / 传送 / 谜题 / 回忆）。
- **叙事道具**：4 段回忆（photo / crane / tape / names）、8 条线索、3 个约定（莲 / 凪 / 栞）。
- **谜题**：4 个，均为"线索在回忆里、机关在现世里"的双时空设计，每个带 3 层递进提示。
- **元系统**：结局回溯（回到最后选择）、结局之书（独立收藏）、背包、手记。
- **文案**：谜题提示、场景回响（`sceneryEcho`）、结局正文均为成稿中文，无占位文本。

> 结论：**故事线闭合，无断头路**。`core.missingForDawn()` / `canEnd()` 保证所有回忆与约定都能在终章前补齐，不存在永久封路。

---

## 3. 系统与规则：95%

`core.js`（164 行，VERSION=2）是一个**纯函数规则层**，不碰 DOM、不碰 Canvas：

- 状态机：`newGame / explore / useItem / solvePuzzle / finish / restore`
- 查询：`canVisit / puzzleAvailable / missingForDawn / canEnd / objective`
- 资源：8 件道具（`ITEMS`）、8 条线索（`CLUES`）、15 个剧情旗标（`FLAGS`）
- 校验集中：`explore(state, action)` 统一检查"地点 + 前置 + 材料"并自动 `consume`，避免 UI 层散落 if

**这是全项目最值钱的部分**：浏览器与 Node 测试共用同一份规则，`tests/core.test.cjs` 才能写出 35 条不依赖画面的断言。

---

## 4. 表现层：90%

| 子系统 | 实现 | 完成度 |
| --- | --- | --- |
| 渲染 | `world.js` 正交投影、分层 DOM（scenery / furniture / buildings）、地面离屏缓存 | 100% |
| 光照 | `lighting.js` 提灯三态（未点亮 / 余烬 / 火焰，32 与 48 两套贴图）、雾、颗粒 | 100% |
| 移动 | `movement.js` 帧率无关格子步进（0.13 s/格）、四向行走帧 | 100% |
| 家具 | `furniture.js` 整格预制，美术 / 碰撞 / 交互共用同一几何 | 100% |
| 音频 | `audio.js` 本地合成，**默认关闭** | 70% |
| 语音 / 战斗 | 无（设计上不需要） | — |

美术全部内置，**运行时不发起任何远程图片或字体请求** —— 这一点对离线可玩与隐私都成立。

---

## 5. 工程与质量：85%

**已通过（本机实测）**
- `node tests/core.test.cjs` → **35/35**
- `node tests/movement.test.cjs` → **8/8**
- 合计 **43 项**，与 `docs/QA.md` 记载一致

**脚本齐备但未常态化**
- `tests/browser.cjs`（476 行，CDP 直连 headless Chrome）覆盖：完整通关、四谜题、四结局、结局回溯、手动存读档、刷新续玩、真实键盘移动与 Q 切换、1440×960 与 390×844 双视口无横向溢出、RGBA 透明通道、错误 0
- 另有 11 个专项开关（`--opening-only` / `--lighting-only` / `--mobility-*` 等），可单点出图比对

**环境限制（非项目缺陷）**
- `npm test` 在本沙箱报 `Error: spawn EPERM (errno -4048)`：`node --test` 需要派生子进程，被沙箱拦截；直接 `node <file>` 运行则全绿。

**技术债**：无 TODO / FIXME；`server-output.log`、`server-error.log` 属运行残留，可加进 `.gitignore`。

---

## 6. 发布与运维：90%

- `npm run build` → `scripts/build-pages.cjs` 组装 `dist/`：只拷贝运行文件与 `assets/`，写 `.nojekyll`，并做两道校验：
  1. `index.html` 注入 `?v=<sha256 前 12 位>` 版本戳（规则 / 地图 / 渲染 / UI 必须同版本）
  2. 扫描所有 JS 里的 `assets/*.png` 引用，缺失即抛错；同时禁止绝对站点路径，保证 `/kiriakari/` 子路径可用
- `.github/workflows/pages.yml` 已存在，线上：https://di3inep1.github.io/kiriakari/
- 本地：`start.bat` 双击 → `server.cjs`（127.0.0.1:4177，含目录穿越与点号前缀拦截）

---

## 7. 与 Game Studio 插件的契合度：≈ 15%

| Game Studio 期望 | 本项目现状 | 判定 |
| --- | --- | --- |
| `game.json`（标题 / 画风 / 素材槽 / 规则） | 无（信息散落在 README + data.js） | ❌ 缺 |
| `.studio/` 版本历史 | 无（用 git 承担） | ❌ 缺 |
| `window.__gameState()` 供自动试玩 | 无（`tests/browser.cjs` 自己实现断言） | ❌ 缺 |
| `window.__renderSlots(size)` 角色特写 | 无（行走帧是图集，不是单槽 PNG） | ❌ 缺 |
| 素材槽 → `game_studio_generate_asset` | 美术已全部生成完毕 | ✅ 已完成 |
| 规则与状态不写在渲染里 | **严格满足** | ✅ |
| 一处代码同时服务游戏与预览 | 部分（`world.js` 图集统一索引） | ⚠️ 部分 |
| 自包含 HTML 导出 | 需 `npm run build`，非单文件 | ⚠️ 部分 |

**为什么"没登记"不是缺陷**：Game Studio 是**新项目的脚手架**（collector / voxel 模板 + 自动试玩 + 素材槽）。本项目是已经长成型的 RPG，用 Canvas 2D 自绘正交瓦片，硬套 `game.json` 与 voxel 模板没有收益。`docs/history/GAME-STUDIO-ASSESSMENT.md` 的结论正是"作为规范采纳，不作为迁移目标"。

**若要登记（可选，约 1 天工作量）**：
1. 写 `game.json`：title / orientation / slots（hero=mio、enemy=null、pickup=引灯）+ rules（可留空）
2. 加 `window.__gameState()`：从现有 `state` + `player` 直接映射，10 行内
3. 加 `window.__autoplay(state)`：按 `route` 朝最近互动点推一次方向键
4. 产物：`game_studio_playtest` 可无人试玩 15 秒并截图；`game_studio_export` 可出单文件 HTML

---

## 8. 剩余缺口（按优先级）

**P0 — 影响"能不能验收"**
- 无。游戏可通关、可发布、可测。

**P1 — 影响"好不好"**
- 浏览器 E2E 未接 CI：建议在 `pages.yml` 前加一个 `node tests/browser.cjs` job，防止美术/布局提交悄悄破坏可通行性
- 音频默认关闭且只有合成音：可补 3~4 个关键场景的环境音铺底
- 未在全部实体设备验证：仅测过 390×844 与 1440×960 两个视口

**P2 — 锦上添花**
- 结局之书目前是本机 `localStorage`，换设备即丢（可选：导出分享图）
- `game.js` 631 行偏大，可拆出 `hud.js` / `save.js`
- Game Studio 登记（见上，纯收益是自动试玩与版本回滚）

---

## 9. 架构示意图

![架构示意图](architecture.png)

> 该图由生图模型（agnes-image-2.5-flash，16:9）生成，随后用 `scripts/polish-architecture.py` 清掉了模型自带的乱码小字、换成可读的副标题 —— 图形与文字排版均由模型产出，只有那一行副标题是本地排的。

**数据流（文字版）**

```
键盘 / 点击 / 触摸
      ↓
game.js            主循环 · 输入分发 · DOM HUD · 存档
      ↓  action 字符串
exploration.js     KiriExploration.run(action, state)   ← 把"调查某物"翻译成规则调用
      ↓
core.js            KiriCore.explore / useItem / solvePuzzle   ← 纯函数，返回 {ok, changed}
      ↓  state 变更
localStorage       kiriakari.save.v1 / .manual.v1 / .collection.v1
      ↓  state + zone
renderWorld()      world.js 正交瓦片 → lighting.js 雾与提灯 → movement.js 补间 → DOM
```

**分层（自下而上）**

1. **素材层** `assets/`：图集、行走帧、立绘、CG、图标（53 张，固定索引）
2. **数据层** `data.js` / `maps.js`：区域、物件、线索、回忆、结局、格子地图
3. **规则层** `core.js`：状态机与校验，浏览器与测试共用
4. **仿真层** `movement.js` / `furniture.js` / `scenery.js`：格子移动、家具几何、地面变化
5. **表现层** `world.js` / `lighting.js` / `audio.js`：渲染、光照、合成音
6. **应用层** `game.js` / `index.html` / `style.css`：主循环、界面、输入、存档

> 单向依赖：上层可调下层，下层不知道上层存在。`core.js` 不 import 任何渲染代码 —— 这是本项目能同时跑在浏览器与 `node --test` 里的根本原因。
