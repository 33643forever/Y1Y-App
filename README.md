<div align="right">
  <strong>简体中文</strong> | <a href="README.en.md">English</a>
</div>

<div align="center">

<img src="Y1Y/Assets.xcassets/AppIcon.appiconset/icon-mac-128x128@2x.png" alt="Y1Y App Icon" width="96" height="96">

# Y1Y

**选中文字或开口说话，AI 就在当前光标旁。**

一个轻量、原生的 macOS 菜单栏 AI 助手。无需切换窗口，即可对任意应用中的文本进行流式处理，或把口语听写整理成书面文字回填到输入框。

[![Platform](https://img.shields.io/badge/macOS-26.0%2B-000000?style=flat-square&logo=apple)](https://www.apple.com/macos/)
[![Architecture](https://img.shields.io/badge/Arch-Apple%20Silicon%20%7C%20Intel-blue?style=flat-square)](#安装与首次配置)
[![Release](https://img.shields.io/github/v/release/33643forever/Y1Y-App?include_prereleases&style=flat-square)](https://github.com/33643forever/Y1Y-App/releases)
[![License](https://img.shields.io/github/license/33643forever/Y1Y-App?style=flat-square)](LICENSE)

[立即下载 DMG](https://github.com/33643forever/Y1Y-App/releases) · [快速上手](#安装与首次配置) · [常见配置示例](#支持的模型与服务商) · [本地开发](#本地开发与构建) · [反馈问题](https://github.com/33643forever/Y1Y-App/issues)

</div>

<!-- SCREENSHOT_PLACEHOLDER: 录屏或截图放入 docs/images/ 后，取消下方注释即可展示核心交互
## 效果预览

| 划词浮窗与流式 Markdown | 多窗口固定对照 | 语音听写与设置 |
| :---: | :---: | :---: |
| ![划词演示](docs/images/selection-demo.gif) | ![多窗口固定](docs/images/pinned-panels.png) | ![听写与设置](docs/images/voice-dictation.png) |
-->

---

## 为什么做 Y1Y？

看英文技术文档、回邮件或写笔记时，反复「复制 → 切到浏览器/对话窗口 → 粘贴 → 复制回来」非常打断思路。**Y1Y** 基于原生 SwiftUI + AppKit 常驻菜单栏：

- **零上下文切换**：选中文本按 `⌘E`，紧凑浮窗直接出现在光标附近；结果边流式输出边渲染 Markdown，不离开当前工作区。
- **多任务并排对照**：结果浮窗支持自由拖拽缩放（尺寸跨会话记忆）与图钉置顶；固定一个窗口后，可以继续在其他地方划词开启新窗口对照阅读。
- **端侧优先的语音听写**：按住 `⌘⇧D` 说话，也可以把 `Fn` 设为录音开关。中文优先使用 Apple 设备端语音识别，失败时自动回退远程转写服务，并由 LLM 去除口头禅与自纠重复后直接写回原输入框。
- **隐私与可控性**：API Key 存储在 macOS 钥匙串（Keychain）；不内置云端中转服务器，所有请求直连你配置的 API 服务商或本地模型。

---

## 核心功能

### 1. 全局划词处理（默认 `⌘E`）

| 预设动作 | 适用场景 | 快捷键 |
| --- | --- | --- |
| 📖 **解释** | 生词、术语或陌生代码概念快速释义 | `1` |
| 📝 **总结** | 长文提炼关键要点 | `2` |
| 🌐 **翻译为中文** | 外文段落即时译为中文（仅输出译文） | `3` |
| ✏️ **润色** | 让邮件、消息或文稿表达更流畅专业 | `4` |
| 💡 **续写** | 顺着现有上下文与语气继续写作 | `5` |
| ✍️ **自定义指令** | 在浮窗底部直接输入临时要求，或在「设置 → 提示词」中增改排序（支持 `{{text}}` 占位符） | 输入框 / `1–9` |

**浮窗交互特性**：
- **流式 Markdown 渲染**：支持标题、粗斜体、删除线、列表、引用、分割线、链接与代码块（代码块带独立「复制代码」按钮）；未闭合标记在流式过程中自动安全降级，避免界面闪烁。
- **用户滚动优先**：查看长回复时一旦向上滚动，自动停止强制滚到底部；滑回底部后自动恢复跟随。
- **多窗口级联与置顶**：点击右上角图钉可把结果保留在最前（点击外部不关闭），再次 `⌘E` 会自动错开位置生成新会话窗口。

### 2. 全局语音听写（默认 `⌘⇧D`，可配置 `Fn`）

把光标停在任意可输入区域：
- **组合键模式（如 `⌘⇧D`）**：按住开始说话，松开即开始转写与润色。
- **独立 `Fn` 键模式**：配置后按一次开始录音，再按一次结束。
- **多场景配置（Profile）**：在「设置 → 听写」中可为不同场景（如聊天、会议纪要、英文邮件）配置独立的快捷键、转写模型与润色提示词。
- **插入前预览**：支持开关「插入前预览并确认」，长段落可先检查润色结果再一键回填。

---

## 安装与首次配置

> **系统要求**：macOS 26.0 或更高版本（Universal 安装包同时支持 Apple Silicon 与 Intel Mac）。

### 第一步：下载安装

1. 前往 [GitHub Releases](https://github.com/33643forever/Y1Y-App/releases) 下载最新 `.dmg`（例如 [v1.1.3-preview.1](https://github.com/33643forever/Y1Y-App/releases/download/v1.1.3-preview.1/Y1Y-1.1.3-macOS-universal-preview.dmg)）。
2. 双击打开 DMG，将 `Y1Y.app` 拖入「应用程序（Applications）」。
3. 若预览版提示“无法验证开发者”，请打开「系统设置 → 隐私与安全性」，拉到底部点击「仍要打开」（详见 [Apple 官方说明](https://support.apple.com/zh-cn/102445)）。

### 第二步：授予系统权限

首次使用时按系统弹窗提示授予权限（若更新或重新安装预览版，建议在「系统设置」中重新确认对应权限开关）：
- **辅助功能（必需）**：用于读取前台应用选中文本、监听全局 `Fn` 键以及把听写文字输入到光标位置。
- **麦克风与语音识别（使用听写时需要）**：用于采集语音并进行设备端中文识别。

### 第三步：配置 API 与模型

1. 点击菜单栏中的 **Y1Y 图标** → **设置…** → **通用**。
2. 填入 **API 基础地址** 与 **API 密钥**，点击 **测试连接** 验证可用。
3. 在「模型」区域点击 **添加模型**，勾选常用模型（收藏模型可在划词浮窗顶部快速切换）。

---

## 支持的模型与服务商

Y1Y 兼容标准 OpenAI API 协议（`/v1/chat/completions`、`/v1/models`、`audio/transcriptions`），可自由接入云端或本地模型：

| 服务商 / 运行方式 | API 基础地址示例 | 推荐听写转写模型 | 补充说明 |
| --- | --- | --- | --- |
| **OpenRouter** | `https://openrouter.ai/api/v1` | `openai/whisper-large-v3` | 支持在设置页直接查看连接状态与账户可用余额（`$`） |
| **OpenAI** | `https://api.openai.com/v1` | `whisper-1` | 自动使用 `multipart/form-data` 上传 WAV 音频 |
| **DeepSeek** | `https://api.deepseek.com/v1` | — | 适合划词文本处理与语音后置润色 |
| **Ollama（本地）** | `http://localhost:11434/v1` | — | 需本地先拉取模型；API Key 可填任意非空占位符（如 `ollama`） |
| **LM Studio（本地）** | `http://localhost:1234/v1` | — | 开启 Local Server 后即可接入 |

> **说明**：
> - 未填写末尾 `/v1` 时，Y1Y 会自动补全。
> - 语音听写当前依赖配置好的 API Key 执行最终的**文字润色**步骤；端侧语音识别仅负责将声音转为初始文字（失败时回退到远程转写模型）。
> - 当前版本对话与转写请求默认直连（`connectionProxyDictionary = [:]`，不走系统代理）；如你的 API 服务依赖代理，请留意当前限制或查看 [待办清单](docs/TODO.md)。

---

## 本地开发与构建

适合希望自行编译、调试或参与贡献的开发者。详见 [CONTRIBUTING.md](CONTRIBUTING.md)。

### 环境准备
- macOS 26.0+
- Xcode（支持 macOS 26 SDK）

### 快速运行
```bash
# 1. 克隆仓库
git clone https://github.com/33643forever/Y1Y-App.git
cd Y1Y-App

# 2. 用 Xcode 打开工程
open Y1Y.xcodeproj
```

### 运行单元测试与打包
```bash
# 运行单元测试（包含网络 Mock、Markdown 流式渲染、面板几何与听写报文测试）
xcodebuild test -project Y1Y.xcodeproj -scheme Y1Y -destination 'platform=macOS'

# 构建通用架构（arm64 + x86_64）预览版 DMG（产物位于 build/release/）
bash scripts/package-dmg.sh --preview
```

> **调试提示**：工程 Target 默认开启了 `ENABLE_APP_SANDBOX = YES`，而发行打包脚本使用 `ENABLE_APP_SANDBOX=NO`。如果在 Xcode 中直接运行 Debug 版遇到跨应用划词、全局热键或键盘注入受限，请检查签名权限或关闭 App Sandbox 后再调试。

---

## 代码结构速览

```text
Y1Y-App/
├── Y1Y/
│   ├── App/             # 应用生命周期、菜单栏图标、全局热键编排
│   ├── Models/          # 会话阶段、置顶状态、余额快照等纯数据模型
│   ├── Services/        # SSE 流式请求、全局热键（Carbon + Fn Tap）、选区读取、OpenRouter 客户端
│   ├── Panels/          # 多窗口控制器、屏幕边界约束、级联排布、外部点击关闭
│   ├── Markdown/        # 75ms 节流解析、未闭合语法降级、块/行内视图与滚动协调
│   ├── VoiceDictation/  # 16kHz 录音、Apple 端侧识别、远程回退转写、CGEvent 文本注入
│   ├── Settings/        # UserDefaults/Keychain 设置管理与 OpenRouter 余额 ViewModel
│   ├── Views/           # 划词浮窗、设置页、快捷键录制器、听写配置弹窗
│   └── Utilities/       # Keychain 读写封装
├── Y1YTests/            # XCTest 单元测试套件
├── docs/                # 架构文档、更新记录、路线图与发布指南
└── scripts/             # Universal DMG 打包与公证脚本
```

更多细节可阅读 [文档中心](docs/README.md) 与 [架构说明](docs/ARCHITECTURE.md)。

---

## 参与贡献与许可

- 遇到 Bug 或有新点子？欢迎提交 [Issue](https://github.com/33643forever/Y1Y-App/issues)。
- 准备提交代码？请先阅读 [CONTRIBUTING.md](CONTRIBUTING.md)。
- 本项目基于 [MIT License](LICENSE) 开源。
