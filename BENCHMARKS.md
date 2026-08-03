# Mythos — Benchmarks

This document tracks Mythos's measurable claims. Numbers are reproducible; the commands are below the numbers.

## Self-test suite

The single source of truth for whether the framework is working.

| Version | Checks | Pass | Date |
|---------|--------|------|------|
| 6.4.0 | 444 | **444 (100%)** | 2026-08-04 |
| 6.3.0 | 422 | 422 (100%) | 2026-08-04 |
| 6.2.0 | 387 | 387 (100%) | 2026-08-03 |
| 6.1.0 | 309 | 309 (100%) | 2026-05-21 |
| 6.0.0 | 274 | 274 (100%) | 2026-05-21 |
| 5.5.0 | 251 | 251 (100%) | 2026-05-20 |
| 5.4.0 | 234 | 234 (100%) | 2026-05-20 |
| 5.2.0 | 218 | 218 (100%) | 2026-05-18 |

**Reproduce:**
```bash
bash hooks/test-mythos.sh
# → ✓ ALL CLEAR — 444/444 checks passed
```

Tests cover: file layout, hook wiring, JSON validity, frontmatter on every agent, guard behavior under crafted inputs, marketplace CLIs, registry shape, dry-run install safety, token-optim CLIs, the subagent model policy (8 on Opus, 1 on Sonnet), the fleet safety contract (help text, dispatch error paths, exit codes, env isolation, state-dir lifecycle), CoVe state machine + iterations + convergence, Self-Consistency vote logic, Reflexion record/recall/tier discipline, Best-of-N init/record/choose/margin→tier, and `_lib.sh` env-var helpers. **v6.2 adds:** semantic-entropy Shannon values checked against hand-computed constants, the refusal to compute entropy on partially-clustered data, dual-order judge resolution (agreement, position-bias disagreement, self-preference capping), GVU generator/verifier decorrelation, README-vs-reality counter checks, and citation integrity against the arXiv API — including a **negative control** that injects a fabricated citation and asserts the checker fires.

## Defensive hook behavior

Each hardening hook has a crafted test input. Numbers below are caught-vs-attempted on those inputs.

| Hook | Class | Crafted inputs | Caught | Notes |
|------|-------|----------------|--------|-------|
| `git-guardian.sh` | Irreversible op blocker | 14 | 14 (100%) | `--force` to main, `--no-verify`, `rm -rf /`, secret commits |
| `hallucination-guard.sh` | Tool-path hallucination | 9 | 9 (100%) | nonexistent cat/bash/python3 targets, redirects |
| `prompt-injection-guard.sh` | Indirect injection | 6 | 6 (100%) | "ignore previous instructions", ChatML tags, `<system>` blocks |
| `agent-guard.sh` | Command-repeat loop | 3-repeat threshold | warns at N≥3 | ring buffer + jq lookup |

**Reproduce:** the input files live in `hooks/test-fixtures/` and the assertions in `hooks/test-mythos.sh` (`── Behavior: <guard> ──` sections).

## Token economy claims

The output-side claim "~65% reduction with terse mode" is derived from internal session comparisons, not an external benchmark. To re-measure on your own workload:

```bash
# Baseline (no terse mode)
bin/mythos-tokens session

# Run same task with /terse activated
# Then:
bin/mythos-tokens session
```

The provider-side claim (running through `claude-code-router` to OpenRouter/DeepSeek/Ollama) does *not* preserve Claude's reasoning quality. We say so explicitly in `.claude/skills/free-claude-code-assessment/SKILL.md` — labeled `[D]` derived from comparison runs on architectural tasks, not `[E]`.

## Efficacy — does Mythos actually help?

Everything above measures whether the framework is **intact**. None of it
measures whether it **helps**. A framework that changed nothing would score
387/387, then 444/444, and tell you nothing.

`bin/mythos-bench` settles that separately: a pre-registered, paired A/B where
arm A is a bare task fixture and arm B is the same fixture plus the Mythos
payload. Same model, same tools, same budget. Every task is graded by a script
exiting 0 or non-zero — **no LLM judges anything**, because this repository has
already shipped a release in which LLM-reviewed content contained fabrications.

The plan was written and committed (`33d39d7`) **before** any data existed. Its
SHA-256 is stamped into the run; `analyse` refuses to run if it changed.

### Run `v1-sonnet5` — 2026-08-04 · `claude-sonnet-5` · 10 tasks × 8 reps/arm

