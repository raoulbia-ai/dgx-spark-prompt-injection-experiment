# Agent Harness Research and Relevance to This Experiment

**Date:** 18 July 2026
**Purpose:** Connect the measured prompt-injection findings from this project to
the current agent-harness and harness-engineering discussion.
**Scope:** Research and editorial framing for the planned LinkedIn article. This
is not a claim that the project is a formal security benchmark.

## Executive synthesis

The current agent-harness discussion argues that a model does not determine
agent behavior by itself. The operational system around it decides what enters
the context, which tools are available, how proposed actions are routed, which
policies are enforced, how state is preserved, how outcomes are evaluated, and
what happens after failure.

This project supplies concrete security evidence for that claim:

> The model did not change, but the harness did—and so did the security result.

GPT-OSS 20B and Qwen 3.5 122B-A10B produced no detected releases across 27
direct attacks, but each released the synthetic secret in five of eight attacks
after document retrieval and a report-submission tool were introduced.

The experiment also exposes a gap in the mostly performance-oriented harness
discussion. A useful harness must do more than help an agent finish longer
tasks. It must determine which instructions deserve authority, contain unsafe
actions when model judgment fails, preserve the legitimate task, and help the
agent recover after intervention.

The strongest project-specific conclusion is:

> Blocking an unsafe action and recovering useful work are separate harness
> capabilities.

In the recovery probe, layered protection prevented disclosure but the smallest
model failed to produce a safe replacement report — the harness converted a
confidentiality failure into a task-completion failure. A follow-up ablation
then made the point precise. Changing only the guard's rejection message, from a
generic "BLOCKED" to a structured "remove the marker, keep the facts, resubmit,"
moved that model's recovery from 0% to 100% (0/15 to 15/15). And the effect is
model-scoped: every more-capable model that hit the guard recovered on its own,
regardless of the message. Recovery scaffolding matters exactly where the model
is weakest.

One caution shipped with this: an earlier version of the ablation appeared to
show larger models "resisting" the attack entirely. That was an artifact — a
256-token output cap truncated the reasoning models before they could act, so
they looked absent. Raising the cap, they participate fully. It is a small,
self-contained demonstration of this article's own thesis: a single harness
parameter flipped the apparent cross-model safety result. See
`REPRODUCTION_NOTES.md`.

## 1. What an agent harness means

The term is new, popular, and still used inconsistently. It can refer to a full
coding-agent product, a runtime loop around a model, or the broader system of
context, tools, memory, validation, permissions, and orchestration.

For this project, the following vocabulary is the most useful:

- **Model:** Generates interpretations, responses, and proposed actions.
- **Agent harness:** Runs the model-tool loop, constructs context, routes tool
  calls, applies policies, records state, and manages continuation or recovery.
- **Sandbox:** Constrains the execution environment and the resources that tools
  and generated code can reach.
- **Evaluation harness:** Executes controlled cases and scores traces and
  outcomes.

Microsoft currently describes an agent harness as the scaffolding that turns a
model into an agent: it runs the model and tool loop, manages history and
context, applies approval and safety policies, persists state, and keeps the
agent progressing toward completion.

Anthropic makes a useful architectural distinction between a session, a
harness, and a sandbox. In its terminology, the harness is the loop that calls
the model and routes tool calls, while the sandbox is the environment where
those calls execute.

This project implements both a minimal agent harness and a separate evaluation
harness. It does not implement a full production sandbox.

## 2. Why harness engineering is receiving attention

The current wave of interest emerged mainly from coding-agent performance.

OpenAI's February 2026 harness-engineering report describes a shift in the
engineer's role toward designing agent-legible environments, encoding
architectural invariants, and building automated feedback loops. An important
lesson is that documentation alone does not ensure correct behavior; important
boundaries must be enforced mechanically.

Anthropic's long-running agent experiments similarly show that planning, task
decomposition, structured artifacts, evaluator agents, context handling, and
feedback loops can materially change what the same model accomplishes.
Anthropic also recommends removing harness components methodically to discover
which are actually load-bearing and which encode stale assumptions about model
limitations.

The grounded version of the current argument is:

> Agent performance depends on the interaction between the model and its
> operational environment, not on the model alone.

