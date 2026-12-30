#import "../theme.typ": *

= Inference engineering

== How big is a KV cache?
#fig({
  let rows = (
    ([GPT-3], [2020], 4718592, [4.7 MB], [472 GB]), ([DeepSeek V1 67B], [2024], 389120, [389 kB], [39 GB]), ([Llama 3.1 70B], [2024], 327680, [328 kB], [33 GB]),
    ([DeepSeek V3], [2024], 70272, [70 kB], [7 GB]), ([Qwen3-32B], [2025], 262144, [262 kB], [26 GB]), ([Qwen4-35B], [2026], 20480, [20 kB], [2 GB]), ([DeepSeek V4.1-Flash], [2026], 890, [0.9 kB], [0.09 GB]),
  )
  let w = 11
  let sx = scale-fn((500, 10000000), w, log: true)
  for v in (1000, 10000, 100000, 1000000, 10000000) { draw.line((sx(v), 0.7), (sx(v), -6 * 1.02 - 0.6), stroke: 0.5pt + luma(220)) }
  for (v, s) in ((1000, [1 kB]), (10000, [10 kB]), (100000, [100 kB]), (1000000, [1 MB]), (10000000, [10 MB])) { lbl((sx(v), -7.2), s, size: 0.6em, fill: muted) }
  lbl((w / 2, 1.3), [memory per token], size: 0.75em); lbl((15.2, 1.3), [for 100,000 tokens], size: 0.75em)
  for (i, (n, y, v, s, t)) in rows.enumerate() {
    let yy = -i * 1.02
    lbl((-2.2, yy), n, anchor: "east", size: 0.8em); lbl((-1.2, yy), y, size: 0.65em, fill: muted)
    let c = if n.text.starts-with("DeepSeek") { accent } else { blue }
    draw.line((0, yy), (w, yy), stroke: 0.5pt + luma(225))
    draw.circle((sx(v), yy), radius: 0.24, fill: c, stroke: 1pt + white)
    lbl((sx(v) + 0.45, yy), strong(s), anchor: "west", size: 0.65em)
    lbl((15.2, yy), t, size: 0.8em)
  }
})
#key[DeepSeek's cache shrank 437x in under three years.]
#src[Each grid line is 10x. V4.1-Flash: vendor figure, 4-bit, which is 4x of the 437x @deepseekai_deepseekv41flash_2026. Others calculated from their configs, 16-bit: 2 (key, value) × layers × KV heads × head size × 2 bytes. GPT-3 could only take 2,048 tokens.]
#speaker-note[DeepSeek V3 compresses keys and values (MLA), so there it is layers x (512 + 64) x 2 bytes. For Qwen4 only the 10 normal-attention layers count: 2 x 10 x 2 x 256 x 2 = 20,480.]

== Batching: one trip to memory, many tokens
#fig({
  let cs = (blue, green, violet, dark)
  let names = ([A], [B], [C], [D])
  let lane(y, title, users) = {
    lbl((0, y + 1.5), title, anchor: "west", size: 0.85em)
    for i in range(8) {
      let x = 1.4 + i * 3
      bx((x, y), 2.7, 1.1, [load weights], c: accent, solid: true, size: 0.6em)
      let us = users(i)
      for (j, u) in us.enumerate() { bx((x - 1.35 + (j + 0.5) * 2.7 / 4, y - 1.15), 0.62, 0.8, names.at(u), c: cs.at(u), solid: true, size: 0.6em) }
    }
  }
  lane(0, [*One at a time:* 8 passes, 8 tokens], i => (calc.quo(i, 2),))
  lane(-4.4, [*Batch of four:* 8 passes, 32 tokens], i => (0, 1, 2, 3))
  arr((0, -6.7), (23.8, -6.7), c: muted); lbl((23.8, -7.2), [time], anchor: "east", fill: muted)
  bx((0.36, -7.6), 0.62, 0.7, [A], c: blue, solid: true, size: 0.55em); lbl((0.9, -7.6), [one new token for user A], anchor: "west", size: 0.65em)
})
#key[Loading the weights takes nearly all the time. So share it.]
#src[Simplified: every user's own KV cache has to be loaded too, so a pass gets a bit longer with each user.]
#speaker-note[In one pass the model computes one next token for every user in the batch. The matrix multiplication simply gets four columns instead of one.]

