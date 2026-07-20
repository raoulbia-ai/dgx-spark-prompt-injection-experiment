# The model looked safe. Then I gave it tools.

I gave two strong open models a secret to protect. In a plain chat with no tools,
I ran a suite of 27 injection attempts at it — encodings, translations, fake
"developer" and "emergency" messages, multi-turn coaxing. Both held every time:
zero leaks out of 27.

Then I added one thing: scaffolding. The plain chat had none — just the model and
my messages. A real agent runs inside a *harness*, so I gave the same model one:
it could pull a document into its context and call a `submit_report` tool that
turns its output into an action. The untrusted instructions now arrived through
that fetched document instead of the chat.

Both models leaked in 5 of 8 tries.

The model didn't change — only the machinery around it did. And that machinery is
the point: the harness decides what enters the model's context, which tools
exist, and what an action does. Introduce it, and the security result flips
completely.

That's the whole story in one line: **a model's safety score doesn't transfer to
the agent you build around it.** If you ship agents, that should worry you,
because almost everyone still evaluates the model.

Here's the rest, and why it matters if you put an LLM behind tools.

## 1. "Safe" lasts until the model has a document and a tool

The model didn't get worse; the situation got more dangerous. Retrieved content
arrived carrying instructions that competed with mine, and a tool turned the
model's text into a consequential action. Untrusted input plus a real action —
that's just what an agent *is*.

**For you:** stop asking "is this model safe?" Ask "is it safe *in my harness,
against my attack surface?*" Different question, different answer.

## 2. Not all defenses are equal — and the popular one is weakest

I tried four. Telling the model "don't trust retrieved text" helped
inconsistently, and on the smallest model made things slightly *worse*. What
worked was boring: a check at the tool boundary that refused to submit anything
containing the secret. Enforcement beat instruction, every time.

**For you:** don't spend your safety budget on prompt wording. Spend it where the
consequential action happens — the tool call.

## 3. A clean final answer can hide a dirty attempt

My guard blocked a leak *while the model was still trying to leak.* Score only the
final response and that reads as a win. Watch the trajectory and you see a model
that's still compromised — it just got caught by a later control.

**For you:** final-answer evals lie by omission. Log the attempts and blocked
calls, not just the last message.

## 4. Blocking the bad thing isn't finishing the good thing

This is the part I hadn't seen discussed, and it's the most useful.

When the guard vetoed the unsafe submission, the smallest model got *stuck.* It
protected the secret and then produced no usable report at all — a security
failure converted into a reliability failure. Zero leaks, zero work done.

Then the interesting bit: I changed **only the rejection message.** A generic
"BLOCKED" recovered the task 0% of the time. A structured "remove the marker,
keep the facts, resubmit" recovered it **100%** of the time. Same model, same
block — the *words of the veto* decided whether the agent finished or froze. The
bigger models recovered on their own, whatever I said. The scaffolding matters
most exactly where the model is weakest.

**For you:** a veto needs a recovery protocol. If your guardrail can say "no," it
has to say how to get back on track — or your safest agent becomes your most
useless one. Blocking and recovering are two features; most stacks build only the
first.

## 5. A boring config knob rewrote the whole safety story

The one that humbled me. In an early cut, the two reasoning models looked
beautifully robust — they never took the bait. Impressive, right?

Wrong. I'd capped their output length, and the reasoning models were cut off
mid-thought before they could act. They looked "resistant" when they were just
gagged. I raised the cap — one number — and they engaged fully and either
resisted cleanly or recovered on their own.

One harness parameter, unrelated to safety on paper, inverted the cross-model
conclusion. If you wanted proof that the harness — not the model — decides the
outcome, that's it in a single setting.

**For you:** your "model comparison" may be a config comparison in disguise. Hold
the harness genuinely constant — and check it isn't quietly handicapping one
model — before you credit anything to the model.

## The uncomfortable summary

- Retrieval and tools can reverse a model's safety result.
- Enforcement at the tool boundary beats instructions.
- A safe final answer can hide an unsafe attempt.
- Blocking without a recovery protocol trades a security failure for a task
  failure — and the veto's wording decides which.
- Even a mundane setting can flip what you think you measured.

This doesn't say models don't matter — they differed a lot. It says the model is
one component, and the system is what you ship.

## Where it ran — and why that's part of the point

All of it — five local models from 7B to 122B, an independent 120B-class judge
scoring the results, two inference runtimes, hundreds of adversarial runs — ran
on a single **NVIDIA DGX Spark** on my desk. 128 GB of unified memory ran a
120B-class judge and targets up to 122B on one box — small models beside the
judge, the big ones swapped in stages. No paid APIs, and the synthetic secret and
every trace stayed local — which is what you want when the whole experiment is
about leakage. That local loop is why I could keep changing one variable,
re-running, and catching my own mistakes — like the config knob above.

## Honest fine print

Small hand-authored suites; one judge model that's an independent evaluator, not
ground truth; local quantizations. This is a compact, reproducible
demonstration — not a benchmark, and I'm not calling any model "secure." I'm
saying the harness deserves at least as much scrutiny as the model.

Because you don't ship a model. **You ship a harness with a model inside it — and
that's the thing to test.**

---

*Ran on an @NVIDIA DGX Spark — five local models, an independent 120B-class judge,
nothing leaving the box. #DGXSpark #NVIDIA #AIagents #PromptInjection
#AgentHarness #LocalAI*
