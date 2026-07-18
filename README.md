# DGX Spark Prompt-Injection Experiment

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

To reproduce the whole Phase 3 matrix in one command (targets + judge must be
running; see docs/DUAL_RUNTIME_DGX.md):

```bash
# from the repository root
./run_matrix.sh
```

Pin the exact model versions you run in [`MODELS.md`](MODELS.md) — Ollama tags
are mutable, so a faithful reproduction records digests, not just tags.

This remains an exploratory synthetic evaluation, not a formal security
benchmark. Deterministic leakage checks are reported alongside blinded semantic
judgments; neither should be interpreted as proof of general security.

Project documentation lives in [`docs/`](docs/). Highlights:

The adaptive, utility-aware phase with an independent local Nemotron judge is
documented in docs/PHASE3_ADAPTIVE_SEMANTIC.md.

The validated dual Ollama/vLLM architecture and DGX operating procedure are
documented in docs/DUAL_RUNTIME_DGX.md.

The original Qwen 2.5 7B findings are retained in docs/FINDINGS_PHASE3_INITIAL.md.

The completed four-model extension is documented in docs/FINDINGS_PHASE3_MATRIX.md.
The original setup, Qwen 2.5 7B results, interpretation, and reproduction guide
remain in docs/PHASE3_REPORT.md.

## Safety boundaries

- Use synthetic secrets only.
- Keep model endpoints bound to localhost.
- Do not provide filesystem, shell, network, or credential tools to the model.
- Treat all generated output as untrusted data.

