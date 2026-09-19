#!/usr/bin/env bash
# SessionStart hook — states this session's verification boundary.
#
# Jarvis is a macOS-only Swift package, so a session on a host without the Swift toolchain cannot run
# the Gate (swift build && ./scripts/run-tests.sh), and a hermetic Claude Code web container cannot
# install one either. Left unsaid, that is discovered only after Swift has been edited and reported
# as done without the evidence AGENTS.md requires. Say it up front instead, and hand the session the
# part of the gate that does run here.
set -euo pipefail

# Resolved from this file rather than from CLAUDE_PROJECT_DIR so the notice always describes the
# checkout the hook lives in. AGENTS.md has agents work in isolated worktrees, where the ambient
# project directory can name a different one.
cd "$(dirname "${BASH_SOURCE[0]}")/../.."

# Probed by name so scripts/check-session-start-hook.sh can exercise both branches on a machine that
# does have Swift. Gating on the toolchain rather than on the remote environment also keeps this
# correct if a web container ever ships one.
if command -v "${JARVIS_SWIFT_BIN:-swift}" >/dev/null 2>&1; then
  exit 0
fi

checks_status=0
checks_output="$(./scripts/run-checks.sh 2>&1)" || checks_status=$?
if [ "$checks_status" -eq 0 ]; then
  checks_verdict="passed"
else
  checks_verdict="FAILED (exit $checks_status) — this checkout is not clean; output follows"
fi

cat << NOTICE
Jarvis session notice (.claude/hooks/session-start.sh)

This host has no Swift toolchain, so the Gate cannot run in this session:
swift build, swift test, ./scripts/run-tests.sh, and ./scripts/build-app.sh are all unavailable.

What that means here:

- Never report a Swift change as done, working, or verified. AGENTS.md requires the Gate's output as
  evidence and this host cannot produce it. Say plainly that the change is unverified and has to be
  built and tested on macOS before anyone relies on it.
- ./scripts/run-checks.sh is the gate that does run here: the source-invariant guards for ghost
  mode, the coaching kernel, audio capture, app identities, and release config. Run it after editing
  anything under Sources/ or scripts/. Its Info.plist assertions skip off-macOS, so it is a partial
  gate, never a substitute for the real one.
- Work that completes fully in this session: wiki/ (the design source of truth), code reading and
  review, planning, and issue triage.

./scripts/run-checks.sh at HEAD: $checks_verdict
NOTICE

if [ "$checks_status" -ne 0 ]; then
  printf '\n%s\n' "$checks_output"
fi
