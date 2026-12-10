# 开发与智能体交接流程

## 接手

1. 读根目录 [AGENTS.md](../AGENTS.md)，确认任务、分支、基准提交及工作区状态。用 `git status --short --branch --untracked-files=all`、`git diff` 和 `git diff --cached` 区分已有修改与本轮工作。需要判断本地分支相对远端跟踪分支的提交范围时，先用 `git log @{upstream}..HEAD`（在 PowerShell 中给 `'@{upstream}..HEAD'` 加引号）。
2. 确认改动入口和资料版本。Web、Windows 和 Android 都使用 `godot/scripts/` 的运行逻辑与 `godot/content/` 的资源。旧 JavaScript 网页试玩和预览截图归档于本机 `E:\kiriakari-museum`。从 [全游戏台本](GAME-SCRIPT.md) 查场次，通过 [电影台本](LINEAR-PREVIEW-SCRIPT.md)、[NPC 对话调整记录](LINEAR-NPC-DIALOGUE-SCRIPT.md) 和 [故事总纲](LINEAR-STORY-OUTLINE.md) 核对逐句对白、实际实现与待定方案。[线性试玩基线](LINEAR-PREVIEW-BASELINE.md) 和各阶段验收记录对应各自版本。
3. 多个任务同时进行时，先约定改动范围与共享文件的整合人。有明确基准的独立任务可以使用单独分支和工作树。依赖主工作区未提交内容时，在交接里列明文件，只在共享工作区修改约定范围。

## 文件入库

| 文件 | 处理方式 |
| --- | --- |
| 运行代码、配置、测试、项目文档、仓库级 Agent 规则和共用技能 | 随对应功能或流程提交。 |
| `godot/content/` 的运行素材、`*.import`、`*.uid`、内置字库 | 随使用它们的代码提交。新资源先导入，为素材和脚本检查对应元数据。改字后检查字形覆盖。 |
| `art-src/` 的正式母版、旧版素材和制作资料 | 保留可复现交付所需的原图、图层、视频源、提示词、素材清单、脚本及其输入。文档中的相对链接应能在检出后打开。大批素材源可单独提交，说明对应的运行资源及加工方式。 |
| 写实定妆母版、旧稿及索引 | 随仓库保存在 [`art-src/characters/realistic-cast/`](../art-src/characters/realistic-cast/README.md)。游戏人物档案使用 `godot/content/profiles/` 下的压缩副本。 |
| 仅在本机留存的独立归档 | 放在 Git 忽略的 `.local-archive/`。需要跨设备保留时单独备份。 |
| 临时渲染、生成候选、临时下载、验收截图、个人存档 | 放在已忽略的 `.tmp/` 或 `godot/.godot/`；验收记录只引用运行命令和结果，需共享的证据用独立附件交接。 |
| IDE 状态、工具链、缓存、构建包、签名材料 | 使用现有忽略目录。`godot/build/` 放分发包和校验文件，`godot/distribution/README.txt` 是入库的说明源文件。凭据通过本地环境变量或密钥存储提供。 |

遇到疑似忽略项先用 `git check-ignore -v -- <路径>` 确认规则，用 `git ls-files -- <路径>` 确认是否已跟踪。新增忽略规则优先匹配具体目录，避免按 `*.png`、`*.mp4`、`*.uid` 等扩展名屏蔽交付文件。

## 验证与提交

- 流程或文档改动检查链接、`git diff --check` 和忽略规则。台本采用 Markdown 行末双空格换行，检查时保留这些换行。Godot 运行改动从根目录运行下列命令。涉及实际渲染、窗口输入、视频的改动按 [QA 记录](QA.md) 追加对应窗口专项，使用隔离存档并记录窗口尺寸和断言结果。

  ~~~powershell
  node godot/tools/verify-content.cjs
  pwsh godot/tools/godot.ps1 import
  pwsh godot/tools/godot.ps1 test
  ~~~

- 交付前用 `git status --short --branch --untracked-files=all` 核对范围。授权提交时，用 `git add -- <路径>` 暂存独占文件，文本共享文件可用 `git add -p -- <路径>`。用 `git diff --cached --stat` 和 `git diff --cached --check` 复核，确保提交包含运行依赖且旧改动仍有明确归属。每个运行提交应能独立通过相应验证。难以拆开的跨功能文件可随一个集成提交交付，素材源和流程规则另分提交。
- 分发按 [发布流程](RELEASE.md) 执行。Godot 日常 CI 运行校验，测试包由手动工作流触发。

## 交接模板

~~~text
任务与验收条件
分支及基准提交 / 已提交的提交号
完成内容及关键路径 / 素材母版和运行版对应关系
已执行的验证及结果 / 待做的人工或真机验收
未提交文件（本轮、接手前已有）及处理建议
未决事项 / 下一步从哪个入口操作
~~~

一次性状态放在任务交接消息或 PR。可复用的开发约定更新这里，值得保留的验收结果写入 [QA 记录](QA.md)。
