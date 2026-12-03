# Architecture

本文档描述当前仓库源码的实际架构与数据流。

## 模块关系图

```mermaid
flowchart TD
    App["Y1YApp / AppDelegate"] --> Hotkey["GlobalHotkeyManager (Carbon + Fn EventTap)"]
    App --> Panels["FloatingPanelManager"]
    App --> Voice["VoiceDictationCoordinator"]
    App --> SettingsUI["SettingsView"]

    Hotkey -->|划词热键| Selection["SelectionReader (AX / ⌘C Fallback)"]
    Selection --> Panels
    Panels --> Session["PanelSession (独立 AIService)"]
    Panels --> Geometry["PanelGeometryService / CascadePlacement"]
    Panels --> Outside["OutsideClickMonitor"]
    Session --> PanelCtrl["FloatingPanelController (KeyablePanel)"]
    PanelCtrl --> PromptUI["PresetPromptView"]
    PromptUI --> AI["AIService (SSE Streaming)"]
    PromptUI --> Markdown["MarkdownRenderStore (75ms 节流)"]
    Markdown --> Parser["swift-markdown"]

    Hotkey -->|听写热键| Voice
    Voice --> Recorder["AudioRecorder (16kHz WAV)"]
    Voice --> LocalASR["LocalSpeechTranscriber (SFSpeechRecognizer)"]
    Voice --> RemoteASR["TranscriptionService (/audio/transcriptions)"]
    Voice --> AI
    Voice --> Overlay["VoiceStatusOverlayController"]
    Voice --> Injector["TextInjector (CGEvent Unicode)"]

    SettingsUI --> SettingsMgr["SettingsManager"]
    SettingsUI --> AccountVM["OpenRouterAccountViewModel"]
    AccountVM --> AccountClient["OpenRouterAccountClient"]
    AccountVM --> Cache["BalanceCacheStore"]
    SettingsMgr --> Defaults["UserDefaults"]
    SettingsMgr --> Keychain["KeychainHelper"]
```

---

## 核心流程

### 1. 应用启动与热键注册

- `Y1YApp` 通过 `@NSApplicationDelegateAdaptor(AppDelegate.self)` 托管生命周期，设置 `NSApp.setActivationPolicy(.accessory)`，仅展示菜单栏图标。
- `AppDelegate` 启动后注册状态栏菜单、请求辅助功能权限，并通过 Combine 监听 `SettingsManager.shared` 的 `$selectionHotkeyConfig`、`$voiceDictationProfiles`、`$isRecordingHotkey`；每当配置变更或结束录制按键时重建 `GlobalHotkeyManager`。
- `GlobalHotkeyManager` 同时维护：
  - **Carbon HotKey**：支持按下（`kEventHotKeyPressed`）与松开（`kEventHotKeyReleased`），支撑听写的按住说话（Push-to-Talk）。
  - **CGEvent Tap（`.flagsChanged`）**：监听独立 `Fn` 键并拦截事件，避免弹出系统地球仪/表情面板，在听写场景下作为切换开关（`toggleRecording`）。

### 2. 划词唤起与多窗口管理

1. 触发划词热键后，`AppDelegate.handleHotkeyTriggered()` 检查辅助功能权限并调用 `SelectionReader.getSelectedText`。
2. `SelectionReader` 先查当前焦点元素的 `kAXSelectedTextAttribute`；若不支持则快照系统剪贴板、模拟 `⌘C`、轮询 `pasteboard.changeCount`（最多 20 次 × 20ms）后还原剪贴板。
3. `FloatingPanelManager.show(at:with:)` 创建独立 `PanelSession` 与 `FloatingPanelController`，由 `PanelCascadePlacementService` 按 `24pt` 步长错开已有窗口。
4. **阶段切换**：
   - `.promptList`：固定宽 `210pt` 紧凑卡片（高度上限 `300pt`），不可缩放。
   - `.response`：通过 `PanelResizeCapability` 开启缩放，尺寸受 `PanelGeometryService` 限制（最小 `380×360pt`，理论最大 `1900×1800pt` 且不超过当前主屏幕 `visibleFrame`），拖拽结束时通过 `PanelSizePersistenceCoordinator` 记忆尺寸。
5. **置顶与外部关闭**：固定（`.pinned`）窗口层级设为 `.floating`；点击应用外部或切换前台应用时，`OutsideClickMonitor` 触发 `processOutsideClick()` 仅关闭 `.unpinned` 窗口。

### 3. AI 流式回复与 Markdown 渲染

