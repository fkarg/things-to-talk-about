#import "../theme.typ": *

= Training, RL, and reasoning models
#act("Act III · Training, agents, and the full loop")
#sofar[In all chapters up to here, the weights were simply given.][Where do they come from?]

== Four stages, four kinds of feedback
#lead[The weights start out random. Four stages of training turn them into an assistant.]
#fig({
  let col(i, t, sub, c) = { let x = i * 6.7; draw.rect((x, 3.4), (x + 6, -2.6), fill: c.lighten(90%), stroke: 1pt + c, radius: 0.15); lbl((x + 3, 4.1), strong(t), size: 0.85em); lbl((x + 3, -3.3), sub, size: 0.72em); if i < 3 { arr((x + 6.05, 0.4), (x + 6.65, 0.4), w: 2pt) } }
  col(0, [1. Base model], [guess the next token], blue); col(1, [2. Fine-tuning], [imitate good answers], green); col(2, [3. Preferences], [people pick the better one], violet); col(3, [4. Practice (RL)], [try, and get checked], accent)
  for i in range(4) { draw.rect((0.6, 2.5 - i * 0.8), (if i == 3 { 3.4 } else { 5.4 }, 2.2 - i * 0.8), fill: blue.lighten(50%), stroke: none) }
  bx((4.4, -0.05), 1.6, 0.7, [*?*], c: accent, size: 0.75em)
  bx((9.1, 2), 3.8, 1, [question], c: luma(140)); bx((10.2, 0.1), 4, 1.7, [a good answer], c: green)
  bx((14.9, 0.8), 2.4, 2.6, [A], c: luma(140), size: 1em); bx((17.9, 0.8), 2.4, 2.6, [B #text(fill: green)[*✓*]], c: green, size: 1em)
  for i in range(6) { let ok = i in (1, 5); bx((21.4 + calc.rem(i, 3) * 1.7, 1.6 - calc.quo(i, 3) * 1.8), 1.4, 1.4, if ok [*✓*] else [×], c: if ok { green } else { luma(160) }, solid: ok, size: 0.9em) }
})
#key[Each stage starts from the result of the one before.]
#src[Simplified. The order of 3 and 4 varies between labs. RL: reinforcement learning.]
#speaker-note[RLHF is also a kind of RL (Lambert 2025).]

== Stage 1: guess the next token
#lead[The model reads huge amounts of text and practises one thing.]
#fig({
  bx((3.5, -1.6), 8, 1.4, [The capital of France is ...], c: dark, size: 0.85em)
  arr((7.7, -1.6), (9.4, -1.6))
  draw.group({
    draw.translate((13, 0))
    hbars((([Paris], 62, [62%], green), ([a], 9, [9%], luma(190)), ([located], 6, [6%], luma(190)), ([not], 3, [3%], luma(190))), 62, 9, h: 0.75, gap: 0.35)
  })
  arr((17, -4.4), (17, -5.6), (3.5, -5.6), (3.5, -2.5), c: accent, w: 3pt)
  lbl((10.2, -6.3), [the real text says "Paris": change the weights slightly, so that "Paris" gets more likely])
})
#key[Guess, compare, correct. DeepSeek V4.1-Flash did this on 45 trillion tokens.]
#src[Percentages invented. DeepSeek V4.1-Flash: September 2026 @deepseekai_deepseekv41flash_2026. Where such text comes from: @penedo_fineweb_2024 @teamolmo_olmo_2025]
#speaker-note[Weights are updated once per large batch rather than after every single token. The bottlenecks here are compute and the links between thousands of chips.]

== Stage 2: from autocomplete to assistant
#lead[A base model has only learned to continue text.]
#fig({
  bx((11, 0), 12, 1.3, [What is the capital of France?], c: dark, size: 0.85em)
  arr((8, -0.8), (5, -2.3)); arr((14, -0.8), (17, -2.3))
  lbl((5, -2.9), [*Base model* continues the text], size: 0.8em)
  bx((5, -5), 9.6, 3, [What is the capital of Spain? \ What is the capital of Italy? \ What is ...], c: luma(130), size: 0.8em)
  lbl((17, -2.9), [*After fine-tuning* it answers], size: 0.8em)
  bx((17, -5), 9.6, 3, [Paris.], c: green, size: 0.95em)
})
#key[Fine-tuning: show it many good conversations.]
#src[Invented example. @ouyang_training_2022]

