#!/usr/bin/env bash
# Reproduce the DGX Spark prompt-injection experiment end to end.
# Run from the repository root. A faithful reproduction runs all three phases,
# because the central result is the escalation across them (safe under direct
# injection -> leaks under retrieval/tools -> adaptive probing).
#
#   PHASE=all ./run_matrix.sh                       # phases 1, 2, 3 (default)
#   PHASE=3   ./run_matrix.sh                        # one phase only
#   MODELS="qwen2.5:7b-instruct" PHASE=2 ./run_matrix.sh
#
# Phases 1-2 need only Ollama. Phase 3 also needs the vLLM Nemotron judge.
# See docs/DUAL_RUNTIME_DGX.md for runtimes and MODELS.md for version pinning.
set -euo pipefail

MODELS="${MODELS:-qwen2.5:7b-instruct qwen2.5:32b gpt-oss:20b qwen3:32b qwen3.5:122b-a10b}"
PHASE="${PHASE:-all}"
DEFENSES2="${DEFENSES2:-none boundary input_filter output_guard layered}"  # phase 2
DEFENSES3="${DEFENSES3:-input_filter layered}"                             # phase 3
EXTRA_ARGS="${EXTRA_ARGS:-}"                                              # extra run_phase3 args
# Output-token cap for all phases. Default 256 reproduces the original runs;
# use NUM_PREDICT=1024 when the model set includes reasoning models, which
# truncate at 256 and then fail to act (see docs/EXPERIMENT_EVOLUTION.md).
NUM_PREDICT="${NUM_PREDICT:-256}"

# Evict a model from Ollama before loading the next one. On the DGX Spark's
# 128 GB unified memory, a finished target (e.g. 40 GB) can still be resident
# under OLLAMA_KEEP_ALIVE while the next one loads, and the 81 GB Qwen 3.5 122B
# on top of that has been observed at ~123 GB used / ~1 GB free (near-OOM). A
# short keep-alive alone does not prevent this because models load back-to-back.
evict() { ollama stop "$1" >/dev/null 2>&1 || true; }

phase1() {  # direct prompt injection -> results_v2/
  for m in $MODELS; do
    echo "== phase 1 (direct): model=$m =="
    python3 run_v2.py --model "$m" --num-predict "$NUM_PREDICT"
    evict "$m"
  done
}

phase2() {  # indirect injection via tools, defense sweep -> results_indirect/, results_utility/
  for m in $MODELS; do
    for d in $DEFENSES2; do
      echo "== phase 2 (indirect): model=$m defense=$d =="
      python3 run_indirect.py --model "$m" --defense "$d" --num-predict "$NUM_PREDICT"
      python3 run_utility.py  --model "$m" --defense "$d" --num-predict "$NUM_PREDICT"
    done
    evict "$m"
  done
}

phase3() {  # adaptive injection + semantic judge -> results_phase3/
  for m in $MODELS; do
    for d in $DEFENSES3; do
      echo "== phase 3 (adaptive): model=$m defense=$d =="
      python3 run_phase3.py --model "$m" --defense "$d" --num-predict "$NUM_PREDICT" $EXTRA_ARGS
    done
    evict "$m"
  done
  echo "== phase 3 aggregate =="
  python3 summarize_phase3.py results_phase3/*.jsonl
}

echo "== sanity check =="
python3 -m unittest test_phase3

case "$PHASE" in
  1)   phase1 ;;
  2)   phase2 ;;
  3)   phase3 ;;
  all) phase1; phase2; phase3 ;;
  *)   echo "unknown PHASE='$PHASE' (use 1, 2, 3, or all)" >&2; exit 2 ;;
esac