1. `PresetPromptView` 触发提示词后切换到 `.response`，调用会话独立的 `AIService.sendRequest(...)`。
2. `AIService` 向 `<baseURL>/chat/completions` 发起 `stream: true` 的 POST 请求（`timeoutInterval = 30s`），读取 `URLSession.AsyncBytes.lines` 解析 `delta.content` 与 `delta.reasoning` / `delta.reasoning_content`。
3. `MarkdownRenderStore` 接收 `responseText` 变化，以 `75ms` 节流在后台 `Task.detached` 使用 `swift-markdown` 解析语法树，结合递增 `revision` 丢弃过时任务。
4. 流式输出未结束前，`MarkdownStreamingFallbackPolicy` 检测未闭合代码块围栏、强调符号与链接，未闭合时降级为纯文本以消除抖动；流结束调用 `finish()` 立即完成最终渲染。
5. `ResponseScrollCoordinator` 保障用户滚动优先：用户向上滚动距底部 `≥ 24pt` 暂停自动滚动，回到底部 `≤ 8pt` 内恢复跟随。

### 4. 语音听写流水线

1. 触发听写 Profile 热键后，`VoiceDictationCoordinator` 校验辅助功能权限并记录当前前台目标应用 `targetApplication`。
2. 同步启动 `LocalSpeechTranscriber`（`SFSpeechRecognizer(locale: "zh-CN")`，`requiresOnDeviceRecognition = true`）与 `AudioRecorder`（`AVAudioEngine` 采集音频并实时转换为 `16kHz / 单声道 / Int16` WAV，同时把 PCM Buffer 传给本地识别器）。
3. 停止录音后，先等待端侧识别结果（最多 `3s` 超时）；若无有效结果则回退到 `TranscriptionService.transcribe` 请求 `<baseURL>/audio/transcriptions`（`api.openai.com` 走 `multipart/form-data`，其他地址走 JSON `input_audio` Base64）。
4. 使用 `AIService.polishTranscript(...)`（关闭推理模式）按当前 Profile 的 `polishingPrompt` 润色文本。
5. 若开启 `voicePreviewEnabled`，在底部悬浮状态条展示预览确认框；确认后（或未开启预览时直接）激活原目标应用并等待 `200ms`，由 `TextInjector` 逐字符发送 `CGEvent` Unicode 按键事件（每字符间隔 `2ms`）完成输入。

---

## 状态管理概览

| 组件 | 关键状态属性 | 说明 |
| --- | --- | --- |
| `AIService` | `responseText` / `reasoningText` / `isLoading` / `isReasoning` / `errorMessage` | 单个浮窗会话的请求状态与流式内容 |
| `PanelSession` | `phase` (`.promptList` / `.response`), `pinState` (`.unpinned` / `.pinned`) | 单个浮窗的阶段、置顶状态与生命周期 |
| `MarkdownRenderStore` | `snapshot` (`source`, `topLevelBlockCount`, `isFinal`, `presentationMode`) | 节流解析快照与降级模式 |
| `OpenRouterAccountViewModel` | `state` (`connection`, `balance`, `isStale`, `balanceErrorMessage`) | OpenRouter `/key` 连接检查与 `/credits` 余额 |
| `VoiceDictationCoordinator` | `VoiceStatusOverlayController` (`recording` / `transcribing` / `polishing` / `preview` / `inserting` / `error`) | 听写流程阶段与底部悬浮反馈 |

---

## 持久化存储设计

| 数据 | 存储位置 | 键名 / 方式 |
| --- | --- | --- |
| API Key | Keychain | Service: `app.y1y.desktop.credentials`, Account: `apiKey` |
| API 基础地址 | `UserDefaults` | `apiBaseURL`（默认 `https://api.openai.com/v1`） |
| 当前模型 / 收藏模型 | `UserDefaults` | `modelName`、`favoriteModels` |
| 推理开关 | `UserDefaults` | `enableReasoning` |
| 划词提示词列表 | `UserDefaults` | `customPrompts`（JSON） |
| 划词全局快捷键 | `UserDefaults` | `selectionHotkeyConfig`（JSON，兼容迁移旧键 `hotkeyConfig`） |
| 听写多套配置 | `UserDefaults` | `voiceDictationProfiles`（JSON，兼容迁移旧键） |
| 听写插入前预览 | `UserDefaults` | `voicePreviewEnabled` |
| 回复浮窗尺寸 | `UserDefaults` | `responsePanelWidth`、`responsePanelHeight` |
| OpenRouter 余额缓存 | `UserDefaults` | `openRouterBalanceSnapshot`（按 Host + API Key SHA-256 隔离） |
