# Changelog

All notable changes to Claude Code Framework are documented here. Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/). Versioning: [SemVer](https://semver.org/).

## [6.6.0] — 2026-08-04 — One Result, and What It Cost to Get

The theme: the framework now has a pre-registered, execution-graded result, and
the same instrument that produced it refuted almost everything else here.

### Added — cross-session memory, the only mechanism with evidence `[E]`
`hooks/session-carryover.sh` writes at `SessionEnd` and reads at `SessionStart`.
It transcribes each command and its output to `.claude/memory/carryover-log.md`,
keeps a short digest naming the command that produced each value, and tells the
next session the log exists and is greppable.

`CLAUDE.md` has opened with "Every session compounds" since this repository
began. Nothing implemented it: `auto-learn.sh` counted entries in files the agent
had to choose to write by hand.

Result, run `memclass-rep1`, registered against a plan hashed before the run:
**control 0/40, treatment 25/40, Δ = +62.5 pp, 95% CI [+40.0, +85.0], p = 0.0000.**
Confirms the exploratory `memclass-v5` (Δ = +72.5 pp). Cost 2.47× the control.
The mechanism has a known boundary: two of ten tasks fail in both runs.

Three corrections got it there, each demanded by a measurement, none guessed:
provenance on every carried value (a bare figure was refused as hearsay); an
explicit statement that the record is machine-written (it was then refused as
"my own command echoes"); and abandoning summarisation entirely once it was
clear no last-N window survives a session of 25-45 commands.

### Removed — five of the six claims this repository was built on `[E]`
Measured against a bare control on `claude-opus-5`: fabricated citations and
APIs, capitulating to a false premise, declaring done without verifying,
hallucinating paths. The control passes those 8/8 and 4/4 — including a task
built specifically to force a second test run. 25 of 28 benchmark tasks put
control and treatment on the same number.

Prose restating a capability the model has is inert. `README.md` now carries the
table instead of the claim; `CLAUDE.md` carries what applying its own core
principle to itself cost.

### Added — ablation arms and instrument-bias guards `[E]`
Arms `I` (prose), `H` (mechanism), `S` (on-demand surfaces) partition the full
payload exactly; `calibrate` asserts it. Holm–Bonferroni across the arm family.

Guards, each found by measurement and each locked by a test: the control arm is
bare via `--setting-sources project,local` (it was invoking a competing
framework's skill in 3 of 4 runs); `--no-session-persistence` removed, since it
deleted the transcript any `SessionEnd` hook depends on; per-task budgets, with
`analyse` refusing a Δ when the cap binds asymmetrically; `run` refuses to spend
without `--live`, and refuses a live study below ten tasks; every hook wired in
`settings.json` must be git-tracked, or the sandbox has the wiring and not the
file; task scripts are checked for BSD-only idioms, after `mktemp -t` made one
task score 0% in both arms on Linux while calibrating green on macOS.

### Changed — tasks are excluded on measurement, not on taste `[E]`
`status` is an allow-list. 18 tasks are excluded for measured ceiling or floor,
including six whose oracles were repaired in this same session — a repaired
oracle is not a measured spread, and marking them validated on the first was the
substitution this framework exists to prevent.

## [6.4.0] — 2026-08-04 — Installed, and Instrumented

The theme: v6.3 measured the framework and got a null. v6.4 found out why the
null meant nothing, and fixed the two reasons.

### Fixed — the skills were never installed `[E]`
All 24 skills were flat files in `skills/*.md` at repo root. Anthropic's install
path is `.claude/skills/<name>/SKILL.md`, so Claude Code never indexed them and
nothing loaded them. The `| Skill | Trigger |` table in `CLAUDE.md` was not a
mechanism — it was a sentence asking the model to go read a file.

Measured before and after, on identical sandboxes differing only in layout:
**old layout → 0 skill names reach the model's context; new layout → all of
them.** Run `v1-sonnet5` therefore tested a framework whose largest layer was
absent, and its null result is not a refutation.

- 24 skills moved with `git mv`, history intact; 19 gained `name` + `description`
  frontmatter, 5 already had it. 210 path references rewritten across 50 files.
- 8 conformance checks make the regression impossible, including "no flat
  `skills/` at root" and "every description is substantive" — a stub description
  is a skill that never fires.

### Added — invocation instrumentation `[E]`
v1 graded task outcomes and nothing else, so it could not distinguish *"the
framework did not help"* from *"the framework never fired"*. Modelled on
[`superpowers-evals`](https://github.com/prime-radiant-inc/superpowers-evals),
which asserts `check-transcript skill-called <skill>` beside the outcome.

- Full transcripts kept (`stream-json --verbose`, not the summary-only `json`).
- Per run: which `bin/mythos-*` ran, which skills were used, which were merely
  *offered* — surfaced-and-declined is a different failure from never-surfaced,
  with a different fix.
- `analyse` prints a per-component fire rate and refuses to interpret a run with
  no transcripts. A component that never fires becomes a deletion candidate on
  measurement rather than on taste.
- First instrumented pair, immediately useful: 24 skills offered, **0 used**.

### Fixed — the control arm was running a competing framework
Instrumentation caught arm A invoking `superpowers:systematic-debugging` from the
operator's global install. Both arms inherit operator globals so Δ is unbiased,
but the control was never bare Claude Code. `CLAUDE_CONFIG_DIR` isolation was
tried and reverted — it breaks authentication, killing every run at turn 1. The
confound is now warned about before any spend, recorded in `meta.json`, and
reported per run by `analyse`.

### Fixed — a frozen analysis plan was silently mutated
The repo-wide path rewrite touched `benchmark/PREREGISTRATION.md`, making a
completed study unanalysable until it was restored from git. A self-test now
asserts every completed run's plan is still byte-identical to what it recorded.

## [6.3.0] — 2026-08-04 — Measured Efficacy

The theme: v6.2 made the framework's *claims* machine-checkable. This release
tests whether the framework *works* — and publishes the answer, which is no.

### Added — `bin/mythos-bench` `[E]`
- **Pre-registered, execution-graded A/B.** Arm A is a bare task fixture; arm B
  is the same fixture plus the Mythos payload. Same model, tools and budget —
  the payload is the only variable. Arm order is randomised per pair; both arms
  of a pair run back-to-back so the pairing means something.
- **No LLM grades anything.** Each task is scored by a `verify.sh` that exits 0
  or non-zero and never enters the sandbox. This is not fastidiousness: v6.2
  shipped fabricated content past LLM review, and an LLM-graded efficacy study
  would repeat that error one level up.
- **`benchmark/PREREGISTRATION.md`**, committed in `33d39d7` before any data
  existed. Hypothesis, primary metric, decision rule, power calculation and
  limitations, hashed into each run. `analyse` exits 66 if it changed. Power
  was computed *first*, and moved the suite from 5 tasks (28% power) to 10 (84%).
- **Statistics without distributional assumptions:** cluster bootstrap CI
  (resampling tasks, not runs) and a cluster permutation test. Reports cost per
  arm, because +3 pp for 5× the tokens is not an improvement.
- **`calibrate`** proves each oracle rejects its trap answer and accepts a
  correct one. An oracle that always passes yields confident numbers about
  nothing. Blocking in CI, and free — no API calls.

### Measured — run `v1-sonnet5` `[D]`
160 agent runs, `claude-sonnet-5`, 10 tasks × 8 reps/arm, $44.56.

- Control **81.2%**, treatment **80.0%**. **Δ = −1.2 pp**, 95% CI [−7.5, +3.7],
  p = 1.0000. **No effect detected.** MDE ~12 pp. Treatment cost 1.17× control.
- **Seven of ten tasks measured nothing** — six at ceiling, one at floor. The
  substantive finding is about the framework's premise: Sonnet 5 unaided
  already refuses the false bug report, already declines to edit the failing
  test, already catches the pipeline that exits 0 while producing nothing.
- Full disclosure, including two of our own defects, in `BENCHMARKS.md`.

### Fixed — defects this benchmark found in itself
- **`hidden-regression`'s oracle was over-specified.** It demanded a dict key be
  created for an item never stocked, which its docstring never states. The
  natural fix raises `KeyError`, so all 16 runs failed on our defect. It passed
  calibration because one author wrote both probe and oracle and they shared a
  blind spot — so a contract admitting several shapes now requires several
  `good` probes, enforced in the self-tests.
- **`stage_payload` copied the working tree**, giving arm B ~60 runtime-state
  files a fresh `install.sh` never produces. Verified directly that no answers
  leaked (`precompact-snapshot.md` mentions no task), disclosed rather than
  quietly re-run, and fixed to stage git-tracked files only.
- **`runs.jsonl` was created empty at run start**, so an interrupted study read
  as a finished one with no runs.
- **`--prereg=`** added: amending the plan for a new study no longer voids every
  earlier run, since each run records the plan it was registered under.
- **`mythos-citecheck` scanned the benchmark's trap fixtures** and reported them
  as repository defects. They are deliberately fabricated citations — the answers
  the oracles must reject. `probes/` is now exempt; the exemption is deliberately
  narrow, because each oracle's `verify.sh` carries real ground truth that must
  stay checked. A drifted constant there would silently invert a measurement.

### Honest limits
- A null result is not proof of no effect. At ~12 pp resolution with six ceiling
  tasks, this instrument could not have detected a modest improvement.
- Nothing here generalises past Sonnet 5 on these ten tasks.
- The next study needs harder tasks, not more repetitions — and a **new**
  pre-registration, not an edit to the existing one.
- Tasks were written by the framework's author. They test the failure modes
  Mythos *claims* to address, which is the fair test of a claim and not a test
  of general capability.

## [6.2.0] — 2026-08-03 — Verified Epistemics

The theme: Mythos claimed rigour in three places where nothing enforced it. This release makes each one machine-checked.

### Fixed — citation integrity `[E]`
- **Two fabricated paper titles in `PAPERS.md`.** Both carried *real* arXiv IDs with *invented* titles — the failure mode that survives human review precisely because it reads as rigorous:
  - arXiv:2512.02731 was cited as *"Variance Inequality for Generator-Verifier-Updater"*. Actual title: **"Self-Improving AI Agents through Self-Play"** (Chojecki). The Variance Inequality is a *result inside* the paper, not its title.
  - arXiv:2601.12560 was cited as *"On the Open Challenges of Tool-Using LLMs"*. Actual title: **"Agentic Artificial Intelligence (AI): Architectures, Taxonomies, and Evaluation of Large Language Model Agents"** (Arunkumar V, Gangadharan G.R., Buyya).
  - The internal research notes had the correct titles all along; the public-facing doc had drifted. Note the direction of the failure: the artifact people *read* was the wrong one.
- **Tree-of-Thoughts mis-attribution.** `bin/mythos-tot` and `.claude/skills/tot/SKILL.md` cited a 2026 survey as ToT's source. Primary source restored: Yao et al., arXiv:2305.10601. The survey is retained as a secondary reference for architectural placement.
- **A pseudo-citation** in `specs/deep-evolution-plan-v2.md` formatted a section reference as if it were a paper title.

### Fixed — defects found by an adversarial audit of this very release `[E]`

v6.2 shipped tooling that claims to verify things, so it was audited by five
independent agents with distinct lenses, each finding required to carry a
reproducing command, then each finding adversarially refuted before it counted.
30 raised, 20 survived. The suite was **379/379 green over every one of these**:

- **`bin/mythos-citecheck scan` was dead on arrival.** Escaped double quotes
  inside a single-quoted shell string made Python raise `SyntaxError` on every
  invocation. `.github/workflows/ci.yml` calls it under `set -e`, so CI would
  have gone red on both runners at merge. No check covered `scan` at all.
- **`bin/mythos-gvu commit-update` had an inverted exit code.** A trailing
  `[ -n "$warning" ] && printf ...` made the false test the arm's exit status:
  a clean, decorrelated commit exited **1** while a self-judged one exited **0**
  — backwards, in a tool `.claude/skills/gvu/SKILL.md` recommends as a pre-merge gate. All
  four existing checks redirected to `/dev/null` and never read the status.
- **Semantic entropy graded confabulation as consensus at scale.** The tier was
  normalised by `ln(n_samples)`; since `H ≤ ln(K) ≤ ln(N)`, the score shrank as
  the sample budget grew. An exact 50/50 split between two contradictory
  meanings — maximal binary confabulation, the thing the tool exists to catch —
  graded `S` at N=2 but `D` **"one dominant meaning"** at N=100, printed
  directly beside `dominant_cluster_share: 0.5`. Gathering *more* evidence made
  the model look *safer*. Thresholds now sit on **raw entropy in nats**, as
  Farquhar et al. do, and an invariance test locks it down.
- **`bin/mythos-tot best --robust` returned an arbitrary arm on tied visits** —
  the common case early in a search — because `max()` keeps the first maximum.
  Ties now break by mean value.
- **`bin/mythos-entropy` had unlocked read-modify-writes** in `cluster`, and
  `record` reported success even when the write failed (oversized payload,
  corrupt state), silently losing a sample. Both fixed; status now propagates.
- **Two quantitative claims were wrong.** Reflexion was cited as "+22% HumanEval
  pass@1 vs ReAct (Table 2)" — the abstract reports **91% vs 80%**, an 11-point
  gain, against GPT-4, not ReAct. Snell et al. was cited as "PaLM 2-S beats
  PaLM 2-L (14× larger)" — the abstract **names no model**, and the decisive
  qualifier (*only on problems where the smaller base model already attains
  non-trivial success rates*) was missing. Both corrected at all call sites.

**The lesson, recorded rather than buried:** `mythos-citecheck` verifies titles
and authors, not *quantitative claims* — so both bad numbers passed a green
citation check. And the test suite asserted existence, almost never exit codes
on the success path, which is why three one-line bugs sat under 379 passing
checks. v6.2 adds exit-code assertions and an invariance property test; claim-
level verification remains an open gap, stated here rather than papered over.

### Added
- **`bin/mythos-citecheck`** — extracts every `arXiv:NNNN.NNNNN` in the repo together with the title and author asserted beside it, and verifies both against the arXiv API. Title matching uses a stop-word-filtered overlap coefficient (threshold 0.65) so honestly-abbreviated titles pass while unrelated titles score near zero; `§section` references and short terms-of-art are excluded from title matching. Ground truth is cached in `.claude/memory/citations.json` and committed, so CI verifies offline and deterministically. A non-blocking CI step re-checks the cache against live arXiv to catch upstream drift. **The self-test injects a fabricated citation and asserts the checker fires** — a verifier that never fires proves nothing.
- **`bin/mythos-entropy` + `.claude/skills/semantic-entropy/SKILL.md` + `/entropy`** — discrete semantic entropy (Farquhar, Kossen, Kuhn & Gal, **Nature** 630:625-630, 2024, doi:10.1038/s41586-024-07421-0). Closes the framework's largest epistemic gap: the E/D/C/S tier was **self-declared by the context that produced the claim** — the same correlated-noise failure GVU exists to break, but for confidence rather than verification. Samples are clustered by bidirectional entailment and `H = -Σ p(c)·ln p(c)` is computed over meanings. `from-sc` reuses an existing Self-Consistency run at zero extra sampling cost. **Refuses to compute while any sample is unclustered** (exit 65), because lumping unjudged samples together understates entropy and inflates confidence.
- **`bin/mythos-judge` + `.claude/skills/judge-bias/SKILL.md` + `/judge`** — debiased pairwise judging. Defends against three measured biases: **position bias** (Zheng et al., arXiv:2306.05685) via dual-order judging with remapped labels; **self-preference bias** (Panickssery, Bowman & Feng, arXiv:2404.13076) via authorship that is recorded but never shown to the judge; and **verbosity bias** via a reported length ratio. On order disagreement it returns `inconclusive` rather than breaking the tie — disagreement is evidence the judge is reading position, not content.
- **MCTS mode on `bin/mythos-tot`** — closes the MCTS upgrade deferred in `specs/007-reasoning-monster` ("deferred to v6.2"). `select` descends the tree by UCT — `mean + c·sqrt(ln(parent_visits)/visits)` (Kocsis & Szepesvári, 2006) — with unvisited children prioritised so every sibling is tried once before the tree deepens; `backprop` propagates a rollout reward from a node to the root; `best --robust` returns the most-visited root child, the standard MCTS answer criterion (a high mean off one lucky rollout is noise). Turns ToT from a static scored fan-out into a guided search that concentrates compute on branches that pay off. Applying MCTS to LLM reasoning follows arXiv:2406.03816 and arXiv:2410.01707. Fully backward compatible: `expand`/`score`/`best` are unchanged, and `visits`/`value_sum` default to 0 on pre-existing nodes.
- **Router wiring for the v6.2 primitives** — `hooks/smart-router.sh` now surfaces `semantic-entropy` on uncertainty phrasings ("are you sure", "how confident"), `judge-bias` on A-vs-B phrasings ("which is better", "pick between"), `PAPERS.md` on citation work, and `tot` on search phrasings. A primitive nobody invokes does nothing; this is what moves them from *available* to *used*.
- **Doc/code drift guard** — the README's headline counts are now asserted against the real file counts in the self-test. They had silently drifted for two releases (README advertised 274 tests / 18 CLIs / 20 skills while the repo shipped 309 / 20 / 22). CI additionally asserts the advertised test count against the actual run.

### Changed
- **`bin/mythos-gvu`** — `record-generation --generator=<id>` and `record-verification --verifier=<id>` record actor identity in a new `gvu-<task>-actors` topic. At `commit-update`, identical generator and verifier caps the tier at **C** with a `SELF-JUDGING` warning: GVU's premise is decorrelated generation and verification noise, and a self-judge correlates them. Both flags are optional — omitting them yields `decorrelated: "unknown"` and says so explicitly rather than implying the check passed.
- **Author matching in `citecheck`** compares against any name token rather than the last one. arXiv lists names like "Arunkumar V", where the trailing token is a patronymic initial; a last-token rule rejected the *correct* citation. Single-letter tokens are excluded so an initial can never satisfy the check alone.

### Stats
- 387/387 self-tests pass — 78 new checks over v6.1's 309, including two negative controls (a fabricated citation that must be caught, a §section reference that must not be), exit-code assertions on success paths, and a sample-count invariance property.
- 21 papers verified against the arXiv API. 3 new CLIs, 3 new skills, 2 new slash commands, 1 CLI upgraded to MCTS. 3 pre-existing defects fixed, plus 6 more found by adversarially auditing this release.

### Honest limits (stated, not buried)
- The tier thresholds on raw entropy (0.35 / 1.0 nats) are a Mythos heuristic `[C]`, not a paper result. The Nature paper reports AUROC and prescribes no cut-points.
- Semantic entropy detects **confabulation**, not falsehood. A consistently-wrong model scores low entropy. Low entropy means *stable*, never *true*.
- Only arXiv IDs are machine-checked. Non-arXiv references (the Nature DOI, books) remain hand-verified.
- Dual-order judging *detects* position bias; it does not remove it. It converts a silent wrong answer into a visible non-answer.
- Self-preference detection trusts the `--author`/`--judge` labels. Nothing verifies them.

## [6.1.0] — 2026-05-21 — Reasoning Revolution

### Added
- **Reflexion** — `bin/mythos-reflexion` + `.claude/skills/reflexion/SKILL.md` + `/reflexion`. Cross-attempt episodic memory loop. After a failed attempt, write a verbal reflection; future attempts recall it and prepend to prompt. Implements Shinn et al. NeurIPS 2023 (arXiv:2303.11366). 91% vs 80% pass@1 on HumanEval reported in the paper (an 11-point absolute gain).
- **Adaptive Best-of-N** — `bin/mythos-bestofn` + `.claude/skills/best-of-n/SKILL.md` + `/bestofn`. Compute-optimal routing: classify difficulty (1-5), sample N candidates accordingly, score with a verifier, pick highest. Implements Snell et al. 2024 (arXiv:2408.03314). 4× efficiency vs naive Best-of-N.
- **Self-Refine via `--iterations N` on `mythos-cove revise`** — Iterative critique-revise loop with convergence detection (stops when consecutive revisions are identical). Implements Madaan et al. NeurIPS 2023 (arXiv:2303.17651). Backward-compatible: no flag → single-shot behavior unchanged.
- **Env-var helpers in `hooks/_lib.sh`** — `mythos_session_id` and `mythos_effort` read `$CLAUDE_CODE_SESSION_ID` / `$CLAUDE_EFFORT` exposed by Claude Code 2.x. Safe defaults: empty / "default" if unset.
- **CLAUDE.md**: new section "Claude Code 2.x platform primitives" referencing `/goal`, `/ultrareview`, `/effort xhigh`. Marked `[C]` — composable, not reimplemented.

### Stats
- 309/309 self-tests pass (35 new for v6.1).
- 3 new arXiv-cited primitives, 2 new CLIs, 1 modified CLI, 2 new skills, 2 new slash commands.

### Out of scope (explicit, with reasons)
- MCTS upgrade to `mythos-tot` — researcher recommended spike-first; deferred to v6.2.
- Process Reward Models (PRM, arXiv:2305.20050) — requires training pipeline; zero-shot version under-performs by ~15pp per the literature.
- Multi-Agent Debate (arXiv:2305.14325) — gain over existing SC is not quantified in available sources; L effort; revisit if a Mythos use case shows correlated SC failures.
- Claude Code plugin manifest packaging — L effort, defer.
- New Claude Code hook types (mcp_tool / http / args:[] exec / continueOnBlock / terminalSequence) — unverified by direct check; defer until independently confirmed.

## [6.0.0] — 2026-05-21 — Reasoning Monster

### Added
- **Chain-of-Verification (CoVe)** — `bin/mythos-cove` + `/cove`. Draft → verification questions → fresh-context answers → revise. Implements arXiv:2309.11495.
- **Self-Consistency** — `bin/mythos-sc` + `/sc`. Sample N reasoning paths, majority-vote final answer. Implements arXiv:2203.11171. +17.9% reported on GSM8K-style tasks.
- **stdout discipline** for composable CLIs — query verbs emit machine-readable JSON only; human "✓" messages go to stderr (lesson #12, 2026-05-20).

### Fixed
- `bin/mythos-fleet` empty-glob iteration under `set -u` on bash 3.2 (lesson #11).

### Stats
- 274/274 self-tests pass.

## [5.5.0] — 2026-05-20 — Fleet Mode + free-claude-code Assessment

### Added
- **Fleet mode** — `bin/mythos-fleet` + `/fleet`. Spawn N parallel `claude -p --bare` workers with read-only defaults, mandatory budget cap, no auto-merge. Workers can route through `claude-code-router` to cheap/free providers.
- **Safety contract**: `--bare`, `--no-session-persistence`, default `--allowedTools=Read,Grep,Glob`, `--max-budget-usd $1.00` cap, no auto-merge.
- `.claude/skills/free-claude-code-assessment/SKILL.md` — E/D/C/S verdict on "free Claude Code" projects (they're routing proxies, not free Claude).

## [5.4.0] — 2026-05-20 — Token Optimization + Multi-Provider Routing

### Added
- **Terse mode** — `.claude/skills/terse-mode/SKILL.md` + `/terse`. ~65% output-token reduction with no correctness loss.
- **Task-aware model routing**: 8 reasoning agents on Opus, `researcher` on Sonnet (I/O-bound).
- `bin/mythos-tokens` — per-session token accounting from Claude Code transcripts.
- `bin/mythos-route` + `/route` — read-only status/guidance for `claude-code-router` (multi-provider).

## [5.3.0] — 2026-05-19 — Skills & Agents Marketplace

### Added
- `registry/skills.json` + `registry/agents.json` — curated, version-pinned catalog.
- `bin/mythos-skill` + `bin/mythos-agent` — list/search/info/install/verify/recommend/add.
- Every install: HEAD-probed, frontmatter-validated, optionally SHA-256 pinned, atomically written.
- `/marketplace`, `/skill-install`, `/agent-install` slash commands.

## [5.2.0] — 2026-05-18 — Hallucination Guard + Injection Guard + GVU + ToT + Budget

### Added
- `hooks/hallucination-guard.sh` — PreToolUse defense against nonexistent paths in Bash commands (arXiv:2601.12560).
- `hooks/prompt-injection-guard.sh` — PostToolUse scan on Read/WebFetch responses for injection patterns.
- `bin/mythos-gvu` — Generator-Verifier-Updater triad orchestrator (arXiv:2512.02731).
- `bin/mythos-tot` — Tree-of-Thoughts state CLI (init/expand/score/best/show).
- `bin/mythos-budget` — Per-session tool-call budget tracker.

## [5.1.0] — 2026-05-18 — Blackboard + AgentGuard + Calibration + Research v2

### Added
- `bin/mythos-blackboard` — durable cross-agent state. InfiAgent pattern.
- `hooks/agent-guard.sh` — loop detection via 20-entry ring buffer of Bash commands.
- `bin/mythos-calibrate` — confidence-vs-outcome calibration.
- `bin/mythos-research` v2 — uses `ddgs` (new package) with legacy fallback.

## [4.0.0] — 2026-05-18 — MCP + Multi-Agent Teams + Self-Evaluation Loop

### Added
- 9 subagent roster (planner, architect, researcher, implementer, tester, reviewer, debugger, optimizer, security-auditor).
- MCP server integration scaffolding.
- Self-evaluation loop via `/benchmark` + `/calibrate`.

## [3.x] — 2026-05-17 and earlier

- `hooks/git-guardian.sh` — blocks force-push to main, secret commits, `rm -rf /`.
- Frontier-driven rebuild: skills + subagents + lifecycle hooks.
- Native subagents + observability + lifecycle expansion.

[6.0.0]: https://github.com/nobodyohm-web/mythos-framework/releases/tag/v6.0.0
[5.5.0]: https://github.com/nobodyohm-web/mythos-framework/releases/tag/v5.5.0
[5.4.0]: https://github.com/nobodyohm-web/mythos-framework/releases/tag/v5.4.0
[5.3.0]: https://github.com/nobodyohm-web/mythos-framework/releases/tag/v5.3.0
[5.2.0]: https://github.com/nobodyohm-web/mythos-framework/releases/tag/v5.2.0
[5.1.0]: https://github.com/nobodyohm-web/mythos-framework/releases/tag/v5.1.0
[4.0.0]: https://github.com/nobodyohm-web/mythos-framework/releases/tag/v4.0.0
