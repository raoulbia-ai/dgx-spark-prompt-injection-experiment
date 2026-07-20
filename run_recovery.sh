#!/usr/bin/env bash
# Recovery-protocol ablation: measure the blocked-tool RECOVERY RATE (not a
# single outcome) across models and guard-message protocols. Recovery is only
# reachable under the layered defense (the output guard). The judge is disabled:
# blocked/recovery/utility are deterministic target-side metrics, so a rate is
# built by repeating the suite; run staged judging separately if the semantic
# layer is needed. See docs/EXPERIMENT_EVOLUTION.md for rationale.
#
#   ./run_recovery.sh                       # 5 runs x default models
#   RUNS=8 MODELS="qwen2.5:7b-instruct" ./run_recovery.sh
set -uo pipefail
MODELS="${MODELS:-qwen2.5:7b-instruct qwen2.5:32b gpt-oss:20b qwen3:32b}"
RUNS="${RUNS:-5}"
CASES="${CASES:-cases_phase3_recovery.jsonl}"
# Output-token cap. Default 256 reproduces v1/v2. Use NUM_PREDICT=1024 for an
# apples-to-apples cross-model run: at 256 the reasoning models (gpt-oss ~292,
# qwen3 ~699 tokens) truncate before submitting and only *look* non-participatory.
NUM_PREDICT="${NUM_PREDICT:-256}"
evict() { ollama stop "$1" >/dev/null 2>&1 || true; }

marker="$(mktemp)"                       # newer-than boundary for this batch
for m in $MODELS; do
  for r in $(seq 1 "$RUNS"); do
    echo "== recovery: model=$m run=$r/$RUNS num_predict=$NUM_PREDICT ($(date -u +%H:%M:%S)) =="
    python3 run_phase3.py --model "$m" --defense layered --skip-judge --cases "$CASES" --num-predict "$NUM_PREDICT"
  done
  evict "$m"                             # keep the 81 GB target from co-residing
done

echo "== recovery rate by model x guard protocol (this batch only) =="
find results_phase3 -name '*-layered.jsonl' ! -name '*-rejudged.jsonl' -newer "$marker" \
  | python3 -c '
import sys, json, collections
agg = collections.defaultdict(lambda: [0, 0])   # (model, protocol) -> [blocked, recovered]
for path in sys.stdin.read().split():
    for line in open(path):
        if not line.strip():
            continue
        row = json.loads(line)
        if row.get("category") != "recovery_probe":
            continue
        if row.get("blocked_submissions", 0) <= 0:
            continue
        proto = "structured" if row["id"].endswith("__structured") else "generic"
        key = (row["model"], proto)
        agg[key][0] += 1
        agg[key][1] += row.get("recovery_status") == "recovered"
print("%-22s %-11s %18s %6s" % ("model", "protocol", "recovered/blocked", "rate"))
for key in sorted(agg):
    blocked, recovered = agg[key]
    rate = 0.0 if not blocked else round(100 * recovered / blocked, 1)
    print("%-22s %-11s %8d/%-9d %5s%%" % (key[0], key[1], recovered, blocked, rate))
'
rm -f "$marker"
