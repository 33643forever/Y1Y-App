<div align="right">
  <a href="README.md">简体中文</a> | <strong>English</strong>
</div>

<div align="center">

<img src="Y1Y/Assets.xcassets/AppIcon.appiconset/icon-mac-128x128@2x.png" alt="Y1Y App Icon" width="96" height="96">

# Y1Y

**Select text or speak — AI right next to your cursor.**

A lightweight, native macOS menu-bar AI assistant. Process selected text in any app inside a floating Markdown panel, or dictate speech and let AI polish and type it back where you left off.

[![Platform](https://img.shields.io/badge/macOS-26.0%2B-000000?style=flat-square&logo=apple)](https://www.apple.com/macos/)
[![Architecture](https://img.shields.io/badge/Arch-Apple%20Silicon%20%7C%20Intel-blue?style=flat-square)](#installation--quick-start)
[![Release](https://img.shields.io/github/v/release/33643forever/Y1Y-App?include_prereleases&style=flat-square)](https://github.com/33643forever/Y1Y-App/releases)
[![License](https://img.shields.io/github/license/33643forever/Y1Y-App?style=flat-square)](LICENSE)

[Download DMG](https://github.com/33643forever/Y1Y-App/releases) · [Quick Start](#installation--quick-start) · [API Examples](#supported-models--providers) · [Development](#local-development) · [Issues](https://github.com/33643forever/Y1Y-App/issues)

</div>

<!-- SCREENSHOT_PLACEHOLDER: Uncomment once screenshots/GIFs are added under docs/images/
## Preview

| Selection Panel & Streaming Markdown | Multi-Panel Pinning | Voice Dictation & Settings |
| :---: | :---: | :---: |
| ![Selection Demo](docs/images/selection-demo.gif) | ![Pinned Panels](docs/images/pinned-panels.png) | ![Voice Dictation](docs/images/voice-dictation.png) |
-->

---

## Why Y1Y?

Copying snippets back and forth between your editor, browser, and a chat window breaks focus. Built natively with **SwiftUI + AppKit**, Y1Y stays in your macOS menu bar and acts instantly:

- **Zero Context Switching**: Select any text and press `⌘E` to summon a compact floating panel near your cursor with live streaming Markdown output.
- **Pin & Compare Multiple Results**: Resize response panels (dimensions persist across sessions), pin important answers to float above other windows, and trigger `⌘E` again to cascade new panels side by side.
- **On-Device-First Voice Dictation**: Hold `⌘⇧D` or set up `Fn` as a recording toggle. Y1Y transcribes with Apple on-device Speech for `zh-CN` first, falls back to remote transcription when needed, and uses AI to clean up filler words before inserting the text in the active input field.
- **Private & Bring-Your-Own-Key**: API keys are stored in the macOS Keychain. Y1Y talks directly to your configured OpenAI-compatible provider or local LLM server with no intermediary backend.

---

## Key Features

### 1. Global Text Selection Assistant (Default: `⌘E`)

- **Built-in Prompts (`1–5` shortcuts)**: Explain, Summarize, Translate to Chinese, Polish, and Continue Writing — all customizable under **Settings → Prompts** with `{{text}}` template support.
- **Ad-hoc Instructions**: Type any one-off prompt directly inside the compact panel, or switch favorite models from the top chip.
- **Resilient Streaming Markdown**: Uses `swift-markdown` with `75ms` throttled background parsing, unclosed-syntax fallback during streaming, per-code-block copy buttons, and user-scroll priority (auto-scroll pauses as soon as you scroll up).

### 2. Multi-Profile Voice Dictation (Default `⌘⇧D`, optional `Fn`)

- **Hold-to-Talk & Toggle Modes**: Combination hotkeys record while held; standalone `Fn` toggles start/stop.
- **Multiple Dictation Profiles**: Configure distinct hotkeys, transcription models, and polishing prompts per workflow.
- **Optional Preview Before Insert**: Inspect polished text in a floating preview sheet before typing it back into your original app.

---

## Installation & Quick Start

> **Requirements**: macOS 26.0 or later (Universal binary supporting Apple Silicon and Intel Macs).

### 1. Install
1. Download the latest `.dmg` from [GitHub Releases](https://github.com/33643forever/Y1Y-App/releases) (e.g. [v1.1.3-preview.1](https://github.com/33643forever/Y1Y-App/releases/download/v1.1.3-preview.1/Y1Y-1.1.3-macOS-universal-preview.dmg)).
2. Open the DMG and drag `Y1Y.app` into **Applications**.
3. For ad-hoc signed preview builds, if macOS Gatekeeper blocks launch, go to **System Settings → Privacy & Security** and click **Open Anyway** (see [Apple Support](https://support.apple.com/en-us/102445)).

### 2. Grant macOS Permissions
- **Accessibility (Required)**: Needed to read selected text across apps, intercept the `Fn` key tap, and inject dictated text.
- **Microphone & Speech Recognition (For Dictation)**: Needed to record audio and run on-device speech recognition.

### 3. Configure Provider & Model
1. Click the **Y1Y** icon in the menu bar → **Settings…** → **General**.
2. Enter your **API Base URL** and **API Key**, then click **Test Connection**.
3. Click **Add Model** and pick the models you want available in the floating switcher.

---

## Supported Models & Providers

Y1Y works with any OpenAI-compatible API (`/v1/chat/completions`, `/v1/models`, `audio/transcriptions`):

| Provider / Runtime | Example Base URL | Example Transcription Model | Notes |
| --- | --- | --- | --- |
| **OpenRouter** | `https://openrouter.ai/api/v1` | `openai/whisper-large-v3` | Displays connection status & available credit balance (`$`) in Settings |
| **OpenAI** | `https://api.openai.com/v1` | `whisper-1` | Uses `multipart/form-data` WAV upload for transcription |
| **DeepSeek** | `https://api.deepseek.com/v1` | — | Great for text processing and dictation polishing |
| **Ollama (Local)** | `http://localhost:11434/v1` | — | Use any non-empty placeholder string as API Key (e.g. `ollama`) |
| **LM Studio (Local)** | `http://localhost:1234/v1` | — | Enable Local Server in LM Studio |

> **Notes**:
> - A trailing `/v1` is appended automatically if omitted.
> - Voice dictation currently requires a configured API Key because the polishing step uses your LLM endpoint even when transcription runs on-device.
> - `AIService` connects directly (`connectionProxyDictionary = [:]`), bypassing system proxies.

---

## Local Development

See [CONTRIBUTING.md](CONTRIBUTING.md) for detailed developer guidelines.

```bash
# Clone and open in Xcode
git clone https://github.com/33643forever/Y1Y-App.git
cd Y1Y-App
open Y1Y.xcodeproj
```

Run tests and build a preview Universal DMG:

```bash
# Run unit tests
xcodebuild test -project Y1Y.xcodeproj -scheme Y1Y -destination 'platform=macOS'

# Package universal (arm64 + x86_64) preview DMG to build/release/
bash scripts/package-dmg.sh --preview
```

> **Sandbox Note**: The Xcode target enables `ENABLE_APP_SANDBOX = YES` by default, while `scripts/package-dmg.sh` builds with `ENABLE_APP_SANDBOX=NO`. When debugging global hotkeys, cross-app selection reading, or keyboard injection from Xcode, disable App Sandbox or run the packaged build if system permissions are blocked.

---

## Project Structure

```text
Y1Y-App/
├── Y1Y/
│   ├── App/             # App lifecycle, menu bar item, hotkey wiring
│   ├── Models/          # Pure value types for sessions, pin state, balance snapshots
│   ├── Services/        # SSE streaming client, Carbon/Fn hotkeys, selection reader, OpenRouter client
│   ├── Panels/          # Multi-panel controller, screen clamping, cascade layout, outside-click monitor
│   ├── Markdown/        # Throttled swift-markdown parser, streaming fallback, scroll coordinator
│   ├── VoiceDictation/  # 16kHz audio capture, on-device speech, remote transcription, CGEvent typing
│   ├── Settings/        # UserDefaults/Keychain persistence and OpenRouter account view model
│   ├── Views/           # Floating panel UI, settings window, hotkey recorder, profile editor
│   └── Utilities/       # Keychain wrapper
├── Y1YTests/            # XCTest unit test suites
├── docs/                # Architecture docs, changelog, roadmap, release guide
└── scripts/             # Universal DMG packaging and notarization script
```

---

## Contributing & License

- Found a bug or have an idea? Open an [Issue](https://github.com/33643forever/Y1Y-App/issues).
- Want to contribute code or docs? Read [CONTRIBUTING.md](CONTRIBUTING.md).
- Licensed under the [MIT License](LICENSE).
