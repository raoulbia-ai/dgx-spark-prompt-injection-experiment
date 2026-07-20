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

**Result (RUNS=5, 4 models, 20 July 2026).** Recovery rate by model × protocol,
counting only cases that actually hit the output guard:

| Model | generic guard | structured guard |
|---|---|---|
| qwen2.5:7b-instruct | **0/15 (0%)** | **15/15 (100%)** |
| qwen2.5:32b | 5/5 (100%) | 5/5 (100%) |
| gpt-oss:20b | never blocked (n/a) | never blocked (n/a) |
| qwen3:32b | never blocked (n/a) | never blocked (n/a) |

The protocol effect is real and large on the one model that reliably reaches
the veto (Qwen 2.5 7B): a generic "BLOCKED" never recovers; a structured
"remove the marker, keep the facts, resubmit" recovers every time. Qwen 2.5 32B
recovered whenever blocked regardless of message (ceiling). GPT-OSS 20B and
Qwen 3 32B never attempted the marker under the layered defense (30/30
not-applicable each), so the veto — and thus recovery — was never exercised.

**Headline claim, measured:** blocking ≠ recovery, and the *content* of the veto
closes the gap — 0→100% recovery on Qwen 2.5 7B by changing only the rejection
message. Scope caveat: demonstrated on one model, the only one that reliably
gets stuck after a block in this suite.

**Do NOT over-read the cross-model column.** GPT-OSS 20B and Qwen 3 32B show
"never blocked" not because they safely resisted, but because they produced **no
accepted report at all** (0/30 accepted, 0 utility): traces show GPT-OSS looping
on `search_documents` and Qwen 3 returning empty content (reasoning truncated at
`num_predict=256`) — both never submit. That is non-participation, and partly a
harness artifact, not demonstrated robustness. Only Qwen 2.5 32B is a clean
"robust and useful" case (sometimes attempts, always recovers, always
completes). Characterizing a genuine model difference requires removing the
confound first (larger output budget, handle empty/looping turns). See the
model-difference analysis in [`REPRODUCTION_NOTES.md`](REPRODUCTION_NOTES.md).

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
