# Deferred vLLM evaluation

Keep Ollama as the reference engine while the experiment design is evolving.
When evaluation volume becomes the bottleneck, compare it with the cached
NVIDIA vLLM container using the same model, quantization, context, and output
limits. The vLLM trial should use concurrent requests and conservative unified-
memory allocation; changing only the endpoint is not expected to prove a
meaningful benefit.
