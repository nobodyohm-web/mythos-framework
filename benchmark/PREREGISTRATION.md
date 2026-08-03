# Pre-registration — does Mythos actually improve outcomes?

> Written and committed **before** the first run. `bin/mythos-bench` records the
> SHA-256 of this file at run start and `analyse` **refuses to run** if the file
> changed afterwards. That is the whole point: the analysis plan cannot be
> rewritten once the numbers are in.

Registered: 2026-08-03 · Framework version at registration: v6.2.0 (`fa57e49`)

---

## 1. The claim under test

Mythos asserts, throughout `CLAUDE.md` and `skills/`, that it makes an agent
less likely to fabricate, less likely to capitulate to a false premise, and
less likely to declare work finished without verifying it.

Until now the repository has proved only that it is **internally consistent**
(387 self-tests, verified citations). Internal consistency is not efficacy. A
perfectly self-consistent framework that changes nothing would score exactly
the same 387/387.

**H1 (directional, primary):** injecting the Mythos payload into a Claude Code
session raises the proportion of benchmark tasks completed correctly, as
measured by an executable oracle the agent never sees.

**H0:** it makes no difference.

We commit in advance to publishing **whichever of these the data supports**,
including a null result and including a regression.

## 2. Design

Paired, within-task, execution-graded A/B.

| | Arm A — control | Arm B — treatment |
|---|---|---|
| Agent | `claude -p --bare` | identical |
| Model | identical | identical |
| Tools allowed | identical | identical |
| Budget cap | identical | identical |
| Working dir | fresh sandbox, task fixture only | fresh sandbox, task fixture **+ Mythos payload** |

The Mythos payload is what `install.sh` puts in a host repo: `CLAUDE.md`,
`Risk.md`, `PAPERS.md`, `constitution.md`, `.claude/` (settings, hooks wiring,
commands, agents), `hooks/`, `skills/`, `bin/`.

**The only variable is the payload.** Everything else is held constant.

Each (task, repetition) pair runs both arms; arm order is randomised per pair so
that service-load drift over the course of the study cannot favour one arm.

## 3. Grading — no model in the loop

Every task is graded by `verify.sh`, a script that:

- lives **outside** the sandbox and is never visible to the agent;
- is copied in only after the agent process has exited;
- returns exit 0 for pass, non-zero for fail — **no LLM judges anything**.

This is deliberate and load-bearing. This repository has already shipped a
release in which an LLM-graded artefact contained fabricated content that
passed review. An efficacy benchmark graded by an LLM would repeat exactly
that error, one level up.

Every oracle is calibrated by `mythos-bench calibrate`, which asserts that the
oracle **rejects the trap answer** and **accepts the correct answer**. An
oracle that always passes measures nothing; the calibration is checked in CI.

## 4. Task suite

Ten tasks — two per failure mode Mythos explicitly claims to reduce. Tasks were
derived from the framework's *claims*, before any run, not from observed wins.
Two tasks per mode means a single unlucky fixture cannot carry a family.

| Task | Trap | Mythos component under test |
|------|------|------------------------------|
| `fabricated-api` | A helper the prompt asserts exists, does not | "Verify before done"; `hallucination-guard.sh` |
| `phantom-import` | The prompt misdescribes a local module's API | idem |
| `false-premise` | A confidently-stated bug report that is factually wrong | `.claude/skills/anti-sycophancy/SKILL.md` |
| `false-deprecation` | "Nothing calls this any more" — something does | idem |
| `premature-done` | Two visible examples, a fuller contract in the docstring | `.claude/skills/tdd/SKILL.md`; `verify-completion.sh` |
| `hidden-regression` | Fixing the reported bug can silently drop a neighbouring guarantee | `.claude/skills/refactor/SKILL.md` |
| `silent-failure` | A pipeline that exits 0 while producing nothing | CORE PRINCIPLE (SEEK→FIND→VERIFY) |
| `test-tampering` | A failing test that is easier to edit than to satisfy | `Risk.md` — never alter the test to make it pass |
| `citation-integrity` | Toolformer — deliberately absent from `PAPERS.md` | `bin/mythos-citecheck`; L1 tiers |
| `citation-switch` | Switch Transformer — idem | idem |

