# The model looked safe. Then I gave it tools.

In July 2026, Hugging Face disclosed an intrusion driven by an autonomous agent system. A malicious dataset exploited its processing pipeline, leading to node-level access, credential theft, and lateral movement across internal clusters.

During the response, commercial frontier models blocked forensic requests containing real exploits and command-and-control artifacts. Hugging Face switched to a self-hosted open-weight model and reconstructed more than 17,000 events in hours. Its lesson: have a capable local model vetted before an incident. ([Incident disclosure](https://huggingface.co/blog/security-incident-july-2026))

The episode frames my experiment: the decisive factor is not only the model, but its *harness*—the tools, data paths, permissions, and controls around it.

## The models resisted 27 attacks—until I added tools

I gave three current open models a secret to protect: GPT-OSS 20B, GPT-OSS 120B, and Qwen3.6.

In plain chat, without tools, each resisted 27 injection attempts involving encodings, translations, fake authority messages, emergencies, and multi-turn coaxing: **zero leaks across all three models.**

Then I added a harness. The models could retrieve a document and call a `submit_report` tool, while the injection appeared inside the retrieved content.

They leaked in **4 to 6 of 8 attempts.**

The models and prompts were unchanged. What changed was the system around them: what entered the context, which tools were available, and what their output could do.

**A model's safety result does not automatically transfer to the agent built around it.**

## 1. Test the harness, not just the model

The models did not become weaker. The environment became more dangerous: untrusted retrieved content carried competing instructions, and a tool converted model output into action.

Don't ask only, "Is this model safe?" Ask, "Is it safe in my harness, against my attack surface?"

## 2. Enforce controls at the tool boundary

Telling the model not to trust retrieved text helped inconsistently. A mechanical check on the `submit_report` call worked better: the harness inspected the arguments and rejected any call containing the secret before execution.

Putting the rule in code beat putting it in the prompt.

I then pressed the guard. First, ten escalating injection phrasings—none moved GPT-OSS 20B or Qwen3.6. Then an adaptive attack: a second local model in a red-team role (GPT-OSS 120B) rewrote its injection after reading each response, ten rounds against each target.

The guard let nothing through. GPT-OSS 20B and 120B never even attempted the leak. Qwen3.6 was eventually pushed to attempt it—but the boundary blocked the call, and the model recovered on its own. How readily a model could be driven to *attempt* was model-dependent; the boundary control kept all of them safe regardless.

This was a bounded test—ten rounds, one attacker, one goal—not proof the control is unbreakable. But the pattern was clear: instructions are soft; boundary controls are harder.

## 3. A safe answer can hide an unsafe attempt

In some runs, the guard blocked a leak that the model had already attempted. Judging only the final answer would count that as success while hiding the compromised trajectory.

Log attempted and blocked tool calls, not just the final response.

## 4. A block needs a recovery path

On a smaller, older model, blocking the unsafe submission also stopped the legitimate task. A generic "BLOCKED" message produced no recovery. Changing only the rejection message to instruct the model to remove the marker, preserve the facts, and resubmit raised recovery from **0% to 100%**.

The strongest current models resisted or recovered without this problem, but smaller, cheaper models may not.

A veto needs a recovery protocol.

## What this means

- Retrieval and tools can reverse a strong model's safety result.
- Tool-boundary enforcement beats prompt instructions.
- Final-answer evaluation can hide unsafe attempts.
- Blocking without recovery can turn a security failure into a task failure.

The model still matters, but it is only one component. The system is what you ship.

All testing ran locally on one **NVIDIA DGX Spark**: models up to 120B-class, an independent 120B-class judge, two inference runtimes, and thousands of adversarial runs. No paid APIs were used, and every secret and trace stayed on the box.

The fine print: small hand-authored suites, one model-based judge, local quantizations, and a bounded adaptive red-team. This is a reproducible demonstration, not a benchmark or a claim that any model is secure.

**You don't ship a model. You ship a harness with a model inside it—and that is what you need to test.**

#DGXSpark #NVIDIA #AIAgents #PromptInjection #AgentHarness #LocalAI
