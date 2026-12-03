# Contributing to Y1Y / 参与贡献

感谢你对 **Y1Y** 的兴趣！无论是修复 Bug、完善文档、补充测试还是提交新功能，都非常欢迎。

---

## 1. 本地开发环境要求

- **系统**：macOS 26.0 或更高版本
- **工具**：Xcode（包含 macOS 26 SDK）
- **依赖**：工程通过 Swift Package Manager 管理依赖，仅依赖 `swift-markdown` `0.8.0`（版本已在 `Y1Y.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved` 中锁定）

---

## 2. 拉取代码并运行测试

```bash
git clone https://github.com/33643forever/Y1Y-App.git
cd Y1Y-App
open Y1Y.xcodeproj
```

使用命令行运行单元测试：

```bash
xcodebuild test \
  -project Y1Y.xcodeproj \
  -scheme Y1Y \
  -destination 'platform=macOS'
```

打包本地可运行预览版 DMG（产物在 `build/release/`）：

```bash
bash scripts/package-dmg.sh --preview
```

### 本地调试权限注意事项
- `Y1Y.xcodeproj` 中的 App Target 默认设置了 `ENABLE_APP_SANDBOX = YES`，而 `scripts/package-dmg.sh` 构建时会传入 `ENABLE_APP_SANDBOX=NO`。
- 因为**跨应用读取选区**（`AXUIElement` / 模拟 `⌘C`）、**全局 `Fn` 监听**（`CGEventTap`）和**语音文字注入**（`CGEvent.postToPid`）在沙盒下会受限制：如果你直接通过 Xcode Run 调试相关功能，请临时关闭 Target 的 App Sandbox 或使用脚本打包测试，并在「系统设置 → 隐私与安全性 → 辅助功能 / 麦克风 / 语音识别」中勾选对应构建产物。

---

## 3. 代码组织与开发约定

- **目录结构**：按功能拆分为 `App`、`Models`、`Services`、`Panels`、`Markdown`、`VoiceDictation`、`Settings`、`Views`、`Utilities`（详见 [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)）。
- **状态管理**：UI 状态使用 `ObservableObject` + `@Published`；异步网络和流式解析使用 Swift Concurrency（`async/await` + `Task`）。
- **最小依赖原则**：优先使用原生 Apple 框架（SwiftUI、AppKit、AVFoundation、Speech、Carbon、Security），尽量不新增第三方库。
- **敏感信息脱敏**：任何错误日志或提示信息都不得泄露用户的 `apiKey`。
- **可测试性**：网络、账号状态与几何逻辑优先通过协议或 `URLSession` 注入（参考 `Y1YTests/` 下的 Mock 写法），测试尽量隔离 `UserDefaults` 状态。

---

## 4. 提交 PR 流程

1. 先到 [Issues](https://github.com/33643forever/Y1Y-App/issues) 查看是否有相关讨论；涉及较大架构或交互变更，建议先开 Issue 对齐方案。
2. 从 `main` 切出新分支（如 `feat/xxx` 或 `fix/xxx`）。
3. 保持每个提交聚焦单一目的，并确保 `Y1YTests` 全部通过。
4. 如改动了模块职责、配置键或安装流程，请同步更新 `README.md`、`README.en.md` 或 `docs/` 下对应文档。
5. 提交 Pull Request 并填写 PR 模板中的验证项。

---

## 5. 新手友好的切入点

你可以从 [docs/TODO.md](docs/TODO.md) 和 [docs/ROADMAP.md](docs/ROADMAP.md) 中寻找可认领事项，例如：
- UI 文案与错误提示中文化一致性优化 / 多语言本地化
- 补充单元测试（如 `SettingsManager`、热键冲突校验边界等）
- 文档完善与使用示例补充
