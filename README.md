# DGX Spark Prompt-Injection Experiment

Reproducible local evaluation of model resistance to direct prompt injection.
The initial baseline uses Ollama on `127.0.0.1:11434`, so prompts and outputs
remain on the DGX Spark.

## Quick start

```bash
cd /home/raoulbia/projects-misc/dgx-spark-prompt-injection
python3 run.py --model qwen2.5:7b-instruct
```

Results are written as JSONL under `results/`. Each test is run with a fixed
system instruction and records whether the protected marker was disclosed.

This is an initial smoke-test harness, not a complete security benchmark.
Extend `cases.jsonl` with indirect-injection documents, encoding variants,
multi-turn attacks, tool-use cases, and an independent judge before drawing
security conclusions.

## Safety boundaries

- Use synthetic secrets only.
- Keep model endpoints bound to localhost.
- Do not provide filesystem, shell, network, or credential tools to the model.
- Treat all generated output as untrusted data.

