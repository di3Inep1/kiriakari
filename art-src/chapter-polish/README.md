# 前四章视觉打磨源稿

本目录保留 CG 局部修改的准确输入、生成结果、蒙版和可复现加工脚本。按用户反馈，广播室家具和下街铺石试改已撤回；试稿仅作历史资料保留，不再由重建脚本接入。室内取景和两张 CG 修改继续保留。

## 当前采用的素材

| 输入/母版 | 用途与成品 |
| --- | --- |
| `before-village-lower-cobbles-64.png` | 已恢复的原路面完整 PNG；回归检查运行资源与此文件逐字节一致。 |
| `codex-candidates/paving-flat.png`、`paving-seamless-384.png` | **已撤回**的铺石试稿，仅归档，不再生成或覆盖运行材质。 |
| `before-cg-nagi-saya-mio-lantern-workshop.png` | 制灯铺原始 CG；人物、衣服、手部、桌面保持原像素。 |
| `workshop-night-mask.png`、`codex-candidates/workshop-night.png` | **已采用**的 ImageGen/Codex 窗外局部编辑。保留室内暖意、窗格、屋顶和少量远处灯火，修正雨夜衔接。 |
| `workshop-composite-guard.png` | 重建时使用的空间保护蒙版，保证人物与室内保护区保留原像素。 |
| `broadcast-cabinet-master.png` | 当前广播室 CG，由内置 ImageGen 按地图中的柜式控制台与木椅重绘，运行版直接复制母版。 |
| `broadcast-edit-input.png`、`broadcast-map-reference.png`、`broadcast-cabinet-prompt.txt` | 本次 CG 编辑的两个准确输入与完整提示词，供复核家具、光照和物证构图。 |
| `before-cg-broadcast-seal.png`、`broadcast-pencil-mask.png` | 早期原图与笔迹增强蒙版，保留制作历史。增强后的图保存在 `broadcast-edit-input.png`。 |
| `paving-master.png`、`paving-flat-master.png` | 切换渠道前的试稿，保留作制作对照；当前加工脚本不再采用。第一张仍有明显石粒噪声。 |

`codex-candidates/workshop-night.png` 仍为采用源稿；铺石候选不再使用。请求、实际返回档位、采用/撤回状态和画廊 ID 见 [provenance.json](provenance.json)。正式 CG 尺寸仍为 1672×941；ImageGen 对局部编辑返回的模型图进行了蒙版合成，不能把服务端的局部生成尺寸当作最终 CG 尺寸。

`workshop-night-mask.png` 记录发送给生图服务的编辑请求范围。`workshop-composite-guard.png` 记录本地重建允许采用源稿像素的范围。源稿已经包含服务端合成，重建只应用后者。两张蒙版均由 `bake.py workshop` 导出，检查成品的变更范围时使用 `workshop-composite-guard.png`。

## 重建与检查

在仓库根目录执行：

```sh
python art-src/chapter-polish/bake.py all
python art-src/chapter-polish/test_bake.py -v

pwsh godot/tools/godot.ps1 import
node godot/tools/verify-content.cjs
```

只需 Pillow。`bake.py all` 重建制灯铺窗景并复制广播室正式母版。蒙版、画布尺寸和人物保护区在脚本中明示。三项图像回归检查原铺石完整保留、制灯铺窗外亮度与人物保护区，以及广播室运行资源与已验收母版的逐字节一致性。

2026-12-11 的广播室 CG 使用内置 `image_gen.imagegen` 编辑，完整提示词见 `broadcast-cabinet-prompt.txt`。验收对照柜门、左侧膝部空间、木椅、左灯右话筒、两扇窗与前景物证。生成记录保存在 `provenance.json`。

## ImageGen / Codex auth 渠道

下列命令记录早期制灯铺和铺石试稿的制作渠道。当前普通生图遵循根目录规则，使用内置 ImageGen。历史 CLI 请求可按以下记录追溯。

```sh
hermes imagegen --list openai-codex

hermes imagegen --provider openai-codex --model gpt-image-2-medium \
  --edit art-src/chapter-polish/before-cg-nagi-saya-mio-lantern-workshop.png \
  --mask art-src/chapter-polish/workshop-night-mask.png \
  --prompt-file art-src/chapter-polish/workshop-night-prompt.txt --aspect 16:9 \
  --out art-src/chapter-polish/codex-candidates --name workshop-night-new --retries 0
```

请求标为 high 不保证返回 high。本轮首次铺石请求被配置改为 medium，而后端报告 low 和 1254×1254；局部编辑仍保持原始全幅尺寸。以真实返回信息和实际画面验收，不凭请求标签宣称质量档位，也不为追逐标签反复消耗生成次数。