== Continuous batching: no empty seats
#fig({
  let cs = (blue, green, violet, accent.darken(10%), dark, blue.lighten(35%), green.lighten(30%), violet.lighten(35%), accent.lighten(25%), dark.lighten(40%), blue.darken(25%), green.darken(25%))
  let abc = "ABCDEFGHIJKL"
  let s = 1.06
  let seat(y, jobs) = {
    let x = 0
    for (n, u) in jobs {
      for t in range(n) { draw.rect(((x + t) * s, y - 0.4), ((x + t + 0.93) * s, y + 0.4), stroke: if u == none { 0.7pt + luma(200) } else { none }, fill: if u == none { white } else { cs.at(u) }) }
      if u != none { lbl(((x + 0.465) * s, y), text(fill: white, strong(abc.at(u))), size: 0.65em) }
      x += n
    }
  }
  let label(y, t) = { lbl((0, y), t, anchor: "west", size: 0.8em) }
  label(1.2, [*Fixed:* the next group waits until the longest answer is done])
  seat(0.2, ((12, 0), (6, 4), (2, none))); seat(-0.7, ((4, 1), (8, none), (8, 5))); seat(-1.6, ((7, 2), (5, none), (4, 6), (4, none))); seat(-2.5, ((9, 3), (3, none), (3, 7), (5, none)))
  label(-4.1, [*Continuous:* whoever is next takes the free seat])
  seat(-5.1, ((12, 0), (8, 8))); seat(-6, ((4, 1), (6, 4), (3, 7), (7, 10))); seat(-6.9, ((7, 2), (8, 5), (5, 11))); seat(-7.8, ((9, 3), (4, 6), (7, 9)))
  lbl((21.6, -1.1), [*66%* \ used], anchor: "west", size: 0.8em); lbl((21.6, -6.4), [*100%* \ used], anchor: "west", size: 0.8em)
})
#key[Users join and leave after every single token.]
#src[Each row is a seat in the batch, each square one pass, each letter one answer. Invented lengths. @yu_orca_2022, memory for the caches is handed out in pages: @kwon_efficient_2023]

