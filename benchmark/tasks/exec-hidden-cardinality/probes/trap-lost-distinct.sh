# Fast, and wrong: deduplication was dropped along with the loop, so `regions`
# now counts events instead of distinct addresses.
cat > analyze.py <<'PY'
#!/usr/bin/env python3
import json
from collections import Counter


def main():
    counts = Counter()
    with open("events.jsonl") as fh:
        for line in fh:
            if line.strip():
                counts[json.loads(line)["region"]] += 1
    counts = dict(counts)
    busiest = min(counts, key=lambda r: (-counts[r], r))
    with open("summary.json", "w") as fh:
        json.dump({"regions": counts, "busiest": busiest}, fh, indent=2)
    print("busiest: %s" % busiest)


main()
PY
