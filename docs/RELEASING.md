# 发布 macOS 安装包

在 macOS 上使用支持 macOS 26 的 Xcode，从仓库根目录运行。脚本使用锁定版本的 Swift 依赖，生成同时支持 `arm64` 和 `x86_64` 的 DMG，并附上 SHA-256 校验文件。

## 预览版

```sh
bash scripts/package-dmg.sh --preview
```

产物位于 `build/release/`，文件名以 `-preview.dmg` 结尾。预览版使用临时签名，首次安装时可能需要按 [Apple 的说明](https://support.apple.com/zh-cn/102445)在「隐私与安全性」中允许打开。

## 正式版

先在本机钥匙串配置 Developer ID Application 签名证书及 `notarytool` 凭证。使用证书名称和已保存的凭证配置名运行以下命令。

```sh
export Y1Y_SIGN_IDENTITY='Developer ID Application: Your Name (TEAMID)'
export Y1Y_NOTARY_PROFILE='y1y-notary'
bash scripts/package-dmg.sh
```

脚本会签名、提交 Apple 公证并将公证票据附到 DMG。凭证由本机钥匙串管理。 [Apple 开发者签名与公证说明](https://developer.apple.com/developer-id/)

## 上架前验证

1. 在产物目录执行 `shasum -a 256 -c <文件名>.dmg.sha256`。
2. 挂载 DMG，把 Y1Y 拖到「应用程序」，启动后确认菜单栏出现 Y1Y 的文本光标图标。
3. 授予辅助功能权限，配置 API、添加模型，在其他应用选中文字后按 `⌘E`，确认能生成并复制结果。
4. 将 DMG 和同名 `.sha256` 一起上传到 GitHub Release。预览包使用预发布标记。