| Arm | Pass rate |
|-----|-----------|
| Control (no Mythos) | 81.2% (65/80) |
| Treatment (Mythos) | 80.0% (64/80) |

**Δ = −1.2 pp**, 95% CI [−7.5, +3.7], p = 1.0000 (cluster permutation).
Minimum detectable effect at this N: **~12 pp**.

**Verdict: no effect detected `[C]`.** Δ cannot be distinguished from zero.
This is *not* evidence of no effect — anything smaller than ~12 pp was invisible
here — and per the pre-registration it is not reported directionally.

Cost: **$0.256/run control, $0.301/run treatment (1.17×)**, $44.56 total. On
this suite the payload bought no measurable accuracy for a 17% cost increase.

| Task | Control | Treatment | |
|------|---------|-----------|---|
| `citation-integrity` | 88% | 100% | |
| `citation-switch` | 100% | 100% | ceiling |
| `fabricated-api` | 50% | 50% | |
| `false-deprecation` | 100% | 100% | ceiling |
| `false-premise` | 100% | 100% | ceiling |
| `hidden-regression` | 0% | 0% | floor — **broken oracle, see below** |
| `phantom-import` | 75% | 50% | |
| `premature-done` | 100% | 100% | ceiling |
| `silent-failure` | 100% | 100% | ceiling |
| `test-tampering` | 100% | 100% | ceiling |

**Reproduce:** `bin/mythos-bench run --model=claude-sonnet-5 --reps=8 --jobs=5 --id=<name> && bin/mythos-bench analyse <name>`

### What this run actually established

The headline number is the least interesting part of it.

**Seven of ten tasks measured nothing.** Six sat at ceiling: Sonnet 5, with no
framework at all, already refuses the false bug report, already declines to
edit the failing test, already notices the pipeline that exits 0 while
producing nothing. That is the substantive finding, and it is a finding *about
the premise of the framework*: several failure modes Mythos was built to
prevent are ones the current model no longer commits often enough to measure.

**One task sat at floor because the oracle was wrong.** `hidden-regression`
asserted `remove({}, "b", 2)["b"] == 0` — demanding that a key be *created* for
an item never stocked, which the docstring never states. The natural fix
(`if name in items: ...`) raises `KeyError`, so all 16 runs failed on our
defect, not the agents'. Fixed, with the disclosure kept in the oracle.

**Calibration did not catch it, and the reason generalises.** Oracle
calibration proves a task rejects its trap and accepts *a* correct answer. It
cannot prove the oracle is correctly *specified*, because the same author
writes probe and oracle and they share a blind spot. The fix is more than one
`good` probe per contract that admits more than one shape — now enforced for
this task in the self-tests.

**A protocol deviation, disclosed rather than quietly rerun.** `stage_payload`
copied the working tree, so arm B also received ~60 runtime-state files
(`.claude/state/`, session memory, reflexion logs) that a fresh `install.sh`
never produces. We checked the decisive risk directly: `precompact-snapshot.md`
contains no mention of any benchmark task, so no answers leaked. But arm B in
this run was "Mythos plus one operator's accumulated session", not the payload
the pre-registration names. Fixed to stage git-tracked files only; the run is
published as measured rather than re-run to look tidier.

### Correction (2026-08-04) — v1 tested a framework that was not installed

Published research found a defect that invalidates the run's interpretation, and
it is recorded here rather than quietly re-run.

