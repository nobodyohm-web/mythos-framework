#!/bin/bash
# Hook: auto-learn — Auto-learning post-session hook
# Extracts session metrics and feeds the evolution system
# Triggered by SessionEnd in .claude/settings.json

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"

echo "── 🧠 Mythos Auto-Learn ──"

# 1. Count session metrics
LESSONS=$(grep -c "^### " "$PROJECT_DIR/tasks/lessons.md" 2>/dev/null || true)
CONFIDENCE_ENTRIES=$(grep -c "^\*\*Confidence:\*\*" "$PROJECT_DIR/tasks/confidence-log.md" 2>/dev/null || true)
JOURNAL_ENTRIES=$(grep -c "^## Session" "$PROJECT_DIR/tasks/session-journal.md" 2>/dev/null || true)
PENDING_TASKS=$(grep -c "^\- \[ \]" "$PROJECT_DIR/tasks/todo.md" 2>/dev/null || true)
DONE_TASKS=$(grep -c "^\- \[x\]" "$PROJECT_DIR/tasks/todo.md" 2>/dev/null || true)

echo "  📚 Total lessons: $LESSONS"
echo "  📊 Confidence entries: $CONFIDENCE_ENTRIES"
echo "  📓 Journal entries: $JOURNAL_ENTRIES"
echo "  📋 Tasks: $DONE_TASKS done, $PENDING_TASKS pending"

# 2. Update patterns.json with session count
if [ -f "$PROJECT_DIR/.claude/memory/patterns.json" ]; then
  # Update sessionsCompleted (simple sed since jq may not be available)
  CURRENT_SESSIONS=$(grep -o '"sessionsCompleted": [0-9]*' "$PROJECT_DIR/.claude/memory/patterns.json" | grep -o '[0-9]*')
  NEW_SESSIONS=$((CURRENT_SESSIONS + 1))
  # `sed -i ''` is BSD-only: GNU sed reads the empty string as the script and
  # the real script as a filename. With `|| true` swallowing the error, the
  # session counter simply never incremented on Linux and nothing said so.
  # Written in python for the same reason the benchmark oracles were: one
  # implementation that behaves identically on both platforms.
  python3 - "$PROJECT_DIR/.claude/memory/patterns.json" "$NEW_SESSIONS" <<'PY' 2>/dev/null || true
import json, sys
path, n = sys.argv[1], int(sys.argv[2])
try:
    with open(path, encoding="utf-8") as fh:
        d = json.load(fh)
except (OSError, ValueError):
    raise SystemExit(0)
d["sessionsCompleted"] = n
with open(path, "w", encoding="utf-8") as fh:
    json.dump(d, fh, indent=2)
    fh.write("\n")
PY
  echo "  🔄 Sessions completed: $NEW_SESSIONS"
fi

# 3. Check if evolution is recommended
if [ "$LESSONS" -gt 5 ] && [ "$CONFIDENCE_ENTRIES" -gt 0 ]; then
  echo "  💡 Recommendation: Run /evolve to optimize based on accumulated lessons"
fi

echo "── 🧠 Auto-Learn complete ──"
