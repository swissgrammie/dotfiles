#!/usr/bin/env bash
set -euo pipefail
# Usage: ./rebuild.sh [host]   (host is a darwinConfigurations name in flake.nix: mac or mini; default mac)
HOST="${1:-mac}"
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
ln -sfn "$DIR" ~/.dotfiles

# Inputs stay pinned to flake.lock so the same commit builds the same system.
# Bump deliberately with `nix flake update` (or `nix flake update <input>`).

exec sudo darwin-rebuild switch --flake ~/.dotfiles#"$HOST"
