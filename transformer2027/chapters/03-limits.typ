#import "../theme.typ": *

= What limits a model

== Four things a chip can run out of
#fig({
  draw.rect((-0.8, 3.2), (16.8, -3.2), stroke: 1.5pt + muted, radius: 0.2)
  lbl((8, 3.8), [one NVIDIA B300], fill: muted)
  bx((2.6, 0), 5, 4.6, [*Memory* \ how much fits? \ 288 GB], c: blue, size: 0.8em)
  bx((13.4, 0), 5, 4.6, [*Compute* \ how fast? \ 4,500 trillion \ operations/s], c: green, size: 0.8em)
  arr((5.3, 0), (10.7, 0), c: accent, w: 14pt)
  lbl((7.9, 1.2), [*Bandwidth*], size: 0.8em); lbl((7.9, -1.2), [7.75 TB/s], size: 0.8em)
  bx((24, 0), 3.4, 4.6, [other GPUs], c: dark, size: 0.8em)
  arr((17, 0), (22.1, 0), c: violet, w: 4pt)
  lbl((19.5, 0.9), [*Links*], size: 0.8em); lbl((19.5, -0.9), [1.8 TB/s], size: 0.8em)
})
#key[At every step of this talk: what is the hardware waiting for?]
#src[Operations on 8-bit numbers, without the "sparsity" doubling in NVIDIA's headline figures. Links: both directions together. B200: same speed, 180 GB. #link("https://epoch.ai/data/machine-learning-hardware")[Epoch AI hardware data]]

== Prefill and decode are different jobs
#fig({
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
  arr((0, -6.4), (W, -6.4), c: muted); lbl((W, -6.9), [about 50 ms], anchor: "east", fill: muted)
  draw.rect((8, -6.75), (8.5, -7.15), fill: luma(238), stroke: none); lbl((8.7, -6.95), [idle], anchor: "west", fill: muted)
})
#key[Every pass loads all the weights. Prefill shares that between thousands of tokens.]
#src[To scale, but idealised: Qwen3.8-27B, 8-bit, one user on one B300. Only weights and their multiplications are counted. @pope_efficiently_2022, #link("https://jax-ml.github.io/scaling-book/inference/")[How To Scale Your Model]]
#speaker-note[Prefill waits for compute, decode for memory bandwidth. Reading 27 GB at 7.75 TB/s takes 3.5 ms. The compute for one token takes 0.012 ms, for 4,000 tokens 48 ms. Real GPUs reach maybe half of this.]

== Is it latency or bandwidth?
#fig({
  let W = 21
  lbl((0, 1.3), [One decode pass: 3.5 ms], anchor: "west", size: 0.85em)
  draw.rect((0, -0.6), (W, 0.6), fill: accent, stroke: none)
  draw.rect((0, -0.6), (0.05, 0.6), fill: dark, stroke: none)
  lbl((W / 2, 0), text(fill: white)[*transferring 27 GB: the bus is full the whole time*], size: 0.8em)
  arr((0.6, -1.5), (0.03, -0.7)); lbl((0.8, -1.6), [latency: waiting for the first byte, under 0.01 ms], anchor: "west", size: 0.75em)
  let row(y, ok, what, why) = {
    lbl((0, y), if ok { text(fill: green)[*✓*] } else { text(fill: accent)[*×*] }, anchor: "west", size: 1em)
    lbl((1, y), strong(what), anchor: "west", size: 0.8em)
    lbl((10.6, y), why, anchor: "west", size: 0.75em)
  }
  row(-3.3, false, [more parallel reads, prefetching], [these hide latency, and are already in use])
  row(-4.4, true, [move fewer bytes], [fewer bits per weight, mixture of experts])
  row(-5.5, true, [share each read], [more users, guessing several tokens])
  row(-6.6, true, [add more buses], [split the model over several GPUs])
})
#key[Bandwidth. The order of reads is known in advance, so latency is easy to hide.]
#src[Same example as before: Qwen3.8-27B, 8-bit, one B300. Latency is an order of magnitude, not a B300 measurement.]
#speaker-note[Latency comes back when the model is split: the GPUs have to exchange results in every layer, in many small messages. That limits how far splitting helps a single user.]

