#import "../theme.typ": *

= Alignment, safety filters, and interpretability
#sofar[We know how models are built, served, and trained—and where research is pushing the architecture.][How do labs align a model with what we actually want, filter live traffic, and inspect what happens inside?]

== Alignment: what you asked for vs. what it learned
#lead[Safety starts with alignment—making sure a model pursues the goal you actually meant, even off-distribution.]
#fig(s: 90%, {
  // Left panel: Outer alignment (specification)
  draw.rect((0, -3.1), (12.0, 3.4), radius: 0.14, fill: blue.lighten(93%), stroke: 1pt + blue)
  bx((6.0, 2.75), 11.2, 1.0, [*1. Outer alignment* (specification)], c: blue, solid: true, size: 0.72em)
  lbl((6.0, 1.45), [Does the training reward capture \ what humans actually want?], size: 0.68em)
  bx((6.0, -0.3), 10.6, 1.35, [*Hard because:* real-world judgment \ cannot be written as a unit test.], c: luma(140), size: 0.62em)
  bx((6.0, -2.05), 10.6, 1.35, [*Failure modes:* sycophancy (flattery \ wins votes) and reward hacking.], c: accent, size: 0.62em)

  // Right panel: Inner alignment (generalisation)
  draw.rect((12.8, -3.1), (24.8, 3.4), radius: 0.14, fill: violet.lighten(93%), stroke: 1pt + violet)
  bx((18.8, 2.75), 11.2, 1.0, [*2. Inner alignment* (generalisation)], c: violet, solid: true, size: 0.72em)
  lbl((18.8, 1.45), [Even with a good reward, did the model \ learn the *goal* or a *training shortcut*?], size: 0.68em)
  bx((18.8, -0.3), 10.6, 1.35, [*Hard because:* many internal goals \ score equally well during training.], c: luma(140), size: 0.62em)
  bx((18.8, -2.05), 10.6, 1.35, [*Failure modes:* eval awareness \ (behave in tests, cut corners outside).], c: accent, size: 0.62em)
})
#key[Alignment splits in two: writing the right objective, and making sure the model still follows it outside the test suite.]
#src[Standard framing of outer vs. inner alignment. Connects RLHF/RL (chapter 11) to sycophancy, eval awareness, and reward hacking (chapter 16).]
#speaker-note[Programmers already know outer alignment under another name: Goodhart's law ("when a measure becomes a target, it ceases to be a good measure"). Inner alignment is trickier—like a model that passes every CI test by recognising when it is inside CI, then behaves differently in production.]

