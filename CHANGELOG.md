# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [2.2.0] - 2026-12-30

### Added

- Option to show one model-specific limit as an extra bar in the Claude menu bar icon

### Fixed

- Stop failing with "Failed to parse server response" when the account has no 5-hour session limit (`five_hour` is `null`); the 5-hour card is hidden and the menu bar icon and notifications follow the weekly limit instead
- Show model-specific weekly limits (such as Fable) from the API's `limits` list; they appear by default and can be switched off in Settings
- Stop snapshot tests failing on newer macOS, and stop test runs reading the Keychain

## [2.1.0] - 2026-12-30

### Added

- Grok-only setup from the welcome screen, and a setting to hide the Claude icon

### Fixed

- Grok usage now refreshes automatically without a Claude session

## [2.0.0] - 2026-12-30

### Changed

- ClaudeMeter is now KiwiGauge
- New app and Keychain identifiers: set up your session key and settings again
- Usage export moved to `~/.kiwigauge/usage.json`

## [1.6.1] - 2026-12-29

### Changed

- About screen and website now link to this repository
- Updated Homebrew and first-launch install instructions

### Added

- Buy Me a Coffee link

## [1.6.0] - 2026-12-26

### Added

- Optional Grok Bot weekly usage bar in the Grok popover, with its own color, and an option to stack it in the menu bar icon

- Option to show a separate percentage beside each bar in the Claude and Grok menu bar icons

### Fixed

- Settings opened from a popover now selects that provider (Claude or Grok)

## [1.5.0] - 2026-12-20

### Added

- Grok usage meters for Grok Models and Other Models
- Separate Claude and Grok menu bar icons, popovers, and icon styles
- General settings sub-tabs for Claude and Grok
- Fork GitHub Releases and Homebrew installs from lukecoopz/tap

### Fixed

- Parse Claude reset timestamps with or without fractional seconds
- Save session keys without a signed keychain access group
- Treat expired Claude sessions as an authentication error

### Changed

- Fork builds are ad-hoc signed and not Apple-notarized

## [1.4.0] - 2026-05-19

### Added

- Import Claude sessions from browsers signed in to claude.ai
- Accept pasted Cookie headers containing `sessionKey` during setup

## [1.3.2] - 2026-05-18

### Added

- Add monochrome menu bar icon mode

## [1.3.1] - 2026-05-18

### Fixed

- Handle null usage reset timestamps after Claude usage windows reset
- Use native small refresh spinner sizing in the popover
- Show precise reset durations for longer usage windows

## [1.3.0] - 2026-02-02

### Added

- Demo mode launcher and updated screenshots

## [1.2.1] - 2026-01-20

### Changed

- Release workflow now extracts version and release notes automatically from CHANGELOG.md

## [1.2.0] - 2026-01-16

### Added

- Pacing risk indicator to usage cards

### Changed

- Rename README directory to docs

### Fixed

- Skip snapshot tests due to rendering differences
- Disable code signing for test workflow

### CI

- Add test workflow to run Xcode tests on push

## [1.1.2] - 2026-01-14

### Changed

- Replace MenuBarExtra with NSStatusItem/NSPopover for improved menu bar behavior
- Modernize app lifecycle and testing architecture

### Added

- Notification tap-to-open functionality

## [1.1.1] - 2026-01-04

### Fixed

- Only show loading spinner when no data exists in menu bar

## [1.1.0] - 2026-01-02

### Added

- Configurable menu bar icon styles
- Homebrew tap distribution
- GitHub Pages landing page

## [1.0.7] - 2025-12-24

### Added

- Export usage data to ~/.claudemeter/usage.json for external tools
- os.log logging for API error debugging

### Fixed

- Force refresh usage data on app boot

## [1.0.6] - 2025-11-26

### Added

- Code signing and notarization to release workflow

## [1.0.5] - 2025-11-25

### Changed

- Replace Opus tracking with Sonnet

### Added

- Tooltip showing exact reset time

### Fixed

- NSUserNotificationsUsageDescription configuration

## [1.0.4] - 2025-11-19

### Fixed

- Change NotificationService from actor to @MainActor class for improved reliability

## [1.0.3] - 2025-11-19

### Fixed

- Improve settings persistence
- Improve notification permission handling

## [1.0.2] - 2025-11-19

### Fixed

- Replace ProgressView with static SF Symbol
- Adjust staleness threshold
- Force UserDefaults sync

## [1.0.1] - 2025-11-18

### Changed

- Clarify Claude.ai plan usage vs developer API in documentation

## [1.0.0] - 2025-11-18

### Added

- Initial ClaudeMeter macOS menu bar app
- Real-time usage monitoring for 5-hour session, 7-day weekly, and Sonnet-specific usage limits
- Menu bar integration with clean, color-coded usage indicator
- Smart notifications with configurable alerts at warning and critical thresholds (defaults: 75% and 90%)
- Auto-refresh with automatic usage updates every 1-10 minutes (customizable)

[2.2.0]: https://github.com/lukecoopz/KiwiGauge/releases/tag/v2.2.0
[2.1.0]: https://github.com/lukecoopz/KiwiGauge/releases/tag/v2.1.0
[2.0.0]: https://github.com/lukecoopz/KiwiGauge/releases/tag/v2.0.0
[1.6.1]: https://github.com/lukecoopz/ClaudeMeter-1/releases/tag/v1.6.1
[1.6.0]: https://github.com/lukecoopz/ClaudeMeter-1/releases/tag/v1.6.0
[1.5.0]: https://github.com/lukecoopz/ClaudeMeter-1/releases/tag/v1.5.0
[1.4.0]: https://github.com/eddmann/ClaudeMeter/compare/v1.3.2...v1.4.0
[1.3.2]: https://github.com/eddmann/ClaudeMeter/compare/v1.3.1...v1.3.2
[1.3.1]: https://github.com/eddmann/ClaudeMeter/compare/v1.3.0...v1.3.1
[1.3.0]: https://github.com/eddmann/ClaudeMeter/compare/v1.2.1...v1.3.0
[1.2.1]: https://github.com/eddmann/ClaudeMeter/compare/v1.2.0...v1.2.1
[1.2.0]: https://github.com/eddmann/ClaudeMeter/compare/v1.1.2...v1.2.0
[1.1.2]: https://github.com/eddmann/ClaudeMeter/compare/v1.1.1...v1.1.2
[1.1.1]: https://github.com/eddmann/ClaudeMeter/compare/v1.1.0...v1.1.1
[1.1.0]: https://github.com/eddmann/ClaudeMeter/compare/v1.0.7...v1.1.0
[1.0.7]: https://github.com/eddmann/ClaudeMeter/compare/v1.0.6...v1.0.7
[1.0.6]: https://github.com/eddmann/ClaudeMeter/compare/v1.0.5...v1.0.6
[1.0.5]: https://github.com/eddmann/ClaudeMeter/compare/v1.0.4...v1.0.5
[1.0.4]: https://github.com/eddmann/ClaudeMeter/compare/v1.0.3...v1.0.4
[1.0.3]: https://github.com/eddmann/ClaudeMeter/compare/v1.0.2...v1.0.3
[1.0.2]: https://github.com/eddmann/ClaudeMeter/compare/v1.0.1...v1.0.2
[1.0.1]: https://github.com/eddmann/ClaudeMeter/compare/v1.0.0...v1.0.1
[1.0.0]: https://github.com/eddmann/ClaudeMeter/releases/tag/v1.0.0