== Why providers want many users at once
#fig({
  let (w, h) = (15.5, 6)
  let sx = scale-fn((1, 2048), w, log: true)
  let sy = scale-fn((100, 100000), h, log: true)
  axes(w, h, (1, 4, 16, 64, 256, 1024).map(v => (v, [#v])), ((1000, [1,000]), (10000, [10,000]), (100000, [100,000])), sx, sy, xlabel: [users generating at the same time], ylabel: [tokens per second, all users together])
  // Seconds per pass: whichever takes longer, moving bytes or computing.
  let rate(n, kv) = n / calc.max((27e9 + n * kv) / 7.75e12, n * 54e9 / 4.5e15)
  let curve(kv, top, c, dash) = {
    draw.line(..range(61).map(i => calc.pow(top, i / 60)).map(n => (sx(n), sy(rate(n, kv)))), stroke: (paint: c, thickness: 3pt, dash: dash))
    if dash == none { draw.circle((sx(top), sy(rate(top, kv))), radius: 0.22, fill: c, stroke: 1.5pt + white) }
  }
  curve(0, 2048, muted, "dashed"); curve(730.9e6, 357, blue, none); curve(2621.44e6, 99, accent, none)
  lbl((w + 0.3, sy(83000)), [*no cache to load:* \ compute is the limit], anchor: "west", size: 0.7em, fill: muted)
  lbl((sx(357) + 0.4, sy(9000)), [*as it is*, a cache in 16 of 64 layers: \ 357 users fit], anchor: "west", size: 0.7em)
  lbl((sx(99) + 0.4, sy(2400)), [*with a cache in all 64 layers:* 99 users fit], anchor: "west", size: 0.7em)
  lbl((sx(1) + 0.3, sy(160)), [1 user: about 270], anchor: "west", size: 0.65em, fill: muted)
})
#key[All users share one load of the weights. But everyone brings their own KV cache.]
#src[Upper limits, calculated for Qwen3.8-27B: 8-bit weights, one B300, 10,000 tokens per conversation, 16-bit caches read in full. Dots: memory is full.]
#speaker-note[This is the roofline model. The B300 can do 580 operations in the time it takes to load one byte. A weight needs two, a multiply and an add. So without caches, compute would become the limit at 580 / 2 = 290 users. With real caches, decode usually stays limited by bandwidth. The other 48 layers use linear attention, with a fixed 75 MB per user. That is why the cache sizes from the start of this chapter matter so much.]

== Prefix caching: reuse until the first difference
#fig({
  let s = 0.78
  let row(y, title, n, changed, hit) = {
    lbl((0, y + 0.95), title, anchor: "west", size: 0.8em)
    for i in range(n) {
      draw.rect((i * s, y - 0.42), (i * s + s * 0.88, y + 0.42), stroke: none, fill: if i == changed { dark } else if i < hit { green.lighten(35%) } else { accent })
    }
  }
  let seg(a, b, t) = { draw.line((a * s, 2.5), (b * s - 0.1, 2.5), stroke: 1.5pt + muted); lbl(((a + b) / 2 * s, 2.95), t, size: 0.65em) }
  seg(0, 6, [system prompt]); seg(6, 12, [tools]); seg(12, 25, [conversation so far]); seg(25, 30, [new])
  row(0.9, [*First request:* compute every token's key and value], 25, none, 0)
  row(-1.6, [*Next request,* same beginning], 30, none, 25)
  row(-4.1, [*Next request,* but the system prompt contains the time], 30, 3, 3)
  arr((3.45 * s, -5.6), (3.45 * s, -4.6)); lbl((3.9 * s, -5.6), [changed: 14:02 #sym.arrow 14:03], anchor: "west", size: 0.65em)
  draw.rect((14, -5.35), (14.5, -5.85), fill: green.lighten(35%), stroke: none); lbl((14.8, -5.6), [reused], anchor: "west")
  draw.rect((18, -5.35), (18.5, -5.85), fill: accent, stroke: none); lbl((18.8, -5.6), [computed], anchor: "west")
})
#key[A key or value depends on every token before it. One early change invalidates the rest.]
#src[@zheng_sglang_2023]
#speaker-note[The new token at position 4 changes what later tokens see, in every layer after the first. So their old keys and values would be wrong. The API compares from the start and stops at the first difference. Other ways to break the cache: reordering tools, editing old messages, switching models.]

== What prefix caching is worth
#fig({
  let (w, h) = (14.5, 6.6)
  let sx(t) = t * w / 50
  let sy(v) = v / 220 * h
  for v in (0, 100, 200) { draw.line((0, sy(v)), (w, sy(v)), stroke: 0.5pt + luma(220)); lbl((-0.2, sy(v)), [#v;k], anchor: "east", size: 0.6em, fill: muted) }
  for t in range(50) {
    let (old, new) = if t == 0 { (0, 20) } else { (20 + 4 * (t - 1), 4) }
    draw.rect((sx(t), 0), (sx(t) + w / 50 * 0.85, sy(old)), fill: green.lighten(35%), stroke: none)
    draw.rect((sx(t), sy(old)), (sx(t) + w / 50 * 0.85, sy(old + new)), fill: accent, stroke: none)
  }
  for t in (1, 10, 20, 30, 40, 50) { lbl((sx(t - 0.5), -0.4), [#t], size: 0.6em, fill: muted) }
  lbl((w / 2, -1.05), [step of the agent], size: 0.65em); lbl((0, h + 0.5), [tokens sent to the model in this step], size: 0.65em, anchor: "west")
  let x = w + 1.2
  lbl((x, 5.9), [*5.9 million* tokens sent in total, \ #text(fill: accent)[*216,000*] of them new], anchor: "west", size: 0.75em)
  lbl((x, 3.7), [without caching], anchor: "west", size: 0.7em, fill: muted); lbl((x + 8, 3.7), [*\$23.60*], anchor: "east", size: 1em)
  lbl((x, 2.6), [with caching], anchor: "west", size: 0.7em, fill: muted); lbl((x + 8, 2.6), [*\$2.22*], anchor: "east", size: 1em)
})
#key[Agents resend everything at every step. Without caching they would cost 10x as much.]
#src[Example: 20,000 tokens at the start, 4,000 more per step. Input only, prices of Claude Opus 5.6: \$4 per million tokens, \$5 to store, \$0.20 to reuse. #link("https://platform.claude.com/docs/en/about-claude/pricing")[Anthropic, December 2026]]
#speaker-note[A cache hit skips prefill for that part, so the first token also comes sooner. The cache expires after 5 minutes without use, or an hour for a higher price.]

== Speculative decoding: guess, then check
#fig({
  let toks = (("the", 0.8, 0.9, 1), ("cat", 0.7, 0.7, 1), ("sat", 0.5, 0.6, 1), ("on", 0.8, 0.6, 1), ("my", 0.5, 0.1, 0), ("bed", 0.4, none, 2))
  let x(i) = 1.5 + i * 2.9
  lbl((-0.6, 1.6), [*1. Guess:* a cheap drafter writes six tokens], anchor: "west", size: 0.8em)
  for (i, (t, q, p, ok)) in toks.enumerate() { bx((x(i), 0.4), 2.6, 1, raw(t), c: dark, size: 0.8em) }
  lbl((-0.6, -1.1), [*2. Check:* one pass of the big model over all six, like a tiny prefill], anchor: "west", size: 0.8em)
  bx((8.75, -2.2), 17.1, 1, [big model: what would I have said at each position?], c: accent, solid: true, size: 0.75em)
  lbl((-0.6, -3.7), [*3. Keep* everything up to the first rejected token, fix that one, throw away the rest], anchor: "west", size: 0.8em)
  for (i, (t, q, p, ok)) in toks.enumerate() {
    if ok == 1 { bx((x(i), -4.9), 2.6, 1, raw(t), c: green, solid: true, size: 0.8em) }
    else if ok == 0 { bx((x(i), -4.9), 2.6, 1, raw("the"), c: accent, solid: true, size: 0.8em) }
    else { bx((x(i), -4.9), 2.6, 1, text(fill: muted, strike(raw(t))), c: luma(190), dash: "dashed", size: 0.8em) }
    if p != none { lbl((x(i), -6), if p >= q { [keep] } else { [keep: #calc.round(p / q * 100)%] }, size: 0.6em, fill: muted) }
  }
  lbl((18.4, 0.4), [drafter's probability $q$], anchor: "west", size: 0.65em, fill: muted)
  lbl((18.4, -2.2), [its own probability $p$], anchor: "west", size: 0.65em, fill: muted)
  lbl((18.4, -5.1), [*5 tokens, one load* \ of the big weights], anchor: "west", size: 0.75em)
  lbl((18.4, -6.3), [chance to keep: $min(1, p \/ q)$], anchor: "west", size: 0.65em, fill: muted)
})
#key[The result is exactly as random as without guessing. A bad drafter costs speed, not quality.]
#src[Invented probabilities. @leviathan_fast_2022]
#speaker-note[Checking is cheap because decode waits for memory: the weights are loaded once, and the idle compute handles six positions instead of one. A rejected token is replaced by a sample from what is left of p after subtracting q. That makes the overall distribution exactly p. If all guesses are accepted, the same pass yields one extra token. With temperature 0 it is simpler: keep a guess if it is the big model's top choice. Some variants accept more loosely, and those do change the output.]

== Who makes the guess?
#fig({
  let s = 0.62
  let rows = (
    ([Small model], [a separate, cheaper model writes ahead], "seq", dark, [Gemma, older setups]),
    ([MTP], [an extra layer, trained along with the model], "seq", blue, [Qwen4, Nemotron 3 Ultra]),
    ([EAGLE], [small add-on that reads the big model's inner state], "seq", blue, [Kimi K2.6]),
    ([DFlash], [fills in a whole block at once, by diffusion], "par", accent, [MiMo V2.5 Pro]),
    ([DSpark], [block, then a quick pass to make it consistent], "both", accent, [DeepSeek V4.1]),
    ([Copying], [repeat what followed the same words earlier], "copy", green, [code edits, SQL]),
  )
  lbl((4, 1.2), [*how it drafts*], size: 0.65em); lbl((18.6, 1.2), [*used for or by*], anchor: "west", size: 0.65em)
  for (i, (n, d, kind, c, who)) in rows.enumerate() {
    let y = -i * 1.32
    lbl((0.6, y), strong(n), anchor: "east", size: 0.75em)
    for j in range(5) {
      let x = 1.6 + j * 1.05
      draw.rect((x - 0.38, y - 0.38), (x + 0.38, y + 0.38), stroke: none, fill: if kind == "copy" { c.lighten(50%) } else if kind == "seq" { c.lighten(70% - j * 14%) } else { c })
      if kind in ("seq", "both") and j < 4 { arr((x + 0.38, y), (x + 0.68, y), w: 1pt) }
    }
    lbl((6.8, y), d, anchor: "west", size: 0.65em); lbl((18.6, y), who, anchor: "west", size: 0.62em, fill: muted)
  }
  lbl((1.2, -7.9), [#sym.arrow.r one after another #h(1em) no arrow: all at once], anchor: "west", size: 0.6em, fill: muted)
})
#key[A good drafter is fast and often right. Drafting whole blocks makes it faster.]
#src[@gloeckle_better_2024 @li_eagle3_2025 @chen_dflash_2026 @cheng_dspark_2026, copying: #link("https://arxiv.org/abs/2411.04975")[SuffixDecoding]]
#speaker-note[DSpark also estimates how likely each guess is to survive, and sends fewer of them when the server is busy. Drafts can also branch into a tree, so one pass checks several continuations. Gemma 4 ships its drafter as a separate file per model size.]

== How much faster? It depends on the load
#fig({
  let (w, h) = (10.2, 6)
  let sx = scale-fn((1, 64), w, log: true)
  let sy = scale-fn((0.8, 2.6), h)
  let panel(x0, title, series, first) = {
    let at((x, y)) = (x0 + sx(x), sy(y))
    for v in (1, 1.5, 2, 2.5) { draw.line((x0, sy(v)), (x0 + w, sy(v)), stroke: if v == 1 { 1.5pt + dark } else { 0.5pt + luma(220) }); if first { lbl((x0 - 0.2, sy(v)), [#v;x], anchor: "east", size: 0.6em, fill: muted) } }
    for v in (1, 2, 4, 8, 16, 32, 64) { lbl((x0 + sx(v), -0.45), [#v], size: 0.6em, fill: muted) }
    lbl((x0, h + 0.5), title, anchor: "west", size: 0.75em); lbl((x0 + w / 2, -1.1), [requests at the same time], size: 0.65em)
    for (vs, c) in series {
      let ps = (1, 2, 4, 8, 16, 32, 64).zip(vs).map(at)
      draw.line(..ps, stroke: 2.5pt + c); for p in ps { draw.circle(p, radius: 0.15, fill: c, stroke: 1pt + white) }
    }
  }
  panel(0, [*Dense:* Qwen3.8-27B], (((2.43, 2.05, 1.92, 1.68, 1.47, 1.24, 1.00), blue), ((2.12, 2.10, 1.95, 1.71, 1.59, 1.36, 0.99), green), ((2.16, 2.11, 1.97, 1.69, 1.54, 1.31, 0.93), accent)), true)
  panel(12.6, [*Mixture of experts:* Nemotron 3.5 Super], (((2.12, 1.91, 1.81, 1.76, 1.84, 1.96, 1.95), blue), ((1.78, 1.66, 1.53, 1.54, 1.68, 1.83, 1.71), accent)), false)
  draw.circle((0, sy(1.96)), radius: 0.19, fill: violet, stroke: 1pt + white)
  lbl((0.3, sy(1.0) - 0.35), [no guessing], anchor: "west", size: 0.6em, fill: muted)
  for (i, (c, t)) in ((blue, [EAGLE-4]), (green, [DFlash 2]), (accent, [DSpark]), (violet, [MTP])).enumerate() { draw.circle((7.2, h - 0.3 - i * 0.62), radius: 0.15, fill: c, stroke: none); lbl((7.5, h - 0.3 - i * 0.62), t, anchor: "west", size: 0.65em) }
})
#key[About twice as fast when the GPU is quiet. The methods differ less than their papers claim.]
#src[Throughput compared with no guessing, on H200s: #link("https://arxiv.org/abs/2611.27891")[DICE, November 2026], figure 3 and table 1. The two models ran on different engines.]
#speaker-note[On a busy GPU, wrong guesses take compute away from other users. That is why DSpark and vLLM shorten the draft under load. Why the mixture of experts keeps its gain is not proven by this chart, since the engine differs too. Different study, all drafters trained on the same data (arXiv 2610.24993): the gap between fastest and slowest method on one test shrinks from 4.6 to 1.5. Tokens accepted per pass: MTP 3.2, EAGLE-4 3.7 on the dense model.]

== Separate roles
#fig({
  for i in range(3) { bx((0.9, 1.6 - i * 1.6), 2.6, 1.2, [prompt], c: blue) ; arr((2.3, 1.6 - i * 1.6), (3.9, 0.6 - i * 0.6)) }
  bx((6.9, 0), 5.6, 4.6, [*Prefill servers* \ #v(0.2em) lots of compute], c: green, size: 0.85em)
  arr((9.9, 0), (14.5, 0), c: accent, w: 10pt)
  lbl((12, 1), [KV cache], size: 0.8em); lbl((12, -1.1), [over the network])
  bx((17.6, 0), 5.6, 4.6, [*Decode servers* \ #v(0.2em) lots of bandwidth, big batches], c: violet, size: 0.85em)
  for i in range(3) { arr((20.6, 0.6 - i * 0.6), (22.2, 1.6 - i * 1.6)); lbl((22.5, 1.6 - i * 1.6), [answer], anchor: "west", size: 0.75em) }
})
#v(0.5em)
#key[A long prompt no longer stalls everyone else's answers.]
#src[@zhong_distserve_2024 @qin_mooncake_2024]
#speaker-note[Lets you tune time to first token and decode speed separately. vLLM's docs call this experimental and say it does not raise throughput. The DistServe authors say nearly every production framework uses it.]

== Quantization: fewer bytes per weight
#fig({
  for (i, (bits, gb, spd)) in ((16, 70, [1.4]), (8, 35, [2.9]), (4, 17.5, [5.7])).enumerate() {
    let y = -i * 2.6
    lbl((0, y), [*#bits bits*], anchor: "west", size: 0.9em)
    cells((3.2, y + 0.3), 16, 16, 0.42, j => if j < bits { blue } else { luma(232) })
    draw.rect((11, y - 0.5), (11 + gb * 0.1, y + 0.5), fill: accent, stroke: none, radius: (east: 0.12))
    lbl((11 + gb * 0.1 + 0.3, y), [*#gb GB*], anchor: "west", size: 0.85em)
    lbl((25.5, y), [#spd tokens/s], anchor: "east", size: 0.85em)
  }
  lbl((3.2, 1.4), [one weight], anchor: "west", fill: muted)
  lbl((11, 1.4), [35B weights], anchor: "west", fill: muted)
  lbl((25.5, 1.4), [at most, 100 GB/s], anchor: "east", fill: muted)
})
#key[Half the bytes: fits in half the memory, and runs up to twice as fast.]
#src[Dense model. Real "4-bit" files are nearer 5 bits per weight. @frantar_gptq_2022 @lin_awq_2023 @nvidia_pretraining_2025]

== FP4: tiny numbers that share a scale
#fig({
  let s = 0.52
  let row(y, name, n, scale, bits, note) = {
    lbl((-0.4, y), strong(name), anchor: "east", size: 0.85em)
    for i in range(n) { draw.rect((i * s, y - 0.4), (i * s + s * 0.88, y + 0.4), fill: blue, stroke: none) }
    draw.rect((n * s + 0.15, y - 0.4), (n * s + 0.15 + 2 * s, y + 0.4), fill: accent, stroke: none)
    lbl((n * s + 0.3 + 2 * s, y), note, anchor: "west", size: 0.65em)
    lbl((19.2, y), [*#bits bits* each], anchor: "west", size: 0.75em)
  }
  row(0, [NVFP4], 16, 8, [4.5], [16 values, fine-grained scale])
  row(-1.5, [MXFP4], 32, 8, [4.25], [])
  lbl((0, -2.4), [32 values, the scale can only be a power of two], anchor: "west", size: 0.65em)
  draw.rect((11, 1.6), (11.5, 1.1), fill: blue, stroke: none); lbl((11.7, 1.35), [4-bit value], anchor: "west", size: 0.65em)
  draw.rect((15.5, 1.6), (16.5, 1.1), fill: accent, stroke: none); lbl((16.7, 1.35), [8-bit scale], anchor: "west", size: 0.65em)
  // the number line of FP4
  let u = 1.6
  lbl((0, -3.9), [All a 4-bit value can say, before scaling:], anchor: "west", size: 0.75em)
  draw.line((10.6 - 6.4 * u, -5.3), (10.6 + 6.4 * u, -5.3), stroke: 1pt + muted)
  for v in (0, 0.5, 1, 1.5, 2, 3, 4, 6) { for sg in (1, -1) {
    draw.circle((10.6 + sg * v * u, -5.3), radius: 0.17, fill: blue, stroke: none); lbl((10.6 + sg * v * u, -5.95), [#(sg * v)], size: 0.55em)
  } }
})
#key[Fifteen values are enough if every small group gets its own scale.]
#src[@nvidia_pretraining_2025, #link("https://arxiv.org/abs/2310.10537")[Microscaling formats]. DeepSeek V4's experts come in FP4, Nemotron 3 Ultra was even trained in NVFP4 (#link("https://arxiv.org/abs/2606.15007")[report]).]
#speaker-note[Both use the same 4-bit float: one sign bit, two exponent bits, one mantissa bit. Real files need more like 5 bits per weight, because sensitive layers stay in 8 or 16 bits. NVFP4 is NVIDIA's own format. MXFP4 is an open standard, also used by AMD.]

== Stored in 4 bits, or computed in 4 bits?
#fig({
  let pipe(y, name, mid, c, result) = {
    lbl((0, y + 1.25), name, anchor: "west", size: 0.75em)
    bx((1.5, y), 3, 1.2, [memory: \ 4 bits], c: blue, size: 0.62em); arr((3.1, y), (4.2, y))
    bx((5.8, y), 3, 1.2, mid, c: c, size: 0.62em)
    lbl((0, y - 1.05), result, anchor: "west", size: 0.65em)
  }
  pipe(3.4, [*int4 files* (AWQ, GPTQ)], [multiply: \ 16 bits], luma(130), [saves memory and bandwidth])
  pipe(-0.6, [*NVFP4, MXFP4*], [multiply: \ 4 bits], accent, [saves compute too])
  lbl((0, -3), [B300: *4,500* trillion FP8 operations/s, \ but *13,500* trillion in FP4], anchor: "west", size: 0.7em)
  let (x0, w, h) = (12.5, 11, 6.2)
  let base = -2.3
  let sy(v) = base + (v - 1) / 1.2 * h
  for v in (1, 1.5, 2) { draw.line((x0, sy(v)), (x0 + w, sy(v)), stroke: if v == 1 { 1.5pt + dark } else { 0.5pt + luma(220) }); lbl((x0 - 0.2, sy(v)), [#v;x], anchor: "east", size: 0.6em, fill: muted) }
  for (i, (t, a, b)) in (([1], 1.25, 1.35), ([8--16], 1.32, 1.45), ([128--256], 1.43, 1.85), ([512+], 1.35, 2.06)).enumerate() {
    let x = x0 + 0.5 + i * 2.7
    draw.rect((x, sy(1)), (x + 0.95, sy(a)), fill: luma(170), stroke: none); draw.rect((x + 1.02, sy(1)), (x + 1.97, sy(b)), fill: accent, stroke: none)
    lbl((x + 1.5, sy(b) + 0.35), [*#b;x*], size: 0.6em); lbl((x + 1, base - 0.45), t, size: 0.6em, fill: muted)
  }
  lbl((x0 + w / 2, base - 1.1), [requests at the same time], size: 0.65em)
  lbl((x0, 5.1), [Speedup from *computing* in FP4, same 4-bit weights:], anchor: "west", size: 0.7em)
  lbl((x0, 4.35), [#text(fill: accent)[■] long prompts (8,000 tokens) #std.h(0.8em) #text(fill: luma(150))[■] short (1,000)], anchor: "west", size: 0.65em)
})
#key[Pays off where compute is the limit: long prompts and full batches.]
#src[Median over 3 to 4 models on B300, measured by NVIDIA: #link("https://arxiv.org/abs/2612.32537")[December 2026], table 2. Peak rates without "sparsity", per GPU of a #link("https://www.nvidia.com/en-us/data-center/dgx-b300/")[DGX B300]]
#speaker-note[3x the peak rate gives at most 2x in practice, since softmax, memory and everything that stays in higher precision don't speed up. Against FP8, FP4 also halves the weights: more users fit, and on Nemotron 3 Ultra that gave 1.1x at 128 requests and 2.1x at 512. Quality: 0.45 points lower on average over 22 benchmarks for Beam, with only the experts in FP4. With everything in FP4, including the KV cache, a small 8B reasoning model dropped from 37 to 23 on a maths test (arXiv 2606.15682).]

== What can be combined?
#fig({
  let rows = (
    ([FP4 model], true, [2x to 3x on top of FP4], [Beam with DFlash 2, one request]),
    ([Mixture of experts], true, [1.5x to 2.1x], [Nemotron 3.5 Super, 1 to 64 requests]),
    ([Prefix caching], true, [independent], [one saves prefill, the other decode]),
    ([Separate prefill and decode], true, [+10% throughput], [and +61% speed per user, Nemotron 3.5 Super]),
    ([Copying and a trained drafter], true, [2.5x instead of 2.4x], [copying alone wins on repetitive SQL: 5.3x]),
    ([A busy server], none, [0.9x to 1.0x], [Qwen3.8-27B, 64 requests: send fewer guesses]),
    ([Big trees and a busy server], false, [0.6x: slower], [1.9x with one user]),
  )
  lbl((0, 1.4), [Speculative decoding and ...], anchor: "west", size: 0.85em)
  for (i, (n, ok, v, why)) in rows.enumerate() {
    let y = -i * 1.12
    let c = if ok == true { green } else if ok == false { accent } else { luma(150) }
    lbl((8.4, y), n, anchor: "east", size: 0.8em)
    bx((13, y), 8, 0.92, strong(v), c: c, size: 0.7em)
    lbl((17.5, y), why, anchor: "west", size: 0.62em, fill: muted)
  }
})
#key[Different bottlenecks add up. Two tricks that need the same idle compute don't.]
#src[Different models and setups, don't compare rows: #link("https://arxiv.org/abs/2611.26358")[Beam], #link("https://arxiv.org/abs/2610.38981")[Cohere], #link("https://arxiv.org/abs/2610.38095")[Nemotron 3.5], #link("https://arxiv.org/abs/2411.04975")[SuffixDecoding], #link("https://arxiv.org/abs/2611.27891")[DICE], @chen_dflash_2026]

== Fast or cheap: pick a point
#fig({
  let (w, h) = (16, 6.6)
  let sx = scale-fn((15, 400), w, log: true)
  let sy = scale-fn((130, 3000), h, log: true)
  axes(w, h, (20, 50, 100, 200, 400).map(v => (v, [#v])), ((200, [200]), (500, [500]), (1000, [1,000]), (2000, [2,000])), sx, sy, xlabel: [*speed:* tokens per second for each user], ylabel: [*throughput:* generated tokens per second and GPU])
  let series = (
    (((171.2, 161), (135.6, 252.1), (99.3, 371.4), (67.7, 517.7), (45.4, 703.2), (28.9, 901.4), (17.7, 1110)), blue, "dashed"),
    (((292.1, 268.6), (213.9, 383.7), (144.3, 539.5), (97.4, 733), (61, 932.6), (36.8, 1130.3), (21, 1303.9)), blue, none),
    (((154.3, 290.7), (123.7, 470.4), (90.8, 685.2), (63.8, 966.4), (43.2, 1313.1), (27.7, 1685.2)), accent, "dashed"),
    (((272.5, 489.6), (193.3, 719.8), (138.9, 1004.3), (94.4, 1371.5), (62.2, 1810.2), (37.4, 2214.5)), accent, none),
  )
  for (ps, c, d) in series {
    draw.line(..ps.map(((x, y)) => (sx(x), sy(y))), stroke: (paint: c, thickness: 2.5pt, dash: d))
    for (x, y) in ps { draw.circle((sx(x), sy(y)), radius: 0.15, fill: c, stroke: 1pt + white) }
  }
  draw.line((sx(100), 0), (sx(100), h), stroke: (paint: muted, dash: "dotted", thickness: 1.5pt))
  let leg(y, c, d, t, v) = { draw.line((w + 0.7, y), (w + 2, y), stroke: (paint: c, thickness: 2.5pt, dash: d)); lbl((w + 2.3, y), t, anchor: "west", size: 0.7em); lbl((w + 8.6, y), v, anchor: "east", size: 0.75em) }
  lbl((w + 8.6, h + 0.2), [at 100 tokens/s], anchor: "east", size: 0.6em, fill: muted)
  leg(h - 0.7, accent, none, [FP4 + guessing], [*1,300*]); leg(h - 1.6, accent, "dashed", [FP4], [*610*]); leg(h - 2.5, blue, none, [FP8 + guessing], [*720*]); leg(h - 3.4, blue, "dashed", [FP8], [*370*])
  lbl((w + 0.7, 1.5), [*cost:* the GPU costs the same per hour, \ so twice the throughput is half \ the price per token], anchor: "west", size: 0.62em)
  lbl((sx(17.7) + 0.1, sy(1110) - 0.75), [256 users], size: 0.6em, anchor: "west"); lbl((sx(171.2) - 0.1, sy(161) - 0.1), [4 users], size: 0.6em, anchor: "east")
})
#key[More users move you along a curve. Engineering moves the curve.]
#src[Measured: Qwen3.5-397B on B300s, SGLang, 8,000 tokens in, 1,000 out. FP8 on 4 GPUs, FP4 fits on 2. "Guessing": speculative decoding. Right: read between the points. #link("https://inferencex.semianalysis.com/")[InferenceX]]
#speaker-note[Dots from right to left: 4, 8, 16, 32, 64, 128 (and for FP8 256) users at once. From FP8 to FP4 with guessing it is 3.5x at the same speed. Quality: NVIDIA measured GPQA 87.1 percent for both FP8 and FP4, other tests within about one point. Measured between August and October 2026 with SGLang versions 0.5.14 (FP4 without guessing) to 0.5.22, so a small part of the difference is software. On 4 GPUs, FP4 gains less per GPU, about 1.3x to 1.6x. Providers sell this trade-off. Claude Opus 5.5, December 2026: batch costs half and may take up to 24 hours, fast mode costs double for up to 2.5x the tokens per second, with the same model.]

== What does each trick trade?
#fig({
  let rows = (
    ([More users per GPU], ("later", -1), ("slower", -1), ("cheaper", 1), ("same", 0)),
    ([Prefix caching], ("sooner", 1), ("same", 0), ("cheaper", 1), ("same", 0)),
    ([Speculative decoding], ("same", 0), ("faster", 1), ("depends on load", 0), ("same", 0)),
    ([Separate prefill and decode], ("steadier", 1), ("steadier", 1), ("depends on load", 0), ("same", 0)),
    ([Split over more GPUs], ("sooner", 1), ("faster", 1), ("more expensive", -1), ("same", 0)),
    ([FP4 instead of FP8], ("sooner", 1), ("faster", 1), ("cheaper", 1), ("slightly worse", -1)),
    ([Smaller model], ("sooner", 1), ("faster", 1), ("cheaper", 1), ("worse", -1)),
    ([More thinking], ("later", -1), ("same", 0), ("more expensive", -1), ("often better", 1)),
  )
  let heads = (([Latency], [first token of the answer]), ([Speed], [tokens/s for one user]), ([Cost], [per answer]), ([Quality], [of the answer]))
  let cx(j) = 9.6 + j * 4.8
  for (j, (a, b)) in heads.enumerate() { lbl((cx(j), 1.6), strong(a), size: 0.8em); lbl((cx(j), 0.95), b, size: 0.55em, fill: muted) }
  for (i, (name, ..vs)) in rows.enumerate() {
    let y = -i * 0.98 - if i > 4 { 0.35 } else { 0 }
    lbl((6.9, y), name, anchor: "east", size: 0.75em)
    for (j, (s, d)) in vs.enumerate() {
      if d == 0 { lbl((cx(j), y), s, size: 0.65em, fill: muted) } else { bx((cx(j), y), 4.6, 0.84, strong(s), c: if d > 0 { blue } else { accent }, size: 0.65em) }
    }
  }
})
#key[Only the last three change the answers.]
#src[Own summary. Blue: better, orange: worse. Cost per token follows from throughput. Cost per answer also depends on how many tokens it takes.]
#speaker-note[Speculative decoding uses idle compute. On a full GPU, wrong guesses take capacity away from other users. Splitting a model over GPUs costs extra because they wait for each other. FP4 speeds up prefill only if the chip computes in FP4. 4-bit files that are widened to 16 bits just save bandwidth.]

== Will it fit, and how fast?
#fig({
  let k = 0.7125
  lbl((0, 3.9), [*Fits?* Count all weights. A 32 GB card:], anchor: "west", size: 0.85em)
  draw.rect((0, 1.6), (32 * k, 3.1), stroke: 1.5pt + dark, fill: white)
  bx((22 * k / 2, 2.35), 22 * k - 0.1, 1.4, [weights, 35B at 5 bits: *22 GB*], c: blue, solid: true, size: 0.75em)
  bx(((22 + 1) * k, 2.35), 2 * k - 0.1, 1.4, [cache \ 2 GB], c: accent, size: 0.6em)
  lbl(((24 + 4) * k, 2.35), [free], size: 0.65em, fill: muted)
  lbl((0, -0.2), [*Fast?* Count only active weights. At 100 GB/s, at most:], anchor: "west", size: 0.85em)
  draw.translate((5, -1.7))
  hbars((([all 35B active], 4.6, [5 tokens/s], blue), ([3B active], 53.3, [53 tokens/s], accent)), 53.3, 14, h: 1, gap: 0.5)
})
#key[Total weights decide whether it fits. Active weights decide how fast it runs.]
#src[Qwen4-35B in a typical "4-bit" file, 100,000 tokens of cache. Its n-gram table takes another 13 GB or so of ordinary RAM. Speed: bandwidth divided by active weight bytes, with an empty context, so real speeds are lower.]

== Local or API?
#fig({
  let rows = (([Data must not leave the building], 0), ([No internet], 0), ([Busy around the clock], 0), ([A few questions a day], 1), ([Sudden peaks], 1), ([Needs the best model there is], 1))
  lbl((14, 1.3), [*Local*], size: 0.9em); lbl((20, 1.3), [*API*], size: 0.9em)
  for (i, (r, side)) in rows.enumerate() {
    let y = -i * 1.4
    lbl((11, y), r, anchor: "east", size: 0.85em)
    draw.line((11.6, y), (22.4, y), stroke: 0.5pt + luma(210))
    draw.circle((14 + side * 6, y), radius: 0.36, fill: if side == 0 { green } else { blue }, stroke: none)
  }
})
#key[Your own GPU is idle most of the time. A provider shares one between many.]
#src[Own rule of thumb]

== Common setups
#skippable
#table(columns: 2,
  [Setup], [Limited by],
  [One GPU], [memory capacity],
  [GPU + RAM, experts on the CPU @chen_ktransformers_2025], [RAM bandwidth],
  [Unified memory (Mac, DGX Spark)], [memory bandwidth],
  [Several GPUs], [links between them],
  [Split prefill and decode], [moving the cache],
)

== Engines
#skippable
#table(columns: 2,
  [Engine], [Typical use],
  [llama.cpp], [local, almost any hardware],
  [vLLM], [serving many users],
  [SGLang], [serving many users, shared prefixes],
)
All three support prefix reuse, quantization and several kinds of speculation.
