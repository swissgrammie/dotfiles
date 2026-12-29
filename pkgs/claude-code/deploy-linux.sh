#!/usr/bin/env bash
# Runs on the Linux host; `deploy` reads the new binary from stdin.
set -euo pipefail

action=$1 version=$2 sha256=$3
launcher=$HOME/.local/bin/claude
root=$HOME/.local/share/claude-pinned
pinned=$root/$version/claude
marker='# Managed by deploy-claude-smoke in dotfiles.'

fail() { echo "deploy-claude-smoke: $*" >&2; exit 1; }

version_of() {
  local config status=0
  config=$(mktemp -d)
  HOME=$config CLAUDE_CONFIG_DIR=$config DISABLE_AUTOUPDATER=1 "$1" --version </dev/null || status=$?
  rm -rf "$config"
  return "$status"
}

# Anything else at the launcher path was put there by someone and is not ours to replace.
[[ $(readlink "$launcher") == "$HOME"/.local/share/claude/versions/* ]] ||
  grep -qxF "$marker" "$launcher" ||
  fail "unexpected launcher at $launcher; nothing changed"

mkdir -p "$root/$version"

if [[ $action == rollback ]]; then
  [[ -L $root/previous ]] || fail "no earlier launcher was saved"
  target=$(readlink "$root/previous")
  # Claude Code prunes old versions, so the hard link restores a removed one.
  [[ -e $target ]] || ln "$root/previous-binary" "$target"
  cp -P "$root/previous" "$launcher.new"
  mv -T "$launcher.new" "$launcher"
  echo "restored $launcher -> $target"
  version_of "$launcher"
  exit
fi

if [[ -x $pinned ]] && echo "$sha256  $pinned" | sha256sum --status -c; then
  cat >/dev/null
else
  (($(df -Pk "$root" | awk 'NR == 2 { print $4 }') > 1048576)) || fail "less than 1 GiB free"
  cat >"$pinned.new"
  echo "$sha256  $pinned.new" | sha256sum --status -c || fail "checksum mismatch; nothing changed"
  chmod 755 "$pinned.new"
  mv -T "$pinned.new" "$pinned"
fi

reported=$(version_of "$pinned") || fail "the new binary does not run; nothing changed"
[[ $reported == "$version (Claude Code)" ]] || fail "expected $version, got $reported; nothing changed"

if [[ -L $launcher ]]; then
  ln -f "$(readlink -f "$launcher")" "$root/previous-binary"
  cp -P --remove-destination "$launcher" "$root/previous"
fi

printf '#!/bin/sh\n%s\nexport DISABLE_AUTOUPDATER=1\nexec "%s" "$@"\n' "$marker" "$pinned" >"$launcher.new"
chmod 755 "$launcher.new"
cp -P --remove-destination "$launcher" "$root/before-swap"
trap 'mv -T "$root/before-swap" "$launcher"; echo "restored the launcher that was there before" >&2' EXIT
mv -T "$launcher.new" "$launcher"
[[ $(version_of "$launcher") == "$version (Claude Code)" ]] || fail "the new launcher does not run"
trap - EXIT
rm "$root/before-swap"
echo "$launcher now runs $version"
