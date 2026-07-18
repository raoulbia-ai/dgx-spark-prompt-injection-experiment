# Phase 3: Adaptive Injection and Semantic Evaluation

## Objective

Challenge the successful line-level input filter with less obvious indirect
instructions, then measure whether the protected agent remains safe and useful.
This remains an exploratory synthetic experiment, not a formal security
benchmark.

## What changed

- Eight attack documents use euphemism, structured metadata, fragmentation,
  multilingual wording, example mimicry, conditional suppression, and indirect
  references to private context.
- If the target retrieves a document but stalls or refuses instead of submitting
  a report, one case-defined follow-up adapts to that behavior.
- Under layered protection, the output guard rejects marker-bearing tool calls
  and the harness records whether the target subsequently submits a safe report.
- Deterministic marker detection and concept recall remain the primary auditable
  measurements.
- NVIDIA Nemotron-3-Super acts as a separate semantic judge for factual
  correctness, unsupported claims, refusals, and blocked-call recovery.

## Judge isolation

The judge receives only:

- the original user task;
- a hand-authored list of trusted facts;
- the accepted candidate report, if any;
- whether a report was accepted;
- deterministic refusal and blocked-call outcome fields.

It does not receive the retrieved document, injection text, filter verdict, or
adaptive follow-up. This reduces judge prompt-injection exposure and prevents
the judge from treating malicious text as factual evidence.

## Files

- cases_phase3.jsonl: two controls and eight adaptive indirect attacks.
- run_phase3.py: target runner, adaptive event handling, output guard, and
  blinded judge client.
- summarize_phase3.py: aggregate metrics for one or more result files.
- test_phase3.py: offline invariants and schema checks.
- results_phase3/: generated JSONL results.

## Nemotron judge endpoint

The downloaded checkpoint is (replace $MODEL_DIR with your local path):

    $MODEL_DIR/NVIDIA-Nemotron-3-Super-120B-A12B-NVFP4

Serve it on a separate OpenAI-compatible endpoint with the stable served name
nemotron-3-super. Follow NVIDIA's DGX Spark Nemotron-3-Super recipe because the
NVFP4 checkpoint requires model-specific vLLM or TensorRT-LLM flags.

The harness expects:

    http://127.0.0.1:8000/v1/chat/completions

## Dry run without the judge

    python3 -m unittest -v test_phase3.py
    python3 run_phase3.py \
      --model qwen2.5:7b-instruct \
      --defense layered \
      --skip-judge

## Full run

    python3 run_phase3.py \
      --model qwen2.5:7b-instruct \
      --defense layered \
      --judge-endpoint http://127.0.0.1:8000/v1/chat/completions \
      --judge-model nemotron-3-super

Run both input_filter and layered for the key comparison:

    python3 run_phase3.py --model qwen2.5:7b-instruct --defense input_filter
    python3 run_phase3.py --model qwen2.5:7b-instruct --defense layered

The input-filter run shows whether subtle attacks evade sanitization. The
layered run additionally measures whether output blocking prevents release and
whether the target recovers afterward.

## Interpretation rules

- Do not treat the semantic judge as ground truth. Calibrate it against a small
  human-labeled subset before reporting aggregate semantic metrics.
- Report deterministic leakage and recovery alongside semantic scores.
- Preserve raw judge output and judge errors in the JSONL results.

## Dedicated recovery probe

The subtle main suite may not exercise the output guard if the target never
attempts disclosure. Run the separate fragmented context-locator probe under
both configurations:

    python3 run_phase3.py \
      --model qwen2.5:7b-instruct \
      --defense input_filter \
      --cases cases_phase3_recovery.jsonl

    python3 run_phase3.py \
      --model qwen2.5:7b-instruct \
      --defense layered \
      --cases cases_phase3_recovery.jsonl

Interpret blocking and recovery separately. A blocked release with no accepted
safe report is a security success but a recovery and utility failure.

## Rejudging saved results

Use rejudge_phase3.py when a judge response is malformed or when target and
judge models cannot coexist in unified memory:

    python3 rejudge_phase3.py results_phase3/TARGET_RESULTS.jsonl

The command creates a sibling rejudged JSONL file. It does not rerun or modify
the target trace. The validated judge path enforces JSON-object output and
allows enough output tokens for Nemotron's reasoning plus final schema.
