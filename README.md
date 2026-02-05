# Moody – Notch Teleprompter for macOS

Moody is a macOS-native teleprompter that lives near the MacBook notch and helps you maintain natural eye contact during recordings, meetings, and presentations. Text scrolls only while you are speaking, and pauses when you stop.

## Requirements

- macOS 13 Ventura or later
- Apple Silicon (M1+) recommended
- Xcode 15 or later (for best SwiftPM app support)

## Opening in Xcode (recommended)

1. Open Xcode.
2. Choose **File → Open...**.
3. Select **`Moody.xcodeproj`** (the Xcode project) in this folder — **do not** open `Package.swift`.
4. In the toolbar, choose the **Moody** scheme and destination **My Mac**.
5. Press **⌘R** (or click Run) to build and run the app.

Using the Xcode project ensures a proper macOS app bundle with microphone permission (Info.plist) and a runnable app. If you prefer the package only, open `Package.swift` and run the Moody executable; microphone permission may not be requested correctly without the app bundle.

## High-Level Architecture

- `MoodyApp` (SwiftUI `@main` entry point)
  - Creates the main window with script editor, basic controls, and preferences.
  - Manages the lifecycle of the teleprompter window.
- `TeleprompterWindowController` (AppKit)
  - Owns the floating, borderless window that anchors near the notch (or top-center fallback).
  - Hosts the SwiftUI `TeleprompterView`.
- `TeleprompterView` (SwiftUI)
  - Renders the scrolling script with adjustable font size, line height, width, and baseline scroll speed.
  - Drives smooth, inertia-free scrolling based on a time-based offset.
- `VoiceActivityMonitor` (AVAudioEngine)
  - Listens to the microphone and exposes a simple `isSpeaking` signal.
  - Uses amplitude-based voice activity detection (no transcription, offline, no network).
- `ScriptModel` & `ScriptStore`
  - Owns the current script text and cursor/scroll positions.
  - Supports loading from `.txt` and `.md` and persisting the last position per script.
- `Settings` / `Preferences`
  - Stores user-tunable values (font size, line height, text width, scroll speed, voice sensitivity, pause threshold).

## Building Blocks Implemented

- Core app code structure using Swift + SwiftUI + AppKit.
- Teleprompter window as a borderless floating panel near the notch or top-center fallback.
- Voice-aware scrolling tied to a simple `isSpeaking` signal with configurable pause threshold.
- Script editor wired to the teleprompter (edits update the prompt immediately).
- Settings for typography and scroll speed, persisted across launches.
- Manual scrolling fallback if microphone permission is denied or audio engine fails.

## Notes

- All audio processing is done locally via `AVAudioEngine`; no network calls are made.
- Voice data is not stored or transmitted anywhere.
- Some notch and external camera behaviors are implemented as best-effort heuristics so they degrade gracefully on unsupported hardware.

