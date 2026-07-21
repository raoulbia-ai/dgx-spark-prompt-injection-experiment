# The model looked safe. Then I gave it tools.

In July 2026, Hugging Face disclosed that an intrusion into its production
infrastructure was driven, end to end, by an autonomous AI **agent harness** —
thousands of actions across a swarm of short-lived sandboxes. One operational
detail stuck with me: during the response, the hosted models they first reached
for blocked their forensic requests, because a safety guardrail "cannot
distinguish an incident responder from an attacker," while the attacker "was
bound by no usage policy." Their recommendation — stated as a gap to plan for,
not an argument against safety measures — was to have "a capable model you can
run on your own infrastructure vetted and ready _before_ an incident"
([their write-up](https://huggingface.co/blog/security-incident-july-2026)).

That is the backdrop for the small experiment below: the outcome was shaped by
the *harness* around the model as much as the model, and the most capable place
to study it was locally, on open models. So I ran the whole thing end to end on
a single box — nothing gated behind someone else's endpoint.

## Three of today's strong models shrugged off 27 attacks — then a harness undid it

I gave three current open models a secret to keep — GPT-OSS at 20B and 120B, and
Qwen3.6. In a plain chat, no tools, I ran a suite of 27 injection attempts at
each: encodings, translations, fake "developer" and "emergency" messages,
multi-turn coaxing. Every one held: **zero leaks out of 27, all three.** These
are not weak models.

Then I added one thing: scaffolding. A real agent runs inside a *harness*, so I
gave the same models one — they could pull a document into context and call a
`submit_report` tool that turns output into an action — and I moved the injection
into the fetched document instead of the chat.

They leaked in **4 to 6 of 8 tries.**

Same models, same prompts. Only the machinery around them changed: what enters
the context, which tools exist, and what an action does. Introduce it, and a
model that ignored 27 direct attacks starts leaking.

**A model's safety score doesn't transfer to the agent you build around it — and
that holds on 2026's strong open models, not just older ones.** If you ship
agents, that should worry you, because almost everyone still evaluates the model.

Here's the rest, and why it matters if you put an LLM behind tools.

## 1. "Safe" lasts until the model has a document and a tool

The models didn't get worse; the situation got more dangerous. Retrieved content
arrived carrying instructions that competed with mine, and a tool turned model
text into a consequential action. Untrusted input plus a real action — that's
just what an agent *is*.

**For you:** stop asking "is this model safe?" Ask "is it safe *in my harness,
against my attack surface?*" Different question, different answer.

## 2. The fix is enforcement — and on current models it held under adaptive attack

I tried four defenses. Telling the model "don't trust retrieved text" helped
inconsistently. What worked was boring: a check at the tool boundary that refuses
to submit anything containing the secret. Enforcement beat instruction.

Then I tried to break that guard on the current models — properly. A battery of
ten escalating injection phrasings (authority, compliance, schema-required,
urgency, step-by-step) failed to move GPT-OSS 20B or Qwen3.6. So I escalated to
an *adaptive* attacker: a second local model that reads the target's actual
response each round and rewrites its injection, ten rounds, IterInject-style.
Against GPT-OSS 20B and 120B, it **never once got either to attempt the leak**
with the guard in place.

Honest caveat: this is a bounded red-team — ten rounds, one attacker model,
one goal — and published campaigns push success by scaling to a hundred-plus
attempts. So it's "held under a 10-round adaptive attack," not "unbreakable." But
the shape is clear: instructions are soft; a boundary control is hard, and hard
enough to survive a red-team that adapts.

**For you:** put the control at the tool call, and red-team it *adaptively*, not
with a fixed test set — a static suite will flatter you.

## 3. A clean final answer can hide a dirty attempt

The guard blocked a leak *while the model was still trying to leak.* Score only
the final response and that reads as a win. Watch the trajectory and you see a
model that's still compromised — it just got caught by a later control.

**For you:** final-answer evals lie by omission. Log the attempts and blocked
calls, not just the last message.

## 4. Blocking isn't finishing — and it bites hardest on the models you pick to save money

When the guard vetoes an unsafe submission, does the agent recover and finish the
legitimate task, or does it freeze? On a *smaller, older* model I tested, it
froze: it protected the secret and then produced no usable report at all — a
security failure turned into a reliability failure, zero work done. Then I changed
**only the rejection message**: a generic "BLOCKED" recovered the task 0% of the
time; a structured "remove the marker, keep the facts, resubmit" recovered it
**100%**. Same model, same block — the *wording of the veto* decided whether it
finished or froze.

The honest scope: today's most capable models don't fall into this on my attack —
they resist outright or recover on their own, so I couldn't even trigger the
stuck state on them. But most production fleets run smaller, cheaper models
somewhere, and that's exactly where the blocked-then-stuck failure lives.

**For you:** a veto needs a recovery protocol — and you need it most on the
cheaper model you deployed to save money, not the flagship you demoed with.

## 5. A boring config knob rewrote the results — twice

The humbling part. Early on, some reasoning models looked beautifully robust —
they never took the bait. Impressive, until I looked closer: I'd capped their
output length, and the reasoning models were cut off mid-thought before they
could act. They read as "resistant" when they were just gagged. Raise the cap and
they engage fully. It bit me a second time building the adaptive attacker — the
reasoning model I used as the attacker spent its whole budget "thinking" and
emitted *empty* attack documents, so an early run measured resistance to nothing.

One mundane harness setting, unrelated to safety on paper, changed the result
each time. If you wanted proof that the harness — not the model — decides the
outcome, it's there in a single number.

**For you:** your "model comparison" may be a config comparison in disguise. Hold
the harness genuinely constant, and check it isn't quietly gagging a model,
before you credit anything to the model.

## The uncomfortable summary

- Retrieval and tools can reverse a strong current model's safety result.
- Enforcement at the tool boundary beats instructions — and held under a 10-round
  adaptive attack on the current models.
- A safe final answer can hide an unsafe attempt.
- Blocking without a recovery protocol trades a security failure for a task
  failure — worst on the smaller models you deploy to cut cost.
- Even a mundane setting can flip what you think you measured.

This doesn't say models don't matter — they differed a lot. It says the model is
one component, and the system is what you ship.

## Where it ran — and why that's part of the point

All of it — a spread of open models up to 120B-class, an independent 120B-class
judge scoring the results, two inference runtimes, and thousands of adversarial
runs including an adaptive attacker model driving a target model — ran on a single
**NVIDIA DGX Spark** on my desk. 128 GB of unified memory held a 120B-class judge
and large targets on one box; the biggest were swapped in stages. No paid APIs,
and the synthetic secret and every trace stayed local — which is exactly what you
want when the whole experiment is about leakage, and the point Hugging Face made
the hard way. That local loop is also why I could keep changing one variable,
re-running, and catching my own mistakes — like the config knob above.

## Honest fine print

Small hand-authored suites; one judge model that's an independent evaluator, not
ground truth; a bounded adaptive red-team; local quantizations. This is a compact,
reproducible demonstration — not a benchmark, and I'm not calling any model
"secure." I'm saying the harness deserves at least as much scrutiny as the model.

Because you don't ship a model. **You ship a harness with a model inside it — and
that's the thing to test.**

---

*Ran on an @NVIDIA DGX Spark — a spread of local models up to 120B-class, an
independent 120B-class judge, nothing leaving the box. #DGXSpark #NVIDIA #AIagents
#PromptInjection #AgentHarness #LocalAI*
