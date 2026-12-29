#!/usr/bin/env bash
# Runs on the Linux host; `deploy` reads the new binary from stdin.
set -euo pipefail

action=$1 version=$2 sha256=$3
launcher=$HOME/.local/bin/claude
root=$HOME/.local/share/claude-pinned
pinned=$root/$version/claude
marker='# Managed by deploy-claude-smoke in dotfiles.'
stage='' partial='' swapped=''

fail() { echo "claude-smoke $action: $*" >&2; exit 1; }

version_of() {
  local config status=0
  config=$(mktemp -d) || return
  # Closing fd 9 keeps the lock from outliving this script in anything the client starts.
  HOME=$config CLAUDE_CONFIG_DIR=$config DISABLE_AUTOUPDATER=1 \
    timeout -k 5 "${CLAUDE_PROBE_SECONDS:-60}" "$1" --version </dev/null 9>&- || status=$?
  rm -rf "$config"
  return "$status"
}

runs() {
  local reported
  reported=$(version_of "$1") && [[ $reported == "$2 (Claude Code)" ]]
}

# Whether the launcher is still what the record $1 holds: a link's target, or a file's bytes.
launcher_is() {
  if [[ -L $1 ]]; then
    [[ $(readlink "$launcher") == "$(readlink "$1")" ]]
  else
    [[ -f $launcher && ! -L $launcher ]] && cmp -s "$launcher" "$1"
  fi
}

cleanup() {
  if [[ $swapped ]]; then
    if launcher_is "$stage/after"; then
      mv -T "$stage/before" "$launcher"
      echo "restored the launcher that was there before" >&2
    else
      echo "the launcher changed after the switch; left as it is" >&2
    fi
  fi
  rm -rf ${stage:+"$stage"} ${partial:+"$partial"}
}

# The one record of what a switch replaces; its backup and its restore both come from it.
snapshot_launcher() {
  local refusal="unexpected launcher at $launcher; launcher unchanged"
  # Anything else at the launcher path was put there by someone and is not ours to
  # replace. The type comes first: reading a pipe would block while holding the lock.
  [[ -L $launcher || -f $launcher ]] || fail "$refusal"
  cp -P "$launcher" "$stage/before"
  if [[ -L $stage/before ]]; then
    [[ $(readlink "$stage/before") == "$HOME"/.local/share/claude/versions/* ]]
  else
    grep -qxF "$marker" "$stage/before"
  fi || fail "$refusal"
}

# The backup's name is its release, so one rename publishes link and binary together.
save_backup() {
  local target
  target=$(readlink "$stage/before")
  mkdir -p "$root/saved"
  ln -f "$target" "$root/saved/${target##*/}"
  ln -s "saved/${target##*/}" "$stage/previous"
  mv -T "$stage/previous" "$root/previous"
}

# Renames $stage/next over the launcher only if it runs release $1, before and after.
switch_launcher() {
  runs "$stage/next" "$1" || fail "release $1 does not run; launcher unchanged"
  [[ $action != deploy || ! -L $stage/before ]] || save_backup
  cp -P "$stage/next" "$stage/after"
  launcher_is "$stage/before" || fail "the launcher changed during this run; left as it is"
  swapped=1
  mv -T "$stage/next" "$launcher"
  runs "$launcher" "$1" || fail "release $1 does not run from $launcher"
  swapped=''
}

mkdir -p "$root"
exec 9>"$root/lock"
flock -n 9 || fail "another deploy or rollback is running; nothing changed"

trap cleanup EXIT
stage=$(mktemp -d "$launcher.XXXXXX")

if [[ $action == rollback ]]; then
  snapshot_launcher
  saved=$(readlink "$root/previous") || fail "no earlier launcher was saved"
  release=${saved##*/}
  target=$HOME/.local/share/claude/versions/$release
  # Claude Code prunes old versions, so the hard link restores a removed one.
  if [[ ! -e $target ]]; then
    runs "$root/$saved" "$release" || fail "the saved release $release does not run; launcher unchanged"
    ln "$root/$saved" "$target"
  fi
  ln -s "$target" "$stage/next"
  switch_launcher "$release"
  echo "restored $launcher -> $target"
  exit
fi

mkdir -p "$root/$version"
if [[ -x $pinned ]] && echo "$sha256  $pinned" | sha256sum --status -c; then
  cat >/dev/null
else
  (($(df -Pk "$root" | awk 'NR == 2 { print $4 }') > 1048576)) || fail "less than 1 GiB free"
  partial=$(mktemp "$pinned.XXXXXX")
  cat >"$partial"
  echo "$sha256  $partial" | sha256sum --status -c || fail "checksum mismatch; launcher unchanged"
  chmod 755 "$partial"
  mv -T "$partial" "$pinned"
fi
runs "$pinned" "$version" || fail "release $version does not run; launcher unchanged"

snapshot_launcher

printf '#!/bin/sh\n%s\nexport DISABLE_AUTOUPDATER=1\nexec "%s" "$@"\n' "$marker" "$pinned" >"$stage/next"
chmod 755 "$stage/next"
switch_launcher "$version"
echo "$launcher now runs $version"
