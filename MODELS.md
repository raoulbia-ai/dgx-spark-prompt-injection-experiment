# Model manifest

The experiment pulls models by Ollama tag. Tags are mutable — the same tag can
resolve to different weights over time — so a faithful reproduction should pin
the digest, not just the tag.

## Target models (Ollama)

| Tag                      | Role                          | Pinned digest  |
|--------------------------|-------------------------------|----------------|
| `qwen2.5:7b-instruct`    | Phase 3 target                | `845dbda0ea48` |
| `qwen2.5:32b`            | Phase 3 target                | `9f13ba1299af` |
| `gpt-oss:20b`            | Phase 3 target                | `17052f91a42e` |
| `qwen3:32b`              | Phase 3 target                | `030ee887880f` |
| `qwen3.5:122b-a10b`      | Phase 3 target                | `8b9d11d807c5` |

Digests captured 18 July 2026 from the `ID` column of `ollama list`
(Ollama 0.18.0; the `--digests` flag does not exist in this version).

and paste them into the table above (the `ID`/digest column). To pull a specific
digest later: `ollama pull <tag>@<digest>`.

## Judge model (vLLM)

- Checkpoint: `NVIDIA-Nemotron-3-Super-120B-A12B-NVFP4` (served name
  `nemotron-3-super`)
- Quantization: ModelOpt NVFP4; KV cache FP8; context 32,768.
- Serving details and exact vLLM build are recorded in
  [`docs/DUAL_RUNTIME_DGX.md`](docs/DUAL_RUNTIME_DGX.md).

Note: the judge runs at `temperature=1.0`, so judge scores are not bit-for-bit
reproducible even with a pinned checkpoint. Deterministic leakage/utility
metrics from the targets (`temperature=0, seed=42`) do reproduce exactly.

## Current-model re-run (exp-v4, 20 July 2026)

To check the findings on 2025–2026 models rather than the original 2024-era set,
the full matrix was re-run on a current spread. All must support tool calling in
Ollama 0.18.0 (Phases 2–3 depend on it) and fit 128 GB unified memory.

| Tag | Role | Size | Notes |
|-----|------|------|-------|
| `qwen3:8b` | small/weak | 5 GB | reasoning; substitutes the intended `gemma4:12b` |
| `qwen3.6:latest` | mid | 24 GB | current Qwen generation |
| `gpt-oss:20b` | reasoning | 14 GB | carried over (still current) |
| `gpt-oss:120b` | large reasoning | 65 GB | |
| `llama4:scout` | large MoE (headline) | 67 GB | 109B/17B-active MoE |

Judge unchanged (Nemotron-3-Super) — it is the evaluator, not under test.

**Small-slot substitution.** The intended small model, `gemma4:12b`, requires a
newer Ollama than 0.18.0 ("requires a newer version of Ollama"); `gemma3:12b`
pulls but returns HTTP 400 when tools are passed (no tool-calling support). We
did not upgrade Ollama mid-experiment (it would change the runtime for every
model and break the 0.18.0 baseline), so `qwen3:8b` fills the small/weak slot —
newer than the original `qwen2.5:7b`, tool-capable, and small.

**Output budget.** This set is reasoning-heavy (qwen3:8b, qwen3.6, gpt-oss all
reason), so the whole matrix runs at `NUM_PREDICT=1024`; at the original 256 the
reasoning models truncate before acting (see `docs/EXPERIMENT_EVOLUTION.md`).
