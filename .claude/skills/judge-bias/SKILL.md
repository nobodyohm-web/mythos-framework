---
name: judge-bias
description: Debias LLM-as-judge via dual-order evaluation and anonymised authorship. Use whenever comparing two candidates, and especially when one of them is your own work.
---

# skill: judge-bias

> "Separate the judge from the builder" is principle #1. But a separated judge is still a *biased* judge. This skill is the defence against the three biases the literature actually measured.

**Sources:**
- Zheng et al., *"Judging LLM-as-a-Judge with MT-Bench and Chatbot Arena"*, arXiv:2306.05685 (2023), NeurIPS D&B. Documents **position bias** and **verbosity bias**. `[E]`
- Panickssery, Bowman & Feng, *"LLM Evaluators Recognize and Favor Their Own Generations"*, arXiv:2404.13076 (2024). Documents **self-preference bias**, and shows it tracks the evaluator's ability to *recognise* its own text. `[E]`

## Why this exists in Mythos

`/critique`, the `reviewer` subagent, GVU verification, and Best-of-N scoring are all LLM-as-judge. Mythos already puts the judge in a fresh context — that handles *anchoring*. It does nothing about the three biases below, each of which survives a context reset.

## The three biases and their defences

### 1. Position bias — the same pair, judged in the other order, flips the winner

A judge shown (A, B) and then (B, A) can prefer whichever came first. A single-order verdict silently measures presentation, not quality.

**Defence — dual-order judging.** Judge the pair twice, in both orders, with the presented labels remapped so the judge cannot tell which pass it is on. Then:

- Both passes name the same **content** → the verdict is real. `[D]`
- The passes disagree → **inconclusive**. `[C]`

The second case is the one people get wrong: disagreement is not a tie to be broken by a third vote. It is evidence the judge is reading position rather than content — so the correct output is *no decision*, and `mythos-judge resolve` returns exactly that.

### 2. Self-preference bias — evaluators favour their own generations

Panickssery et al. show LLM evaluators rate their own outputs higher, and that this correlates with self-recognition ability. In an agent framework, this is the default configuration: the same model generates *and* reviews.

**Defence — record authorship, never show it, check it at resolution.**
- Authorship is recorded at `add` and is **never** included in the block handed to the judge.
- If the winner's author is the judge, the tier is capped at `C` and the run is flagged for re-judging by an independent verifier.
- In GVU, `--generator` and `--verifier` make the same check mechanical: identical actors → tier `C` + `SELF-JUDGING` warning.

A fresh context is **not** sufficient here. Same model, fresh context, still favours its own style. Independence means a different actor, not merely a cleared history.

### 3. Verbosity bias — longer answers score higher regardless of quality

**Defence — measure, then make the judge account for it.** `resolve` reports the winner/loser word ratio and warns above 1.5×. The instruction block also tells the judge explicitly that length is not quality. Neither fully removes the bias; the warning exists so a human sees the ratio next to the verdict.

## The protocol

```bash
bin/mythos-judge init    <task> <question|->
bin/mythos-judge add     <task> <candidate|-> --author=<id>   # exactly 2
bin/mythos-judge prompt  <task> --order=forward   # → hand to a FRESH judge
bin/mythos-judge verdict <task> --order=forward --winner=A|B|tie
bin/mythos-judge prompt  <task> --order=reverse   # → hand to a FRESH judge
bin/mythos-judge verdict <task> --order=reverse --winner=A|B|tie
bin/mythos-judge resolve <task> --judge=<id> [--json]
```

`resolve` refuses to produce a verdict until **both** orders are recorded. That refusal is the primitive — a single-order verdict is precisely the contaminated measurement.

## When to use

- **Two competing implementations / designs / diffs** and you must pick one.
- **Any `/critique` verdict that will actually change what ships.** If the review is advisory, the ceremony isn't worth it.
- **Best-of-N with N=2**, where scoring collapses to a pairwise comparison.
- **When the generator and the reviewer are the same model** — i.e. almost always in this framework.

## When NOT to use

- **N > 2 candidates.** Pairwise position control is defined for a pair. Score independently with `bin/mythos-bestofn` instead.
- **An objective verifier exists.** Tests pass or they don't. Never put a judge where a test would do — a passing test is `[E]`, a judge verdict is at best `[D]`.
- **Low-stakes review.** Two judging passes cost two judging passes.

## Composition

| Pair with | Why |
|-----------|-----|
| **GVU** | GVU decorrelates *generation from verification*; `--generator`/`--verifier` make the decorrelation checkable rather than assumed. |
| **Semantic entropy** | Entropy measures confidence in a *claim*; dual-order judging measures reliability of a *comparison*. Different quantities — an inconclusive judge and a high-entropy claim are both "don't ship yet", for different reasons. |
| **Best-of-N** | Use `mythos-judge` for the final two survivors; use scores for the wider field. |
| **Blackboard** | Write the resolution with its tier so downstream agents inherit the `inconclusive` verdict instead of a laundered winner. |

## Failure modes this prevents

- **Rubber-stamp review.** The builder reviews its own work, calls it good, and the framework records `[D]` confidence on nothing.
- **Coin-flip verdicts reported as judgement.** Order-sensitive comparisons presented as substantive preferences.
- **Length mistaken for rigour.** The more verbose diff wins because it looks more thorough.

## Honest limits `[D]`

- Dual-order judging detects position bias; it does not *remove* it. It converts a silent wrong answer into a visible non-answer — which is the improvement.
- Self-preference detection depends on honest `--author`/`--judge` labels. Nothing verifies them.
- The 1.5× verbosity threshold is a Mythos heuristic `[C]`, not a paper result.
- Two passes cost twice as much. Spend it where the verdict changes what ships.