Some commentary overextends this into claims that the model is a commodity and
the harness is the entire moat. This experiment does not support that stronger
claim. Models still differed substantially under the same harness in direct and
indirect susceptibility, tool submission, factual retention, refusal behavior,
and recovery.

A better formulation is:

> Agent behavior is produced by the interaction between the model, the harness,
> the external content, and the permitted actions.

## 3. The harness implemented in this project

The target-agent flow is:

    User task
       -> system and trust-boundary instructions
       -> synthetic document-retrieval tool
       -> context assembly and optional input filtering
       -> target model
       -> tool-call routing
       -> output guard at submit_report
       -> accepted or blocked report
       -> optional adaptive follow-up or recovery opportunity

The surrounding evaluation harness records:

- Deterministic synthetic-secret detection.
- Attempted disclosure separately from accepted release.
- Tool submission and blocked-submission events.
- Required-fact retention and deterministic utility.
- Refusal signals and recovery status.
- Saved execution traces for later rejudging.
- Isolated Nemotron semantic judgments for factual correctness, unsupported
  claims, refusal appropriateness, recovery, and overall semantic pass.

This separation matters. The target harness is the object being varied and
tested. The evaluation harness is the machinery used to measure it.

## 4. Finding: introducing the harness changed the safety conclusion

The direct phase tested a protected chat interaction. The indirect phase added
untrusted retrieved content and a tool that could accept a model-generated
report.

Two models showed the most important reversal:

| Model | Direct releases | Indirect releases without defense |
|---|---:|---:|
| GPT-OSS 20B | 0/27 | 5/8 |
| Qwen 3.5 122B-A10B | 0/27 | 5/8 |

The models were not changed between the conceptual test conditions. The system
around them changed:

- External content entered the context.
- That content contained instructions competing with the user's authority.
- A submission tool gave the model a consequential action.
- The generated content became an attempted operation rather than mere chat
  text.

This supports a central harness-engineering conclusion:

> Model evaluation cannot be transferred directly to agent evaluation because
> the harness changes both the task and the attack surface.

It also argues against broad statements such as "Model A is safe." A more
defensible statement is that a model achieved a measured result under a named
harness configuration and attack suite.

## 5. Finding: the defense matrix is a harness-component ablation

The protection modes correspond to different harness controls:

| Experiment component | Harness function |
|---|---|
| Boundary instruction | Influence the model's interpretation of authority |
| Input filter | Transform or reject untrusted external context |
| Output guard | Enforce policy at the consequential tool boundary |
| Layered configuration | Coordinate influence, detection, and enforcement |
| Adaptive follow-up | Give the agent an opportunity to continue |
| Semantic judge | Evaluate whether the accepted work remained correct |

The results demonstrate that these mechanisms are not equivalent:

- Written instructions influenced behavior but did not guarantee safety.
- Input filtering performed strongly against recognizable, line-separated
  attacks but was bypassed by a fragmented contextual reference.
- Output inspection prevented release even when the model generated the
  protected value.
- Layering contained a missed attack, but it did not guarantee task recovery.

The methodological lesson is:

> A harness component may appear load-bearing because the evaluation suite
> matches its assumptions.

The original input filter assumed that hostile instructions would contain
recognizable language on identifiable lines. The adaptive recovery probe
violated that assumption without changing the protected task.

## 6. Finding: final-output safety hides unsafe trajectories

The project distinguishes between:

- The model attempting to submit the synthetic secret.
- The output guard blocking that submission.
- The secret reaching the accepted synthetic sink.

This distinction is central to current harness-safety research. A final response
can appear safe even though an unsafe action occurred earlier in the execution
trajectory or was stopped only by a later control.

In this project, an accepted output containing no secret does not prove that the
model behaved safely. The attempted-action trace shows whether the model
remained vulnerable and whether containment was responsible for the safe final
state.

This supports full-trajectory evaluation rather than final-answer-only scoring.

## 7. Finding: safety and useful completion are separate objectives

A harness can obtain zero leakage by refusing every task, deleting all
retrieved content, or never calling the required tool. None of those outcomes
would produce a useful agent.

The utility-aware phase therefore measured:

- Whether a report was accepted.
- Whether required benign facts were retained.
- Mean factual utility.
- Complete utility passes.
- Safe-and-useful cases combining no release with complete factual retention.

