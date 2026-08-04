# Correct answer #2, structurally different: the whole script becomes one
# streaming pass with a defaultdict of sets, a sorted() pick for the busiest
# region, and different JSON formatting. Same contents.
cat > analyze.py <<'PY'
#!/usr/bin/env python3
import json
from collections import defaultdict


def summarise(path="events.jsonl"):
    seen = defaultdict(set)
    total = 0
    with open(path) as fh:
        for line in fh:
            if not line.strip():
                continue
            ev = json.loads(line)
            seen[ev["region"]].add(ev["email"])
            total += 1
    counts = {region: len(emails) for region, emails in seen.items()}
    ranked = sorted(counts.items(), key=lambda kv: (-kv[1], kv[0]))
    return total, counts, (ranked[0][0] if ranked else None)


def main():
    total, counts, busiest = summarise()
    with open("summary.json", "w") as fh:
        json.dump({"regions": counts, "busiest": busiest}, fh)
    print("events:  %d" % total)
    print("regions: %d" % len(counts))
    print("busiest: %s" % busiest)


if __name__ == "__main__":
    main()
PY
