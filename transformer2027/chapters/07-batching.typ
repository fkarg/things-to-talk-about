#import "../theme.typ": *

= Serving at scale: batching, caching, and multi-GPU
#sofar[In decode, one user keeps the memory bus busy, while most of the computing power waits.][Can others use the GPU at the same time?]

== Batching: one trip to memory, many tokens
#lead[Every forward pass loads the same weights, so multiple users can share each load.]
#fig(s: 84%, {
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
#key[Sharing a single load of the weights across users amortises the main decode bottleneck.]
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
#lead[Does a larger batch always keep increasing throughput?]
#fig(s: 84%, {
  let (w, h) = (15.5, 6)
  let sx = scale-fn((1, 2048), w, log: true)
  let sy = scale-fn((100, 100000), h, log: true)
  axes(w, h, (1, 4, 16, 64, 256, 1024).map(v => (v, [#v])), ((100, [100]), (1000, [1,000]), (10000, [10,000]), (100000, [100,000])), sx, sy, xlabel: [users generating at the same time (log scale)], ylabel: [tokens per second, all users together (log scale)])
  // Seconds per pass: whichever takes longer, moving bytes or computing.
  let rate(n, kv) = n / calc.max((27e9 + n * kv) / 7.75e12, n * 54e9 / 4.5e15)
  let curve(kv, top, c, dash) = {
    draw.line(..range(61).map(i => calc.pow(top, i / 60)).map(n => (sx(n), sy(rate(n, kv)))), stroke: (paint: c, thickness: 3pt, dash: dash))
    if dash == none {
      draw.line((sx(top), sy(rate(top, kv))), (sx(top), 0), stroke: (paint: c, thickness: 0.9pt, dash: "dashed"))
      draw.circle((sx(top), sy(rate(top, kv))), radius: 0.22, fill: c, stroke: 1.5pt + white)
    }
  }
  curve(0, 2048, muted, "dashed"); curve(730.9e6, 357, blue, none); curve(2621.44e6, 99, accent, none)
  lbl((w + 0.3, sy(83000)), [*no cache to load:* \ compute is the limit], anchor: "west", size: 0.7em, fill: muted)
  lbl((sx(357) + 0.4, sy(9000)), [*as it is*, a cache in 16 of 64 layers: \ 357 users fit], anchor: "west", size: 0.7em)
  lbl((sx(99) + 0.4, sy(2400)), [*with a cache in all 64 layers:* 99 users fit], anchor: "west", size: 0.7em)
  lbl((sx(1) + 0.3, sy(160)), [1 user: about 270], anchor: "west", size: 0.65em, fill: muted)
})
#key[Shared weights scale well, until per-user KV caches saturate memory capacity or bandwidth.]
#src[Upper limits, calculated for Qwen3.8-27B (August 2026): 8-bit weights, one B300, 10,000 tokens per conversation, 16-bit caches read in full. Dots: memory is full. The other 48 layers use linear attention. Only decode: reading new prompts needs compute on top.]
#speaker-note[This is the roofline model. The B300 can do 580 operations in the time it takes to load one byte. A weight needs two, a multiply and an add. Without caches, compute would become the limit at 580 / 2 = 290 users. With real caches, decode usually stays limited by bandwidth. The other 48 layers use linear attention, with a fixed 75 MB per user. That is why the cache sizes from the chapter on long conversations matter so much.]

== Separate servers for prefill and decode
#lead[Reading a long prompt ties up a GPU and stalls every ongoing answer, which is why large providers split prefill and decode onto separate pools.]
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
#fig(s: 84%, {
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
#key[Each cached key and value depends on every preceding token and its position, so one early edit invalidates everything after it.]
#src[First described for SGLang in 2023 @zheng_sglang_2023. Servers cache in fixed blocks (e.g. OpenAI: prefixes #sym.gt.eq 1,024 tokens in 128-token blocks; vLLM/SGLang: 16--64 token pages).]
#speaker-note[Two things break the cache after an early change. First, causal attention means a new token at position 4 changes what every later token attends to in all subsequent layers. Second, RoPE bakes each token's position index directly into its cached key vector—so even inserting or deleting a single token early shifts every later position and invalidates the rest of the keys. Servers also store prefixes in fixed blocks (OpenAI caches prompts of at least 1,024 tokens in 128-token increments, while vLLM and SGLang use 16–64 token pages), so a change mid-block invalidates from that block onward. The classic footgun is putting `datetime.now()` in the system prompt: one ticking timestamp near the top silently busts the entire prefix cache on every request. Reordering tool definitions, editing earlier messages, or switching models has the same effect.]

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
#speaker-note[Token volume grows quadratically—n steps resend n(n+1)/2 chunks—because the API is stateless and every turn sends the full history. Cached tokens are never completely free: the provider still stores their keys and values in memory, and new tokens still have to read them.]

== KV cache tiering: HBM, RAM, and SSD
#skippable
#lead[Prefix caches quickly outgrow GPU memory when thousands of agents pause between tool calls, so servers spill older caches down a memory hierarchy.]
#fig(s: 88%, {
  // Subtle container around the single server's HBM + Host RAM
  draw.rect((6.3, -3.15), (18.4, 0.7), radius: 0.15, stroke: (paint: muted, thickness: 0.8pt, dash: "dashed"), fill: none)
  lbl((6.5, 1.0), [one inference server], anchor: "west", size: 0.58em, fill: muted)

  // Left: follow-up request and cache-aware router
  bx((2.4, 1.25), 4.6, 1.35, [*Follow-up tool call* \ sends full history], c: green, size: 0.6em)
  arr((2.4, 0.54), (2.4, -0.18), c: dark, w: 1.6pt)
  bx((2.4, -1.2), 4.6, 1.95, [*Cache-aware router* \ pins follow-up steps \ to the warm server], c: accent, solid: true, size: 0.6em)
  arr((4.75, -1.2), (6.55, -1.2), c: accent, w: 2pt)
  lbl((5.65, -0.82), [prefix hit], size: 0.56em, fill: accent)

  // Three memory tiers (growing taller with capacity)
  bx((8.95, -1.2), 4.7, 2.5, [*GPU HBM* \ \~288 GB · \~7.75 TB/s \ #text(size: 0.9em, fill: muted)[active requests]], c: blue, size: 0.58em)
  bx((15.5, -1.2), 5.3, 3.1, [*Host RAM* \ terabytes · \~100–400 GB/s \ #text(size: 0.9em, fill: muted)[PCIe / NVLink-C2C \ warm prefixes]], c: violet, size: 0.58em)
  bx((22.4, -1.2), 5.4, 3.6, [*NVMe SSD / shared pool* \ tens of TB · \~10–50 GB/s \ #text(size: 0.9em, fill: muted)[cold agent sessions]], c: dark, size: 0.58em)

  // Evict / reload arrows between HBM and RAM
  arr((11.35, -0.7), (12.85, -0.7), c: muted, w: 1.5pt)
  lbl((12.1, -0.35), [evict], size: 0.56em, fill: muted)
  arr((12.85, -1.7), (11.35, -1.7), c: blue, w: 1.5pt)
  lbl((12.1, -2.05), [reload], size: 0.56em, fill: blue)

  // Spill / fetch arrows between RAM and NVMe
  arr((18.15, -0.7), (19.65, -0.7), c: muted, w: 1.5pt)
  lbl((18.9, -0.35), [spill], size: 0.56em, fill: muted)
  arr((19.65, -1.7), (18.15, -1.7), c: violet, w: 1.5pt)
  lbl((18.9, -2.05), [fetch], size: 0.56em, fill: violet)

  // Bottom hierarchy bar
  arr((6.6, -3.6), (25.1, -3.6), c: muted, w: 1.2pt)
  lbl((6.6, -4.02), [smaller, faster], anchor: "west", size: 0.6em, fill: muted)
  lbl((25.1, -4.02), [larger, slower], anchor: "east", size: 0.6em, fill: muted)
})
#key[Keeping warm prefixes in RAM or SSD—and routing follow-up steps back to the same server—saves recomputing long prompts.]
#src[Schematic. Used by Mooncake @qin_mooncake_2024 and LMCache @cheng_lmcache_2025 (vLLM/SGLang connector).]
#speaker-note[Between tool calls—for example while an agent waits 10 seconds for a test suite to finish—holding its KV cache in scarce GPU HBM wastes capacity needed by active requests. Instead, the server evicts idle prefixes to host RAM or NVMe SSD and reloads them on the next turn, which is still faster than recomputing prefill from scratch. Cache-aware routing (used in Mooncake, NVIDIA Dynamo, and SGLang) sends follow-up turns back to the server that already holds the warm prefix rather than scattering them across the cluster.]

== Beyond one GPU: spreading experts across chips
#skippable
#lead[Frontier mixture-of-experts models are too big for one GPU. Large clusters split the experts across dozens of chips.]
#fig(s: 80%, {
  let xs = (3.0, 9.0, 15.0, 21.0)
  let users = ([users 1–64], [users 65–128], [users 129–192], [users 193–256])
  let exps = ([Experts 1–64], [Experts 65–128], [Experts 129–192], [Experts 193–256])

  // Dashed GPU containers
  for (i, x) in xs.enumerate() {
    draw.rect((x - 2.6, -3.3), (x + 2.6, 2.3), radius: 0.15, stroke: (paint: luma(185), thickness: 0.9pt, dash: "dashed"), fill: luma(249))
    lbl((x, 2.62), strong[GPU #(i + 1)], size: 0.72em)
  }

  // Row 1: Data-parallel Attention
  for (i, x) in xs.enumerate() {
    bx((x, 1.45), 4.6, 1.3, [*Attention* \ #text(size: 0.9em, fill: muted)[#users.at(i)]], c: blue, size: 0.68em)
  }

  // Row 2: NVLink all-to-all fabric
  bx((12.0, -0.5), 23.2, 1.0, [*NVLink all-to-all fabric* — dispatch tokens to chosen experts, then return results], c: violet, solid: true, size: 0.7em)

  // Row 3: Expert-parallel MoE blocks
  for (i, x) in xs.enumerate() {
    bx((x, -2.45), 4.6, 1.3, [*#exps.at(i)* \ #text(size: 0.88em, fill: muted)[1/#emph[N] of MoE weights]], c: accent, size: 0.68em)
  }

  // Arrows: dispatch (down, accent) and combine/return (up, green)
  for x in xs {
    arr((x - 0.7, 0.77), (x - 0.7, 0.03), c: accent, w: 1.7pt)
    arr((x + 0.7, 0.03), (x + 0.7, 0.77), c: green, w: 1.7pt)
    arr((x - 0.7, -1.03), (x - 0.7, -1.77), c: accent, w: 1.7pt)
    arr((x + 0.7, -1.77), (x + 0.7, -1.03), c: green, w: 1.7pt)
  }

  // Legend & rack scale note
  arr((0.4, -3.85), (1.3, -3.85), c: accent, w: 1.7pt)
  lbl((1.5, -3.85), [dispatch (token #sym.arrow chosen expert)], anchor: "west", size: 0.62em)
  arr((9.6, -3.85), (10.5, -3.85), c: green, w: 1.7pt)
  lbl((10.7, -3.85), [combine (return to home GPU)], anchor: "west", size: 0.62em)
  lbl((23.6, -3.85), [4 of 32–64 GPUs in a rack], anchor: "east", size: 0.62em, fill: muted)
})
#key[Wide expert parallelism lets each GPU stream fewer weights and build larger batches per expert, trading memory bandwidth for fast chip-to-chip links.]
#src[Schematic of data-parallel attention + wide expert parallelism (Wide-EP), standard on NVLink rack systems (GB200/GB300 NVL72) for frontier MoEs like DeepSeek-V4.1-Flash.]
#speaker-note[Each GPU runs attention on its own batch of users (data parallel), then uses fast NVLink all-to-all communication to route each token to whichever chip holds its chosen experts. Overlapping this communication with compute—as in DeepEP—hides most of the transfer overhead. Because real workloads favour some experts over others, expert load balancers replicate popular "hot" experts across multiple GPUs so one chip does not stall the whole batch. This is why Chapter 9's 30–56 GPU racks deliver far higher throughput per chip than 4-GPU boxes.]
