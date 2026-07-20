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
