# 更新日志

格式参考 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.1.0/)。Web 版标签为 `web-vX.Y.Z`，Godot Android 版标签为 `vX.Y.Z`。

## 未发布

### 新增
- Godot 版新增完整返回键 / Esc 多级导航栈与标题页退出确认（「离开雾灯町」）。
- Godot 版暂停菜单拆分为背景声音三档（正常 / 轻声 / 关闭）与提示音独立开关，兼容旧版偏好文件。
- Godot 版新增「动画与光雾 · 正常 / 静稳」模式（无障碍与低端机降载，停用雾气/颗粒/水面波纹动画、提灯摆动与机关缓动）。
- Godot 静态校验 [`godot/tools/verify-content.cjs`](godot/tools/verify-content.cjs) 新增内置字库 `KiriakariUI.ttf` 全文缺字检测、导出预设版本号一致性检查与未使用素材告警。
- Godot 无头端到端测试 [`godot/tests/journey.gd`](godot/tests/journey.gd) 补齐规则门禁边界、畸形存档自愈、全 9 张地图可达性、返回键导航栈、静稳模式与触屏按下反馈验证。

### 优化与修复
- 修复 Godot 版在手记「回忆」中重看 CG 后关闭直接退出手记的问题，现在返回手记原页。
- 优化 Godot 版安卓触屏 HUD 按钮（背包、手记、引灯、调查）的按下与滑出视觉反馈；背包网格改为 4 列避免文字挤压。
- 强化 [`godot/scripts/rules.gd`](godot/scripts/rules.gd) 存档恢复：过滤非法道具/回忆 ID、校验旗标类型，并自动恢复已取得但未消耗的任务关键道具。
- 移除未引用的旧启动图 `godot/content/boot-splash.png` 及旧生成脚本，减少约 1.1 MB APK 体积。

### 变更
- 迭代流水记录移入 `docs/history/`，`docs/` 根目录只保留当前有效文档（故事、攻略、验证记录、素材提示词、完成度评估、路线）。
- 新增 [`docs/ROADMAP.md`](docs/ROADMAP.md)：Godot 为主产品与唯一来源，Web 降级为试玩，目标 Godot `v1.0.0`。

## web-v1.0.0 — 2026-11-30

Web 版功能冻结点。此后 Web 只修严重问题，新内容在 Godot 端进行。

### 新增
- 九处场景：新增钟楼山道（`tower-trail`），书库、钟楼与渡灯桥后期场景重做。
- 新事件 CG：“纸鹤的愿望”“归舟之歌”“没说完的春天”，可在手记中回看。
- 手机虚拟摇杆。
- Godot 4.7.2 原生 Android 版（`godot/`，0.5.1）：九张连通地图、四种机关、四种结局、存档备份与跨设备恢复，以及 Godot CI（内容校验 + 无头端到端）。

### 变更
- 构建期素材原图从 `assets/` 移至 `art-src/`，发布包从 73 MB 降到约 54 MB。
- 浏览器测试结束后自动删除临时 Chromium 配置目录。

### 移除
- 早期 Android WebView 壳（`android/`、`scripts/build-android.ps1`），由 Godot 原生版取代。

## 2026-11-16 ~ 2026-11-17 — 首个可通关版本

- 完整故事：序章、四章、终章与四种结局；结局回溯与结局之书。
- 逐格移动与四方向行走帧、点击寻路、朝向调查。
- 双时空调查、引灯三态与回忆氛围；四种机关与三层提示。
- 站房与制灯铺室内、整格家具与原生像素图集、开场道具任务。
- 神社石铺地与祭灯台、静态地面离屏缓存。
- GitHub Pages 自动发布。
