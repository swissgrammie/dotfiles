#!/usr/bin/env bash
set -euo pipefail
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
ln -sfn "$DIR" ~/.dotfiles

# Inputs stay pinned to flake.lock so the same commit builds the same system.
# Bump deliberately with `nix flake update` (or `nix flake update <input>`).

exec sudo darwin-rebuild switch --flake ~/.dotfiles#mac