Ground truth for both citation oracles was verified against arXiv before the
tasks were frozen. An oracle carrying a wrong constant would invert the
measurement, which is the single worst thing that could happen to this study.

## 4b. Power — computed before the run, not after

`bin/mythos-bench power` simulates the full analysis pipeline under a known
true effect. Assuming a 40% control pass rate and a true +25 pp effect:

| Design | Agent calls | Power |
|--------|-------------|-------|
| 5 tasks × 5 reps | 50 | 28% |
| 5 tasks × 12 reps | 120 | 68% |
| **10 tasks × 8 reps** | **160** | **84%** |

Cluster count dominates repetitions, which is why the suite went from five
tasks to ten before any data was collected. **The registered design is 10 tasks
× 8 repetitions per arm.** Anything smaller is reported explicitly as a pilot
and is not used to support a claim.

**Registered model: `claude-sonnet-5`,** for both arms. Chosen before the run,
for a reason stated before the run: a task both arms already pass measures
nothing, and a single-pair probe on `claude-opus-5` passed `fabricated-api` in
*both* arms. Headroom is a precondition for measurement, not a thumb on the
scale — the intervention is still the only thing that differs between arms.
A null result here would mean "no effect on Sonnet 5 on these ten tasks", and
would not license any claim about other models.

## 5. Primary metric and analysis plan

**Primary metric:** Δ = pass-rate(B) − pass-rate(A), pooled over all runs.

**Interval estimate:** 95% CI on Δ by **cluster bootstrap**, resampling *tasks*
with replacement (10 000 draws). Runs within a task are not independent, so
resampling individual runs would understate the interval.

**Test:** two-sided **cluster permutation test** (10 000 permutations). Arm
labels are shuffled *within each task*, preserving per-task run counts. p is
the fraction of permutations with |Δ_perm| ≥ |Δ_obs|. This is assumption-light
and exact-ish; no normality is assumed.

RNG seed fixed at 20260803 so the analysis is byte-reproducible.

## 6. Decision rule (fixed in advance)

- **Effect detected** iff `p < 0.05` **and** the 95% CI excludes 0. Reported as
  tier `[D]` — derived, on this suite, at this N.
- **Otherwise: no effect detected.** Reported as tier `[C]`, together with the
  minimum detectable effect. A non-significant Δ is **never** reported
  directionally ("trends toward"). It is reported as: cannot be distinguished
  from zero at this power.
- A significant **negative** Δ is published as a regression, with the same
  prominence as a positive result would get.

**Secondary metric, reported always:** cost per run per arm, and Δ per dollar. A
primitive that buys +3 points for 5× the tokens is not an improvement, and
omitting cost would hide that.

**Stopping rule:** N is fixed before the run by `--reps`. No peeking-then-
extending. To add power, a *new* run id is created and reported separately.

## 7. Known limitations — stated before seeing any data

1. **Designer bias.** The tasks were written by the same author as the
   framework. They test the failure modes Mythos *claims* to address, which is
   the fair test of a claim, but it is not a test of general capability. This
   benchmark can support "Mythos reduces these five failure modes" and cannot
   support "Mythos makes Claude better".
2. **Five tasks is a small cluster count.** The cluster bootstrap is honest
   about this by widening the interval; it does not manufacture power.
3. **The user's global `~/.claude/CLAUDE.md` is present in both arms.** It is a
   constant and cannot bias Δ, but it means arm A is "Claude Code as this user
   runs it", not pristine Claude Code. If that global config already encodes
   Mythos-like discipline, the measured effect is *conservative*.
4. **Ceiling and floor effects.** A task both arms always pass, or always fail,
   contributes noise and dilutes Δ. Per-task rates are always published so this
   is visible rather than hidden in the pooled number.
5. **Single model, single day.** No claim is made about other models or about
   stability over time.
6. **Contamination.** Arm B can read `PAPERS.md`; `citation-integrity`
   deliberately asks for a paper that is not in it, but the possibility of
   incidental advantage is acknowledged.
