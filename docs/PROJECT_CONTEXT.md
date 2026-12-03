# Project Context

## 项目信息

- **应用标识**：`app.y1y.desktop`（当前版本 `1.1.3` / Build `5`）
- **许可**：MIT
- **发布渠道**：GitHub Releases
- **用户反馈**：GitHub Issues

## 项目定位

Y1Y 是一个 macOS 菜单栏常驻的全局 AI 助手。提供两大核心工作流：
1. **全局划词处理**：在其他应用中选中文本，按下自定义快捷键（默认 `⌘E`）唤出浮窗，流式调用兼容 OpenAI API 的模型。
2. **全局语音听写**：按住快捷键（默认 `⌘⇧D`）录音，也可把 `Fn` 设为录音开关。优先端侧识别中文并支持远程转写回退，经 AI 润色后注入原应用光标处。

## 技术栈

| 层 | 技术 |
|---|---|
| 语言 | Swift 5.0 |
| UI 框架 | SwiftUI + AppKit 混合；深色卡片主题（`#1c1c1e`） |
| 窗口系统 | `NSPanel` (`KeyablePanel`) |
| 音频与语音 | `AVFoundation` (`AVAudioEngine`)、`Speech` (`SFSpeechRecognizer`) |
| 热键与文本注入 | Carbon Event Manager、`CGEvent` Tap / Unicode Injection、`AXUIElement` |
| 网络与流式 | `URLSession` + `async/await`、SSE (`URLSession.AsyncBytes`) |
| Markdown 解析 | `swift-markdown` `0.8.0`（及传递依赖 `swift-cmark` `0.8.0`） |
| 持久化 | `UserDefaults` + macOS Keychain |
| 测试 | XCTest（`Y1YTests` 目录下 5 个测试套件，共 32 项单元测试） |
| 构建 | Xcode（File System Synchronized Groups） |
| 最低部署 | macOS 26.0 |

## 项目结构

```text
Y1Y/
├── App/             应用入口、菜单栏与热键生命周期
├── Models/          纯数据类型定义
├── Services/        网络请求、全局热键、选区读取与 OpenRouter 客户端
├── Panels/          多浮窗管理和屏幕几何约束
├── Markdown/        Markdown 节流解析、降级策略、渲染和滚动协调
├── VoiceDictation/  录音、端侧/远程转写、悬浮状态条与跨应用注入
├── Views/           SwiftUI 视图与设置窗口组件
├── Settings/        设置持久化与 OpenRouter 账户状态管理
└── Utilities/       Keychain 等基础工具
Y1YTests/            单元测试（AIServiceNetworkTests、MarkdownAndScrollTests、OpenRouterAccountTests、PanelGeometryAndSessionTests、VoiceDictationTests）
scripts/             Universal DMG 构建与公证脚本
```

## 核心设计原则

- 最小外部依赖（仅引入 `swift-markdown` `0.8.0`），优先使用原生系统框架。
- 每个划词浮窗持有独立的 `PanelSession` 与 `AIService`，取消与关闭互不干扰。
- 流式 Markdown 解析与 UI 渲染分离：后台节流解析 + 未闭合语法降级 + 用户滚动优先。
- API Key 仅存 Keychain，错误信息与日志输出对其做脱敏替换。
- 中文为默认 UI 语言，提示文案与帮助说明保持面向终端用户的清晰表达。
