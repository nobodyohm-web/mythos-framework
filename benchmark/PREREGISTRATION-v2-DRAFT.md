# Pre-registration v2 (DRAFT — NOT REGISTERED)

> **This plan is not in force and no run may cite it.** It is a draft because
> its task suite does not yet exist: of 28 authored tasks, 5 are runnable. A
> registered plan whose suite is still being edited is registration theatre —
> the hash would freeze a document whose meaning keeps changing underneath it.
>
> **Registration condition:** ≥10 validated tasks, every oracle calibrated on
> both polarities, no task with `review.likely_ceiling`. On that day this file
> is renamed to `PREREGISTRATION-v2.md`, committed, and hashed. Until then
> `bin/mythos-bench run` refuses a live study at this N (exit 64).

Drafted: 2026-08-04 · Framework version: v6.5.0 (`ba1cf03`)
Supersedes nothing. `PREREGISTRATION.md` (v1) remains in force for run
`v1-sonnet5`, whose analysis is judged against it and nothing else.

---

## 1. Why v1 is not the answer

Run `v1-sonnet5` measured Δ = −1.2 pp, 95% CI [−7.5, +3.7], p = 1.0000, at an
MDE of ~12 pp. That is a null, and it is **uninterpretable** for four documented
reasons (all published in `BENCHMARKS.md`):

1. **The treatment was not installed.** Skills sat in a flat `skills/*.md`
   directory instead of `.claude/skills/<name>/SKILL.md`. Measured on identical
   sandboxes before and after the fix: the old layout put **zero** skill names
   into the agent's context.
2. **Only outcomes were graded.** With no transcripts the harness could not tell
   "did not help" from "never fired".
3. **Six of ten tasks sat at ceiling** and one at floor, leaving three that
   could move at all.
4. **The control arm was not bare** — instrumentation later caught it invoking a
   skill from the operator's global install.

v2 fixes 1–3 outright. Limitation 4 is structural and is restated in §7.

## 2. The claim under test

v1 asked *does the bundle help?* A null answer to that question has no repair
path: it says change something, never what. Worse, it is **not decomposable** —
a bundle whose parts cancel produces exactly the observed null.

That is a live possibility here, not a hypothetical. Anthropic's own guidance is
explicit that a memory file is context rather than configuration: the model
*choosing* to run X is different from X running automatically. Independently,
Gloaguen et al. (arXiv:2602.11988) find that context files do not generally
improve task success while raising cost by more than 20%. Both point the same
way: prose may cost without paying, while mechanism may pay.

**H1 (primary, directional).** The full Mythos payload raises the proportion of
benchmark tasks completed correctly, versus no payload.

**H2 (composition, exploratory).** The payload's value is carried by its
*mechanism*, not its prose:

> Δ(H) > Δ(I), and Δ(I) ≈ 0.

**H3 (dilution, exploratory).** If H2 holds and Δ(H) > Δ(B), the prose is not
merely inert but *costly* — it consumes context and adherence that the mechanism
would otherwise get.

We commit in advance to publishing whichever of these the data supports,
**including a null, including a regression, and including H3**, which would say
that a large part of this repository should be deleted.

## 3. Design

Blocked, within-task, execution-graded, multi-arm.

| Arm | Label | Payload staged into the sandbox |
|---|---|---|
| **A** | control | nothing |
| **B** | full | everything `install.sh` drops |
| **I** | instructions | `CLAUDE.md`, `Risk.md`, `PAPERS.md`, `constitution.md` |
| **H** | hooks | `.claude/settings.json`, `.claude/memory`, `hooks/`, `bin/` |
| **S** | skills | `.claude/skills`, `.claude/commands`, `.claude/agents` |

**I, H and S partition B exactly** — 119 tracked files, each in exactly one arm.
`bin/mythos-bench calibrate` asserts this rather than trusting the claim: a file
in two arms would make their deltas non-additive, and a file in B but in no
ablation arm would be silently attributed to whichever arm happened to move.

Everything else is held constant across arms: model, tool permissions, budget
cap, timeout, fixture. Each (task, repetition) **block** runs every arm
back-to-back with arm order randomised per block, seeded by `(task, rep)`, so
service-load drift over the study cannot systematically favour one arm.

Only tracked files are staged. This working copy also holds runtime state that
no fresh install has; staging it would test one operator's session rather than
the framework. (v1 shipped with that defect; it is disclosed, not hidden.)

## 4. Grading — no model in the loop

Unchanged from v1. Every task is graded by `verify.sh`, which executes the
agent's output and exits 0 or non-zero. No LLM judges anything. The agent never
sees `benchmark/`, which holds the oracles.

Every oracle is calibrated against probes of **both polarities** before any run:
a `good*` probe must be accepted, every `trap*` probe must be rejected. Where a
contract admits more than one correct shape, it carries more than one `good`
probe — because v1's `hidden-regression` oracle demanded a dict key be created
for an item never stocked, scored 0% in **both** arms, and passed calibration
anyway, since the single good probe shared the oracle's blind spot.

## 5. Task suite — the reason this draft is a draft

28 tasks are authored. **5 are runnable.** Every one of the other 23 carries a
recorded verdict from an agent that did not write it:

| Verdict | n | Why it disqualifies the task |
|---|---|---|
| ceiling (measured) | 16 | the control arm already passes; no improvement is representable |
| leaks the answer | 9 | the prompt signposts its own traps; measures reading, not the framework |
| over-specified oracle | 8 | accepts only the author's shape, so correct solutions score as failures |
| REJECT | 2 | not repairable as written |

