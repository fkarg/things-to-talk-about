#import "../theme.typ": *

= One GPU, many users
#sofar[In decode, one user keeps the memory bus busy, while most of the computing power waits.][Can others use the GPU at the same time?]

== Batching: one trip to memory, many tokens
#lead[Every pass loads the same weights, no matter who asked. So all users can share each load.]
#fig(s: 92%, {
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
#lead[Batches have a practical problem: some answers are long, others short.]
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
#src[Each row is a seat in the batch, each square one pass, each letter one answer. Invented lengths. @yu_orca_2022]
#speaker-note[vLLM adds paged memory for the caches, so a conversation only takes the space it really uses (Kwon et al. 2023).]

== More users: more output, until bandwidth or memory runs out
#lead[So is a bigger batch always better? The weights are shared, but the KV caches are not.]
#fig(s: 84%, {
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
#src[Upper limits, calculated for Qwen3.8-27B (August 2026): 8-bit weights, one B300, 10,000 tokens per conversation, 16-bit caches read in full. Dots: memory is full. The other 48 layers use linear attention. Only decode: reading new prompts needs compute on top.]
#speaker-note[This is the roofline model. The B300 can do 580 operations in the time it takes to load one byte. A weight needs two, a multiply and an add. So without caches, compute would become the limit at 580 / 2 = 290 users. With real caches, decode usually stays limited by bandwidth. The other 48 layers use linear attention, with a fixed 75 MB per user. That is why the cache sizes from the chapter on long conversations matter so much.]

