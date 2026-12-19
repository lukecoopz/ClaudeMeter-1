# Releasing ClaudeMeter from this fork

Releases use the same flow as upstream:

1. Update `CHANGELOG.md` with a new `## [x.y.z]` section at the top.
2. Merge that change to `main`.
3. Run **Actions → Release ClaudeMeter → Run workflow**.
4. The workflow reads the changelog version, signs and notarizes the app, publishes a GitHub Release, and updates the Homebrew cask.

## Required GitHub secrets

Add these on [lukecoopz/ClaudeMeter-1](https://github.com/lukecoopz/ClaudeMeter-1/settings/secrets/actions):

| Secret | Purpose |
| --- | --- |
| `APPLE_CERTIFICATE_BASE64` | Base64-encoded Developer ID Application `.p12` |
| `APPLE_CERTIFICATE_PASSWORD` | Password for that `.p12` |
| `APPLE_TEAM_ID` | Apple Developer Team ID |
| `APP_STORE_CONNECT_API_KEY_BASE64` | Base64-encoded App Store Connect `.p8` key |
| `APP_STORE_CONNECT_KEY_ID` | App Store Connect key ID |
| `APP_STORE_CONNECT_ISSUER_ID` | App Store Connect issuer ID |
| `HOMEBREW_TAP_DEPLOY_KEY` | Deploy key with write access to `lukecoopz/homebrew-tap` (already configured) |

## Homebrew

```bash
brew install lukecoopz/tap/claudemeter
```

The cask lives in [lukecoopz/homebrew-tap](https://github.com/lukecoopz/homebrew-tap).
