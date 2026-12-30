#import "../theme.typ": *

= Speed, price or quality?
#sofar[There are three big levers: fewer bits, bigger batches and guessing ahead.][What do they add up to, and who benefits?]

== Same GPU, three times the output
#lead[The same kind of curve as in the batching chapter, for another model: 8-bit numbers (FP8) against FP4 plus guessing ahead.]
#fig(s: 86%, {
  let (w, h) = (15.5, 6.3)
  let sx = scale-fn((0, 300), w)
  let sy = scale-fn((0, 1800), h)
  axes(w, h, (0, 50, 100, 150, 200, 250, 300).map(v => (v, [#v])), ((0, [0]), (500, [500]), (1000, [1,000]), (1500, [1,500])), sx, sy, xlabel: [*tokens per second for each user*], ylabel: [*tokens per second from each GPU*])
  let curve(ps, c, side) = {
    draw.line(..ps.map(((n, x, y)) => (sx(x), sy(y))), stroke: 3pt + c)
    for (n, x, y) in ps {
      draw.circle((sx(x), sy(y)), radius: 0.4, fill: c, stroke: 1pt + white)
      draw.content((sx(x), sy(y)), text(size: 0.5em, fill: white, strong[#n]))
    }
  }
  curve(((4, 170.4, 160), (8, 137.6, 258), (16, 98.7, 373), (32, 70.4, 534), (64, 48.1, 733), (128, 31.1, 950), (256, 19.1, 1172)), blue, 0)
  curve(((4, 274.1, 499), (8, 193.6, 690), (16, 135.2, 981), (32, 90.1, 1320), (64, 57.3, 1702)), accent, 0)
  lbl((sx(205), sy(860)), [*4-bit weights (FP4) \ + speculative decoding*], anchor: "west", size: 0.75em)
  lbl((sx(180), sy(200)), [*8-bit weights (FP8)*], anchor: "west", size: 0.75em)
  arr((sx(98.7), sy(480)), (sx(98.7), sy(1130)), c: muted); lbl((sx(102), sy(640)), [3.3x], anchor: "west", size: 0.75em)
  draw.circle((w + 1.2, 1.2), radius: 0.33, fill: muted, stroke: none); draw.content((w + 1.2, 1.2), text(size: 0.5em, fill: white, strong[32]))
  lbl((w + 1.7, 1.2), [batch: users \ at once], anchor: "west", size: 0.65em)
})
#key[Batching moves along a curve. Better engineering moves the curve.]
#src[Measured: Qwen3.5-397B (February 2026), 8,000 tokens in, 1,000 out. FP8 needs 4 B200s, FP4 fits on 2. InferenceX, September and October 2026 @semianalysis_inferencex_2026]
#speaker-note[At about 100 tokens per second for each user: 373 against 1,235 tokens per second and GPU, read between the points. Quality: NVIDIA measured GPQA 87.1 percent for both FP8 and FP4. Newer and smaller models are faster: DeepSeek-V4.1-Flash still gives 119 tokens per second to each of 256 agents on four B200s (InferenceX, December 2026, with speculative decoding). Providers sell this trade-off: batch prices are half, fast modes cost more.]

== What does each technique change for the user?
#lead[All techniques for running a model, from the user's point of view.]
#fig({
  let rows = (
    ([Bigger batches], ([later], -1), ([slower], -1), ([cheaper], 1), none),
    ([Prefix caching], ([sooner], 1), none, ([cheaper], 1), none),
    ([Speculative decoding], none, ([faster], 1), none, none),
    ([Separate prefill servers], ([can be later], -1), ([faster], 1), none, none),
    ([FP4 instead of FP8], ([sooner], 1), ([faster], 1), ([cheaper], 1), ([slightly worse], -1)),
  )
  let heads = (([First token], [how long until it starts?]), ([Speed], [tokens/s for one user]), ([Price], [per token]), ([Quality], [of the answer]))
  let cx(j) = 9.6 + j * 4.8
  for (j, (a, b)) in heads.enumerate() { lbl((cx(j), 1.9), strong(a), size: 0.85em); lbl((cx(j), 1.2), b, size: 0.6em, fill: muted) }
  for (i, (name, ..vs)) in rows.enumerate() {
    let y = -i * 1.3
    lbl((6.9, y), name, anchor: "east", size: 0.8em)
    for (j, v) in vs.enumerate() { if v == none { bx((cx(j), y), 4.6, 1.1, [], c: luma(225)) } else { bx((cx(j), y), 4.6, 1.1, strong(v.at(0)), c: if v.at(1) > 0 { blue } else { accent }, solid: v.at(1) > 0, size: 0.72em) } }
  }
})
#key[Only fewer bits change the answers, and only slightly. Bigger batches trade your speed for a lower price.]
#src[Own summary. Empty: no clear effect, or it depends on the load. FP4: on chips that multiply in 4 bits.]

== Your own GPU, or an API?
#lead[Many users at once make a GPU pay off. What does this mean if you are only one?]
#fig({
  let s = 0.72
  let cs = (blue, green, violet, accent, dark, blue.lighten(35%), green.lighten(35%), violet.lighten(35%))
  for (y, t, f) in ((3, [*your own GPU*], i => if i in (9, 10, 14) { blue } else { luma(232) }), (0.6, [*a provider's GPU*], i => cs.at(calc.rem(i * 3 + calc.quo(i, 8), 8)))) {
    lbl((-0.5, y), t, anchor: "east", size: 0.8em)
    for i in range(24) { draw.rect((i * s, y - 0.55), (i * s + s * 0.88, y + 0.55), fill: f(i), stroke: none) }
  }
  lbl((0, 1.75), [0:00], anchor: "west", size: 0.6em, fill: muted); lbl((24 * s, 1.75), [24:00], anchor: "east", size: 0.6em, fill: muted)
  lbl((24 * s + 0.4, 3), [3 hours \ of work], anchor: "west", size: 0.7em); lbl((24 * s + 0.4, 0.6), [24 hours, \ many users], anchor: "west", size: 0.7em)
  lbl((0, -1.2), [*Run it yourself anyway* if the data must not leave, if there is no internet, \ if you can keep the GPU busy, or if nobody else may switch it off.], anchor: "north-west", size: 0.8em)
})
#key[A GPU costs the same whether it works or waits.]
#src[Invented usage. Each square is one hour, each colour one user.]
