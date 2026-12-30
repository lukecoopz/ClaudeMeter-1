# KiwiGauge

Keep track of your Claude.ai and Grok plan usage at a glance.

<a href="https://buymeacoffee.com/lukecoopz"><img src="https://cdn.buymeacoffee.com/buttons/v2/default-yellow.png" height="40" alt="Buy me a coffee"></a>

## Features

- **Real-time usage monitoring** - Track Claude 5-hour session, 7-day weekly, and model-specific limits, plus Grok Models and Other Models
- **Grok Bot weekly usage** - Optional bar in the Grok popover with its own colour, which can also be stacked in the Grok menu bar icon
- **Split percentages** - Optionally show a separate percentage beside each menu bar bar, for Claude and Grok independently
- **Two menu bar icons** - Claude and Grok usage stay separate, with independent styles and colours
- **Any model, no update needed** - Model-specific limits (Fable, Opus, Sonnet, ...) are read from whatever the API reports, so a newly launched model is listed in Settings without an app update and shown in the popover, and can be switched off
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

When a model has its own weekly cap, an additional card shows that model's usage:

<p align="center">
  <img src="docs/menubar-sonnet.png" width="300" alt="Menu bar - Sonnet usage">
</p>

With split percentages on, each bar gets its own figure. Here Grok (left, including Grok Bot) sits beside Claude (right):

<p align="center">
  <img src="docs/menubar-split.png" width="360" alt="Grok and Claude menu bar icons with a percentage beside each bar">
</p>

### Grok Usage

The Grok popover shows your plan, Grok Models, Other Models and, if enabled, Grok Bot weekly usage. Turn these on under **Settings > General > Grok**.

<p align="center">
  <img src="docs/grok-usage.png" width="320" alt="Grok usage popover with Grok Models, Other Models and Grok Bot weekly bars">
  <img src="docs/settings-grok.png" width="380" alt="Grok settings including Grok Bot and split percentage options">
</p>

### Notifications

KiwiGauge sends native macOS notifications when you reach warning or critical thresholds:

<p align="center">
  <img src="docs/notifications.png" width="450" alt="Usage notifications">
</p>

### Settings

Configure your Claude session, refresh interval, icon style, and notification thresholds:

<p align="center">
  <img src="docs/settings-general.png" width="380" alt="Settings - General">
  <img src="docs/settings-notifications.png" width="380" alt="Settings - Notifications">
</p>

<p align="center">
  <img src="docs/about.png" width="380" alt="About screen showing the KiwiGauge icon and version 2.0.0">
</p>

### Setup Wizard

<p align="center">
  <img src="docs/setup-wizard.png" width="370" alt="First-time setup wizard">
</p>

## Installation

### Homebrew (Recommended)

```bash
brew install --cask lukecoopz/tap/kiwigauge
```

To update later:

```bash
brew update && brew upgrade --cask kiwigauge
```

### Coming from ClaudeMeter

KiwiGauge is the new name of ClaudeMeter. It installs as a new app, so remove the old one, then set up your session key and settings again:

```bash
brew uninstall --cask --zap claudemeter
```

Scripts that read `~/.claudemeter/usage.json` need to read `~/.kiwigauge/usage.json` instead.

### Manual Download

1. Download the latest release from [GitHub Releases](https://github.com/lukecoopz/KiwiGauge/releases)
2. Unzip and move `KiwiGauge.app` to Applications
3. Open the app

### First Open

KiwiGauge is not Apple-notarized, so macOS blocks it the first time (Homebrew or manual):

1. Open `KiwiGauge.app`, then dismiss the warning
2. Go to **System Settings > Privacy & Security**, scroll down and click **Open Anyway**

On macOS 14 you can instead right-click the app and choose **Open**.

## Usage

### First Launch

1. KiwiGauge appears in your menu bar as a gauge icon
2. The setup wizard will guide you through initial configuration. Only use Grok? Choose **I only use Grok** to skip Claude setup
3. Import from a browser signed in to [claude.ai](https://claude.ai), or paste your session manually
4. The app validates your session and begins monitoring usage

### Claude Session Setup

KiwiGauge can import your existing Claude session from local browser cookies. Sign in to [claude.ai](https://claude.ai) in a supported browser, then choose **Import from Browser** in the setup wizard or Settings.

Chrome, Arc, Brave, Edge, and other Chromium browsers may ask for browser Safe Storage Keychain access so KiwiGauge can decrypt cookies. Safari cookies are protected by macOS and may require Full Disk Access.

If browser import is unavailable, paste your session manually. KiwiGauge accepts either a raw `sk-ant-...` session key or a Cookie header containing `sessionKey=...`.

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

KiwiGauge exports usage data to `~/.kiwigauge/usage.json` for use with external tools like Claude Code statusline scripts, shell prompts, or custom dashboards.

**JSON format:**

```json
{
  "last_updated": "2025-12-24T07:30:00Z",
  "session_usage": {
    "reset_at": "2025-12-24T12:00:00Z",
    "utilization": 29
  },
  "weekly_usage": {
    "reset_at": "2025-12-30T00:00:00Z",
    "utilization": 45
  },
  "scoped_usage": [
    {
      "name": "Fable",
      "is_active": true,
      "limit": {
        "reset_at": "2025-12-30T00:00:00Z",
        "utilization": 23
      }
    }
  ],
  "sonnet_usage": {
    "reset_at": "2025-12-30T00:00:00Z",
    "utilization": 15
  }
}
```

`session_usage` is omitted when your account has no 5-hour session limit.
`scoped_usage` lists every model-specific limit the API reports, named as the API names it.
`sonnet_usage` is kept as a deprecated alias so existing statusline scripts keep working; it is
present only when a Sonnet limit exists. Prefer `scoped_usage` for new scripts.

**Example: Claude Code statusline**

Create `~/.claude/statusline.sh`:

```bash
#!/bin/bash
# Falls back to weekly usage when there is no 5-hour session limit
usage=$(jq -r '(.session_usage // .weekly_usage).utilization' ~/.kiwigauge/usage.json 2>/dev/null)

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
git clone https://github.com/lukecoopz/KiwiGauge.git
cd KiwiGauge

# Open in Xcode
open KiwiGauge.xcodeproj

# Build and run (⌘R)
```

Requires Xcode 16.0 or later.

## Disclaimer

**This is an unofficial tool** and is not affiliated with, endorsed by, or supported by Anthropic PBC, xAI or Cursor.

This application accesses Claude's web API using browser-based authentication methods. **This may violate Anthropic's Terms of Service.** By using KiwiGauge, you acknowledge that:

- Anthropic may block, restrict, or terminate access at any time
- The Grok usage features also rely on undocumented endpoints that can change or stop working
- Your Claude account could be affected by using unofficial API clients
- Builds are not signed or notarized by Apple
- **Use at your own risk** - the developer assumes no liability for any consequences

**Data storage:**

- Session keys are stored securely in macOS Keychain (encrypted, device-local only)
- Browser import reads local browser cookies to extract your Claude session, then stores only the session key in Keychain
- Usage data is cached locally (unencrypted, contains usage percentages only)
- With Grok usage on, KiwiGauge reads your `grok login` token from `~/.grok/auth.json` (and your plan name from Cursor's local settings, if installed) and sends the token to `api2.cursor.sh` or `cli-chat-proxy.grok.com` to fetch usage
- No data is collected by the developer

This software is provided "as is" under the MIT License, without warranty of any kind. **By downloading and using KiwiGauge, you accept these terms.**

## License

MIT License - see [LICENSE](LICENSE) file for details.
