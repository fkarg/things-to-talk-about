#import "../theme.typ": *

= Hardware bottlenecks: memory, bandwidth, compute
#sofar[For each new token, every layer looks back at all earlier tokens and then does some computing of its own.][What does this cost, and what does the hardware wait for?]

== Four things a chip can run out of
#lead[To see what a model waits for, look at the chip it runs on.]
#fig({
  draw.rect((-0.8, 3.2), (16.8, -3.2), stroke: 1.5pt + muted, radius: 0.2)
  lbl((8, 3.8), [one GPU: NVIDIA B300 (2025)], fill: muted)
  bx((2.6, 0), 5, 4.6, [*Memory* \ how much fits? \ 288 GB], c: blue, size: 0.8em)
  bx((13.4, 0), 5, 4.6, [*Compute* \ how fast? \ 4,500 trillion \ operations/s], c: green, size: 0.8em)
  arr((5.3, 0), (10.7, 0), c: accent, w: 14pt)
  lbl((7.9, 1.2), [*Bandwidth*], size: 0.8em); lbl((7.9, -1.2), [7.75 TB/s], size: 0.8em)
  bx((24, 0), 3.4, 4.6, [other GPUs], c: dark, size: 0.8em)
  arr((17, 0), (22.1, 0), c: violet, w: 4pt)
  lbl((19.5, 0.9), [*Links*], size: 0.8em); lbl((19.5, -0.9), [1.8 TB/s], size: 0.8em)
})
#key[At every step of this talk: what is the hardware waiting for?]
#src[Operations on 8-bit numbers, without the "sparsity" doubling in NVIDIA's headline figures. Links: both directions together. B200: same speed, 180 GB. @epoch_hardware_2026]

== Prefill and decode are different jobs
#lead[A request has two phases: read the prompt, then write the answer. They wait for different things.]
#fig(s: 90%, {
  let W = 22
  let lane(y, name, segs, c) = {
    lbl((-0.4, y), name, anchor: "east", size: 0.75em)
    draw.rect((0, y - 0.5), (W, y + 0.5), fill: luma(238), stroke: none)
    for (a, b) in segs { draw.rect((a, y - 0.5), (b, y + 0.5), fill: c, stroke: none) }
  }
  let ms = W / 48.8
  lbl((0, 1.2), [*Prefill:* process the prompt, here 4,000 tokens, in one pass], anchor: "west", size: 0.85em)
  lane(0, [memory bus], ((0, 3.48 * ms),), accent)
  lane(-1.2, [compute], ((0, 48 * ms),), green)
  lbl((0, -3), [*Decode:* generate the answer, one pass per token: 27 GB at 7.75 TB/s = 3.5 ms], anchor: "west", size: 0.85em)
  lane(-4.2, [memory bus], range(14).map(i => (i * W / 14 + 0.03, (i + 1) * W / 14 - 0.03)), accent)
  lane(-5.4, [compute], range(14).map(i => (i * W / 14 + 0.03, i * W / 14 + 0.05)), green)
  arr((0, -6.4), (W, -6.4), c: muted); lbl((W, -6.9), [same 50 ms window], anchor: "east", fill: muted)
  draw.rect((8, -6.75), (8.5, -7.15), fill: luma(238), stroke: none); lbl((8.7, -6.95), [idle], anchor: "west", fill: muted)
})
#key[Every pass loads all the weights. Prefill shares that between thousands of tokens.]
#src[To scale, but idealised: Qwen3.8-27B (August 2026), 8-bit, one user on one B300. Only weights and their multiplications are counted. @pope_efficiently_2022 @scalingbook_inference_2025]
#speaker-note[Prefill is compute-bound; single-user decode is memory-bandwidth-bound. Loading 27 GB of 8-bit weights at 7.75 TB/s takes 3.48 ms, while 2 × 27B = 54B ops at 4,500 TFLOPS takes 0.012 ms per token (48 ms for 4,000 tokens). The roofline crossover—where compute catches up to weight loading—is around 290 tokens (581 ops/byte ÷ 2 ops/byte per 8-bit weight). Real GPUs reach roughly half of these peak numbers, and decode also has to read the KV cache.]