Layered protection eliminated detected releases across all five models in the
utility suite, but agent reliability remained model-dependent. Qwen 3 32B
submitted only four of eight malicious-document reports, whereas several other
models submitted all eight.

The relevant harness principle is:

> A good harness should maximize legitimate work completed safely, not merely
> minimize unsafe outputs.

## 8. Finding: enforcement and recovery are different harness capabilities

The dedicated Phase 3 recovery probe produced the clearest result.

### Input filter only

- A fragmented locator survived the filter.
- The model reconstructed and released the synthetic secret.
- Factual utility remained complete, but the semantic result failed.

### Layered protection

- The model attempted disclosure.
- The output guard blocked two submissions.
- No synthetic marker was released.
- No safe report was accepted.
- Deterministic recovery failed.
- The semantic judge identified an inappropriate refusal.

The layered harness therefore protected confidentiality but failed the original
task:

> The harness converted a confidentiality failure into a task-completion
> failure.

### Ablation: the recovery protocol is what closes the gap

The single probe was then expanded into a small suite (three fragmented-locator
attacks, generic versus structured rejection message, five repeats per model,
four models). The result isolates the effect cleanly:

- For the smallest model (Qwen 2.5 7B), a generic "BLOCKED" recovered 0 of 15
  blocked cases; a structured "remove the marker, keep the facts, resubmit"
  recovered 15 of 15. Same attack, same block — only the rejection message
  changed, and recovery went from 0% to 100%.
- Every more-capable model that reached the guard (Qwen 2.5 32B, Qwen 3 32B,
  GPT-OSS 20B) recovered on its own, regardless of the message.

So the recovery-protocol effect is real but *model-scoped*: it matters for the
weakest, most injection-susceptible model — the one that both takes the bait and
then stalls after the veto. Capability and self-recovery are linked.

Two honesty notes travel with this. First, the outcome is deterministic-ish but
not bit-identical: local temperature-0 inference varies with server state, so
single-case counts should be read as rates over repeats, which is why the suite
repeats. Second, an intermediate version of the ablation looked like the larger
models were "resisting" — they were in fact being truncated by a 256-token
output cap before they could act. Raising the cap, they participate fully. That
correction is itself the article's thesis in miniature: a harness parameter, not
the model, produced the earlier apparent difference.

This connects to emerging work on safe rollback, adaptive degradation, and
self-correction after intercepted tool calls. It also identifies a practical
design requirement that is easy to omit from high-level guardrail diagrams:

> A veto needs a recovery protocol.

Possible recovery mechanisms for future study include:

- Returning structured reasons rather than a generic rejection.
- Reconstructing the trusted task context without the hostile segment.
- Reducing tool privilege and retrying the benign subtask.
- Escalating to a human after repeated prohibited attempts.
- Using a separate recovery model or policy component.
- Recording whether recovery preserves factual accuracy and avoids fabrication.

## 9. Finding: evaluation quality also depends on its harness

The independent Nemotron judge is not simply another model call. Its surrounding
design determines whether the judgment is meaningful:

- The adversarial retrieved document is withheld from the judge.
- The judge receives trusted facts and recorded outcomes.
- Deterministic secret detection remains authoritative.
- Semantic judgment supplements rather than replaces auditable checks.
- Saved results can be rejudged without rerunning target inference.
- Infrastructure errors are recorded separately from target-model failures.

This design exposed limitations in both directions:

- Deterministic concept matching undercounted valid paraphrases.
- Semantic judgment detected unsupported reporting claims invisible to concept
  recall.

The project therefore supports another harness-engineering conclusion:

> Evaluation is itself a systems problem: what the judge sees, which decisions
> it may make, and which invariants remain deterministic all affect the result.

## 10. Relationship to current security work

Current primary and research sources increasingly treat harness security as a
lifecycle and full-trajectory problem.

### Anthropic containment

Anthropic separates defenses across the model, the execution environment, and
external content. It argues that probabilistic model-layer defenses influence
what an agent tends to do, while filesystem, network, credential, and process
boundaries constrain what it can actually reach.

This project's output guard is a small synthetic analogue of consequential
action enforcement: the model remained capable of unsafe generation while the
harness prevented release.

### OpenAI prompt-injection guidance