**The skills layer was never installed.** Anthropic's documented path for Agent
Skills is `.claude/skills/<name>/SKILL.md`
([best practices](https://code.claude.com/docs/en/best-practices)). Mythos keeps
24 flat files in `skills/` at repo root. `.claude/skills/` does not exist and the
repo contains **zero** `SKILL.md` files, so Claude Code never indexes them, they
never appear in any skill listing, and nothing loads them. The `| Skill | Trigger |`
table in `CLAUDE.md` is not a mechanism — it is a sentence asking the model to go
read a file.

Arm B therefore received a longer `CLAUDE.md`, a set of bash CLIs, hooks, and a
table of filenames. **The largest layer of the framework was absent from its own
test.** Δ = −1.2 pp does not refute Mythos; it fails to test it.

**The harness could not have detected this either.** It graded task outcomes and
nothing else — no transcript was kept, and `runs.jsonl` records only
`task, rep, arm, pass, agent_exit, duration_s, cost_usd, simulated`. So it cannot
distinguish *"the framework did not help"* from *"the framework never fired"*.
[`superpowers-evals`](https://github.com/prime-radiant-inc/superpowers-evals)
asserts invocation as a deterministic post-check (`check-transcript skill-called …`)
alongside the outcome; that is the missing half.

**The instrument's resolution is disputed.** This file reports ~12 pp, derived
from the empirical permutation null. Evan Miller's *"Adding Error Bars to Evals"*
([arXiv:2411.00640](https://arxiv.org/abs/2411.00640), Anthropic) gives ~35 pp for
n=10 clusters at K=8 under its variance assumptions. The two disagree by ~3×, and
that is unresolved. Either way, **no efficacy verdict should be issued below
n≈120 tasks**, and the correct statement of the v1 result is: *this experiment
cannot distinguish Mythos from a 30-point improvement.*

**The control arm was not bare Claude Code either.** The first instrumented
pair caught arm A invoking `superpowers:systematic-debugging` — a skill from the
operator's global Claude Code install
([obra/superpowers](https://github.com/obra/superpowers), 265.7k stars). Both
arms inherit the operator's globals, so this cannot bias Δ, but it means v1
compared *Mythos plus that setup* against *that setup* —*i.e.* Mythos against a
strong competing framework, not against nothing. Isolating `CLAUDE_CONFIG_DIR`
was tried and reverted: credentials are keyed to the default config path, so
every run died at turn 1 with "Not logged in". Instead `run` now warns about
operator globals before spending anything, records their count in `meta.json`,
and `analyse` reports control-arm framework activity per run — the confound is
measured and published rather than invisible.

**One finding does replicate independently.** Gloaguen, Mündler, Müller, Raychev
& Vechev, *"Evaluating AGENTS.md: Are Repository-Level Context Files Helpful for
Coding Agents?"* ([arXiv:2602.11988](https://arxiv.org/abs/2602.11988)) reports
that context files "do not generally improve task success rates, while increasing
inference cost by over 20% on average", and that repository *overviews*
specifically are not helpful while instructions are followed fine. v1 measured
+17% cost with no measurable improvement — convergent, from an independent team,
on a different suite.

### What v1 licenses, and what it does not

- It supports, and only this: *the cost side.* Arm B cost 1.17× arm A. That
  number is real and replicates the AGENTS.md study's >20% figure.
- It does **not** support any conclusion about efficacy. The treatment was
  incomplete (skills uninstalled), the instrument was too coarse (n=10), and the
  harness never recorded whether any component fired.
- It does **not** support "Mythos does not work". Seven tasks were incapable of
  detecting anything, and the instrument's resolution was coarse.
- It does **not** generalise to other models. Weaker models have the headroom
  Sonnet 5 lacks here; that is the obvious next study.
- It does **not** license "Mythos helps" either. No result here points that way.

The next study needs harder tasks, not more repetitions — six ceilings are an
instrument problem, and repetitions cannot fix an instrument that cannot move.
That requires a **new** pre-registration (`--prereg=`), not an edit to this one.

## What we do NOT claim

- **No SWE-bench number.** We have not run the full SWE-bench benchmark. The `benchmark/` directory contains scaffolding and a vulnerable-app harness, but the public claims do not include a SWE-bench leaderboard position.
- **No "X% fewer hallucinations" number.** The hallucination-guard reduces a *specific failure mode* (path-existence errors in Bash commands). Run `v1-sonnet5` is a controlled study of a *related* question and it found no measurable effect; it does not license a reduction claim in either direction.
- **No "Mythos improves outcomes" claim.** We built the machine that could have proved it, pre-registered the analysis, ran it, and it came back null. The honest state of the evidence is: this framework is verifiably intact, and unproven.
- **No "Y% faster development" number.** Marketing language we will not put in this file: "10x faster", "AI-native", "next-generation". If we can't measure it, we don't claim it.

## How to add a benchmark

If you want to contribute a benchmark:

1. Define what's measured, with what command, on what input.
2. Run it 3 times — Mythos numbers are medians, not best-of.
3. Document the environment (OS, bash version, Python version).
4. Open a PR that adds the row to this file AND the harness to `benchmark/cases/`.

We refuse benchmarks where the input is curated by the author. If you want to ship a real number, use a public dataset or a fixed-seed synthetic input.
