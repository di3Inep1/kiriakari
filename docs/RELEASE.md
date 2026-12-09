# Godot 发布

`Godot checks` 在日常变更时运行校验。需要测试包时，在 Actions 手动运行该工作流，选择要构建的分支并勾选「生成 Android ARM64 和 Windows 测试包」。`Build a native release draft` 用于正式 Windows x86_64 ZIP 和 Android ARM64 APK，只允许从默认分支手动运行，并以指定标签对应的提交构建。

## GitHub Pages

`Publish Godot Web to GitHub Pages` 在 `main` 的 Godot 项目或 Pages 工作流变更时运行，也可以在默认分支手动触发。工作流校验内容、导入资源并用 `Web` 预设导出到 `godot/build/web/`，再上传该目录，沿用现有在线试玩地址。该预设关闭线程和 PWA，在浏览器中使用 WebAssembly 和 WebGL 2。

本地检查可在安装同版本 Godot 导出模板后运行 `pwsh godot/tools/godot.ps1 export -Preset Web`。用本地 HTTP 服务打开导出目录，例如在仓库根目录运行 `python -m http.server 4177 --directory godot/build/web`，再访问 `http://localhost:4177/`。

两条原生工作流均执行原版 `journey.gd` 与线性试玩 `linear_preview.gd` 的照片主线、`--skip-notice` 触屏路径、`--legacy` 旧日历兼容路径，使用独立用户数据目录。本地阶段性试玩包沿用调试签名及当前应用版本，见 [线性试玩基线](LINEAR-PREVIEW-BASELINE.md)；阶段里程碑标签不属于正式发布的 `vX.Y.Z` 标签。

## 第一次配置

在 GitHub 仓库的 Settings → Environments 创建 `android-release`。如果已有对外发过的正式 APK，使用原签名密钥，并从原 APK 核对证书 SHA-256。如果从未正式发布，先确定长期使用的签名密钥并备份，再填写下列值。

| 类型 | 名称 | 内容 |
| --- | --- | --- |
| 环境 Secret | `ANDROID_RELEASE_KEYSTORE_BASE64` | 正式 `.jks` 或 `.keystore` 文件的 Base64 内容 |
| 环境 Secret | `ANDROID_RELEASE_KEY_ALIAS` | 正式签名别名 |
| 环境 Secret | `ANDROID_RELEASE_KEY_PASSWORD` | 正式签名密码。Godot 要求密钥和密钥库使用同一密码 |
| 环境 Variable | `ANDROID_RELEASE_CERT_SHA256` | 已确认的正式签名证书 SHA-256，支持带或不带冒号 |

可通过 `apksigner verify --print-certs <已发布的正式.apk>` 读取证书指纹。密钥库和口令放在单独的安全位置，后续升级必须保持正式包名 `com.kiriakari.thirteenthbell.mobile` 和签名证书一致。[Godot 签名配置](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html#android-export-environment-variables) · [Android apksigner](https://developer.android.com/tools/apksigner)

## 每次发布

1. 在 `godot/project.godot` 更新 `config/version`。同步 `godot/export_presets.cfg` 中四个 Android 预设的 `version/name`、`version/code`，以及 Windows 预设的 `application/file_version`、`application/product_version`（`X.Y.Z.0`）。`version/code` 必须比上次正式版大。
2. 运行 `node godot/tools/check-release.cjs config vX.Y.Z` 和 `node godot/tools/verify-content.cjs`。合入默认分支，确认 `Godot checks` 通过。在要发布的那次提交上创建并推送 `vX.Y.Z` 标签。旧网页的 `web-v…` 标签用于追溯历史。
3. 在 Actions 手动运行 `Build a native release draft`，选默认分支并填写已推送的标签。工作流会重新校验内容、导入和运行完整流程，检查 APK 包名、版本、ARM64 架构、调试标记及证书，随后在 Windows runner 上启动已打包的 EXE。成功后创建 Release 草稿。已有同标签的 Release 不会被覆盖。
4. 从草稿取出 APK 与 ZIP，在各一台 Android ARM64 和 Windows 设备上检查画面、声音、移动、存档写入和重开恢复。如果是正式版升级，用上一正式版备份存档后直接覆盖安装，核对存档仍可读取。测试包与正式包是两个应用，迁移要用游戏内备份。
5. 检查草稿的版本说明和附件后，再在 Releases 页面点击发布。出现错误时保留已有发布和标签，通过下一版本修复。[GitHub Release 草稿说明](https://docs.github.com/en/repositories/releasing-projects-on-github/managing-releases-in-a-repository)

草稿包含 `Kiriakari-vX.Y.Z-windows-x86_64.zip`、`Kiriakari-vX.Y.Z-android-arm64.apk`、`BUILD.txt` 和 `SHA256SUMS`。`BUILD.txt` 记录源码提交、引擎版本和安卓签名指纹。下载后可在四个文件同一目录运行 `sha256sum -c SHA256SUMS`；Windows 也可以用 `Get-FileHash -Algorithm SHA256` 逐一核对。

## 本机导出

日常迭代默认进行必要的导入、测试和本地运行，不自动生成分发包；仅在用户明确要求打包、构建试玩版或发布时执行导出。详见根目录 `AGENTS.md`。

```powershell
pwsh godot/tools/godot.ps1 import
pwsh godot/tools/godot.ps1 test
pwsh godot/tools/godot.ps1 export -Preset 'Windows Desktop'
pwsh godot/tools/godot.ps1 export -Preset 'Android ARM64'
```

产物位置来自 `godot/export_presets.cfg`，也可用 `-Out` 指定绝对路径或相对 Godot 项目目录的路径。Windows 导出需要匹配的 Windows 模板，无需 Android SDK 或 JDK。`Android ARM64` 是调试签名，仅供测试。使用 `Android ARM64 Release` 导出正式 APK 时，需要已有发布凭据。推荐在本地设置 Godot 文档中的 `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`、`GODOT_ANDROID_KEYSTORE_RELEASE_USER`、`GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD`，导出后从当前 shell 清除。
