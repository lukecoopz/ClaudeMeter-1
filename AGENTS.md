KiwiGauge is a macOS 14+ SwiftUI menu bar app; keep UI state on `@MainActor @Observable` types and non-UI work in actor services/repositories.

Build with `xcodebuild clean build -project KiwiGauge.xcodeproj -scheme KiwiGauge -configuration Debug`; test with `xcodebuild test -project KiwiGauge.xcodeproj -scheme KiwiGauge -configuration Debug`.

New `AppSettings` keys must persist through `SettingsRepository`, appear in `SettingsView` when user-facing, and decode old saved settings safely.
