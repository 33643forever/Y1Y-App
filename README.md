# Y1Y

Y1Y 是一款 macOS 菜单栏工具。选中文字后按 `⌘E`，可以在当前应用中翻译、总结、润色或运行自己的提示词。它也支持按键听写，并把处理后的内容填回光标位置。

## 安装

1. 在本仓库的 Releases 页面下载 `.dmg` 和同名 `.sha256` 文件。在下载目录运行 `shasum -a 256 -c` 并带上校验文件名，确认校验通过。
2. 打开 DMG，把 `Y1Y.app` 拖到「应用程序」后启动。Y1Y 的文本光标图标会出现在菜单栏。
3. 首次使用划词或跨应用听写时，按提示授予辅助功能权限。语音听写还会用到麦克风和语音识别权限。

Y1Y 支持运行 macOS 26 或更新版本的 Apple 芯片和 Intel Mac。预览包若被 macOS 拦截，核验来源及 SHA-256 后，可按 [Apple 的说明](https://support.apple.com/zh-cn/102445)处理。

## 配置模型

打开菜单栏中的 Y1Y 设置，填写兼容 OpenAI API 的 Base URL 和 API Key。在「通用」里测试连接，再在「模型」里添加模型并设为当前模型。API Key 存在 macOS 钥匙串中。

| 服务 | Base URL |
| --- | --- |
| OpenAI | `https://api.openai.com/v1` |
| OpenRouter | `https://openrouter.ai/api/v1` |
| DeepSeek | `https://api.deepseek.com` |
| Ollama | `http://localhost:11434/v1` |
| LM Studio | `http://localhost:1234/v1` |

## 划词和听写

- 在任意应用里选中文字后按 `⌘E`，从浮窗选择动作。回复会流式显示，可复制、固定在屏幕上或另开结果窗口。代码块支持独立复制。
- 在「设置 → 提示词」里编辑动作。在「通用」里可修改划词快捷键，使用 OpenRouter 时也可在设置中查看余额。
- 在「设置 → 听写」里选择转写和润色模型。默认按住 `⌘⇧D` 说话，松开后开始处理。若将快捷键录为单独的 `Fn`，则按一次开始，再按一次结束。
- 听写优先用设备端中文语音识别。设备端识别不可用或失败时会使用配置的转写服务。可在「听写」打开插入前预览。

## 从源码运行

用本仓库的 **Code** 菜单克隆或下载源码。用支持 macOS 26 的 Xcode 打开 `Y1Y.xcodeproj`，选择 `Y1Y` scheme 后按 `⌘R`。构建、校验和签名步骤见 [发布文档](docs/RELEASING.md)。

问题和建议可以发在本仓库的 Issues，技术资料见[开发文档索引](docs/README.md)。

## 许可证

本项目采用 [MIT 许可证](LICENSE)。