== Decode waits for bandwidth, not latency
#fig({
  let W = 21
  lbl((0, 1.3), [One decode pass: 3.5 ms], anchor: "west", size: 0.85em)
  draw.rect((0, -0.6), (W, 0.6), fill: accent, stroke: none)
  draw.rect((0, -0.6), (0.05, 0.6), fill: dark, stroke: none)
  lbl((W / 2, 0), text(fill: white)[*transferring 27 GB: the bus is full the whole time*], size: 0.8em)
  arr((0.6, -1.5), (0.03, -0.7)); lbl((0.8, -1.6), [latency: waiting for the first byte, under 0.01 ms], anchor: "west", size: 0.75em)
  lbl((0, -2.7), [*What gives more tokens per second?*], anchor: "west", size: 0.8em)
  let row(y, ok, what, why) = {
    lbl((0, y), if ok { text(fill: green)[*✓*] } else { text(fill: accent)[*×*] }, anchor: "west", size: 1em)
    lbl((1, y), strong(what), anchor: "west", size: 0.8em)
    lbl((11.4, y), why, anchor: "west", size: 0.75em)
  }
  row(-3.7, false, [more parallel reads, prefetching], [these hide latency, and are already in use])
  row(-4.7, true, [move fewer bytes], [fewer bits per weight, mixture of experts])
  row(-5.7, true, [share each read], [more users, guessing several tokens])
  row(-6.7, true, [add more buses], [split the model over several GPUs])
})
#key[With the memory bus saturated, speeding up decode means moving fewer bytes or reusing each read across more tokens.]
#src[Same example as before: Qwen3.8-27B, 8-bit, one B300. Latency is an order of magnitude, not a B300 measurement.]
#speaker-note[Weight reads follow a fixed schedule, so memory latency is easy to hide with pipelining and prefetching. Latency comes back when you shard a model across GPUs (tensor parallelism): every layer requires small all-reduce exchanges over the interconnect, which limits how far splitting speeds up a single user.]

== What would doubling each resource buy?
#lead[The same example once more: what would better hardware change?]
#fig({
  let cols = (([Prefill], [speed]), ([Decode, one user], [tokens/s]), ([Decode, full GPU], [tokens/s in total]), ([Capacity], [users that fit]))
  let rows = (([2x compute], (2, 1, 1, 1)), ([2x bandwidth], (1, 2, 2, 1)), ([2x memory], (1, 1, 1.1, 2.1)), ([a second GPU], (2, 2, 2.1, 2.1)))
  for (j, (a, b)) in cols.enumerate() { lbl((7 + j * 5, 1.9), strong(a), size: 0.68em); lbl((7 + j * 5, 1.25), b, size: 0.65em, fill: muted) }
  for (i, (r, vs)) in rows.enumerate() {
    lbl((3.8, -i * 1.7), strong(r), anchor: "east", size: 0.85em)
    for (j, v) in vs.enumerate() {
      let c = if v >= 2 { blue } else if v > 1 { blue.lighten(45%) } else { luma(200) }
      bx((7 + j * 5, -i * 1.7), 4.7, 1.45, if v == 1 { text(fill: muted)[no change] } else [*#v;x*], c: c, solid: v >= 2, size: 0.8em)
    }
  }
})
#key[Only the resource you are waiting for makes a difference.]
#src[Upper limits, calculated: Qwen3.8-27B, 8-bit, one B300, 4,000-token prompts. Full GPU: 357 users with 10,000 tokens each, caches in 16 bits. Decode only, so new prompts would need compute on top. The second GPU assumes that the links keep up.]
#speaker-note[At full GPU capacity, doubling memory fits 2.1x as many users (since the 27 GB of weights stay fixed), but total decode throughput rises only ~1.1x: the weight read is amortised further, while KV-cache reads still scale linearly with users and saturate bandwidth. Training, by contrast, is mostly bounded by compute and by interconnect links across thousands of chips.]

== Ten years of GPUs: memory bandwidth fell behind compute
#skippable
#lead[Decode waits for bandwidth. Is new hardware solving that?]
#fig(s: 86%, {
  let (w, h) = (17, 7)
  let sx = scale-fn((2017, 2027), w)
  let sy = scale-fn((1, 40), h, log: true)
  axes(w, h, (2017, 2019, 2021, 2023, 2025, 2027).map(v => (v, [#v])), (1, 2, 5, 10, 20, 40).map(v => (v, [#v;x])), sx, sy, ylabel: [per GPU, compared with the V100 of 2017 (log scale)])
  let gens = ((2017.47, [V100]), (2020.37, [A100]), (2022.72, [H100]), (2024.87, [B200]), (2025.64, [B300]), (2026.75, [Rubin]))
  let series = (((1, 2.5, 7.92, 18, 18, 32), green, [*compute* 32x]), ((1, 1.73, 3.73, 8.58, 8.64, 21.4), accent, [*bandwidth* 21x]), ((1, 2.5, 5, 11.25, 18, 18), blue, [*memory* 18x]))
  for (vs, c, name) in series {
    let ps = vs.zip(gens).map(((v, g)) => (sx(g.at(0)), sy(v)))
    draw.line(..ps, stroke: 2.5pt + c)
    for p in ps { draw.circle(p, radius: 0.16, fill: c, stroke: 1pt + white) }
  }
  for (x, n) in gens { lbl((sx(x), -1.05), n, size: 0.6em) }
  lbl((w + 0.2, sy(36)), series.at(0).at(2), anchor: "west"); lbl((w + 0.2, sy(23)), series.at(1).at(2), anchor: "west"); lbl((w + 0.2, sy(15)), series.at(2).at(2), anchor: "west")
})
#v(0.3em)
#key[Bandwidth lagged behind compute until 2025, and only now catches up a little.]
#src[16-bit compute, no sparsity. Fewer bits per number made compute grow faster still. @epoch_hardware_2026]
