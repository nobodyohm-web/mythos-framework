#!/usr/bin/env bash
# verify-completion — Stop hook. "Verify before done" (CLAUDE.md OPERATING MODE 6).
#
# This hook used to be decoration. It ran a typecheck only if tsconfig.json
# existed, tests only if `bun` was installed and `*.test.*` files were present,
# and it was wired with `|| true` so even a failure was swallowed. In this
# repository — no tsconfig, no bun, no *.test.* — it executed nothing and
# printed "All clear" every time. A hook that always passes is indistinguishable
# from no hook, except that it manufactures false assurance.
#
# It now delegates the real question to hooks/verification-ledger.sh, which
# answers it from what actually ran this session rather than from what language
# the project happens to be written in.
set -uo pipefail

PROJECT_DIR="${CLAUDE_PROJECT_DIR:-$(cd "$(dirname "$0")/.." && pwd)}"
STATUS=0

# 1. Did anything actually verify the edits? Language-agnostic, evidence-based.
if [ -f "$PROJECT_DIR/hooks/verification-ledger.sh" ]; then
  bash "$PROJECT_DIR/hooks/verification-ledger.sh" gate < /dev/null || STATUS=$?
fi

# 2. Secrets staged for commit. Cheap, generic, and irreversible if missed.
if [ -d "$PROJECT_DIR/.git" ]; then
  STAGED_SECRETS="$(cd "$PROJECT_DIR" && git diff --cached --name-only 2>/dev/null \
    | grep -E '\.(env|key|pem|secret|p12|pfx)$|(^|/)\.env' || true)"
  if [ -n "$STAGED_SECRETS" ]; then
    printf '⛔ Mythos: secret files are staged for commit:\n' >&2
    printf '%s\n' "$STAGED_SECRETS" | sed 's/^/    /' >&2
    STATUS=2
  fi
fi

exit "$STATUS"
