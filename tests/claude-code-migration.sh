#!/usr/bin/env bash
set -euo pipefail

migration="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/pkgs/claude-code/remove-old-casks.sh"
test_dir=$(mktemp -d)
trap 'rm -rf "$test_dir"' EXIT

cat > "$test_dir/brew" <<'BREW'
#!/usr/bin/env bash
case "$*" in
  'list --cask -1')
    if [[ ${FAIL_LIST:-0} == 1 ]]; then exit 23; fi
    printf '%s\n' "$INSTALLED"
    ;;
  'uninstall --cask claude-code'|'uninstall --cask claude-code@latest')
    if [[ ${FAIL_UNINSTALL:-} == "$3" ]]; then exit 24; fi
    printf 'removed %s\n' "$3"
    ;;
  *) printf 'unexpected brew command: %s\n' "$*" >&2; exit 1 ;;
esac
BREW
chmod +x "$test_dir/brew"

installed=$'claude\nclaude-code\nclaude-code@latest\nwezterm'
[[ $(INSTALLED="$installed" bash "$migration" "$test_dir/brew") == $'removed claude-code\nremoved claude-code@latest' ]]
[[ -z $(INSTALLED=$'claude\nwezterm' bash "$migration" "$test_dir/brew") ]]

status=0
output=$(FAIL_LIST=1 INSTALLED="$installed" bash "$migration" "$test_dir/brew") || status=$?
[[ "$status" == 23 && -z "$output" ]]

status=0
output=$(FAIL_UNINSTALL=claude-code INSTALLED="$installed" bash "$migration" "$test_dir/brew") || status=$?
[[ "$status" == 24 && -z "$output" ]]

printf 'Claude Code migration: only CLI casks removed without zap; absent casks are a no-op; failures stop the migration.\n'
