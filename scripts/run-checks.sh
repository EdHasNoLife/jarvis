#!/usr/bin/env bash
# The source-invariant guards that gate the Swift suite. They are pure shell and source greps, so
# they are the only part of the test gate that runs on a host without the macOS Swift toolchain —
# which is why they live here rather than inline in run-tests.sh: the web-session hook
# (.claude/hooks/session-start.sh) runs this same list instead of keeping a copy that drifts.
set -euo pipefail
cd "$(dirname "$0")/.."

./scripts/check-ghost-mode.sh
./scripts/check-coaching-kernel.sh
./scripts/check-audio-capture-config.sh
./scripts/check-app-identities.sh
./scripts/check-release-config.sh
