# 发布 macOS 安装包

在 macOS 上使用支持 macOS 26 的 Xcode，从仓库根目录运行。脚本生成同时支持 `arm64` 和 `x86_64` 的 DMG。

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

1. 打开 DMG，把 Y1Y 拖到「应用程序」，然后启动。
2. 配置 API 和模型后，在其他应用选中文字并按 `⌘E`，确认能收到结果。
3. 将 DMG 上传到 GitHub Release。预览包使用预发布标记。
