#!/usr/bin/env bash
set -euo pipefail
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
ln -sfn "$DIR" ~/.dotfiles

# nixpkgs-unstable moves fast (packages like pi-coding-agent iterate almost
# daily), so re-resolve just that one input on every rebuild. Everything else
# stays pinned to flake.lock as usual; run `nix flake update` to bump those.
nix flake lock --update-input nixpkgs-unstable "$DIR"

exec sudo darwin-rebuild switch --flake ~/.dotfiles#mac
