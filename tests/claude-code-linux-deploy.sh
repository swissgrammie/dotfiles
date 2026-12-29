#!/usr/bin/env bash
# Deploying must switch the launcher only to a working release, and must be reversible.
# Needs GNU coreutils and flock: nix shell --inputs-from . nixpkgs#coreutils nixpkgs#flock -c tests/claude-code-linux-deploy.sh
set -euo pipefail

deploy="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/pkgs/claude-code/deploy-linux.sh"
test_dir=$(mktemp -d)
trap 'rm -rf "$test_dir"' EXIT
export HOME=$test_dir/home
launcher=$HOME/.local/bin/claude
old=$HOME/.local/share/claude/versions/2.1.333
mkdir -p "$(dirname "$launcher")" "$(dirname "$old")"

printf '#!/bin/sh\n[ "$1" != wait ] || { read -r _ <"$2"; echo finished; exit; }\necho "2.1.333 (Claude Code)"\n' >"$old"
chmod +x "$old"
ln -s "$old" "$launcher"

printf '#!/bin/sh\necho "2.1.358 (Claude Code)"\n[ "$1" = --version ] || echo "updates off: $DISABLE_AUTOUPDATER"\n' >"$test_dir/new"
sum=$(sha256sum "$test_dir/new" | cut -d' ' -f1)

# Passes the staged checks, then prints the right version but fails once in place.
printf '#!/bin/sh\necho >>%q\necho "2.1.358 (Claude Code)"\n[ "$(wc -l <%q)" -lt 3 ]\n' \
  "$test_dir/runs" "$test_dir/runs" >"$test_dir/broken"
broken_sum=$(sha256sum "$test_dir/broken" | cut -d' ' -f1)

refuses() { ! bash "$deploy" "$@" >/dev/null 2>&1; }

# A working release with the wrong checksum.
refuses deploy 2.1.358 "$broken_sum" <"$test_dir/new"
[[ $(readlink "$launcher") == "$old" && ! -e $HOME/.local/share/claude-pinned/2.1.358/claude ]]

refuses deploy 2.1.358 "$broken_sum" <"$test_dir/broken"
[[ $(readlink "$launcher") == "$old" ]]

flock "$HOME/.local/share/claude-pinned/lock" bash -c '! bash "$0" deploy 2.1.358 "$1" <"$2" 2>/dev/null' \
  "$deploy" "$sum" "$test_dir/new"

mkfifo "$test_dir/release"
"$launcher" wait "$test_dir/release" >"$test_dir/witness" &
witness=$!
exec 3>"$test_dir/release" # returns once the old release is running and reading
bash "$deploy" deploy 2.1.358 "$sum" <"$test_dir/new" >/dev/null
bash "$deploy" deploy 2.1.358 "$sum" <"$test_dir/new" >/dev/null
[[ ! -L $launcher && $("$launcher" run) == $'2.1.358 (Claude Code)\nupdates off: 1' ]]
kill -0 "$witness"
echo >&3
wait "$witness"
[[ $(<"$test_dir/witness") == finished ]]

# Claude Code's own cleanup may remove the old version after the switch.
rm "$old"
bash "$deploy" rollback 2.1.358 "$sum" >/dev/null
[[ $(readlink "$launcher") == "$old" && $("$launcher") == "2.1.333 (Claude Code)" ]]

bash "$deploy" deploy 2.1.358 "$sum" <"$test_dir/new" >/dev/null
printf '#!/bin/sh\nexit 1\n' >"$old"
refuses rollback 2.1.358 "$sum"
[[ $("$launcher") == "2.1.358 (Claude Code)"* ]]

printf '#!/bin/sh\necho custom\n' >"$test_dir/custom"
cp --remove-destination "$test_dir/custom" "$launcher"
refuses deploy 2.1.358 "$sum" <"$test_dir/new"
cmp -s "$launcher" "$test_dir/custom"

printf 'Claude Code Linux deploy: bad or broken releases leave the launcher; deploy and rollback work; a custom launcher is left alone.\n'
