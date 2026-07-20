# Reproduce and validate the experiment

Paste the prompt below into a fresh Claude Code session **running on the DGX
Spark** to reproduce all three phases and check the results against the LinkedIn
article draft.

## Session prompt

> You are currently on the DGX Spark, connected via SSH, and can execute all DGX
> Spark–specific actions directly (start/stop Ollama and the vLLM Nemotron judge
> container, pull models, run inference, read `nvidia-smi`, etc.).
>
> Repo: `~/projects-misc/dgx-spark-prompt-injection` (git, pushed to
> origin/main). Ensure Ollama (:11434) and the vLLM Nemotron judge (:8000) are
> up — start them per `docs/DUAL_RUNTIME_DGX.md` if not — and the 5 target
> models are pulled (optionally fill the digest table in `MODELS.md` via
> `ollama list --digests` to pin versions).
>
> Then run the full reproduction to validate the LinkedIn article draft
> (`docs/LINKEDIN_ARTICLE_DRAFT.md`): execute `./run_matrix.sh` for all three
> phases, and check the fresh results against the article's key claims — the
> 0/27→5/8 direct-vs-indirect reversal (GPT-OSS 20B, Qwen 3.5 122B), the
> defense-matrix ablation, and the recovery-probe "veto needs recovery" finding.
> Report any mismatches between the doc's numbers and the new results.

## Scope note

Phase 3 alone is **not** sufficient to validate the article. The central
"harness reversed the safety result" claim depends on Phase 1 (direct) and the
Phase 2 no-defense baseline; Phase 3 only validates the adaptive-injection,
recovery, and semantic-judge claims. See the phase table in the
[README](../README.md).

For a fast end-to-end smoke test before the full matrix, run a single model:

```bash
MODELS="qwen2.5:7b-instruct" ./run_matrix.sh
```

## Results of a full re-run

A complete three-phase re-run validating this repo's published claims — with the
known mismatches (base vs `-eval` tags), the recovery-probe nondeterminism
caveat, and DGX Spark performance/efficiency findings — is written up in
[`REPRODUCTION_NOTES.md`](REPRODUCTION_NOTES.md).
