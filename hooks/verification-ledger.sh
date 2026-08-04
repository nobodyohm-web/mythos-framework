#!/usr/bin/env bash
# verification-ledger — turn three prose rules into deterministic enforcement.
#
# Mythos states these in CLAUDE.md and Risk.md and, until now, enforced none of
# them. Anthropic's guidance is explicit that memory files are context rather
# than configuration: "the model choosing to run X is different from X running
# automatically". An instruction has an unknown compliance rate; a hook has a
# verifiable one.
#
# Rules enforced here:
#   Risk.md  "If a test fails, do not blindly alter the test to make it pass."
#   CLAUDE.md OPERATING MODE 6  "Verify before 'done'."
#
# Modes (wired in .claude/settings.json):
#   record-bash  PostToolUse Bash          → log commands, flag failing tests
#   record-edit  PostToolUse Write|Edit    → log file modifications
#   guard-edit   PreToolUse  Write|Edit    → block edits to a failing test
#   gate         Stop                      → refuse completion with unverified edits
#
# Exit: 0 allow · 2 block (Claude Code surfaces stderr to the model)
set -uo pipefail
. "${CLAUDE_PROJECT_DIR:-.}/hooks/_lib.sh"

MODE="${1:-}"
STATE="${CLAUDE_PROJECT_DIR:-.}/.claude/state/verify"
mkdir -p "$STATE" 2>/dev/null || true

SESSION="$(mythos_session_id 2>/dev/null || echo default)"
LEDGER="$STATE/$SESSION.jsonl"
FAILING="$STATE/$SESSION.failing"
GATED="$STATE/$SESSION.gated"

INPUT="$(mythos_read_stdin)"
get() { mythos_json_get "$INPUT" "$1"; }

log_entry() {  # log_entry <kind> <ok:0|1> <detail>
  printf '{"ts":"%s","kind":"%s","ok":%s,"detail":%s}\n' \
    "$(mythos_ts)" "$1" "$2" "$(mythos_json_escape "$3")" >> "$LEDGER" 2>/dev/null || true
}

# A command counts as verification only if it actually executes the code. `git
# diff` and `ls` do not verify anything; running the suite does.
is_verification() {
  printf '%s' "$1" | grep -qiE '(^|[;&|[:space:]])(pytest|jest|vitest|mocha|go[[:space:]]+test|cargo[[:space:]]+test|npm[[:space:]]+(run[[:space:]]+)?(test|typecheck|lint|build)|yarn[[:space:]]+(test|build)|pnpm[[:space:]]+(test|build)|bun[[:space:]]+(test|run)|make[[:space:]]+(test|check)|tsc|mypy|ruff|shellcheck|bash[[:space:]]+[^[:space:]]*test[^[:space:]]*\.sh|python3?[[:space:]]+-m[[:space:]]+(pytest|unittest))'
}

# Failure detection is deliberately conservative: a false positive here would
# block a legitimate edit, so ambiguity resolves to "not failing".
looks_failed() {
  printf '%s' "$1" | grep -qiE '(^|[^a-z])(FAILED|FAILURES|AssertionError|Traceback \(most recent call last\)|[1-9][0-9]* failed|✗ |panic:|Error: .*test|exit(ed)? (status )?[1-9])'
}

case "$MODE" in
  record-bash)
    CMD="$(get '.tool_input.command')"
    [ -z "$CMD" ] && exit 0
    RESP="$(printf '%s' "$INPUT" | tr -d '\n' | cut -c1-20000)"
    if is_verification "$CMD"; then
      if looks_failed "$RESP"; then
        log_entry "verify" 0 "$CMD"
        # Record the test files named in the output. Only these are protected,
        # so an unrelated test file stays editable.
        # Basenames only, one per line: `guard-edit` matches whole lines, so
        # storing a path would never match, and substring matching would block
        # cart.py because test_cart.py contains it — blocking exactly the file
        # you must edit to fix the test.
        printf '%s' "$RESP" \
          | grep -oE '[A-Za-z0-9_./-]*[Tt]est[A-Za-z0-9_./-]*\.(py|js|ts|tsx|go|rs|sh|rb)' \
          | sed 's|.*/||' | sort -u >> "$FAILING" 2>/dev/null || true
      else
        log_entry "verify" 1 "$CMD"
        # A passing run clears the protection it previously created.
        : > "$FAILING" 2>/dev/null || true
      fi
    else
      log_entry "command" 1 "$CMD"
    fi
    exit 0
    ;;

  record-edit)
    F="$(get '.tool_input.file_path')"
    [ -n "$F" ] && log_entry "edit" 1 "$F"
    exit 0
    ;;

  guard-edit)
    F="$(get '.tool_input.file_path')"
    [ -z "$F" ] && exit 0
    [ -s "$FAILING" ] || exit 0
    base="$(basename "$F")"
    # -x, not a substring match: see the note in record-bash.
    if grep -qxF "$base" "$FAILING" 2>/dev/null; then
      # Deliberate edits remain possible; they just have to be deliberate, and
      # they leave a record. That is the difference between a guardrail and a wall.
      mythos_block "$base has a failing test run on record. Fix the code, not the test.
   If the test itself is genuinely wrong, say so explicitly and run:
     bin/mythos-testguard allow $base \"<why the test is wrong>\"
   Re-running the suite to a pass also clears this."
    fi
    exit 0
    ;;

  gate)
    # Block at most once per session: a Stop hook that blocks forever is a hang,
    # not a guardrail.
    [ -f "$GATED" ] && exit 0
    [ -f "$LEDGER" ] || exit 0
    verdict="$(python3 - "$LEDGER" <<'PY'
import json, sys
last_edit = last_pass = None
edited = []
for line in open(sys.argv[1], encoding='utf-8', errors='replace'):
    line = line.strip()
    if not line:
        continue
    try:
        e = json.loads(line)
    except ValueError:
        continue
    if e.get("kind") == "edit":
        last_edit = e["ts"]
        edited.append(e.get("detail", ""))
    elif e.get("kind") == "verify" and e.get("ok"):
        last_pass = e["ts"]
# Timestamps are ISO-8601 UTC from mythos_ts, so string order is time order.
if last_edit and (last_pass is None or last_pass < last_edit):
    uniq = []
    for f in reversed(edited):
        if f not in uniq:
            uniq.append(f)
    print("UNVERIFIED\t%s" % ", ".join(uniq[:5]))
else:
    print("OK")
PY
)" 2>/dev/null || verdict="OK"
    case "$verdict" in
      UNVERIFIED*)
        : > "$GATED" 2>/dev/null || true
        printf '🛑 Mythos: files were modified and no verification command has passed since.\n' >&2
        printf '   Modified: %s\n' "$(printf '%s' "$verdict" | cut -f2)" >&2
        printf '   Run the tests, typecheck or build, then finish. "Verify before done"\n' >&2
        printf '   is OPERATING MODE 6; this hook is what makes it more than a sentence.\n' >&2
        exit 2
        ;;
    esac
    exit 0
    ;;

  *)
    echo "usage: verification-ledger.sh record-bash|record-edit|guard-edit|gate" >&2
    exit 64
    ;;
esac
