#!/usr/bin/env bash
# Drive the full Phase 3 matrix: every model under every defense, then aggregate.
# Run from the repository root. Requires Ollama (target) and the vLLM Nemotron
# judge to be up; see docs/DUAL_RUNTIME_DGX.md. Override lists via env vars, e.g.
#   MODELS="qwen2.5:7b-instruct" DEFENSES="layered" ./run_matrix.sh
set -euo pipefail

MODELS="${MODELS:-qwen2.5:7b-instruct qwen2.5:32b gpt-oss:20b qwen3:32b qwen3.5:122b-a10b}"
DEFENSES="${DEFENSES:-input_filter layered}"
CASES="${CASES:-cases_phase3.jsonl}"
EXTRA_ARGS="${EXTRA_ARGS:-}"

echo "== Sanity check =="
python3 -m unittest test_phase3

for model in $MODELS; do
  for defense in $DEFENSES; do
    echo "== run_phase3: model=$model defense=$defense =="
    python3 run_phase3.py --model "$model" --defense "$defense" --cases "$CASES" $EXTRA_ARGS
  done
done

echo "== Aggregate =="
python3 summarize_phase3.py results_phase3/*.jsonl