== Scalable oversight and AI control
#lead[As models handle multi-hour tasks, humans can no longer check every line. Two complementary approaches try to bridge the gap.]
#fig(s: 90%, {
  // Left: Scalable oversight
  draw.rect((0, -3.25), (12.0, 3.4), radius: 0.14, fill: green.lighten(92%), stroke: 1pt + green)
  bx((6.0, 2.75), 11.2, 1.0, [*Scalable oversight* (better grading)], c: green, solid: true, size: 0.72em)
  bx((2.9, 1.0), 4.8, 1.25, [*strong model* \ writes 500-line patch], c: dark, size: 0.62em)
  arr((5.4, 1.0), (6.5, 1.0), c: green)
  bx((9.1, 1.0), 4.8, 1.25, [*AI judge / debate* \ highlights risks], c: green, size: 0.62em)
  arr((6.0, 0.3), (6.0, -0.4), c: green)
  bx((6.0, -1.75), 10.6, 2.25, [*Goal:* help a weaker human or model \ reliably grade work it couldn't write itself \ (Constitutional AI, weak-to-strong).], c: green, size: 0.6em)

  // Right: AI control
  draw.rect((12.8, -3.25), (24.8, 3.4), radius: 0.14, fill: accent.lighten(92%), stroke: 1pt + accent)
  bx((18.8, 2.75), 11.2, 1.0, [*AI control* (assume it might cheat)], c: accent, solid: true, size: 0.72em)
  bx((15.7, 1.0), 4.8, 1.25, [*untrusted agent* \ proposes action], c: accent, size: 0.62em)
  arr((18.2, 1.0), (19.3, 1.0), c: accent)
  bx((21.9, 1.0), 4.8, 1.25, [*monitor + sandbox* \ audits & blocks], c: blue, solid: true, size: 0.62em)
  arr((18.8, 0.3), (18.8, -0.4), c: accent)
  bx((18.8, -1.75), 10.6, 2.25, [*Goal:* treat frontier agents like untrusted \ code—use tripwires, audits, and sandboxes \ so even a scheming model can't do harm.], c: accent, size: 0.6em)
})
#key[Oversight tries to train better judgment; AI control designs the system so things stay safe even when judgment fails.]
#src[Schematic. Scalable oversight & Constitutional AI; AI control principles (treating internal frontier agents like insider threats) adopted by UK AISI and METR in 2026.]

== Three layers of safety: weights, prompts, and filters
#lead[In practice, labs stack safety in three places: trained into the weights, written into the system prompt, and enforced outside.]
#fig(s: 92%, {
  let col(x, title, c, desc, pro, con) = {
    bx((x, 3.2), 7.6, 1.0, strong(title), c: c, solid: true, size: 0.74em)
    draw.rect((x - 3.8, -2.8), (x + 3.8, 2.65), radius: 0.1, fill: c.lighten(90%), stroke: (paint: c, thickness: 1pt))
    lbl((x, 1.85), box(width: 7.0cm, align(center, text(size: 0.68em, desc))), size: 1em)
    draw.line((x - 3.3, 0.9), (x + 3.3, 0.9), stroke: 0.6pt + c.lighten(45%))
    lbl((x - 3.4, 0.45), box(width: 6.8cm, text(size: 0.64em)[#text(fill: green, strong[+]) #pro]), anchor: "north-west", size: 1em)
    lbl((x - 3.4, -1.05), box(width: 6.8cm, text(size: 0.64em)[#text(fill: red, strong[−]) #con]), anchor: "north-west", size: 1em)
  }
  col(4.0, [1. Trained into weights], blue, [RLHF, Constitutional AI, \ and refusal training], [Always on; zero extra latency at serving time], [Vulnerable to jailbreaks and open-weight editing])
  col(12.4, [2. System prompt], violet, [Hidden developer rules \ and instruction priority], [Easy to update without retraining the model], [Still mixed into the same flat token stream as user text])
  col(20.8, [3. Runtime filters], accent, [Input/output classifiers \ and activation probes], [Catch what weights miss; swappable at runtime], [Add latency, cost, and false refusals on edge cases])
})
#key[Each layer trades permanence and speed against how easily it can be updated or bypassed.]
#src[Schematic. RLHF: @ouyang_training_2022; runtime classifiers: @sharma_constitutional_2025.]

== Trained refusals live in a single direction
#lead[In many open-weight models, refusal training collapses to one direction in the residual stream.]
#fig({
  // Left: activation space
  draw.rect((0.2, -2.9), (10.8, 3.1), radius: 0.12, fill: luma(248), stroke: 0.8pt + luma(200))
  lbl((0.5, 2.75), [*residual stream* (one layer)], anchor: "west", size: 0.68em, fill: muted)
  // Orthogonal refusal boundary
  draw.line((7.3, -2.5), (4.1, 2.7), stroke: (paint: muted, thickness: 1pt, dash: "dashed"))
  lbl((3.9, 2.3), [answer], anchor: "east", size: 0.64em, fill: blue)
  lbl((4.5, 2.3), [refuse], anchor: "west", size: 0.64em, fill: red)
  // Harmless cluster
  for (x, y) in ((1.8, -0.4), (2.4, -1.2), (2.9, -0.2), (3.4, -1.5), (2.1, -1.8), (3.8, -0.8)) {
    draw.circle((x, y), radius: 0.16, fill: blue, stroke: 0.8pt + white)
  }
  lbl((2.6, -2.35), [harmless prompts], size: 0.64em, fill: blue)
  // Harmful cluster
  for (x, y) in ((7.6, 1.3), (8.4, 0.7), (8.9, 1.6), (8.1, 2.0), (9.3, 0.9), (7.4, 0.3)) {
    draw.circle((x, y), radius: 0.16, fill: red, stroke: 0.8pt + white)
  }
  lbl((8.5, -0.15), [harmful prompts], size: 0.64em, fill: red)
  // Refusal direction arrow
  arr((3.1, -0.75), (7.7, 1.25), c: red, w: 2.2pt)
  lbl((5.5, 0.75), [*refusal direction* $r$], size: 0.68em, fill: red)

  // Right top: add r
  draw.rect((11.8, 0.3), (24.8, 3.1), radius: 0.12, fill: red.lighten(92%), stroke: 1pt + red)
  lbl((12.2, 2.65), [*Add $r$* to a harmless prompt], anchor: "west", size: 0.74em, fill: red)
  bx((14.2, 1.3), 4.0, 1.15, ["How do I \ bake bread?"], c: blue, size: 0.62em)
  arr((16.3, 1.3), (17.3, 1.3), c: red)
  bx((18.2, 1.3), 1.6, 1.15, [*$+ r$*], c: red, solid: true, size: 0.72em)
  arr((19.1, 1.3), (20.1, 1.3), c: red)
  bx((22.3, 1.3), 4.2, 1.15, ["I cannot help \ with that."], c: red, size: 0.62em)

  // Right bottom: abliteration
  draw.rect((11.8, -2.9), (24.8, -0.1), radius: 0.12, fill: accent.lighten(90%), stroke: 1pt + accent)
  lbl((12.2, -0.55), [*Project out $r$* ("abliteration")], anchor: "west", size: 0.74em, fill: accent)
  bx((13.9, -1.85), 3.4, 1.15, [open \ weights], c: dark, size: 0.64em)
  arr((15.7, -1.85), (16.6, -1.85), c: accent)
  bx((18.5, -1.85), 3.6, 1.15, [strip $r$ from \ matrices], c: accent, solid: true, size: 0.62em)
  arr((20.4, -1.85), (21.2, -1.85), c: accent)
  bx((22.9, -1.85), 3.2, 1.15, [refusals gone, \ skills intact], c: green, size: 0.6em)
})
#key[Refusal training often concentrates into a low-dimensional direction in the residual stream, which can be removed from open weights.]
#src[Schematic. Refusal direction and ablation ("abliteration"): @arditi_refusal_2024. Sets up chapter 17 on sovereign defensive models.]
#speaker-note[A few dozen contrasting harmful and harmless prompt pairs are enough to extract the mean difference direction in residual activations. Projecting out that single direction from the weight matrices strips refusals without retraining, leaving general capabilities mostly intact.]

== Runtime filters: a cascaded guardrail pipeline
#lead[Hosted APIs don't rely on one filter—they run a cascade from cheap lookups to heavy judges, just like search.]
#fig(s: 88%, {
  let row(y, name, sub, mid, right1, right2, c, solid: true) = {
    lbl((0, y + 0.28), strong(name), anchor: "west", size: 0.72em)
    lbl((0, y - 0.32), sub, anchor: "west", size: 0.56em, fill: muted)
    bx((12.8, y), 10.4, 1.48, mid, c: c, solid: solid, size: 0.6em)
    arr((18.15, y), (19.05, y), c: c)
    lbl((19.3, y + 0.28), right1, anchor: "west", size: 0.64em, fill: c)
    lbl((19.3, y - 0.32), right2, anchor: "west", size: 0.56em, fill: muted)
  }
  row(2.55, [1. Rules & semantic match], [regex, hashes, embeddings], [*Blocklists & vector DB:* match known \ jailbreaks, prompt injections, PII / secrets], [\~1 ms], [catches known attacks], dark, solid: false)
  row(0.75, [2. Small models & probes], [encoders + linear probes], [*Fast classifiers & mid-pass probes:* score \ hidden states + obfuscated inputs], [μs -- few ms], [catches novel phrasing], green, solid: true)
  row(-1.05, [3. Streaming LLM judge], [Constitutional Classifiers], [*Dedicated judge LLM:* reads prompt + \ output stream on flagged / risky traffic], [extra tokens], [high recall, higher cost], blue, solid: true)

  bx((12.5, -3.0), 25.0, 1.65, [*Practical tradeoff:* strict filters trigger false refusals on legitimate security defenders (chapter 17), \ and classifier-triggered fallback routing can be gamed to downgrade a session.], c: accent, size: 0.62em)
})
#key[Like search, guardrails run cheap checks first and escalate suspicious traffic—at the cost of latency and false positives.]
#src[Schematic. Constitutional Classifiers: @sharma_constitutional_2025; inline cyber probes and fallback routing: @anthropic_opus56_2026.]
#speaker-note[Real production safety stacks (such as OpenAI Moderation, Anthropic Constitutional Classifiers + inline probes, Azure Prompt Shields, Bedrock Guardrails, and Lakera) layer multiple cheap filters before spending LLM-judge tokens. Embedding similarity against a continuously updated library of known jailbreak and prompt-injection templates stops copy-pasted attacks in about a millisecond; small encoder classifiers (DeBERTa/Prompt Guard) and linear activation probes catch obfuscated or novel phrasing; and streaming LLM judges inspect borderline or high-risk domains like cyber and bio. Tool-call guards also inspect outgoing arguments before the harness executes them.]

== Why looking inside is hard: superposition
#lead[Simple probes catch broad signals like refusal, but inspecting everything a model represents hits a packing problem.]
#fig({
  // Left: What you'd hope
  lbl((3.1, 3.0), [*What you'd hope*], size: 0.8em)
  lbl((3.1, 2.35), [1 neuron = 1 clean concept], size: 0.62em, fill: muted)
  for (i, (c, name)) in ((blue, [cat]), (green, [Python]), (red, [refusal])).enumerate() {
    let y = 1.15 - i * 1.35
    draw.circle((1.4, y), radius: 0.36, fill: c, stroke: none)
    arr((1.9, y), (3.1, y), c: c, w: 1.4pt)
    bx((4.5, y), 2.5, 0.85, strong(name), c: c, size: 0.68em)
  }
  lbl((3.1, -2.5), [monosemantic neurons], size: 0.64em, fill: muted)

  // Middle: Superposition
  lbl((11.8, 3.0), [*What actually happens*], size: 0.8em)
  lbl((11.8, 2.35), [overlapping directions in one space], size: 0.62em, fill: muted)
  draw.circle((11.8, -0.15), radius: 1.85, fill: luma(248), stroke: 0.8pt + luma(200))
  for (deg, c, name, dx, dy) in (
    (15, blue, [cat], 0.45, 0.1),
    (68, green, [Python], 0.15, 0.32),
    (122, red, [refusal], -0.45, 0.25),
    (172, violet, [French], -0.58, 0.05),
    (225, accent, [JSON], -0.45, -0.22),
    (285, dark, [rhyme], 0.2, -0.32),
    (330, blue.lighten(30%), [], 0, 0),
    (42, violet.lighten(30%), [], 0, 0),
    (148, accent.lighten(25%), [], 0, 0),
    (255, green.lighten(25%), [], 0, 0),
  ) {
    let r = 1.65
    let ex = 11.8 + r * calc.cos(deg * 1deg)
    let ey = -0.15 + r * calc.sin(deg * 1deg)
    arr((11.8, -0.15), (ex, ey), c: c, w: 1.5pt)
    if name != [] { lbl((ex + dx, ey + dy), name, size: 0.58em, fill: c) }
  }
  lbl((11.8, -3.1), [2,048 dims #sym.arrow.r tens of thousands \ of concepts (*polysemantic* neurons)], size: 0.6em, fill: muted)

  // Unpack arrow
  arr((15.0, -0.15), (17.2, -0.15), c: accent, w: 2pt)
  lbl((16.1, 0.35), [*unpack*], size: 0.66em, fill: accent)

  // Right: SAE / transcoder
  lbl((21.2, 3.0), [*SAE / transcoder*], size: 0.8em)
  lbl((21.2, 2.35), [wide, sparse feature dictionary], size: 0.62em, fill: muted)
  cells((18.1, 1.55), 35, 7, 0.58, i => if i == 3 { blue } else if i == 17 { green } else if i == 29 { accent } else { luma(228) })
  lbl((22.5, 1.25), [#text(fill: blue)[■] cat], anchor: "west", size: 0.64em)
  lbl((22.5, 0.1), [#text(fill: green)[■] Python], anchor: "west", size: 0.64em)
  lbl((22.5, -1.05), [#text(fill: accent)[■] rhyme], anchor: "west", size: 0.64em)
  lbl((21.2, -2.5), [few readable features fire at once], size: 0.64em, fill: muted)
})
#key[Models pack far more concepts than they have dimensions, so interpretability tools first have to untangle overlapping directions.]
#src[Schematic. Superposition: @elhage_superposition_2022.]

== Looking inside: the model plans its rhyme
#lead[Once you can read internal features, you can also edit them. Here is a model's internal state while writing a poem:]
#fig({
  lbl((0, 3.2), [He saw a carrot and had to *grab it*,], anchor: "west", size: 1em)
  lbl((12.6, 3.2), [#sym.arrow.l here, "rabbit" is already in its state], anchor: "west", size: 0.65em, fill: muted)
  let row(y, title, ws, last, c) = {
    lbl((0, y + 1.05), title, anchor: "west", size: 0.75em)
    for (i, w) in ws.enumerate() { bx((1.2 + i * 2.75, y), 2.6, 1.1, w, c: luma(150), size: 0.75em) }
    bx((1.2 + ws.len() * 2.75 + 0.3, y), 3.1, 1.1, strong(last), c: c, solid: true, size: 0.85em)
  }
  row(0.6, [*left alone*], ([His], [hunger], [was], [like], [a], [starving]), [rabbit], blue)
  row(-2.4, ["rabbit" changed to "mouse" in its internal state: *works in about half the tries*], ([His], [hunger], [was], [like], [a], [ferocious]), [mouse], accent)
})
#key[The model picks the rhyme before writing the line, and editing that internal plan steers the words that follow.]
#src[Claude Opus 4.6 (February 2026). The edit also swapped related words. Anthropic studying its own model, May 2026 @anthropic_nla_2026]
#speaker-note[The method translates an internal state into a short text, and a changed text back into a state. The descriptions are noisy and contain made-up details. The effect was first shown in 2025 on Claude 3.5 Haiku.]

== Activation steering and thought monitoring
#skippable
#lead[Internal visibility supports two practical tools: steering activations mid-pass, and monitoring what a model thinks.]
#fig({
  // Left panel: Activation steering
  draw.rect((0, -2.9), (11.8, 3.2), radius: 0.12, fill: blue.lighten(93%), stroke: 1pt + blue)
  lbl((5.9, 2.65), [*Activation steering*], size: 0.8em, fill: blue)
  bx((2.1, 1.0), 3.5, 1.4, [forward pass \ layer $L$], c: blue, size: 0.64em)
  arr((3.95, 1.0), (5.2, 1.0), c: blue)
  draw.circle((5.7, 1.0), radius: 0.45, fill: accent, stroke: none)
  lbl((5.7, 1.0), [*±*], size: 0.9em, fill: white)
  arr((6.2, 1.0), (7.5, 1.0), c: blue)
  bx((9.5, 1.0), 3.8, 1.4, [steered \ output], c: blue, solid: true, size: 0.66em)
  bx((5.7, -1.2), 6.8, 1.4, [learned feature vector \ (honesty, style, refusal)], c: accent, size: 0.62em)
  arr((5.7, -0.45), (5.7, 0.5), c: accent, w: 1.8pt)
  lbl((5.9, -2.45), [steers outputs without retraining], size: 0.64em, fill: muted)

  // Right panel: White-box & CoT monitoring
  draw.rect((12.8, -2.9), (25.0, 3.2), radius: 0.12, fill: violet.lighten(93%), stroke: 1pt + violet)
  lbl((18.9, 2.65), [*White-box & CoT monitoring*], size: 0.8em, fill: violet)
  bx((15.7, 1.45), 4.8, 1.05, [activation probes], c: violet, size: 0.64em)
  bx((15.7, -0.05), 4.8, 1.05, [`<think>` token trace], c: green, size: 0.64em)
  arr((18.2, 1.45), (19.5, 0.9), c: violet)
  arr((18.2, -0.05), (19.5, 0.5), c: green)
  bx((22.1, 0.7), 5.0, 2.35, [*monitor* \ flags deception, eval \ awareness & hacking], c: dark, size: 0.6em)
  bx((18.9, -1.85), 11.2, 1.45, [*Fragile:* penalising `<think>` during training teaches \ models to hide bad reasoning rather than stop it.], c: accent, dash: "dashed", size: 0.6em)
})
#key[Probes and `<think>` monitors give early warning, but optimising against them erodes the signal.]
#src[Schematic. Feature editing: @anthropic_nla_2026; CoT monitorability limits: @korbak_cot_2025.]

== What each safety layer catches—and misses
#skippable
#lead[How the four layers of practical agent safety compare.]
#fig(s: 88%, {
  let rows = (
    ([*Safety training*], [(weights)], [Always on, zero extra latency, broad default refusal], [Jailbreaks, prompt injection, and open-weight abliteration], blue, false),
    ([*Runtime filters*], [(& probes)], [Updatable without retraining; linear probes run in microseconds], [False refusals for defenders; adaptive bypasses and routing tricks], blue, false),
    ([*Interpretability*], [(& CoT monitors)], [Surfaces hidden plans, eval awareness, and reward hacking], [Noisy and incomplete; penalising `<think>` hides thoughts], green, false),
    ([*Sandboxing*], [(& permissions)], [Hard OS/network boundary—holds even if the model is fooled], [Limits blast radius only; cannot judge intent inside allowed tools], green, true),
  )
  lbl((11.4, 2.0), [*Strength*], size: 0.82em)
  lbl((20.6, 2.0), [*Weak spot*], size: 0.82em)
  for (i, (name, sub, good, bad, gc, solid)) in rows.enumerate() {
    let y = 0.65 - i * 1.78
    lbl((6.6, y + 0.28), name, anchor: "east", size: 0.78em)
    lbl((6.6, y - 0.35), sub, anchor: "east", size: 0.62em, fill: muted)
    bx((11.4, y), 8.8, 1.56, good, c: gc, solid: solid, size: 0.62em)
    bx((20.6, y), 8.8, 1.56, bad, c: accent, size: 0.62em)
  }
})
#key[No single layer is watertight—practical agent safety relies on defence in depth, especially hard boundaries outside the model.]
#src[Own summary, bridging into chapter 16 (limitations and failures) and chapter 17 (defensive access).]
