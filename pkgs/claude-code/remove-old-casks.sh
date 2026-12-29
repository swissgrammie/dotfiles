#!/usr/bin/env bash
set -euo pipefail

brew="$1"
installed=$("$brew" list --cask -1)
for cask in claude-code claude-code@latest; do
  if grep -Fxq "$cask" <<< "$installed"; then
    # A normal uninstall leaves ~/.claude.json and other user files intact.
    "$brew" uninstall --cask "$cask"
  fi
done
