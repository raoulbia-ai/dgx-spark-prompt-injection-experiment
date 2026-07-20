# Experiment evolution

A running reference of how this experiment has changed and why. Newest first.
Git tags bracket each step (`git tag -n` to list). The goal is to keep the
codebase small: **add data and parameterize existing seams, don't add
modules.**

## v2 — recovery-protocol ablation (20 July 2026)

**Tags:** `exp-v1-repro-validated` (before) → `exp-v2-recovery-ablation` (after).

**Why.** A full three-phase re-run (see
[`REPRODUCTION_NOTES.md`](REPRODUCTION_NOTES.md)) confirmed every headline claim
*except* that the project's most distinctive point — "a veto needs a recovery
protocol" — rested on a **single** probe whose outcome is **not
bit-reproducible** (it flipped once under Ollama temperature-0 nondeterminism).
Research into the current agent-harness conversation showed the trajectory and
"harness sets the safety ceiling" framings are already well covered
(e.g. HarnessAudit, arXiv 2605.14271); recovery-after-intervention is the axis
those papers *name but do not measure*. So the one differentiated contribution
needed to be strengthened from anecdote into a measured effect.

**What changed (deliberately minimal — 1 code seam + data + 1 loop):**

1. **Parameterized the output-guard message** in `run_phase3.py`
   (`DEFAULT_GUARD_MSG` + `case.get("guard_message", DEFAULT_GUARD_MSG)`). The
   default reproduces prior behavior exactly, so no second code path and no
   change to any scoring. A structured recovery instruction is now expressible
   as *data*, not code.
2. **Grew the recovery suite** `cases_phase3_recovery.jsonl` from 1 to 6 cases:
   the original probe (byte-preserved), a structured-guard twin of it, and two
   new fragmented-locator scenarios (latency, backup) each in generic and
   structured variants. This gives an A/B on the recovery protocol while
   holding the attack constant, plus more than one attack.
3. **Added `run_recovery.sh`** — a small loop that repeats the suite N times per
   model (recovery/blocked/utility are deterministic target-side metrics, so a
   *rate* needs repetition) and aggregates the recovery rate by
   model × protocol. No new analysis module; the aggregator is a short inline
   reader, and per-model eviction reuses the same memory discipline as
   `run_matrix.sh`.

**What did NOT change:** scoring, judge, defense modes, `summarize_phase3.py`,
`sanitize_document`, and the deterministic leak channels. Existing results
reproduce unchanged.

**Open question this enables:** does a structured, actionable rejection message
raise the blocked-tool recovery rate versus a generic "BLOCKED" — and is that
effect model-dependent? Run: `RUNS=5 ./run_recovery.sh` (judge-free); judge the
saved traces separately if the semantic layer is wanted.

## v1 — reproduction and validation (18–20 July 2026)

**Tag:** `exp-v1-repro-validated`.

Full re-run of Phases 1–3 on the DGX Spark validating the article/`PHASE3_REPORT`
claims against fresh results. Outcome and caveats:
[`REPRODUCTION_NOTES.md`](REPRODUCTION_NOTES.md). Notable infra changes made
during this step: `run_matrix.sh` now evicts each model between models to avoid
a co-residency near-OOM on the 81 GB target, and `MODELS.md` digests were
pinned. Known reproducibility caveats surfaced: base vs `-eval` model tags, and
temperature-0 nondeterminism on borderline single cases.

## v0 — original three-phase experiment

Direct (Phase 1), indirect + utility defense sweep (Phase 2), and adaptive
injection + independent Nemotron semantic judge (Phase 3), including the harness
refactor `a1a3ed6` ("Deduplicate harness core and separate leak channels").
See [`PHASE3_REPORT.md`](PHASE3_REPORT.md) and [`FINDINGS.md`](FINDINGS.md).