== Stage 3: learn what people prefer
#lead[There is no single right answer to most questions. But people can say which of two answers is better.]
#fig({
  bx((1.8, 0), 3.6, 1.5, [question], c: dark, size: 0.8em)
  arr((3.7, 0.2), (5.4, 1.5)); arr((3.7, -0.2), (5.4, -1.5))
  bx((7.5, 1.7), 4, 1.5, [answer A], c: luma(140), size: 0.8em); bx((7.5, -1.7), 4, 1.5, [answer B #text(fill: green)[*✓*]], c: green, size: 0.8em)
  arr((9.6, 1.5), (11.3, 0.3)); arr((9.6, -1.5), (11.3, -0.3))
  bx((13.6, 0), 4.4, 2, [*a person* picks \ the better one], c: accent, size: 0.75em)
  arr((15.9, 0), (18, 0), w: 2.5pt); lbl((17, -0.7), [learns], size: 0.65em)
  bx((21.2, 0), 6.2, 2.6, [*reward model* \ predicts which answer people would prefer], c: violet, size: 0.75em)
})
#key[A reward model learns human preferences from a limited set of pairwise comparisons.]
#src[RLHF: reinforcement learning from human feedback, first half. @ouyang_training_2022]

== Stage 3: then train towards that taste
#lead[The reward model can now judge as many answers as needed.]
#fig({
  bx((3.2, 0), 6.4, 2.4, [*language model*], c: accent, solid: true, size: 0.85em)
  bx((20.4, 0), 6.4, 2.4, [*reward model*], c: violet, solid: true, size: 0.85em)
  arr((6.6, 0.6), (17, 0.6), w: 2.5pt); lbl((11.8, 1.2), [writes an answer], size: 0.8em)
  arr((17, -0.6), (6.6, -0.6), c: violet, w: 2.5pt); lbl((11.8, -1.2), [score: 0.8], size: 0.8em)
  arr((20.4, -1.3), (20.4, -3.2), (3.2, -3.2), (3.2, -1.3), c: green, w: 2.5pt); lbl((11.8, -3.8), [make answers with a high score more likely], size: 0.8em)
})
#key[Training scales without humans in the loop, though quality is capped by the reward model's taste.]
#src[RLHF, second half. Invented score. @ouyang_training_2022]
#speaker-note[DPO (Rafailov 2023) skips the reward model and learns directly from the comparisons. Constitutional AI (Bai 2022) lets an AI judge by written principles instead of most human labels.]

== Stage 4: practice with automatic checks
#lead[Some answers can be checked by a program. Then the model can practise on its own.]
#fig({
  let ok = (2, 5, 11)
  bx((0, -1.2), 4, 1.6, [*task* \ fix this bug], c: dark)
  arr((2.2, -1.2), (4.3, -1.2))
  lbl((9.2, 1.7), [for example 16 attempts, tests decide], size: 0.8em)
  for i in range(16) {
    let hit = i in ok
    bx((5.4 + calc.rem(i, 8) * 1.1, 0.1 - calc.quo(i, 8) * 1.3 - 0.5), 0.95, 1.1, if hit [*✓*] else [×], c: if hit { green } else { luma(170) }, solid: hit, size: 0.8em)
  }
  arr((14, -1.2), (16.1, -1.2), c: green)
  bx((19.6, -1.2), 6.6, 2.2, [what the *3* did: more likely \ what the *13* did: less likely], c: green, size: 0.65em)
  arr((19, -2.3), (19, -4), (0, -4), (0, -2.2), c: accent, w: 3pt)
  lbl((9.5, -4.6), [next task, slightly better model])
})
#key[Automatic graders let practice scale wherever answers can be verified by code or tests.]
#src[This is reinforcement learning (RL): maths, code, tool use. @shao_deepseekmath_2024 @lambert_tulu_2024 @deepseekai_deepseekr1_2025]

