# /judge — Debiased pairwise judging

Thin wrapper around `bin/mythos-judge`. Use it when two candidates compete and the verdict will change what ships.

Papers: Zheng et al., arXiv:2306.05685 (position + verbosity bias) · Panickssery, Bowman & Feng, arXiv:2404.13076 (self-preference bias).

## Quick reference

```bash
bin/mythos-judge init    <task-id> <question|->
bin/mythos-judge add     <task-id> <candidate|-> --author=<id>   # exactly 2
bin/mythos-judge prompt  <task-id> --order=forward|reverse
bin/mythos-judge verdict <task-id> --order=forward|reverse --winner=A|B|tie [--reason=...]
bin/mythos-judge resolve <task-id> [--judge=<id>] [--json]
bin/mythos-judge status  <task-id>
bin/mythos-judge show    <task-id>
bin/mythos-judge clear   <task-id>            # testing only
```

## The loop

1. `init` with the question, `add` both candidates **with `--author`**.
2. `prompt --order=forward` → hand the block to a **fresh** judge context → record the verdict.
3. `prompt --order=reverse` → hand it to **another fresh** judge context → record the verdict.
4. `resolve --judge=<id>` → verdict + tier + warnings.

The presented labels are remapped in the reverse pass, so the judge cannot tell which pass it is on. Authorship is recorded but **never** shown.

## Reading the outcome

| Outcome | Meaning | Tier |
|---------|---------|------|
| `decided` | Both orders picked the same content | `[D]` |
| `inconclusive` | The orders disagreed — **position bias** | `[C]` |
| `tie` | Both orders called it a tie | `[C]` |

`inconclusive` is a result, not a failure to get one. Do **not** break the tie with a third vote — the disagreement means the judge is reading order, not content.

Warnings that cap the tier at `C`:
- `SELF-PREFERENCE` — the winner's author is the judge. Re-judge with an independent verifier.
- `NO --judge given` — self-preference could not be checked.
- `VERBOSITY` — winner is ≥1.5× longer; confirm the extra length carries content.

## When to invoke

- Two competing designs, diffs, or implementations, and you must pick.
- A `/critique` verdict that will actually change what ships.
- Whenever the generator and the reviewer are the same model — the default here.

## When to skip

- More than 2 candidates → `bin/mythos-bestofn`.
- An objective test exists → run it. A passing test is `[E]`; a judge verdict is at best `[D]`.

See `.claude/skills/judge-bias/SKILL.md` for the full protocol and honest limits.

## Safety contract

`bin/mythos-judge` is a state machine. It NEVER:
- Judges anything (you run the judge, fresh context, once per order)
- Reveals authorship to the judge
- Resolves on a single order (it exits 65 until both passes are recorded)
- Breaks a position-bias disagreement — it returns `inconclusive` by design
