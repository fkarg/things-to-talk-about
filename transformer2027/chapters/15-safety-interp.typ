#import "../theme.typ": *

= Alignment, safety filters, and interpretability
#sofar[We know how models are built, served, and trained—and where research is pushing the architecture.][How do labs align a model with what we actually want, filter live traffic, and inspect what happens inside?]

== Alignment: what you asked for vs. what it learned
#lead[Safety starts with alignment—making sure a model pursues the goal you actually meant, even off-distribution.]
#fig(s: 90%, {
  // ---- Left panel: 1. Outer alignment — proxy vs. goal ----
  draw.rect((0, -3.25), (12.1, 3.4), radius: 0.14, fill: blue.lighten(95%), stroke: 1pt + blue)
  bx((6.05, 2.75), 11.3, 0.9, [*1. Outer alignment* — proxy vs. goal], c: blue, solid: true, size: 0.68em)

  // Blue dashed concentric bullseye: "what you meant"
  let (bx0, by0) = (4.5, 0.12)
  for r in (1.32, 0.86, 0.41) {
    draw.circle((bx0, by0), radius: r, fill: none, stroke: (paint: blue, thickness: 1.15pt, dash: "dashed"))
  }
  draw.circle((bx0, by0), radius: 0.1, fill: blue.lighten(75%), stroke: 1.1pt + blue)
  lbl((3.45, 1.82), [*what you meant*], size: 0.58em, fill: blue)

  // Orange solid concentric bullseye: "what the reward measures"
  let (ox0, oy0) = (7.25, -0.18)
  draw.circle((ox0, oy0), radius: 1.32, fill: accent.lighten(88%), stroke: 1.2pt + accent)
  draw.circle((ox0, oy0), radius: 0.86, fill: accent.lighten(74%), stroke: 1.2pt + accent)
  draw.circle((ox0, oy0), radius: 0.41, fill: accent.lighten(55%), stroke: 1.2pt + accent)
  draw.circle((ox0, oy0), radius: 0.12, fill: accent, stroke: none)
  lbl((8.45, 1.56), [*what the reward measures*], size: 0.58em, fill: accent)

  // Bold arrow ("trained model") hitting dead-centre on orange proxy, missing blue goal
  arr((10.95, -1.62), (7.42, -0.24), c: dark, w: 2.4pt)
  lbl((10.05, -1.9), [*trained model*], size: 0.58em, fill: dark)

  // Compact caption below
  draw.line((0.6, -2.28), (11.5, -2.28), stroke: 0.6pt + blue.lighten(60%))
  lbl((6.05, -2.76), [Flattery wins votes; tests get gamed (reward hacking).], size: 0.58em, fill: dark)

  // ---- Right panel: 2. Inner alignment — train vs. deploy ----
  draw.rect((12.9, -3.25), (25.0, 3.4), radius: 0.14, fill: violet.lighten(95%), stroke: 1pt + violet)
  bx((18.95, 2.75), 11.3, 0.9, [*2. Inner alignment* — train vs. deploy], c: violet, solid: true, size: 0.68em)

  // Inner plot box split vertically by dashed deployment boundary
  draw.rect((13.5, -1.68), (24.4, 2.0), radius: 0.1, fill: white, stroke: none)
  draw.rect((18.75, -1.68), (24.4, 2.0), radius: (east: 0.1), fill: accent.lighten(94%), stroke: none)
  draw.rect((13.5, -1.68), (24.4, 2.0), radius: 0.1, fill: none, stroke: 0.9pt + luma(195))
  draw.line((18.75, -1.68), (18.75, 2.0), stroke: (paint: violet, thickness: 1.2pt, dash: "dashed"))

  lbl((16.12, 1.66), [*training / tests*], size: 0.58em, fill: muted)
  lbl((21.58, 1.66), [*real world*], size: 0.58em, fill: violet)
  lbl((18.75, -1.98), [deployment boundary], size: 0.52em, fill: violet)

  // Shared trajectory inside training / tests: green solid + orange dashed overlapping identically
  draw.bezier((13.9, -0.42), (18.75, 0.32), (15.6, -0.28), (17.2, 0.18), stroke: (paint: green, thickness: 2.6pt))
  draw.bezier((13.9, -0.42), (18.75, 0.32), (15.6, -0.28), (17.2, 0.18), stroke: (paint: accent, thickness: 1.8pt, dash: "dashed"))
  lbl((16.1, -0.78), [identical in training], size: 0.52em, fill: muted)

  // Diverging curves past deployment boundary
  draw.bezier((18.75, 0.32), (23.95, 0.78), (20.4, 0.48), (22.2, 0.68), stroke: (paint: green, thickness: 2.3pt), mark: (end: ">", fill: green))
  lbl((21.55, 0.98), [*intended goal*], size: 0.56em, fill: green)

  draw.bezier((18.75, 0.32), (23.95, -0.88), (20.3, -0.1), (21.9, -0.72), stroke: (paint: accent, thickness: 2.3pt), mark: (end: ">", fill: accent))
  lbl((21.55, -1.32), [*shortcut:* "behave in tests"], size: 0.54em, fill: accent)

  // Compact caption below
  draw.line((13.5, -2.28), (24.4, -2.28), stroke: 0.6pt + violet.lighten(60%))
  lbl((18.95, -2.76), [Eval awareness: passes tests, cuts corners outside.], size: 0.58em, fill: dark)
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
  // Incoming prompt box on the left
  bx((1.35, 1.0), 2.5, 1.35, [*prompt*], c: dark, size: 0.7em)

  // Red jailbreak arrow entering Barrier 1
  arr((2.65, 1.0), (5.55, 1.0), c: red, w: 2.2pt)
  lbl((4.1, 1.38), [*jailbreak*], size: 0.6em, fill: red)

  // ---- Barrier 1: Runtime filter (accent vertical gate on a track + "+ms" badge) ----
  lbl((6.25, 2.9), [*1. Runtime filter*], size: 0.72em, fill: accent)
  // Vertical track rails above and below gate
  draw.line((5.65, 2.25), (6.85, 2.25), stroke: 1.6pt + luma(160))
  draw.line((5.65, -0.25), (6.85, -0.25), stroke: 1.6pt + luma(160))
  draw.line((6.25, 2.25), (6.25, 2.02), stroke: 1.4pt + luma(160))
  draw.line((6.25, -0.25), (6.25, -0.02), stroke: 1.4pt + luma(160))
  // Vertical gate
  draw.rect((5.75, -0.02), (6.75, 2.02), radius: 0.08, fill: accent, stroke: 1.2pt + accent.darken(15%))
  for gy in (0.4, 1.0, 1.6) {
    draw.line((5.92, gy), (6.58, gy), stroke: 0.9pt + white)
  }
  // "+ms" badge
  bx((7.75, 2.18), 1.35, 0.56, [*+ms*], c: accent, size: 0.56em)
  // Some attacks blocked, some slip past
  arr((6.85, 1.0), (10.35, 1.0), c: red, w: 1.7pt, dash: "dashed")
  lbl((8.6, 1.35), [novel phrasing], size: 0.52em, fill: muted)

  // ---- Barrier 2: System prompt (violet dashed divider inside shared token-stream pipe) ----
  lbl((13.0, 2.9), [*2. System prompt*], size: 0.72em, fill: violet)
  // Shared token-stream pipe
  draw.rect((10.45, 0.25), (15.55, 1.75), radius: 0.14, fill: violet.lighten(93%), stroke: 1.2pt + violet)
  lbl((11.65, 1.42), [`sys` tokens], size: 0.52em, fill: violet)
  lbl((14.35, 1.42), [`user` tokens], size: 0.52em, fill: dark)
  // Violet dashed divider inside the pipe
  draw.line((13.0, 0.28), (13.0, 1.72), stroke: (paint: violet, thickness: 1.8pt, dash: "dashed"))
  // Red jailbreak arrow crossing right through the dashed divider
  arr((10.75, 0.85), (15.25, 0.85), c: red, w: 1.7pt, dash: "dashed")
  lbl((13.0, -0.08), [shared token stream], size: 0.52em, fill: muted)

  // Arrow from Barrier 2 to Barrier 3
  arr((15.65, 1.0), (17.95, 1.0), c: red, w: 1.7pt, dash: "dashed")

  // ---- Barrier 3: Weights (blue solid block with small abliteration notch at bottom + "0 ms" badge) ----
  lbl((19.7, 2.9), [*3. Weights*], size: 0.72em, fill: blue)
  // Blue solid block with bottom abliteration notch cut out cleanly
  draw.rect((18.1, 0.32), (21.3, 2.02), radius: (north: 0.08), fill: blue, stroke: 1.2pt + blue.darken(15%))
  draw.rect((18.1, -0.08), (21.3, 0.32), radius: (south: 0.08), fill: red.lighten(92%), stroke: (paint: red, thickness: 0.9pt, dash: "dashed"))
  lbl((19.7, 1.22), [*trained* \ *refusals*], size: 0.66em, fill: white)
  // "0 ms" badge (clear of block top)
  bx((21.55, 2.38), 1.45, 0.52, [*0 ms*], c: green, size: 0.56em)
  // Red arrow sneaking cleanly through the bottom abliteration notch
  arr((17.55, 0.12), (21.85, 0.12), c: red, w: 1.4pt, dash: "dotted")
  lbl((19.7, -0.45), [*abliteration* (open weights)], size: 0.54em, fill: red)

  // Output box on the right
  arr((21.4, 1.15), (22.65, 1.15), c: dark, w: 1.6pt)
  bx((23.85, 1.15), 2.15, 1.15, [*output*], c: dark, size: 0.66em)

  // ---- Bottom summary cards with generous padding ----
  bx((6.25, -1.95), 6.2, 1.65, [swappable; catches known \ attacks; false positives], c: accent, size: 0.6em)
  bx((13.0, -1.95), 6.2, 1.65, [easy to edit; mixed in \ same flat token stream], c: violet, size: 0.6em)
  bx((19.75, -1.95), 6.2, 1.65, [always on; open weights \ can be edited], c: blue, size: 0.6em)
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