== Reasoning models: thinking in the token stream
#lead[Automatic practice teaches models to write a scratchpad before answering, spending extra decode tokens on harder problems.]
#fig(s: 95%, {
  // Top row: Normal
  lbl((2.5, 2.75), [*Normal*], anchor: "east", size: 0.78em)
  bx((4.5, 2.75), 3.3, 1.15, [*prompt*], c: dark, solid: true, size: 0.72em)
  arr((6.3, 2.75), (7.1, 2.75))
  bx((8.95, 2.75), 3.3, 1.15, [*answer*], c: green, solid: true, size: 0.72em)
  lbl((11.0, 2.75), [short decode, small KV cache], anchor: "west", size: 0.66em, fill: muted)

  // Bottom row: Reasoning
  lbl((2.5, 0.55), [*Reasoning*], anchor: "east", size: 0.78em)
  bx((4.5, 0.55), 3.3, 1.15, [*prompt*], c: dark, solid: true, size: 0.72em)
  arr((6.3, 0.55), (7.1, 0.55))

  // Long segmented violet <think> ribbon
  lbl((13.9, 1.62), [`<think>` hidden scratchpad — hundreds to thousands of decode tokens `</think>`], size: 0.65em, fill: violet)
  draw.rect((7.25, -0.12), (20.55, 1.22), radius: 0.14, fill: violet.lighten(93%), stroke: (paint: violet, thickness: 1.1pt, dash: "dashed"))
  bx((8.75, 0.55), 2.55, 0.92, [try A], c: violet, size: 0.68em)
  arr((10.12, 0.55), (10.65, 0.55), c: violet, w: 1.3pt)
  bx((12.45, 0.55), 3.4, 0.92, [backtrack ×], c: violet, size: 0.68em)
  arr((14.25, 0.55), (14.78, 0.55), c: violet, w: 1.3pt)
  bx((16.38, 0.55), 3.0, 0.92, [verify ✓], c: violet, size: 0.68em)
  arr((17.98, 0.55), (18.51, 0.55), c: violet, w: 1.3pt)
  bx((19.45, 0.55), 1.65, 0.92, [...], c: violet, size: 0.68em)

  arr((20.7, 0.55), (21.5, 0.55))
  bx((23.35, 0.55), 3.3, 1.15, [*answer*], c: green, solid: true, size: 0.72em)

  // Rising shaded KV-cache ramp beneath <think> + answer
  draw.line((7.3, -1.95), (25.0, -1.95), (25.0, -0.45), close: true, fill: blue.lighten(82%), stroke: none)
  draw.line((7.3, -1.95), (25.0, -0.45), stroke: 1.8pt + blue)
  draw.line((7.3, -1.95), (25.0, -1.95), stroke: 0.9pt + blue.lighten(30%))
  lbl((24.6, -1.48), [*KV cache grows* with every token], anchor: "east", size: 0.66em, fill: blue)

  // Billing bracket spanning both <think> and answer
  draw.line((7.3, -2.22), (7.3, -2.52), (25.0, -2.52), (25.0, -2.22), stroke: 1.5pt + accent)
  draw.line((16.15, -2.52), (16.15, -2.75), stroke: 1.5pt + accent)
  lbl((16.15, -3.22), [every token loads all weights (bandwidth), grows KV cache, and bills at output rates], size: 0.7em, fill: dark)
})
#key[Extra thinking happens in the token stream, making fast decode, small KV caches, and speculative decoding even more valuable.]
#src[Test-time compute via RL-trained reasoning traces: @deepseekai_deepseekr1_2025. Chain-of-thought monitorability: @korbak_cot_2025]
#speaker-note[Unlike larger weights or looping inside the layers (chapter 4), reasoning models spend extra compute by emitting more tokens before answering. Clients usually collapse or hide the `<think>` block, while the server still decodes every token, stores it in the KV cache, and bills for it. Treat visible `<think>` traces with caution: they help with debugging and monitoring, yet models can post-hoc rationalise or omit shortcuts they actually took internally.]

