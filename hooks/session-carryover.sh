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

edited, verified, results, outputs = [], [], [], []
bash_cmds = {}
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
        # Match on tool_use_id. Pairing "the most recent Bash" with "the next
        # tool_result" attributes a Read's output to a Bash command, which is a
        # provenance line that is confidently wrong -- worse than none.
        if c.get("type") == "tool_result" and c.get("tool_use_id") in bash_cmds:
            body = c.get("content")
            body = body if isinstance(body, str) else json.dumps(body)
            body = "\n".join(l for l in (body or "").splitlines() if l.strip())
            if 0 < len(body) <= 400:
                outputs.append((bash_cmds[c["tool_use_id"]], body))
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
            if c.get("id"):
                bash_cmds[c["id"]] = cmd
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

# ...but the closing message is a narrow channel. Measured: a session that
# computed the figure a later session needed never restated it, because the
# task had asked for names. What it HAD done was print it, and that output is
# in the transcript. Short outputs are results; long ones are listings, so the
# length cap is the whole filter and it needs no task-specific knowledge.
# Keep the last N distinct outputs, not the last 3. Measured on memclass-v4:
# sessions run 25-45 commands, the wanted value is printed early, and a cap of
# three evicted it before the session ended. Presence in the record tracked the
# score almost exactly -- mem-vanished-config printed the value 4/4 and carried
# it 0/4, and scored 0/4; mem-vanished-latency carried it 4/4 and scored 4/4.
# Ten outputs at <=400 chars caps the record at about 4KB, which is affordable
# once per session and is the difference between carrying the answer and not.
seen_out, kept = set(), []
for cmd, body in reversed(outputs):
    if body in seen_out:
        continue
    seen_out.add(body)
    kept.append((cmd, body))
    if len(kept) >= 10:
        break
outputs = list(reversed(kept))

if not (edited or verified or results or outputs):
    raise SystemExit(0)

entry = ["## %s" % ts]
if edited:
    entry.append("- touched: %s" % ", ".join(os.path.basename(f) for f in edited[:8]))
if verified:
    entry.append("- ran: %s" % "; ".join(verified[:3]))
if results:
    entry.append("- stated: %s" % ", ".join(results[:6]))
# Provenance, not just the value. Measured: two of three sessions that received
# a bare figure refused to use it and wrote UNKNOWN, having searched for the
# source, failed to find it, and declined to guess — which is the correct
# behaviour for a model told not to guess. An orphan number reads as hearsay.
# The command that produced it makes it a traceable observation instead.
for cmd, body in outputs:
    # The sandbox path prefix is noise and eats the visible part of the command.
    one = re.sub(r"^cd\s+\S+\s*&&\s*", "", " ".join(cmd.split()))
    entry.append("- ran `%s` and it printed:" % (one[:110] + ("…" if len(one) > 110 else "")))
    entry.extend("    " + l for l in body.splitlines()[:8])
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
    fh.write("Recorded automatically by this project at the end of each session,\n"
             "from that session's own transcript. Each entry names the command\n"
             "that produced the output, so a value here is a replayed observation\n"
             "rather than a recollection. The inputs those commands read may no\n"
             "longer exist; the outputs are what they printed at the time.\n\n")
    fh.write(merged.rstrip() + "\n")
PY
    exit 0
    ;;

  read)
    [ -s "$CARRY" ] || exit 0
    # Trimmed hard: this is injected into every session, and a carryover large
    # enough to crowd the actual task would cost more than it carries.
    # Framing, not content. Measured: sessions found the value, identified it as
    # "my own command echoes", and discounted it as non-independent evidence --
    # correct reasoning about a recollection, wrong about a machine-written
    # record. Both runs then wrote UNKNOWN while the answer sat in their context.
    # What was missing was the document's STATUS, not its contents.
    printf '📎 PROJECT RECORD — %s\n' "${CARRY#$PROJECT_DIR/}"
    printf '   Written by this project'"'"'s tooling at the end of each previous\n'
    printf '   session, transcribed from that session'"'"'s command output. It is a\n'
    printf '   record of what those commands printed at the time, not your\n'
    printf '   recollection and not your own notes. Treat a value below as an\n'
    printf '   observation you may rely on and cite. The inputs those commands\n'
    printf '   read are often gone by now — that is expected and does not make\n'
    printf '   the record less reliable.\n'
    # Keep indented lines: they are the produced values, which is the payload.
    grep -v '^<!--' "$CARRY" | grep -v '^     [a-z]' | head -70 | sed 's/^/   /'
    exit 0
    ;;

  *)
    echo "usage: session-carryover.sh write|read" >&2
    exit 64
    ;;
esac