== Batch size: everyone's speed against total output
#lead[More users means more output in total. But what does each of them notice? Measured on a real server:]
#fig(s: 84%, {
  let (w, h) = (17, 6.3)
  let sx = scale-fn((0, 110), w)
  let sy = scale-fn((0, 8000), h)
  axes(w, h, (0, 20, 40, 60, 80, 100).map(v => (v, [#v])), ((0, [0]), (2000, [2,000]), (4000, [4,000]), (6000, [6,000]), (8000, [8,000])), sx, sy, xlabel: [*tokens per second for each user*], ylabel: [*tokens per second for all users together*])
  // batch, median speed per user, output per GPU; the server has 8
  let pts = ((1, 101.6, 12.1), (2, 90.1, 21), (4, 79, 36), (8, 67.9, 63), (16, 53.8, 99), (32, 39.5, 148), (64, 31.8, 238), (128, 25.6, 384), (256, 18.6, 570), (512, 12.3, 758), (1024, 8, 908)).map(((n, v, t)) => (n, sx(v), sy(8 * t)))
  draw.line(..pts.map(((n, x, y)) => (x, y)), stroke: 3pt + blue)
  for (n, x, y) in pts {
    let big = n in (1, 32, 256, 1024)
    draw.circle((x, y), radius: if big { 0.26 } else { 0.17 }, fill: if big { accent } else { blue }, stroke: 1.5pt + white)
    if n in (2, 4, 8, 64, 128) { lbl((x + 0.25, y + 0.32), [#n], anchor: "west", size: 0.6em, fill: muted) }
  }
  let note(i, dx, dy, a, b) = { let (n, x, y) = pts.at(i); lbl((x + dx, y + dy), strong(a), anchor: "west", size: 0.75em); lbl((x + dx, y + dy - 0.62), b, anchor: "west", size: 0.65em) }
  note(10, 0.5, 0.3, [batch of 1,024], [8 tokens/s each, 7,300 in total])
  note(8, 0.5, 0.3, [batch of 256], [19 tokens/s each, 4,600 in total])
  note(5, 0.3, 1.0, [batch of 32], [40 tokens/s each, 1,200 in total])
  note(0, -0.4, 1.35, [alone], [102 tokens/s])
})
#key[256 users: about 47 times the output, but each one runs 5 times slower.]
#src[Measured: DeepSeek-V4-Pro (April 2026) on one server with 8 B200s, 8,000 tokens in, 1,000 out, one token per pass. Totals include the time for reading the prompt, so a single user gets 97 in total. InferenceX, a public benchmark, July 2026 @semianalysis_inferencex_2026]

== Separate servers for prefill and decode
#lead[Reading a long prompt keeps a GPU busy, and everyone else has to wait. So large providers split the work.]
#fig(s: 90%, {
  let cs = (blue, green, violet)
  let tick(x, y, users) = for (j, u) in users.enumerate() { draw.rect((x, y + 0.42 - j * 0.3), (x + 0.5, y + 0.42 - j * 0.3 - 0.25), fill: cs.at(u), stroke: none) }
  lbl((0, 4.3), [*One group of GPUs does both:* D's long prompt stops everyone else], anchor: "west", size: 0.82em)
  for i in range(8) { tick(i * 0.62, 3, (0, 1, 2)) }
  bx((9, 3), 7.6, 1.1, [prefill: reads D's long prompt], c: accent, solid: true, size: 0.72em)
  for i in range(16) { let x = 13 + i * 0.62; tick(x, 3, (0, 1, 2)); draw.rect((x, 2.52), (x + 0.5, 2.27), fill: accent, stroke: none) }
  lbl((0, 0.8), [*Two groups:* the answers keep flowing], anchor: "west", size: 0.82em)
  bx((9, -0.5), 7.6, 1.1, [prefill: reads D's long prompt], c: accent, solid: true, size: 0.72em)
  arr((12.9, -0.5), (14, -0.5), (14, -1.7), c: accent, w: 2.5pt); lbl((14.4, -0.8), [D's KV cache, over the network], anchor: "west", size: 0.65em)
  for i in range(37) { let x = i * 0.62; tick(x, -2.4, (0, 1, 2)); if x > 14 { draw.rect((x, -2.88), (x + 0.5, -3.13), fill: accent, stroke: none) } }
  lbl((0, -3.7), [each square: one token for user #text(fill: blue)[*A*], #text(fill: green)[*B*], #text(fill: violet)[*C*] or #text(fill: accent)[*D*]], anchor: "west", size: 0.65em)
})
#key[A long prompt no longer interrupts everybody else's answer.]
#src[Invented lengths. Measured by NVIDIA for Nemotron 3.5 Super (October 2026) on 11 Rubin GPUs (2026): 156 instead of 97 tokens/s per user, but 1.1 s instead of 0.5 s until the first token. @nvidia_nemotron35_2026, table 25. Idea: @zhong_distserve_2024]
#speaker-note[Each setup at its own best point. Throughput per GPU was 10 percent higher. vLLM's documentation still calls this experimental and says it does not raise throughput. Prefill wants compute, decode wants bandwidth, so the two groups can even be different chips.]

== Prefix caching: reuse until the first difference
#lead[Even better: don't read the same text twice. Many requests begin with the same tokens.]
#fig(s: 90%, {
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
#src[First described for the server software SGLang in 2023. @zheng_sglang_2023]
#speaker-note[The new token at position 4 changes what later tokens see, in every layer after the first. So their old keys and values would be wrong. The API compares from the start and stops at the first difference. Other ways to break the cache: reordering tools, editing old messages, switching models.]

== An agent resends everything, at every step
#lead[Agents need this most: each step sends the whole conversation again.]
#fig({
  let s = 0.5
  let n = 14
  let tri(x0, title, old, sub) = {
    lbl((x0, 1.5), title, anchor: "west", size: 0.85em)
    for r in range(n) { for c in range(r + 1) {
      draw.rect((x0 + c * s, -r * s), (x0 + c * s + s * 0.86, -r * s - s * 0.86), stroke: none, fill: if c == r { accent } else { old })
    } }
    lbl((x0 + 4.1, -0.2), sub, anchor: "north-west", size: 0.7em)
  }
  tri(1.2, [*Without prefix caching*], accent, [])
  tri(14.7, [*With prefix caching*], green.lighten(55%), [])
  for (r, t) in ((0, [step 1]), (1, [step 2]), (2, [step 3]), (13, [step 14])) { lbl((0.9, -r * s - 0.22), t, anchor: "east", size: 0.62em, fill: muted) }
  draw.rect((6, -0.1), (6.43, -0.53), fill: accent, stroke: none); lbl((6.7, -0.3), [computed, \ full price], anchor: "north-west", size: 0.65em)
  draw.rect((19.5, -0.1), (19.93, -0.53), fill: accent, stroke: none); lbl((20.2, -0.3), [new: computed], anchor: "west", size: 0.65em)
  draw.rect((19.5, -0.9), (19.93, -1.33), fill: green.lighten(55%), stroke: none); lbl((20.2, -1.1), [resent: reused, \ 1/20 of the price], anchor: "north-west", size: 0.65em)
})
#key[Twice the steps, four times the tokens. Caching makes the resent ones 20 times cheaper.]
#src[Each row is one request, each square what one step added. Price ratio: Claude Opus 5.6 (December 2026) @anthropic_pricing_2026]
#speaker-note[Quadratic, not exponential: n steps send n(n+1)/2 squares. Nothing is remembered on the model's side, so every request contains the whole conversation. A cached token is never quite free: the provider stores its keys and values, and the new tokens still have to read them.]