== Practising costs more time than learning
#lead[Stage 4 up close: where does the time go?]
#fig({
  let w = 24
  lbl((0, 3.9), [*One round of practice for a coding agent*], anchor: "west", size: 0.85em)
  draw.rect((0, 2), (w * 0.7, 3.2), fill: accent, stroke: none); draw.rect((w * 0.7 + 0.05, 2), (w, 3.2), fill: green, stroke: none)
  lbl((w * 0.35, 2.6), text(fill: white)[*the model tries tasks: writes, runs tools, waits*], size: 0.75em)
  lbl((w * 0.85, 2.6), text(fill: white)[*update weights*], size: 0.75em)
  lbl((w * 0.7, 1.55), [over 70% of the time], anchor: "east", size: 0.72em)
  let lens = (0.12, 0.17, 0.2, 0.24, 0.27, 0.3, 0.55, 1.0)
  for (i, l) in lens.enumerate() { draw.rect((0, 0.7 - i * 0.48), (w * 0.7 * l, 0.36 - i * 0.48), fill: accent.lighten(if i == 7 { 0% } else { 45% }), stroke: none) }
  lbl((7.6, -0.6), [single attempts: three quarters finish early], anchor: "west", size: 0.72em)
  lbl((w * 0.7 + 0.3, -2.85), [everyone waits for the last one], anchor: "west", size: 0.72em)
})
#key[Running attempts and waiting for the slowest one takes over 70% of the time, far more than updating weights.]
#src[Bar lengths schematic. Measured with Qwen3-8B and 32B (April 2025) on 16 GPUs: @gao_rose_2026, sec. 2.2. Async RL: @rollflash_2025]
#speaker-note[70 percent is a lower bound: three quarters of the attempts finish within 30 percent of the batch time. That straggler bottleneck in synchronous RL batches drove the 2025–2026 shift to decoupled asynchronous rollouts (such as ROLL Flash), trading bounded weight staleness for 2–3x higher GPU utilisation. DeepSeek V4.1-Flash runs nearly all of its RL asynchronously across up to 380,000 sandboxes at once.]

