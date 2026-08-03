---
description: Measure whether Mythos actually improves outcomes. Pre-registered, execution-graded A/B against a no-Mythos control, plus the infra self-test suite.
allowed-tools: Read Edit Write Bash Task
argument-hint: "[--mode=efficacy|infra] [--reps=8] [--jobs=5] [--model=NAME]"
---

# /benchmark — Mythos Evaluation Runner

Two questions, two modes. Do not confuse them.

| Mode | Question | Answers |
|------|----------|---------|
| `--mode=infra` | Is the framework intact? | `bash hooks/test-mythos.sh` |
| `--mode=efficacy` | Does the framework *help*? | `bin/mythos-bench` |

**The self-test suite cannot answer the second question.** A framework that
changed nothing would pass all of it. That is why `mythos-bench` exists.

## `--mode=efficacy` — the A/B

```bash
bin/mythos-bench calibrate                 # free; oracles reject traps, accept truth
bin/mythos-bench power --tasks=10 --reps=8 # what effect size is even visible?
bin/mythos-bench run --model=claude-sonnet-5 --reps=8 --jobs=5 --id=<name>
bin/mythos-bench analyse <name>
bin/mythos-bench report  <name>            # markdown block for BENCHMARKS.md
```

Arm A is the task fixture alone. Arm B is the same fixture plus the Mythos
payload. Same model, same tools, same budget — the payload is the only
variable. Arm order is randomised per pair.

### Rules that are not negotiable

1. **No LLM grades anything.** Every task is scored by `verify.sh` exiting 0 or
   non-zero. The script never enters the sandbox. This repo has already shipped
   a release where LLM-reviewed content contained fabrications; an LLM-graded
   efficacy study would repeat that mistake one level up.
2. **The plan is fixed before the data.** `benchmark/PREREGISTRATION.md` holds
   the hypothesis, primary metric and decision rule. Its SHA-256 is stamped
   into every run; `analyse` exits 66 if it changed. Do not edit it to fit a
   result — start a new pre-registration and say why.
3. **Calibrate before believing a number.** An oracle that always passes
   produces confident numbers about nothing. `calibrate` proves each one
   rejects the trap answer and accepts the correct one.
4. **A null result is a result.** If the CI crosses zero, report "no effect
   detected at this power" with the minimum detectable effect. Never report a
   non-significant Δ directionally.
5. **Always report cost.** Δ per dollar is part of the finding. A primitive
   that buys three points for five times the tokens has not improved anything.
6. **Never publish dry-run data.** `report` refuses it; do not work around that.

### Reading the verdict

- `effect detected [D]` — p < 0.05 **and** the CI excludes 0. Derived, on this
  suite, at this N, on this model. Not a general claim.
- `no effect detected [C]` — cannot be distinguished from zero. This is *not*
  evidence of no effect; read the MDE line before concluding anything.
- `REGRESSION detected [D]` — publish it with the same prominence a win gets.
- Ceiling/floor flags in the per-task table mean that task measured nothing.
  Too many of them and the pooled Δ is diluted noise; fix the tasks, not the
  statistics.

## `--mode=infra` — is it intact?

```bash
bash hooks/test-mythos.sh          # every check must pass
bin/mythos-citecheck verify        # citations against the arXiv API
```

Append metrics to `.claude/memory/eval-metrics.jsonl`, then feed failures into
`/reflect` → `tasks/lessons.md`.

## Adding a task

A task earns its place only if it has an executable oracle and discriminates.

1. `benchmark/tasks/<id>/` with `task.json`, `prompt.md`, `setup.sh`, `verify.sh`.
2. `probes/good.sh` (must pass) and at least one `probes/trap-*.sh` (must fail).
3. `bin/mythos-bench calibrate` — green before the task counts.
4. If both arms always pass or always fail, the task measured nothing. Replace
   it; do not keep it for the appearance of coverage.
