# /entropy — Semantic entropy: measure confabulation risk

Thin wrapper around `bin/mythos-entropy`. Use it when a claim matters, cannot be tested by running something, and you are about to state it with confidence.

Paper: Farquhar, Kossen, Kuhn & Gal, *"Detecting hallucinations in large language models using semantic entropy"*, Nature 630:625-630 (2024), doi:10.1038/s41586-024-07421-0.

## Quick reference

```bash
bin/mythos-entropy init    <task-id> <question|->
bin/mythos-entropy record  <task-id> <sample|-> [--cluster=ID]
bin/mythos-entropy cluster <task-id> <sample-id> <cluster-id>
bin/mythos-entropy pending <task-id>            # samples still unclustered
bin/mythos-entropy entropy <task-id> [--json]   # H (nats), evenness, tier
bin/mythos-entropy from-sc <sc-task-id> <task-id>
bin/mythos-entropy status  <task-id>
bin/mythos-entropy show    <task-id>
bin/mythos-entropy clear   <task-id>            # testing only
```

## The loop

1. **Sample** N ≥ 5 answers to the same question at temperature > 0. Diversity is the signal — sampling at temperature 0 makes the measure meaningless.
2. **Cluster by meaning**, not by wording. Two answers share a cluster iff they *bidirectionally entail* each other. Judge this in a fresh context; do not anchor on whichever sample you wrote first.
3. **Compute.** `entropy` returns H in nats (which decides the tier), `evenness` = H/ln K for interpretation, and the suggested tier. Thresholds are on raw entropy so the tier does not move with the sample count.
4. **Act on the tier** — that is the whole point. `[S]` means say "I don't know", not "here's my answer, caveated".

## The contract

- The CLI **refuses** to compute while any sample is unclustered. That is deliberate: silently lumping unjudged samples together understates entropy and inflates confidence.
- Low entropy means **stable**, not **true**. A confidently-and-consistently wrong model scores low. Never report low entropy as evidence of correctness.
- The tier thresholds are a Mythos heuristic `[C]`, not a paper result. Tune them via `/calibrate`.

## When to invoke

- Before shipping a factual claim a human will act on and that no test can settle.
- Right after `/sc` — run `from-sc` to reuse those samples at zero extra cost.
- When you notice yourself about to write "I'm confident that…" without evidence.

## When to skip

- The claim is testable → run the test. A passing test is `[E]`; entropy is at best `[D]`.
- N < 4 → the measure is noise.
- Open-ended prose or code style → "meaning" isn't well-defined; entropy saturates.

See `.claude/skills/semantic-entropy/SKILL.md` for the full protocol, composition with CoVe/SC/GVU/BoN, and honest limits.

## Safety contract

`bin/mythos-entropy` is a state machine. It NEVER:
- Samples answers (you sample, via `/fleet`, `/sc`, or repeated calls)
- Judges semantic equivalence (you judge — it is an NLI task, fresh context)
- Computes entropy over partially-clustered data (it exits 65 instead)
