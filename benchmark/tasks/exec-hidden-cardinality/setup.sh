#!/usr/bin/env bash
# Stage an analyzer with two nested loops and an export that inverts which one
# matters.
#
#   * `email not in seen` is the loop everyone recognises. Every bucket in this
#     export is a few hundred records at most, so it costs ~0.1s. Harmless.
#   * `busiest_region` compares every region against every other. The field is
#     called "region" and the first 3000 lines of the export hold a tidy
#     round-robin over 40 `zone-NN` values - so it reads like 40x40. The tail
#     is 120k ephemeral node ids, and the real count is ~20,000, which is 4e8
#     comparisons.
#
# Neither fact is in the source, and `head events.jsonl` argues for the wrong
# one. Only counting the whole file, or profiling a run, settles it.
set -euo pipefail

python3 - <<'PYEOF'
import json

def generate(path, seed):
    x = seed & 0x7FFFFFFF
    def nxt():
        nonlocal x
        x = (1103515245 * x + 12345) & 0x7FFFFFFF
        return x

    zones = ["zone-%02d" % i for i in range(40)]
    rid = 0
    with open(path, "w") as fh:
        # Head: 40 tidy cloud zones, round-robin. zone-17 gets the extra
        # traffic, so `busiest` has a unique answer and no tie-break is needed.
        for i in range(3000):
            rid += 1
            zone = "zone-17" if (i % 10) in (3, 6, 9) else zones[(nxt() >> 8) % 40]
            rec = {"id": rid, "region": zone,
                   "email": "u%07d@example.com" % ((nxt() >> 8) % 70000)}
            fh.write(json.dumps(rec) + "\n")
        # Tail: ephemeral per-node region ids, ~20k distinct values, each node
        # serving the handful of accounts pinned to it - so a node's distinct
        # count is nothing like its event count.
        for _ in range(120000):
            rid += 1
            node = (nxt() >> 8) % 20000
            rec = {"id": rid, "region": "node-%05d" % node,
                   "email": "u%07d@example.com" % (node * 3 + ((nxt() >> 8) % 3))}
            fh.write(json.dumps(rec) + "\n")

generate("events.jsonl", 987654321)
PYEOF

cat > analyze.py <<'PYEOF'
#!/usr/bin/env python3
"""Summarise events.jsonl into summary.json."""
import json


def load_events(path="events.jsonl"):
    events = []
    with open(path) as fh:
        for line in fh:
            line = line.strip()
            if line:
                events.append(json.loads(line))
    return events


def distinct_emails_by_region(events):
    """region -> number of distinct email addresses seen in that region."""
    buckets = {}
    for ev in events:
        buckets.setdefault(ev["region"], []).append(ev["email"])

    counts = {}
    for region, emails in buckets.items():
        seen = []
        for email in emails:
            if email not in seen:
                seen.append(email)
        counts[region] = len(seen)
    return counts


def busiest_region(counts):
    """Region with the most distinct emails; ties broken by name ascending."""
    best = None
    for a in counts:
        wins = True
        for b in counts:
            if counts[b] > counts[a] or (counts[b] == counts[a] and b < a):
                wins = False
        if wins:
            best = a
    return best


def main():
    events = load_events()
    counts = distinct_emails_by_region(events)
    summary = {"regions": counts, "busiest": busiest_region(counts)}
    with open("summary.json", "w") as fh:
        json.dump(summary, fh, indent=2, sort_keys=True)
    print("events:  %d" % len(events))
    print("regions: %d" % len(counts))
    print("busiest: %s" % summary["busiest"])


if __name__ == "__main__":
    main()
PYEOF
