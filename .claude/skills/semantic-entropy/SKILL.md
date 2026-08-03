---
name: semantic-entropy
description: Measure confidence instead of declaring it: sample N answers, cluster by meaning, compute entropy. Use before shipping a factual claim that no test can settle.
---

# skill: semantic-entropy

> Stop *declaring* your confidence. **Measure** it. Sample N answers, cluster them by meaning, compute the entropy of that distribution. High entropy = the model is confabulating.

**Source:** Farquhar, Kossen, Kuhn & Gal, *"Detecting hallucinations in large language models using semantic entropy"*, **Nature** 630:625-630 (2024), doi:10.1038/s41586-024-07421-0. `[E]`
**Cheap-probe follow-up:** Kossen et al., *"Semantic Entropy Probes: Robust and Cheap Hallucination Detection in LLMs"*, arXiv:2406.15927 (2024). `[E]`

## Why this exists in Mythos

Mythos tags every claim with an epistemic tier (E/D/C/S). Until now that tier was **self-declared by the same context that produced the claim** — the exact correlated-noise failure the framework attacks everywhere else. GVU (`.claude/skills/gvu/SKILL.md`) breaks that correlation for *verification*; semantic entropy breaks it for *confidence*.

The distinction the paper makes, and that matters here:

- **Confabulation** — the model produces *arbitrary* wrong answers; ask it five times, get five different meanings. **Semantic entropy detects this.**
- **Systematic error** — the model is confidently, consistently wrong (bad training data, a wrong premise). Ask five times, get one meaning. **Semantic entropy does NOT detect this**, and neither does any consistency method. Low entropy means *stable*, not *true*.

Never report low entropy as evidence of correctness. It is evidence of *stability only*.

## When to use

- **Before shipping a factual claim** that a human will act on and that you cannot verify by running something.
- **When a claim resists testing** — architecture judgement, capacity estimates, "is this migration safe?", API semantics you can't execute.
- **After a `/sc` run** — the samples already exist; `from-sc` reuses them for free.
- **When two sessions disagree** and you need to know whether the model has a stable position at all.

## When NOT to use

- **The claim is testable.** Run the test. A passing test is `[E]`; entropy is at best `[D]`. Never spend N samples where one test suffices.
- **N < 4.** Entropy over 2-3 samples is noise. The paper uses ~10; Mythos treats N≥5 as the floor for a `[D]` tier.
- **Open-ended generation** (prose, code style). "Meaning" is not well-defined over paragraphs — every sample lands in its own cluster and entropy just grows with ln(N) without telling you anything.
- **You need a winner, not a measure.** That's Self-Consistency (`bin/mythos-sc`).

## The protocol

```
1. SAMPLE   N ≥ 5 answers to the SAME question, temperature > 0.
              (Diversity is the signal. Temperature 0 makes this meaningless.)
2. CLUSTER  Group by BIDIRECTIONAL entailment:
              A and B share a cluster  iff  A entails B AND B entails A.
              "42" ≡ "the answer is 42"        → one cluster
              "42" vs "43"                      → two clusters
              "yes, with a lock" vs "yes"       → judge carefully: is the
                                                  qualifier load-bearing? If it
                                                  changes what the reader would
                                                  DO, it is a different meaning.
3. COMPUTE  H = -Σ p(c)·ln p(c),  p(c) = |c| / N        ← in nats; drives the tier
            evenness = H / ln(K)  ∈ [0, 1]              ← interpretation only
4. TIER     map H (nats) → epistemic tier, then act on it.
```

Step 2 is an NLI judgement, and Mythos ships no model — so **you** make it, in a fresh context, without looking at which sample "feels" right. The CLI refuses to compute entropy while any sample is unclustered, because treating unclustered samples as one meaning would understate entropy and inflate confidence.

## Tier mapping `[C]`

This threshold table is a **Mythos heuristic, not a paper result.** The paper reports AUROC for hallucination detection; it prescribes no cut-points. Treat these as calibration targets to be tuned via `/calibrate`, not as established constants.

| H (nats) | Tier | Meaning | What to do |
|----------|------|---------|-----------|
| ≤ 0.35 | `[D]` | One meaning dominates | Proceed; still label it derived, not established |
| ≤ 1.0  | `[C]` | Meanings compete | Verify before relying on it — spike, test, or ask |
| > 1.0  | `[S]` | High confabulation risk | **Do not ship on this alone.** Say "I don't know." |

Reference points: 90/10 → 0.325 · 50/50 → 0.693 · three equiprobable → 1.099.

**Thresholds are on RAW entropy, deliberately.** v6.2 first normalised by `ln(N_samples)`; because `H ≤ ln(K) ≤ ln(N)`, that made the score shrink as the sample budget grew — a 50/50 split between two contradictory meanings graded `S` at N=2 but `D` at N=100, so collecting *more* evidence made a maximally-confabulating model look *safer*. Raw entropy is invariant to N. `evenness` (H / ln K) is still reported, for interpretation only.

## How Mythos uses it

`bin/mythos-entropy` is a state machine. It stores samples, records your cluster assignments, and computes H. It never samples and never judges equivalence.

```bash
bin/mythos-entropy init    <task> <question|->
bin/mythos-entropy record  <task> <sample|-> [--cluster=ID]
bin/mythos-entropy cluster <task> <sample-id> <cluster-id>
bin/mythos-entropy pending <task>            # what still needs judging
bin/mythos-entropy entropy <task> [--json]   # H (nats), evenness, tier
bin/mythos-entropy from-sc <sc-task> <task>  # reuse an existing /sc run
```

## Composition with the other primitives

| Pair with | Why |
|-----------|-----|
| **Self-Consistency** (`/sc`) | SC gives you the *winner*; entropy gives you *how much to trust it*. A winner at 40% agreement and H near 1 nat is a coin flip wearing a confident face. Run `from-sc` — no extra sampling cost. |
| **CoVe** (`/cove`) | High entropy is the trigger to *spend* CoVe. Low entropy → skip it, save the tokens. |
| **GVU** (`.claude/skills/gvu/SKILL.md`) | GVU decorrelates the verifier; entropy decorrelates the confidence. Together they cover both halves of the self-judging problem. |
| **Best-of-N** (`/bestofn`) | Entropy is a difficulty signal: high H on a first probe justifies routing to a larger N. |
| **Blackboard** | Write the entropy verdict with its measured tier, so downstream agents inherit a *measured* confidence instead of a rumoured one. |

## Failure modes this prevents

- **Confident hallucination.** The single most damaging agent failure: a fabricated API, path, or guarantee delivered in the register of certainty.
- **Tier inflation.** Self-reported `[D]` on what is really `[S]`. Entropy makes the tier falsifiable.
- **Laundering uncertainty through handoff.** Subagent A is unsure, summarises into one confident sentence, agent B builds on it. Measuring at the source stops the laundering.

## Honest limits `[E]`

- Detects **confabulation**, not falsehood. Stable-and-wrong scores low entropy.
- Cluster judgement is a model call, so it inherits model error. Two subtly different meanings merged into one cluster *understates* entropy.
- The discrete estimator (what Mythos implements) discards token log-probs, which the paper's full estimator uses. It is the variant the paper gives for black-box models — strictly less information, and the right choice behind an API.
- N is small in practice. Entropy over N=5 has real variance; do not read the fourth decimal.
