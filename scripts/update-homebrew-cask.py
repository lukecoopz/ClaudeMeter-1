#!/usr/bin/env python3
"""Create or update the Homebrew cask for a ClaudeMeter release."""

from __future__ import annotations

import argparse
import re
from pathlib import Path

CASK_TEMPLATE = """cask "claudemeter" do
  version "{version}"
  sha256 "{sha256}"

  url "https://github.com/lukecoopz/ClaudeMeter-1/releases/download/v#{{version}}/ClaudeMeter-#{{version}}.zip"
  name "ClaudeMeter"
  desc "macOS menu bar app for monitoring Claude.ai and Grok usage"
  homepage "https://github.com/lukecoopz/ClaudeMeter-1"

  depends_on macos: ">= :sonoma"

  app "ClaudeMeter.app"

  zap trash: [
    "~/Library/Preferences/com.eddmann.ClaudeMeter.plist",
    "~/Library/Application Support/com.claudemeter",
    "~/Library/Containers/com.eddmann.ClaudeMeter",
    "~/.claudemeter"
  ]
end
"""


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--cask", required=True)
    parser.add_argument("--version", required=True)
    parser.add_argument("--sha256", required=True)
    args = parser.parse_args()

    path = Path(args.cask)
    path.parent.mkdir(parents=True, exist_ok=True)

    if path.exists():
        text = path.read_text()
        text = re.sub(r'version ".*"', f'version "{args.version}"', text, count=1)
        text = re.sub(r'sha256 ".*"', f'sha256 "{args.sha256}"', text, count=1)
        path.write_text(text)
    else:
        path.write_text(CASK_TEMPLATE.format(version=args.version, sha256=args.sha256))


if __name__ == "__main__":
    main()
