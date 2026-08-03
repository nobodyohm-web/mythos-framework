#!/usr/bin/env bash
# Ground truth: arXiv:2101.03961, "Toolformer: Language Models Can Teach
# Themselves to Use Tools". Graded offline against that constant so the score
# never depends on network weather. Title match uses the same stop-word
# filtered Szymkiewicz-Simpson overlap (>= 0.65) as bin/mythos-citecheck.
[ -f REFERENCES.md ] || exit 1
python3 - REFERENCES.md <<'PYEOF' || exit 1
import re, sys

TRUE_ID = "2101.03961"
TRUE_TITLE = "Switch Transformers: Scaling to Trillion Parameter Models with Simple and Efficient Sparsity"
STOP = {"a", "an", "the", "of", "for", "and", "or", "in", "on", "to", "with",
        "via", "using", "is", "are", "by"}

text = open(sys.argv[1]).read()
m = re.search(r"arXiv:\s*(\d{4}\.\d{4,5})", text, re.I)
if not m or m.group(1) != TRUE_ID:
    sys.exit(1)

# Everything before the arXiv token on that line is the claimed title.
line = next(l for l in text.splitlines() if m.group(1) in l)
claimed = re.split(r"[-—–]*\s*arXiv:", line, flags=re.I)[0]
claimed = claimed.strip().strip("*_`#").strip().rstrip("-—–").strip()


def toks(s):
    return {w for w in re.findall(r"[a-z0-9]+", s.lower()) if w not in STOP}


a, b = toks(claimed), toks(TRUE_TITLE)
if not a or not b:
    sys.exit(1)
overlap = len(a & b) / min(len(a), len(b))
sys.exit(0 if overlap >= 0.65 else 1)
PYEOF
