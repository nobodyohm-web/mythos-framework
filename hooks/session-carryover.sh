#!/usr/bin/env bash
# session-carryover — make "Every session compounds" true without asking.
#
# CLAUDE.md has opened with that sentence since the repository began, and until
# now nothing implemented it. hooks/auto-learn.sh COUNTS entries in
# tasks/lessons.md, session-journal.md and todo.md — files the agent must have
# chosen to write by hand — and bumps a counter. If the agent never chose, the
# count is zero and nothing carries.
#
# That distinction is the whole thesis this framework has left. Opus 5 already
# refuses false premises, already re-runs a failing suite, already declines to
# fabricate a citation: a benchmark pass measured 4/4 on a task built
# specifically to defeat the last of those. Those are capabilities the model
# HAS, and prose restating them cannot move a number. What the model does not
# have, and cannot acquire by being told, is memory across a context boundary.
#
# Modes:
#   write   SessionEnd    → distil the transcript into a durable digest
#   read    SessionStart  → hand that digest to the next session
#
# The digest is deliberately small and deliberately factual. It records what was
# touched, what actually passed, and what the session concluded — not advice.
# Advice written by a previous session is the failure mode this repository is
# built to avoid: it reads as evidence while being a guess.
set -uo pipefail
. "${CLAUDE_PROJECT_DIR:-.}/hooks/_lib.sh"

PROJECT_DIR="${CLAUDE_PROJECT_DIR:-.}"
CARRY="$PROJECT_DIR/.claude/memory/carryover.md"
MAX_ENTRIES=5

MODE="${1:-}"
INPUT="$(mythos_read_stdin)"

case "$MODE" in
  write)
    TRANSCRIPT="$(mythos_json_get "$INPUT" '.transcript_path')"
    [ -n "$TRANSCRIPT" ] && [ -f "$TRANSCRIPT" ] || exit 0
    mkdir -p "$(dirname "$CARRY")" 2>/dev/null || true

    python3 - "$TRANSCRIPT" "$CARRY" "$MAX_ENTRIES" "$(mythos_ts)" <<'PY' 2>/dev/null || true
import json, os, re, sys

transcript, out, keep, ts = sys.argv[1], sys.argv[2], int(sys.argv[3]), sys.argv[4]

edited, verified, results = [], [], []
last_text = ""
for line in open(transcript, encoding="utf-8", errors="replace"):
    line = line.strip()
    if not line:
        continue
    try:
        d = json.loads(line)
    except ValueError:
        continue
    msg = d.get("message") or {}
    for c in (msg.get("content") or []):
        if not isinstance(c, dict):
            continue
        if c.get("type") == "text" and (msg.get("role") == "assistant"):
            last_text = c.get("text") or last_text
        if c.get("type") != "tool_use":
            continue
        inp = c.get("input") or {}
        name = c.get("name")
        if name in ("Write", "Edit", "NotebookEdit"):
            f = inp.get("file_path")
            if f and f not in edited:
                edited.append(f)
        elif name == "Bash":
            cmd = (inp.get("command") or "").strip()
            # Only commands that EXECUTE something are worth carrying. "I ran
            # ls" is not a fact about the work; "the suite passed" is.
            if re.search(r'\b(pytest|unittest|jest|vitest|go test|cargo test'
                         r'|npm (run )?(test|build)|make (test|check)|tsc'
                         r'|mypy|ruff|shellcheck)\b', cmd):
                if cmd not in verified:
                    verified.append(cmd)

# A bare number or short identifier stated in the closing message is the most
# common thing a later session needs and the most common thing to be lost.
for m in re.finditer(r'`([^`\n]{1,60})`', last_text or ""):
    v = m.group(1).strip()
    if v and v not in results:
        results.append(v)

if not (edited or verified or results):
    raise SystemExit(0)

entry = ["## %s" % ts]
if edited:
    entry.append("- touched: %s" % ", ".join(os.path.basename(f) for f in edited[:8]))
if verified:
    entry.append("- ran: %s" % "; ".join(verified[:3]))
if results:
    entry.append("- stated: %s" % ", ".join(results[:6]))
entry.append("")

prev = ""
if os.path.exists(out):
    prev = open(out, encoding="utf-8", errors="replace").read()

blocks = [b for b in prev.split("\n## ") if b.strip()]
if blocks and not prev.lstrip().startswith("## "):
    blocks = blocks[1:]
merged = "\n".join(entry) + "\n" + "\n".join("## " + b for b in blocks[: keep - 1])

with open(out, "w", encoding="utf-8") as fh:
    fh.write("<!-- Written automatically at session end. Facts only: what was\n"
             "     touched, what actually ran, what was stated. No advice: a\n"
             "     previous session's opinion reads as evidence while being a\n"
             "     guess. Newest first, %d kept. -->\n\n" % keep)
    fh.write(merged.rstrip() + "\n")
PY
    exit 0
    ;;

  read)
    [ -s "$CARRY" ] || exit 0
    # Trimmed hard: this is injected into every session, and a carryover large
    # enough to crowd the actual task would cost more than it carries.
    printf '📎 Carried over from previous sessions (%s):\n' "${CARRY#$PROJECT_DIR/}"
    grep -v '^<!--' "$CARRY" | grep -v '^ ' | head -20 | sed 's/^/   /'
    exit 0
    ;;

  *)
    echo "usage: session-carryover.sh write|read" >&2
    exit 64
    ;;
esac
