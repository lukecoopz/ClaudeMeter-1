# Releasing ClaudeMeter from this fork

This fork publishes unsigned GitHub Releases. Apple Developer ID signing and notarization are not used.

1. Update `CHANGELOG.md` with a new `## [x.y.z]` section at the top.
2. Merge that change to `main`.
3. Run **Actions → Release ClaudeMeter → Run workflow**.
4. The workflow reads the changelog version, builds an ad-hoc signed app, publishes a GitHub Release, and updates the Homebrew cask.

## Secrets

`HOMEBREW_TAP_DEPLOY_KEY` is already configured so the workflow can update [lukecoopz/homebrew-tap](https://github.com/lukecoopz/homebrew-tap).

No Apple Developer account or Apple secrets are required.

## Install

```bash
brew install lukecoopz/tap/claudemeter
```

Because the app is not notarized, macOS may require **Right-click → Open** on first launch.