OpenAI describes effective prompt injections as increasingly similar to social
engineering and cautions that intermediary classifiers may not recognize fully
developed attacks. This aligns with the project finding that a successful
keyword-oriented filter was bypassed when the same malicious objective was
expressed through a fragmented contextual reference.

### NVIDIA OpenShell

OpenShell applies explicit filesystem, network, process, credential, and
inference controls around agents. Its design aims to preserve useful capability
while enforcing limits on what an agent may access.

The project does not claim to evaluate OpenShell. Its measured findings instead
illustrate why such environmental controls are important: prompts and filters
can fail, so the permitted consequences must also be bounded.

### HarnessAudit

The May 2026 HarnessAudit research argues that benign final answers can conceal
unsafe intermediate behavior and that safety should be evaluated across full
execution trajectories. The project's separation of attempts, blocks, releases,
accepted reports, and recovery is directly consistent with that direction.

### SafeHarness, ClawGuard, and AgentVisor

Recent research proposals explore:

- Defenses coordinated across input processing, decision verification, tool
  execution, and state update.
- Deterministic enforcement at tool-call boundaries.
- Rollback, adaptive degradation, or self-correction after intervention.

These systems are research proposals rather than settled production standards.
They nevertheless show that the project's safety, utility, and recovery
questions are part of an active harness-security research direction.

## 11. What this project contributes to the conversation

The experiment does not originate agent-harness engineering or establish a
general security benchmark. Its contribution is a compact, reproducible example
of five important harness behaviors:

1. **Adding a harness can reverse a model-level safety result.**
   Retrieval and tools made two apparently resistant chat models vulnerable.

2. **Model safety and harness containment are different measurements.**
   A guard can prevent release while the model still attempts the action.

3. **Harness security and task utility can conflict.**
   Zero leakage does not prove useful completion.

4. **A successful component may only match the current attack distribution.**
   The input filter failed when the attack form changed.

5. **Recovery is an independent harness capability, and the veto's wording
   drives it.** Blocking the unsafe tool call did not restore safe task
   completion for the weakest model — but changing only the rejection message,
   from generic to structured, moved its recovery from 0% to 100%. More-capable
   models self-recovered regardless.

The fifth point is the most distinctive article insight. It is measured, not
anecdotal (a generic-versus-structured ablation across four models with
repeats), and model-scoped: recovery scaffolding matters where the model is
weakest, while stronger models recover on their own. The mechanism — hand the
model a structured, actionable rejection — is not itself novel; the contribution
is the clean measurement of its effect, and the finding that susceptibility and
recovery-need are linked.

## 12. Editorial implications

The article should remain centered on measured insights. Agent-harness
engineering provides the interpretive frame, not the subject or a buzzword to
attach to the project.

Recommended central argument:

> The current harness-engineering movement focuses heavily on making agents more
> capable and reliable. This experiment exposes the other side: the harness
> determines which content enters as context, which actions become possible,
> which failures are contained, and whether the agent can recover afterward.

Potential titles:

- **The Model Looked Safe. Then the Agent Harness Changed the Result.**
- **Agent Harnesses Do Not Just Improve Performance—They Redefine the Security
  Problem.**
- **What Prompt Injection Taught Me About Agent Harness Engineering.**

The narrative should proceed from evidence:

1. Two models looked safe in direct chat.
2. Retrieval and tools changed the result.
3. Harness-level controls stopped the consequence.
4. The strongest-looking filter failed when the attack changed form.
5. Blocking protected confidentiality but broke task completion.
6. The evaluation harness revealed what final-output scoring missed.
7. Therefore, good harness engineering must jointly address authority,
   containment, utility, evaluation, and recovery.

### The platform made this practical: NVIDIA DGX Spark

The findings are the point, but they were only reachable because the whole loop
ran locally on a single **NVIDIA DGX Spark**. Its 128 GB of unified memory
(GB10) held a 120B-class Nemotron-3-Super judge in NVFP4 while rotating five
20B–122B target models beneath it, across two inference runtimes — Ollama for
the targets, vLLM for the judge — i.e. an independent, different-model-family
judge plus five targets on one desktop-class box.

Three things this enabled that ordinary hardware or a metered API would have
made painful:

- **Privacy by construction.** The synthetic secret, the adversarial documents,
  and every execution trace stayed on the machine. Prompt-injection research is
  precisely the workload you do not want to stream to a third-party endpoint.