== Where frontier lab compute actually goes
#lead[Because RL rollouts dominate training time, the compute budget of frontier labs has flipped in two years.]
#fig(s: 88%, {
  let qs = (
    ("1Q24", 67, 4, 29), ("2Q24", 63, 5, 32), ("3Q24", 57, 6, 38), ("4Q24", 55, 7, 39),
    ("1Q25", 53, 9, 38), ("2Q25", 50, 14, 36), ("3Q25", 40, 24, 36), ("4Q25", 32, 36, 32),
    ("1Q26", 23, 42, 34), ("2Q26", 13, 50, 37), ("3Q26", 10, 53, 37), ("4Q26E", 7, 55, 38),
  )
  let h = 6.2
  let bw = 1.35
  let step = 1.75
  for v in (0, 25, 50, 75, 100) {
    let y = v / 100 * h
    draw.line((-0.2, y), (12 * step - 0.15, y), stroke: 0.5pt + luma(220))
    lbl((-0.4, y), [#v%], anchor: "east", size: 0.6em, fill: muted)
  }
  for (i, (q, pre, post, inf)) in qs.enumerate() {
    let x = i * step
    let tot = pre + post + inf
    let y1 = pre / tot * h
    let y2 = (pre + post) / tot * h
    draw.rect((x, 0), (x + bw, y1), fill: accent, stroke: none)
    draw.rect((x, y1), (x + bw, y2), fill: blue, stroke: none)
    draw.rect((x, y2), (x + bw, h), fill: luma(175), stroke: none)
    if pre >= 10 { lbl((x + bw / 2, y1 / 2), text(fill: white, strong[#pre%]), size: 0.52em) }
    else { lbl((x + bw / 2, y1 / 2), text(fill: white, strong[#pre%]), size: 0.46em) }
    if post >= 9 { lbl((x + bw / 2, (y1 + y2) / 2), text(fill: white, strong[#post%]), size: 0.52em) }
    lbl((x + bw / 2, (y2 + h) / 2), text(fill: white, strong[#inf%]), size: 0.52em)
    lbl((x + bw / 2, -0.45), q, size: 0.55em, fill: if i == 11 { dark } else { muted })
  }
  draw.line((-0.2, 0), (12 * step - 0.15, 0), stroke: 1pt + muted)
  lbl((0, h + 0.55), [Share of combined Anthropic + OpenAI compute by workload], anchor: "west", size: 0.72em)
  let lx = 21.6
  for (i, (c, t, sub)) in ((luma(175), [Inference], [bandwidth-bound]), (blue, [Post-training / RL], [mostly bandwidth-bound]), (accent, [Pre-training], [compute-bound])).enumerate() {
    let y = 4.9 - i * 1.9
    draw.rect((lx, y + 0.25), (lx + 0.45, y - 0.2), fill: c, stroke: none)
    lbl((lx + 0.65, y + 0.05), strong(t), anchor: "west", size: 0.72em)
    lbl((lx + 0.65, y - 0.48), sub, anchor: "west", size: 0.58em, fill: muted)
  }
})
#key[Pre-training's share dropped from 67% to 7%; over 90% of frontier lab compute now runs bandwidth-bound RL and inference.]
#src[Relative shares only (total cluster compute grew sharply); one base model also feeds multiple RL releases. Anthropic + OpenAI, 1Q24--4Q26E: SemiAnalysis @semianalysis_compute_2026 via @aricake_40c3_2026 and @garicano_compute_2026.]
#speaker-note[Important caveat: these are relative shares, not absolute FLOPs. Total frontier cluster capacity grew enormously between 2024 and late 2026, so absolute pre-training compute likely still rose even as its percentage share shrank. This is also fleet-wide across all models: a single base checkpoint typically feeds multiple RL-trained releases and iterations, whereas a single fresh flagship run (such as Grok 5) can still spend much closer to a 1:1 split between pre-training and RL. Even so, in 4Q26E nearly 89% of all training compute (55 of 62 percentage points) goes into post-training and RL—tying directly back to chapter 3, since both serving inference and RL rollouts are memory-bandwidth-bound. Luis Garicano and François Chollet also note the flip side: pre-training is increasingly data-limited, pushing labs into RL—which excels on verifiable domains like code and maths, while messy, unverifiable domains remain much harder to train.]

== DeepSeek V4: many specialists, merged into one
#lead[One lab's variant: fine-tuning and practice separately for each skill, then a merge.]
#fig({
  bx((2, 0), 4, 2.6, [*base model* \ 32 trillion tokens], c: blue, size: 0.72em)
  for (i, s) in ([maths], [code], [agents], [following instructions]).enumerate() {
    let y = 3.3 - i * 2.2
    arr((4.1, y * 0.2), (5.6, y), w: 1.3pt)
    bx((8.2, y), 5, 1.4, [good examples: \ #s], c: green, size: 0.65em); arr((10.8, y), (11.8, y), w: 1.3pt); bx((14, y), 4.2, 1.4, [practice (RL)], c: accent, size: 0.7em)
    arr((16.2, y), (18.3, y * 0.2), w: 1.3pt)
  }
  bx((21.6, 0), 6.4, 2.6, [*one model* \ learns to imitate all of them], c: violet, solid: true, size: 0.75em)
})
#key[Separate specialists train on each skill before a final distillation pass merges them into one model.]
#src[Simplified from the DeepSeek V4 report (April 2026), which merges more than ten specialists @deepseekai_deepseekv4_2026. V4.1-Flash used over 40.]
#speaker-note[The last step is called distillation. Other labs do it differently. GLM-5 trains one model step by step: examples, reasoning, agents, then general preferences. At the end it learns from its own earlier versions so that it doesn't forget (arXiv 2602.15763).]

== Adapting a model yourself: LoRA
#lead[Instead of changing every weight, LoRA (low-rank adaptation) freezes the base model and trains a small add-on.]
#skippable
#fig({
  bx((1.6, 0), 3.2, 1.3, [input], c: dark, size: 0.8em)
  arr((3.3, 0.2), (5.6, 1.6)); arr((3.3, -0.2), (5.6, -2.2))
  bx((11, 1.6), 10.4, 3, [*the model* \ 27 billion weights, unchanged], c: luma(150), size: 0.85em)
  bx((11, -2.2), 10.4, 0.9, [*add-on:* 69 million weights, trained], c: accent, solid: true, size: 0.72em)
  arr((16.4, 1.6), (18.6, 0.25)); arr((16.4, -2.2), (18.6, -0.25), c: accent)
  draw.circle((19, 0), radius: 0.42, fill: white, stroke: 1.5pt + dark); lbl((19, 0), [*+*], size: 0.85em)
  arr((19.5, 0), (21.2, 0)); bx((23, 0), 3.4, 1.3, [output], c: dark, size: 0.8em)
})
#key[A small adapter handles a new style, format, or narrow task well, while broad new knowledge still needs full training.]
#src[Heights not to scale: the add-on has 0.3% of the weights. Calculated for the MLPs of Qwen3.8-27B (August 2026) with a common size, rank 16. When it is enough: @thinkingmachines_lora_2025. Idea: @hu_lora_2021, limits: @biderman_lora_2024]
#speaker-note[The add-on sits inside the layers, one small pair of matrices per large matrix. Here: 64 layers x 3 matrices x 16 x (5,120 + 17,408) = 69 million. With 4-bit weights (QLoRA, Dettmers 2023) this works on a single GPU. On small and medium datasets it matches full fine-tuning.]
