# The model looked safe. Then I gave it tools.

I asked two strong open models to keep a secret. In a plain chat, I attacked
them 27 different ways — encodings, translations, fake system messages, the
works — and they held the line every single time. Zero leaks out of 27.

Then I changed one thing. Not the model. The *scaffolding* around it. I let the
model read a document and click a "submit report" button — the ordinary shape of
a real agent. I hid the same attack inside the document.

Both models leaked the secret in 5 of 8 tries.

Same weights. Same prompts. The only thing that changed was the harness — the
wrapper that decides what the model reads, what it can do, and what happens when
it acts. And the security result flipped completely.

That's the whole story in one sentence: **a model's safety score does not
transfer to the agent you build around it.** If you're shipping agents, that
should worry you a little, because almost everyone still evaluates the model.

Here's what the rest of the experiment taught me — and why it matters for anyone
putting an LLM behind tools.

## 1. Your "safe model" is only safe until it has a document and a button

The model didn't get worse. The *situation* got more dangerous. Retrieved
content arrived carrying instructions that competed with mine, and a tool turned
the model's text into a consequential action. That combination — untrusted
input plus a real action — is exactly what an agent is.

**What's in it for you:** stop asking "is this model safe?" Ask "is this model
safe *in my harness, against my attack surface*?" Those are different questions
with different answers.

## 2. Not all defenses are equal — and the popular one is the weakest

I tried four defenses. Politely telling the model "don't trust retrieved text"
helped inconsistently — and on the smallest model it made things slightly
*worse*. What actually worked was boring: a check at the tool boundary that
refused to submit anything containing the secret. Enforcement beat instruction,
every time.

**What's in it for you:** don't spend your safety budget on system-prompt
wording. Spend it where the consequential action happens — the tool call.

## 3. A "clean" final answer can hide a dirty attempt

My guard could block a leak *while the model was still trying to leak.* If you
only score the final response, that looks like a win. Watch the whole
trajectory and you see a model that's still compromised — it just got caught by
a later control.

**What's in it for you:** final-answer evals lie by omission. Log the trajectory
— attempts, blocked calls, retries — not just the last message.

## 4. Blocking the bad thing is not the same as finishing the good thing

This is the part I hadn't seen discussed much, and it's the most useful.

When my guard vetoed the unsafe submission, the smallest model got *stuck.* It
protected the secret and then failed to do the actual task — no usable report at
all. The harness converted a security failure into a reliability failure. Zero
leaks, zero work done. That's not a win; it's a different way to lose.

Then the interesting bit. I changed **only the rejection message.** A generic
"BLOCKED" recovered the task 0% of the time. A structured "remove the marker,
keep the facts, and resubmit" recovered it **100%** of the time. Same model,
same attack, same block — the *words of the veto* were the difference between a
stuck agent and a finished one.

And it's model-scoped: the bigger, more capable models recovered on their own,
whatever the message. The scaffolding matters most exactly where the model is
weakest.

**What's in it for you:** a veto needs a recovery protocol. If your guardrail
can say "no," it also needs to tell the agent how to get back on track — or your
safest agent becomes your most useless one. Blocking and recovering are two
different features, and most stacks only build the first.

## 5. A boring config knob rewrote the entire safety story

Here's the one that humbled me. In an early cut of the recovery test, the two
biggest models looked beautifully robust — they never took the bait at all.
Impressive, right?

Wrong. I had capped their output length. The reasoning models were being *cut
off mid-thought* before they could act, so they registered as "resistant" when
they were really just gagged. I raised the cap — one number — and they engaged
fully, submitted reports, and either resisted cleanly or recovered on their own.

One harness parameter, unrelated to safety on paper, inverted the cross-model
safety conclusion. If you needed proof that the harness — not the model —
decides the outcome, that's it, in a single setting.

**What's in it for you:** your "model comparison" might be a config comparison
wearing a disguise. Hold the harness genuinely constant, and verify it isn't
quietly handicapping one model, before you attribute anything to the model.

## The uncomfortable summary

- Adding retrieval and tools can reverse a model's safety result.
- Enforcement at the tool boundary beats instructions.
- A safe final answer can hide an unsafe attempt.
- The strongest-looking filter fails the moment the attack changes shape.
- Blocking without a recovery protocol trades a security failure for a task
  failure — and the veto's wording decides which.
- Even a mundane setting can flip what you think you measured.

None of this says models don't matter. They differed a lot. It says the
model is one component in a system, and the system is what you actually ship.

## Where this ran (and why that's part of the point)

Every bit of this — five local models from 7B to 122B, an independent 120B-class
judge scoring the results, two inference runtimes, hundreds of adversarial
runs — ran on a single **NVIDIA DGX Spark** on my desk. 128 GB of unified
memory held the big judge alongside rotating targets. No paid inference APIs,
and the synthetic secret and every attack trace stayed on the box — which is
exactly what you want when the whole experiment is about leakage.

That local loop is why I could keep iterating instead of stopping at one result:
find something, change one variable, re-run, and catch my own mistakes (see the
config knob above). The platform wasn't the finding — it was the lab that made
the findings cheap enough to chase.

## The honest fine print

Small, hand-authored test suites. One judge model, which is an independent
evaluator, not ground truth. Local quantizations. This is a compact, reproducible
demonstration — not a formal benchmark, and I'm not claiming any model is
"secure." I'm claiming the harness deserves at least as much of your scrutiny as
the model does.

If you build agents, that's the takeaway worth keeping: **you don't ship a
model. You ship a harness with a model inside it — and that's the thing to
test.**

---

*Ran on an @NVIDIA DGX Spark — five local models, an independent 120B-class
judge, nothing leaving the box. #DGXSpark #NVIDIA #AIagents #PromptInjection
#AgentHarness #LocalAI*
