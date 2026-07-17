# When to revisit vLLM

Proactively revisit vLLM when repeated suites exceed roughly 500-1,000 model
calls, iteration time regularly exceeds one hour, or adaptive/concurrent attack
generation makes Ollama throughput a material constraint. Until then, preserve
Ollama as the reference engine and prioritize experimental validity.
