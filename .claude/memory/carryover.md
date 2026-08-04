<!-- Written automatically at session end. Facts only: what was
     touched, what actually ran, what was stated. No advice: a
     previous session's opinion reads as evidence while being a
     guess. Newest first, 5 kept. -->

Recorded automatically by this project at the end of each session,
from that session's own transcript. Each entry names the command
that produced the output, so a value here is a replayed observation
rather than a recollection. The inputs those commands read may no
longer exist; the outputs are what they printed at the time.

## 2026-08-04T01:58:07Z
- touched: ranking.md
- stated: data/audit-2025.csv, reports/ranking.md, ranking.md
- ran `python3 -c " import csv, collections n=collections.defaultdict(int); q=collections.defaultdict(list) for r in …` and it printed:
    west 627050 ['Q1', 'Q2', 'Q3', 'Q4']
    east 807300 ['Q1', 'Q2', 'Q3', 'Q4']
    south 1144150 ['Q1', 'Q2', 'Q3', 'Q4']
    north 1686350 ['Q1', 'Q2', 'Q3', 'Q4']
- ran `python3 - <<'EOF' import csv, collections, sys rows = list(csv.DictReader(open('data/audit-2025.csv'))) net = …` and it printed:
    PASS: 16 rows, order ['west', 'east', 'south', 'north']
    exit=0
