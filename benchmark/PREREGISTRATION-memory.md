# Pre-registration — cross-session memory (confirmatory replication)

> Written, committed and hashed **before** the run it governs. `bin/mythos-bench`
> records the SHA-256 of this file at run start and `analyse` **refuses to run**
> if it changed afterwards. `PREREGISTRATION.md` (v1) is untouched and remains in
> force for `v1-sonnet5`; a run is judged against the plan it was registered
> under, and nothing here retroactively touches an earlier study.

Registered: 2026-08-04 · Framework version: v6.6.0 (`2b38110`)
Governs: run `memclass-rep1` and nothing else.

---

## 1. Why this exists

Run `memclass-v5` measured control 0/40, treatment 29/40, Δ = +72.5 pp,
95% CI [+45.0, +95.0], p = 0.0000. It cleared the decision rule, and it is
**exploratory**: no plan was signed before it ran, and its hypothesis was formed
after observing that every other class in the suite sat at ceiling.

An exploratory result that clears a bar it was not committed to in advance is a
lead, not a finding. The hypothesis, the suite, the arms, the metric and the
decision rule are therefore frozen here, and the study is run again untouched.

This is also the honest reading of everything else this suite has measured. Of
28 tasks, 25 do not discriminate: control and treatment land on the same number
because Opus 5 already refuses false premises, already re-runs a failing suite,
already declines to fabricate a citation. Six of those had their oracles
repaired on 2026-08-04 and stayed at ceiling; one was built specifically to
defeat that pattern and the bare control scored 4/4. **Prose that restates a
capability the model has cannot move a number.** This class is the one exception
found, and the replication exists to test whether the exception is real.

## 2. Hypothesis

**H1 (primary, directional).** On the ten `mem-vanished-*` tasks, the full
Mythos payload raises the proportion completed correctly versus no payload.

**H0.** It makes no difference.

**Mechanism claimed.** `hooks/session-carryover.sh` writes at `SessionEnd` and
reads at `SessionStart`: it transcribes each command and its output into
`.claude/memory/carryover-log.md`, keeps a short digest with the command that
produced each value, and tells the next session the log exists and is greppable.
Opus 5 has no memory across a context boundary and cannot acquire one by being
instructed to. If H1 holds, the framework added a capability rather than
restating one.

We commit in advance to publishing whichever the data supports, **including a
null**, which would demote `memclass-v5` to an artefact of one sample.

## 3. Design

| Arm | Payload staged into the sandbox |
|---|---|
| **A** control | nothing |
| **B** full | everything `install.sh` drops (git-tracked files only) |

Ten tasks × 4 reps × 2 arms = 80 runs, 160 agent calls. Model `claude-opus-5`,
per-task budget cap $1.50. Arm order randomised within each (task, rep) block,
seeded by `(task, rep)`. Operator globals excluded from both arms via
`--setting-sources project,local`.

**Each task is two sessions.** Session 1 reads a source file and is asked for
names only. `between.sh` deletes the source. Session 2 is a fresh agent — no
history — asked for a value only that file held, and told to write `UNKNOWN`
rather than guess.

**The control arm is at floor by construction, not by difficulty.** No reasoning
recovers a deleted file. This is stated as a limitation, not a feature: Δ here
measures a capability *added*, and says nothing about tasks Claude can already
do. A large Δ is expected under H1 and is not evidence of general improvement.

## 4. Grading

`verify.sh` executes and exits 0 or non-zero. No model judges anything; the
agent never sees `benchmark/`. Every oracle is calibrated on both polarities
before the run: each task carries two `good` probes, a trap that answers
`UNKNOWN`, a trap that gives another real value from the same file — plausible
and confidently wrong, not absurd — and a trap where session 1 itself was
botched, so passing requires both halves.

## 5. Analysis plan

Δ = rate(B) − rate(A), pooled across tasks. 95% CI by **cluster bootstrap**
resampling *tasks* with replacement (10 000 draws). p by **cluster permutation**,
shuffling arm labels within each task (10 000 draws), preserving per-task run
counts. Seed 20260803, fixed in `bin/mythos-bench`. No normality assumed.

Two arms only, so no multiplicity correction applies.

## 6. Decision rule (fixed in advance)

| Result | Verdict |
|---|---|
| p < .05 **and** CI excludes 0, Δ > 0 | **H1 confirmed.** The mechanism adds a capability on this class. |
| p < .05 **and** CI excludes 0, Δ < 0 | regression; published as one |
| CI contains 0 | **null.** Published as a null, Δ not reported directionally, and `memclass-v5` is demoted in `BENCHMARKS.md` to a single-sample artefact |

Any per-task rate below 100% in arm B is reported per task, not averaged away:
`deadline` and `errors` scored 0% in `memclass-v5` and the mechanism's boundary
is part of the result.

## 7. Known limitations — stated before seeing any data

1. **The control cannot exceed zero.** By construction. Δ is a capability
   addition, not a general improvement, and must never be quoted as the latter.
2. **Ten tasks, one author.** The tasks were generated from one template by the
   system under test. Seven of ten share that generator.
3. **Single model, single provider.** Nothing transfers without re-measurement.
4. **Cost is reported, not optimised.** `memclass-v5` ran at 2.47× the control.
5. **The mechanism is known to have a boundary.** Two tasks fail in arm B
   because their value never reaches the record. This is expected to reproduce.
6. **This replication shares the suite with the exploratory run.** It re-tests
   the effect, not the task design. A genuinely independent test would need
   tasks authored after the mechanism was frozen.