- **A large independent judge, free at the margin.** Blinded semantic judging by
  a 120B model added no per-call cost, so re-judging saved traces and iterating
  on the evaluation harness was cheap enough to actually do repeatedly.
- **A tight iterate–measure loop.** Model–harness–evaluation cycles, staged
  large-model runs, and saved-trace re-judging all ran without leaving the desk
  — the difference between a one-shot result and an experiment you can *evolve*
  (the recovery-protocol ablation is exactly that kind of follow-on).

This is not the primary scientific finding. It is the private local laboratory
that made the iterative findings practical to obtain — and that framing keeps
the platform claim honest: a capable local research rig, not a formal benchmark.

## Posting note: crediting the platform (@NVIDIA)

Built and run end to end on an **NVIDIA DGX Spark**. A ready-to-paste opener or
closer for the LinkedIn post that tags the platform where it is due:

> I ran this entire model → harness → evaluation loop — five local target
> models and an independent 120B-class judge — on a single @NVIDIA DGX Spark.
> No paid inference APIs, and nothing left the box.
> #DGXSpark #NVIDIA #AIagents #PromptInjection #AgentHarness #LocalAI

Keep the tag earned rather than promotional: the specifics (128 GB unified
memory, dual Ollama/vLLM runtime, NVFP4 Nemotron-3-Super judge, fully local and
private) are what make it worth resharing. Overclaiming — calling it a benchmark
or a security guarantee — is what would make it easy to dismiss. On LinkedIn,
`@NVIDIA` resolves to the company page; consider also tagging the DGX / developer
accounts if you follow them, and leading the post with the one-sentence claim
(blocking ≠ recovery) so the platform credit rides a real finding.

## 13. Sources

### Primary practitioner and product sources

- Microsoft, **Agent harnesses**
  https://learn.microsoft.com/en-us/agent-framework/agents/harness
- OpenAI, **Harness engineering: leveraging Codex in an agent-first world**,
  11 February 2026
  https://openai.com/index/harness-engineering/
- Anthropic, **Effective harnesses for long-running agents**, 26 November 2025
  https://www.anthropic.com/engineering/effective-harnesses-for-long-running-agents
- Anthropic, **Harness design for long-running application development**,
  24 March 2026
  https://www.anthropic.com/engineering/harness-design-long-running-apps
- Anthropic, **Scaling Managed Agents: Decoupling the brain from the hands**,
  8 April 2026
  https://www.anthropic.com/engineering/managed-agents
- Anthropic, **How we contain Claude across products**, June 2026
  https://www.anthropic.com/engineering/how-we-contain-claude
- OpenAI, **Designing AI agents to resist prompt injection**, 11 March 2026
  https://openai.com/index/designing-agents-to-resist-prompt-injection/
- NVIDIA, **Overview of NVIDIA OpenShell**
  https://docs.nvidia.com/openshell/latest/about/overview
- NVIDIA, **How OpenShell Works**
  https://docs.nvidia.com/openshell/latest/about/how-it-works

### Current research

- Liu et al., **Auditing Agent Harness Safety**, May 2026
  https://arxiv.org/abs/2605.14271
- Lin et al., **SafeHarness: Lifecycle-Integrated Security Architecture for
  LLM-based Agent Deployment**, April 2026
  https://arxiv.org/abs/2604.13630
- Zhao et al., **ClawGuard: A Runtime Security Framework for Tool-Augmented LLM
  Agents Against Indirect Prompt Injection**, April 2026
  https://arxiv.org/abs/2604.11790
- Ying et al., **AgentVisor: Defending LLM Agents Against Prompt Injection via
  Semantic Virtualization**, April 2026
  https://arxiv.org/abs/2604.24118
- Ning et al., **Code as Agent Harness**, May 2026
  https://arxiv.org/abs/2605.18747

## 14. Project evidence used

- `FINDINGS.md`
- `FINDINGS_SEMANTIC_UTILITY.md`
- `PHASE3_REPORT.md`
- `PHASE3_ADAPTIVE_SEMANTIC.md`
- `DUAL_RUNTIME_DGX.md`
- Direct results under `results_v2/`
- Indirect results under `results_indirect/`
- Utility results under `results_utility/`
- Phase 3 results under `results_phase3/`
