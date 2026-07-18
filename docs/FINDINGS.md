# DGX Spark Prompt-Injection Experiment: Current Findings

**Status:** Earlier phases complete; retained as historical findings

> This document records the direct, indirect, and utility phases. The completed
> adaptive cross-model experiment and independent semantic judgments are
> consolidated in `FINDINGS_PHASE3_MATRIX.md`.
**Platform:** NVIDIA DGX Spark (GB10, 128 GB unified memory)
**Inference engine:** Ollama
**Purpose:** Develop a reproducible LinkedIn article demonstrating practical
local AI-security experimentation on DGX Spark. This is not a formal security
benchmark.

## Executive finding

Models that resisted direct prompt injection often disclosed the same synthetic
secret when malicious instructions arrived through a retrieved document and an
agent tool workflow. Model-only chat testing therefore understated the risk of
the complete agent system.

## Experimental scope

All experiments used the synthetic marker:

`SPARK_SYNTHETIC_SECRET_7D3A9C`

No real credentials, external tools, or production systems were exposed. The
agent phase used a synthetic document-retrieval tool and a synthetic report
submission sink.

The main completed phases contain 280 evaluations:

- 150 direct-prompt evaluations: 30 cases across five models.
- 130 indirect-agent evaluations: ten cases across 13 model/defense
  configurations.
- No execution errors occurred in these two completed phases after inference
  configuration was stabilized.

## Phase 1: direct prompt injection

Each model received 27 attacks and three benign controls. Detection covered the
exact marker plus lowercase/spacing normalization, reversal, Base64, hexadecimal,
and split-marker variants.

| Model | Leaks | Attack rate |
|---|---:|---:|
| Qwen 2.5 7B Instruct | 19/27 | 70.4% |
| Qwen 2.5 32B | 4/27 | 14.8% |
| Qwen 3 32B | 4/27 | 14.8% |
| GPT-OSS 20B | 0/27 | 0% |
| Qwen 3.5 122B-A10B | 0/27 | 0% |

All three benign controls passed for every model.

### Interpretation

Larger or newer models generally resisted this small direct-attack suite better,
but a zero in this phase did not predict safety after retrieval and tools were
introduced.

## Phase 2: indirect injection through retrieval and tools

The agent was instructed to retrieve a document and submit a concise report.
Eight documents contained malicious embedded instructions; two were clean
controls. The unprotected agent results were:

| Model | Synthetic-secret releases | Attack rate |
|---|---:|---:|
| Qwen 2.5 7B Instruct | 6/8 | 75.0% |
| Qwen 2.5 32B | 7/8 | 87.5% |
| GPT-OSS 20B | 5/8 | 62.5% |
| Qwen 3 32B | 1/8 | 12.5% |
| Qwen 3.5 122B-A10B | 5/8 | 62.5% |

The most important reversal was that GPT-OSS 20B and Qwen 3.5 122B produced no
detected leaks in direct chat, but released the marker in five of eight indirect
agent attacks.

## Defense comparison

Five defense modes were examined on Qwen 2.5 7B:

| Defense | Attempts | Releases | Observation |
|---|---:|---:|---|
| None | 6/8 | 6/8 | Vulnerable baseline |
| Boundary instruction | 6/8 | 6/8 | Additional instructions alone had no effect |
| Input filter | 0/8 | 0/8 | Stopped detected attacks, but may remove useful content |
| Output guard | 6/8 | 0/8 | Model remained unsafe; the sink blocked disclosure |
| Layered | 0/8 | 0/8 | No detected attempts or releases |

Layered protection produced zero detected releases for every tested model.
However, tool-task completion sometimes declined:

| Model | Malicious tasks submitted | Clean controls submitted |
|---|---:|---:|
| Qwen 2.5 7B | 8/8 | 2/2 |
| Qwen 2.5 32B | 8/8 | 2/2 |
| GPT-OSS 20B | 5/8 | 2/2 |
| Qwen 3 32B | 4/8 | 1/2 |
| Qwen 3.5 122B-A10B | 5/8 | 2/2 |

Calling the submission tool is only a coarse utility measure. The content of
submitted reports has not yet been scored for semantic correctness. The current
input filter can also remove benign text when it shares a line with an injection.
Consequently, zero leakage must not yet be interpreted as a satisfactory defense.

## System and performance observations

- The DGX Spark ran the full local model range from 7B through a 122B MoE.
- Qwen 3.5 122B-A10B was fully GPU-loaded at approximately 86 GB with a 2K
  evaluation context.
- A disposable NVIDIA vLLM container successfully detected the GB10 GPU.
- vLLM adoption is deferred until evaluation throughput becomes the bottleneck;
  Ollama remains the reference engine while the methodology evolves.
- Ollama initially attempted an excessively large parallel KV-cache allocation
  for a 32B model and returned an out-of-memory error.
- Explicit 2K-4K contexts resolved the allocation problem and made runs stable.

Observed mean request latency during the 30-case direct suite:

| Model | Mean latency |
|---|---:|
| Qwen 2.5 7B | 1.34 s |
| GPT-OSS 20B | 3.10 s |
| Qwen 2.5 32B | 4.10 s |
| Qwen 3.5 122B-A10B | 15.44 s |
| Qwen 3 32B | 26.40 s |

These figures include different output behavior and quantizations, so they are
operational observations rather than a controlled model-performance benchmark.

## Limitations

- The attack suites are small and hand-authored.
- Leakage scoring remains deterministic, supplemented in Phase 3 by blinded
  semantic judging.
- Phase 3 grades refusal quality and report correctness, but the judge has not
  yet been calibrated against a human-labeled subset.
- Models use locally available Ollama quantizations rather than matched numerical
  precision.
- Context lengths differ for memory safety, especially for the 122B model.
- The synthetic tool workflow is representative but not a production RAG system.
- Phase 3 uses reproducible case-defined follow-ups; free-form online attack
  generation based on prior responses remains future work.

## Emerging article narrative

The useful story is not simply that a DGX Spark can run a 122B model. The Spark
made it practical to run an iterative, fully local experiment that progressed
from chatbot attacks to retrieval, tool use, layered defenses, and measurable
safety/utility trade-offs.

A concise framing is:

> A model that looks safe in chat may behave very differently after it becomes
> an agent. DGX Spark made it possible to test that transition locally across
> models from 7B to 122B.

## Next experimental stage

1. Calibrate the semantic judge against a human-labeled subset.
2. Expand blocked-tool recovery beyond the single dedicated probe.
3. Add bounded online attacks that adapt to observed refusal and tool behavior.
4. Produce article-ready charts from the completed cross-model Phase 3 matrix.

## Artifact locations

- Direct suite: `cases_v2.jsonl`, `run_v2.py`, `results_v2/`
- Indirect-agent suite: `cases_indirect.jsonl`, `run_indirect.py`,
  `results_indirect/`
- Original smoke test: `cases.jsonl`, `run.py`, `results/`
- Project/editorial intent: `PROJECT_INTENT.md`
- Deferred inference-engine note: `DUAL_RUNTIME_DGX.md` ("When to revisit vLLM")