== FlashAttention: same result, less traffic
#fig({
  let s = 0.42
  let grid(x, on) = for r in range(12) { for c in range(12) {
    draw.rect((x + c * s, -r * s), (x + c * s + s * 0.88, -r * s - s * 0.88), stroke: none, fill: if on(r, c) { accent } else { luma(228) })
  } }
  lbl((0, 1.1), [*Direct:* write the whole score table], anchor: "west", size: 0.8em)
  grid(0, (r, c) => true)
  arr((5.4, -2.4), (7.6, -2.4), c: accent, w: 9pt); arr((7.6, -3.3), (5.4, -3.3), c: accent, w: 9pt)
  bx((9.3, -2.8), 3, 2.4, [GPU \ memory], c: blue, size: 0.75em)
  draw.translate((14, 0))
  lbl((0, 1.1), [*FlashAttention:* one tile at a time], anchor: "west", size: 0.8em)
  grid(0, (r, c) => calc.quo(r, 4) == 1 and calc.quo(c, 4) == 1)
  draw.rect((4 * s - 0.06, -4 * s + 0.06), (8 * s, -8 * s), stroke: 2pt + dark)
  arr((5.4, -2.8), (7.6, -2.8), c: accent, w: 1.6pt)
  bx((9.7, -2.8), 3.8, 3, [small, fast \ memory \ on the chip], c: green, size: 0.75em)
  lbl((9.7, -5.1), [keep a running sum, \ drop the tile], size: 0.65em, fill: muted)
})
#key[Not an approximation. Every score is still computed, but the table is never stored.]
#src[For 100,000 tokens the table would take 20 GB per head (16-bit). @dao_flashattention_2022, version 4: #link("https://arxiv.org/abs/2603.05451")[Zadouri et al. 2026]]
#speaker-note[It saves memory traffic, not arithmetic: twice the tokens is still four times the scores. FlashAttention-4 (March 2026) reaches up to 1,613 trillion 16-bit operations per second on a B200, 71 percent of the peak. It was needed because the B200 doubled matrix multiplication, but not the softmax and on-chip bandwidth, so those became the bottleneck. NVIDIA's own library is about as fast by now.]

== What would doubling each one buy?
#fig({
  let cols = (([Prefill], [speed]), ([Decode], [speed, one user]), ([Decode], [speed, full GPU]), ([Capacity], [users that fit]))
  let rows = (([2x compute], (2, 1, 1, 1)), ([2x bandwidth], (1, 2, 2, 1)), ([2x memory], (1, 1, 1.1, 2.1)), ([a second GPU], (2, 2, 2.1, 2.1)))
  for (j, (a, b)) in cols.enumerate() { lbl((7 + j * 5, 1.9), strong(a), size: 0.85em); lbl((7 + j * 5, 1.25), b, size: 0.65em, fill: muted) }
  for (i, (r, vs)) in rows.enumerate() {
    lbl((3.8, -i * 1.7), strong(r), anchor: "east", size: 0.85em)
    for (j, v) in vs.enumerate() {
      let c = if v >= 2 { blue } else if v > 1 { blue.lighten(45%) } else { luma(200) }
      bx((7 + j * 5, -i * 1.7), 4.7, 1.45, if v == 1 { text(fill: muted)[no change] } else [*#v;x*], c: c, solid: v >= 2, size: 0.8em)
    }
  }
})
#key[Only the resource you are waiting for makes a difference.]
#src[Upper limits, calculated: Qwen3.8-27B, 8-bit, one B300, 4,000-token prompts. Full GPU: 357 users with 10,000 tokens each. The second GPU assumes that the links keep up.]
#speaker-note[Training is mostly limited by compute, and by the links between thousands of chips.]

== Ten years of GPUs
#skippable
#fig({
  let (w, h) = (17, 7)
  let sx = scale-fn((2017, 2027), w)
  let sy = scale-fn((1, 40), h, log: true)
  axes(w, h, (2017, 2019, 2021, 2023, 2025, 2027).map(v => (v, [#v])), (1, 2, 5, 10, 20, 40).map(v => (v, [#v;x])), sx, sy, ylabel: [per GPU, compared with the V100 of 2017])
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
#src[16-bit compute, no sparsity. Fewer bits per number made compute grow faster still. #link("https://epoch.ai/data/machine-learning-hardware")[Epoch AI hardware data]]
