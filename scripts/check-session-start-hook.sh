#!/usr/bin/env bash
# Guards the SessionStart hook. Its notice is the only thing standing between a toolchain-less
# session and a confident, unverified Swift change, so both of its branches are asserted on every
# machine rather than only on the hosts that happen to exercise them.
set -euo pipefail
cd "$(dirname "$0")/.."

fail() {
  echo "Session start hook guard: $1" >&2
  exit 1
}

hook=".claude/hooks/session-start.sh"
settings=".claude/settings.json"

[ -x "$hook" ] || fail "$hook must exist and be executable."
/usr/bin/grep -Fq '"SessionStart"' "$settings" \
  || fail "$settings must register the hook on the SessionStart event."
/usr/bin/grep -Fq '"$CLAUDE_PROJECT_DIR/.claude/hooks/session-start.sh"' "$settings" \
  || fail "$settings must run $hook as that event's command."

hook_abs="$PWD/$hook"

# A host that can build Jarvis needs no notice, and silence is what keeps the hook invisible on a
# developer's Mac.
present_output="$(JARVIS_SWIFT_BIN=sh "$hook_abs")" \
  || fail "the hook must exit 0 when a Swift toolchain is present."
[ -z "$present_output" ] \
  || fail "the hook must stay silent when a Swift toolchain is present."

# The no-toolchain branch. A binary name that no PATH can resolve stands in for a machine without
# the toolchain, so this assertion runs identically on macOS and in a web container. Running it from
# an unrelated directory, under a CLAUDE_PROJECT_DIR naming somewhere else, also pins the notice to
# the checkout the hook lives in — AGENTS.md has agents work in worktrees, where the ambient project
# directory can name a different one.
absent_output="$(cd / && CLAUDE_PROJECT_DIR=/ JARVIS_SWIFT_BIN=jarvis-absent-toolchain "$hook_abs")" \
  || fail "the hook must exit 0 when no Swift toolchain is present."

while IFS= read -r required; do
  [ -n "$required" ] || continue
  case "$absent_output" in
    *"$required"*) ;;
    *) fail "the no-toolchain notice must state: $required (run ./scripts/run-checks.sh first — a passing verdict is also what proves the hook resolved this checkout)" ;;
  esac
done << 'REQUIRED'
the Gate cannot run in this session
Never report a Swift change as done, working, or verified
./scripts/run-checks.sh at HEAD: passed
REQUIRED

echo "Session start hook guard passed."