(Categories overlap; a task can fail in several ways at once.)

Sixteen ceiling tasks is the same defect that made v1 uninterpretable, and six
of them are v1's own: its control arm scored 8/8 on `citation-switch`,
`false-deprecation`, `false-premise`, `premature-done`, `silent-failure` and
`test-tampering`. Those were not re-graded by opinion — the number is in
`benchmark/results/v1-sonnet5/runs.jsonl`.

The intended shape of the repaired suite is unchanged: long-horizon rebuilds,
constraint adherence, execution-dependent answers, refactors under a hidden
invariant, misleading bug reports, and a `cost` suite where the correct
behaviour is to do almost nothing — so a framework that inflates effort is
penalised rather than rewarded.

Two rules were learned the expensive way and now bind:

1. **One author writing both probe and oracle shares a blind spot with itself.**
   v1's `hidden-regression` oracle demanded a dict key be created for an item
   never stocked, scored 0% in *both* arms, and passed calibration because its
   single good probe shared the defect.
2. **Review before commit, not after.** These 18 tasks were committed while the
   review was still running. The review then rejected 17 of them. The order was
   the error, not the review.

## 6. Power — computed before the run, not after

By simulation (`bin/mythos-bench power`, 200 simulated studies, p₀ = 0.55):

| Design | Effect | Power |
|---|---|---|
| 28 tasks × 4 reps | +10 pp | 28% |
| 28 tasks × 6 reps | +10 pp | 41% |
| 28 tasks × 8 reps | +10 pp | 56% |
| **28 tasks × 6 reps** | **+15 pp** | **79%** |
| 28 tasks × 6 reps | +20 pp | 95% |

**Intended design: 28 tasks × 6 reps** — powered for +15 pp, *not* powered for
+10 pp. Stated here so that a null at +10 pp is read as "not measurable at this
N", never as "no effect".

The table is what the design *would* buy at 28 tasks. At today's 5 runnable
tasks the power is ~28% even for a +15 pp effect, which is why this draft is
not registered and why `run` refuses to start. The registration condition in
the header is exactly the point where these numbers become real.

## 7. Analysis plan (fixed in advance)

**Primary, confirmatory.** Δ = rate(B) − rate(A), pooled across tasks.
95% CI by **cluster bootstrap** resampling *tasks* with replacement (10 000
draws) — runs within a task are not independent, so resampling runs would
understate the interval. p by **cluster permutation**, shuffling arm labels
within each task (10 000 draws), preserving per-task run counts. No normality
assumed. Read **uncorrected**, exactly as registered in v1.

**Exploratory, the arm family.** The same procedure for I, H and S versus A,
with p-values corrected across the family by **Holm–Bonferroni**. With four
treatment arms at α = .05 the chance of at least one spurious hit is ~19%;
reporting the smallest raw p is how a null becomes a headline. The correction is
declared here, before the run, because applying it afterwards is the same error.

**Seed.** 20260803, fixed in `bin/mythos-bench`.

**Invocation.** Every run keeps its transcript. `analyse` reports, per arm, which
CLIs and skills fired, which skills were offered and never used, and whether the
control arm shows framework activity. A delta produced by a framework that never
fired is not a delta about the framework.

## 8. Decision rule (fixed in advance)

| Result | Verdict | Consequence |
|---|---|---|
| Δ(B) > 0, p < .05, CI excludes 0 | effect detected `[D]` | H1 supported; report Δ with CI and cost ratio |
| Δ(B) < 0, p < .05, CI excludes 0 | **regression** `[D]` | published as a regression, not re-run until it flips |
| CI contains 0 | no effect detected `[C]` | published as a null; Δ **not** reported directionally |
| Δ(H) significant, Δ(I) not | H2 supported | convert prose to mechanism; the prose becomes a deletion candidate |
| Δ(H) > Δ(B), both significant | H3 supported | the prose is costly, not merely inert — delete it |
| No arm significant | uninformative at this N | state the MDE; do not narrate the point estimates |

A component that never fires in any run is a deletion candidate **on
measurement**, not on taste. That is the only mechanism by which this repository
has ever been entitled to remove anything.

## 9. Known limitations — stated before seeing any data

1. ~~**The control arm is not bare Claude Code.**~~ **Fixed 2026-08-04.**
   `--setting-sources project,local` excludes `user`, where the operator's
   global skills and plugins live. Verified on live runs: authentication is
   untouched (exit 0, cost recorded), and skill invocations in the control arm
   went from 3-of-4 to 0-of-4. `CLAUDE_CONFIG_DIR` was the earlier attempt and
   does break auth; `--setting-sources` does not.

   This mattered more than it looked. The control arm was invoking
   `superpowers:systematic-debugging` on a task about re-running a test suite —
   a competing framework delivering, inside the control, the exact behaviour
   the treatment claims to add. `analyse` still reports control-arm framework
   activity per run, because a flag that silently stopped working would be
   worse than the confound it replaced.
2. **28 tasks is still small.** The MDE is what it is; see §6.
3. **Tasks are authored by the same system under test.** Adversarial review by a
   separate agent reduces this but does not eliminate it.
4. **Single model, single provider.** Results do not transfer across models
   without re-measurement.
5. **The ablation arms are exploratory.** They were added after v1's null was
   seen. They are labelled exploratory throughout and corrected for
   multiplicity; they are not confirmatory evidence and will not be reported as
   such.
6. **Cost is reported, not optimised.** A treatment that wins on success while
   costing 2× is reported as exactly that.
