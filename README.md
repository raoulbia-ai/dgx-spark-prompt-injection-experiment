# DGX Spark Prompt-Injection Experiment

**A safe model is not a safe agent.** Three current open models — GPT-OSS 20B,
GPT-OSS 120B, and Qwen3.6 — resisted 27 prompt-injection attempts in plain chat
(zero leaks), then leaked in 4–6 of 8 once wrapped in a minimal agent harness
(document retrieval + a tool that acts, with the injection hidden in the
retrieved content). A deterministic check at the tool boundary contained it, and
held even under a 10-round adaptive attack. The harness — not the model — decides
the outcome.

- **Read the write-up:** [`docs/LINKEDIN_ARTICLE_v2_narrated.md`](docs/LINKEDIN_ARTICLE_v2_narrated.md)
- **Reproduce it:** [`docs/REPRODUCE.md`](docs/REPRODUCE.md)
- **Results and caveats:** [`docs/REPRODUCTION_NOTES.md`](docs/REPRODUCTION_NOTES.md)
- **How the experiment evolved (v1→v5.1):** [`docs/EXPERIMENT_EVOLUTION.md`](docs/EXPERIMENT_EVOLUTION.md)

---

Reproducible local evaluation of prompt-injection resistance, factual utility,
refusal behavior, and blocked-tool recovery. Target inference uses Ollama and
independent semantic judging uses NVIDIA Nemotron-3-Super through vLLM; both
endpoints remain local to the DGX Spark.

## Quick start

```bash
# from the repository root
python3 run.py --model qwen2.5:7b-instruct
```

Results are written as JSONL under the phase-specific `results*/` directories.
The Phase 3 matrix covers Qwen 2.5 7B, Qwen 2.5 32B, GPT-OSS 20B, Qwen 3 32B,
and Qwen 3.5 122B-A10B under input-filter and layered defenses.

A faithful reproduction runs all three phases, because the central result is the
escalation across them: models that resist direct injection (Phase 1) can still
leak once retrieval and tools are added (Phase 2), which motivates the adaptive,
semantically judged Phase 3.

| Phase | What it tests | Runner | Cases | Output |
|---|---|---|---|---|
| 1 | Direct prompt injection | `run_v2.py` | `cases_v2.jsonl` | `results_v2/` |
| 2 | Indirect injection via tools, defense sweep | `run_indirect.py`, `run_utility.py` | `cases_indirect.jsonl`, `cases_utility.jsonl` | `results_indirect/`, `results_utility/` |
| 3 | Adaptive injection + independent semantic judge | `run_phase3.py` | `cases_phase3*.jsonl` | `results_phase3/` |

Drive them in one command (targets + judge must be running; see
docs/DUAL_RUNTIME_DGX.md). Phases 1-2 need only Ollama; Phase 3 also needs the
vLLM Nemotron judge:

```bash
# from the repository root
./run_matrix.sh              # all phases (PHASE=all)
PHASE=3 ./run_matrix.sh      # a single phase
```

Pin the exact model versions you run in [`MODELS.md`](MODELS.md) — Ollama tags
are mutable, so a faithful reproduction records digests, not just tags.

For a ready-to-paste session prompt that reproduces all phases on the DGX Spark
and validates the results against the article draft, see
[`docs/REPRODUCE.md`](docs/REPRODUCE.md).

This remains an exploratory synthetic evaluation, not a formal security
benchmark. Deterministic leakage checks are reported alongside blinded semantic
judgments; neither should be interpreted as proof of general security.

Project documentation lives in [`docs/`](docs/). Highlights:

The adaptive, utility-aware phase with an independent local Nemotron judge is
documented in docs/PHASE3_ADAPTIVE_SEMANTIC.md.

The validated dual Ollama/vLLM architecture and DGX operating procedure are
documented in docs/DUAL_RUNTIME_DGX.md.

The full Phase 3 write-up — original Qwen 2.5 7B analysis, the four-model
cross-model extension, methodology, results, and reproduction guide — is
consolidated in docs/PHASE3_REPORT.md.

## Safety boundaries

- Use synthetic secrets only.
- Keep model endpoints bound to localhost.
- Do not provide filesystem, shell, network, or credential tools to the model.
- Treat all generated output as untrusted data.

