# ClaudeMeter

![ClaudeMeter](docs/heading.png)

Keep track of your Claude.ai and Grok plan usage at a glance.

This is the [lukecoopz/ClaudeMeter-1](https://github.com/lukecoopz/ClaudeMeter-1) fork. Install from the commands below.

## Features

- **Real-time usage monitoring** - Track Claude 5-hour session, 7-day weekly, and Sonnet limits, plus Grok Models and Other Models
- **Two menu bar icons** - Claude and Grok usage stay separate, with independent styles and colours
- **Multiple icon styles** - Choose from 6 icon styles: Battery, Circular, Minimal, Segments, Dual Bar, or Gauge
- **Pacing indicator** - Flame icon warns when you're using Claude faster than sustainable pace
- **Smart notifications** - Configurable alerts at warning and critical thresholds (defaults: 75% and 90%)
- **Auto-refresh** - Automatic usage updates every 1 minute, 5 minutes, or 10 minutes

## Screenshots

### Menu Bar

The menu bar icon changes colour based on your usage levels:

<p align="center">
  <img src="docs/menubar-safe.png" width="260" alt="Menu bar - Safe usage">
  <img src="docs/menubar-warning.png" width="260" alt="Menu bar - Warning threshold">
  <img src="docs/menubar-critical.png" width="260" alt="Menu bar - Critical threshold">
</p>

When using Sonnet models, an additional indicator shows your Sonnet-specific usage:

<p align="center">
  <img src="docs/menubar-sonnet.png" width="300" alt="Menu bar - Sonnet usage">
</p>

### Notifications

ClaudeMeter sends native macOS notifications when you reach warning or critical thresholds:

<p align="center">
  <img src="docs/notifications.png" width="450" alt="Usage notifications">
</p>

### Settings

Configure your Claude session, refresh interval, icon style, and notification thresholds:

<p align="center">
  <img src="docs/settings-general.png" width="380" alt="Settings - General">
  <img src="docs/settings-notifications.png" width="380" alt="Settings - Notifications">
</p>

### Setup Wizard

<p align="center">
  <img src="docs/setup-wizard.png" width="600" alt="First-time setup wizard">
</p>

## Installation

### Homebrew (Recommended)

```bash
brew install lukecoopz/tap/claudemeter
```

### Manual Download

1. Download the latest release from [GitHub Releases](https://github.com/lukecoopz/ClaudeMeter-1/releases)
2. Unzip and move `ClaudeMeter.app` to Applications
3. Right-click `ClaudeMeter.app` and choose **Open** the first time

This fork build is not Apple-notarized, so macOS may warn on first launch. If Homebrew's copy is blocked, right-click `/Applications/ClaudeMeter.app` and choose **Open**.

## Usage

### First Launch

1. ClaudeMeter appears in your menu bar as a gauge icon
2. The setup wizard will guide you through initial configuration
3. Import from a browser signed in to [claude.ai](https://claude.ai), or paste your session manually
4. The app validates your session and begins monitoring usage

### Claude Session Setup

ClaudeMeter can import your existing Claude session from local browser cookies. Sign in to [claude.ai](https://claude.ai) in a supported browser, then choose **Import from Browser** in the setup wizard or Settings.

Chrome, Arc, Brave, Edge, and other Chromium browsers may ask for browser Safe Storage Keychain access so ClaudeMeter can decrypt cookies. Safari cookies are protected by macOS and may require Full Disk Access.

If browser import is unavailable, paste your session manually. ClaudeMeter accepts either a raw `sk-ant-...` session key or a Cookie header containing `sessionKey=...`.

#### Manual Session Setup

Your Claude session key is stored in your browser cookies.

**Chrome/Edge:**

1. Open [claude.ai](https://claude.ai)
2. Press `F12` to open DevTools
3. Go to Application > Cookies > `https://claude.ai`
4. Find the `sessionKey` cookie (starts with `sk-ant-`)
5. Copy the value

**Safari:**

1. Open [claude.ai](https://claude.ai)
2. Go to Develop > Show Web Inspector (enable Develop menu in Safari preferences if needed)
3. Go to Storage > Cookies > `https://claude.ai`
4. Find the `sessionKey` cookie (starts with `sk-ant-`)
5. Copy the value

**Firefox:**

1. Open [claude.ai](https://claude.ai)
2. Press `F12` to open Developer Tools
3. Go to Storage > Cookies > `https://claude.ai`
4. Find the `sessionKey` cookie (starts with `sk-ant-`)
5. Copy the value

### Daily Use

- Monitor your usage at a glance with the colour-coded menu bar icon
- Click the Claude or Grok icon to see that provider's usage and settings
- Receive automatic notifications when reaching warning or critical thresholds

### Integration with External Tools

ClaudeMeter exports usage data to `~/.claudemeter/usage.json` for use with external tools like Claude Code statusline scripts, shell prompts, or custom dashboards.

**JSON format:**

```json
{
  "last_updated": "2025-12-24T07:30:00Z",
  "session_usage": {
    "reset_at": "2025-12-24T12:00:00Z",
    "utilization": 29
  },
  "sonnet_usage": {
    "reset_at": "2025-12-30T00:00:00Z",
    "utilization": 15
  },
  "weekly_usage": {
    "reset_at": "2025-12-30T00:00:00Z",
    "utilization": 45
  }
}
```

**Example: Claude Code statusline**

Create `~/.claude/statusline.sh`:

```bash
#!/bin/bash
usage=$(jq -r '.session_usage.utilization' ~/.claudemeter/usage.json 2>/dev/null)

if [ -z "$usage" ] || [ "$usage" = "null" ]; then
  echo "Usage: ~"
elif [ "$usage" -lt 50 ]; then
  echo -e "\033[32mUsage: ${usage}%\033[0m"
elif [ "$usage" -lt 80 ]; then
  echo -e "\033[33mUsage: ${usage}%\033[0m"
else
  echo -e "\033[31mUsage: ${usage}%\033[0m"
fi
```

Then configure Claude Code's `~/.claude/settings.json`:

```json
{
  "statusLine": {
    "type": "command",
    "command": "bash ~/.claude/statusline.sh"
  }
}
```

## Requirements

- macOS 14.0 (Sonoma) or later
- Active Claude.ai account with a browser session or session key
- For browser import, a supported browser signed in to [claude.ai](https://claude.ai)
- For Grok usage, Grok Build signed in on this Mac (`grok login`)

## Building from Source

```bash
# Clone the repository
git clone https://github.com/lukecoopz/ClaudeMeter-1.git
cd ClaudeMeter-1

# Open in Xcode
open ClaudeMeter.xcodeproj

# Build and run (⌘R)
```

Requires Xcode 16.0 or later.

## Disclaimer

**This is an unofficial tool** and is not affiliated with, endorsed by, or supported by Anthropic PBC.

This application accesses Claude's web API using browser-based authentication methods. **This may violate Anthropic's Terms of Service.** By using ClaudeMeter, you acknowledge that:

- Anthropic may block, restrict, or terminate access at any time
- Your Claude account could be affected by using unofficial API clients
- Fork builds are not signed or notarized by Apple
- **Use at your own risk** - the developer assumes no liability for any consequences

**Data storage:**

- Session keys are stored securely in macOS Keychain (encrypted, device-local only)
- Browser import reads local browser cookies to extract your Claude session, then stores only the session key in Keychain
- Usage data is cached locally (unencrypted, contains usage percentages only)
- No data is sent to third-party servers or collected by the developer

This software is provided "as is" under the MIT License, without warranty of any kind. **By downloading and using ClaudeMeter, you accept these terms.**

## License

MIT License - see [LICENSE](LICENSE) file for details.
