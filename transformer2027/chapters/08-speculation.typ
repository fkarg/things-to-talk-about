#import "../theme.typ": *

= Speculative decoding: guessing ahead
#sofar[In a batch, many users share each load of the weights. But everyone still gets only one token per pass.][Can one user get several?]

== Speculative decoding: guess, then check at once
#lead[Batching makes a pass useful for more users. Guessing makes it more useful for *one* user.]
#fig({
  let toks = ("the", "cat", "sat", "on", "my", "bed")
  let x(i) = 7.2 + i * 2.75
  let left(y, t) = lbl((5.2, y), t, anchor: "east", size: 0.8em)
  left(3.6, [a small *drafter* guesses])
  for (i, t) in toks.enumerate() { bx((x(i), 3.6), 2.5, 1.1, raw(t), c: luma(130), size: 0.8em) }
  left(1.6, [the *big model* checks])
  bx((x(2.5), 1.6), 16.25, 1.1, [one pass over all six], c: accent, solid: true, size: 0.8em)
  left(-0.4, [what counts])
  for (i, t) in toks.enumerate() {
    if i < 4 { bx((x(i), -0.4), 2.5, 1.1, raw(t), c: green, solid: true, size: 0.8em) }
    else if i == 4 { bx((x(i), -0.4), 2.5, 1.1, raw("the"), c: accent, solid: true, size: 0.8em) }
    else { bx((x(i), -0.4), 2.5, 1.1, text(fill: muted, strike(raw(t))), c: luma(190), dash: "dashed", size: 0.8em) }
  }
  lbl((x(1.5), -1.4), [4 guesses confirmed], size: 0.7em); lbl((x(4), -1.4), [corrected], size: 0.7em); lbl((x(5), -1.4), [dropped], size: 0.7em, fill: muted)
})
#key[Five tokens from one pass of the big model. A bad guess costs time, not quality.]
#src[Invented example @leviathan_fast_2022]
#speaker-note[Why the result stays the same: for every position the big model has its own probability p, the drafter had q. A guess is kept with probability min(1, p/q). A rejected one is replaced by a sample from what is left of p after subtracting q. Together that gives exactly p. At temperature 0: keep the guess if it is the big model's top choice. Some engines also offer looser checks, and those do change the output.]

== Checking 12 tokens costs little more than writing 1
#lead[Why does this pay off? Because a pass mostly waits for the weights, not for the computing.]
#fig({
  let k = 0.29
  let block(x, y, ms, c, t) = { draw.rect((x * k, y - 0.55), ((x + ms) * k - 0.04, y + 0.55), fill: c, stroke: none); if t != none { lbl(((x + ms / 2) * k, y), text(fill: white, t), size: 0.68em) } }
  let tok(x, y) = draw.rect((x * k - 0.2, y - 0.2), (x * k + 0.2, y + 0.2), fill: green, stroke: none)
  lbl((0, 4.2), [*Without guessing:* one token per pass], anchor: "west", size: 0.82em)
  for i in range(5) { block(i * 15.08, 3, 15.08, accent, [15 ms]); tok(i * 15.08 + 7.5, 2.1) }
  lbl((75.6 * k, 3), [*75 ms*], anchor: "west", size: 0.9em)
  lbl((0, 0.4), [*With guessing*], anchor: "west", size: 0.82em)
  block(0, -0.8, 1.99, dark, none); block(1.99, -0.8, 18.13, accent, [check: 18 ms])
  arr((0.3, -2.1), (0.3, -1.4)); lbl((0, -2.5), [guess 11 tokens: 2 ms], anchor: "west", size: 0.7em)
  for i in range(5) { tok(22.5 + i * 2, -0.8) }
  lbl((34 * k, -0.8), [*20 ms* for 5.2 tokens on average], anchor: "west", size: 0.9em)
  draw.rect((17.4, -2.3), (17.8, -2.7), fill: green, stroke: none); lbl((18.1, -2.5), [one finished token], anchor: "west", size: 0.7em)
})
#key[Each pass loads the weights once, no matter how many tokens it checks.]
#src[Measured: Qwen3.8-27B (August 2026), one request on an H200 (2024). Drafter: DFlash 2, explained soon. 12 = 11 guesses and the last known token. Including prompt processing: 3.3x faster. @wan_uno_2026, tables 2 and 3]
#speaker-note[The authors sell a competing drafter, DFlash 2 is one of their baselines. Eleven guesses plus the last known token make twelve.]

== The busier the GPU, the less guessing helps
#lead[That was a single request. With many users at once, the GPU has less computing power to spare.]
#fig({
  let groups = (([1 request], 15.08, 1.99, 18.13, [11 guesses], [3.3x]), ([8 requests], 16.49, 2.14, 19.84, [7 guesses], [2.6x]), ([32 requests], 18.78, 2.61, 28.18, [4 guesses], [1.7x]))
  let k = 0.155
  for (i, (n, a, d, c, g, s)) in groups.enumerate() {
    let x = 1 + i * 7.6
    draw.rect((x, 0), (x + 1.7, a * k), fill: luma(170), stroke: none); lbl((x + 0.85, a * k + 0.35), [#calc.round(a) ms], size: 0.65em)
    draw.rect((x + 1.9, 0), (x + 3.6, c * k), fill: accent, stroke: none); draw.rect((x + 1.9, c * k), (x + 3.6, (c + d) * k), fill: dark, stroke: none)
    lbl((x + 2.75, (c + d) * k + 0.35), [#calc.round(c + d) ms], size: 0.65em); lbl((x + 2.75, 0.45), text(fill: white, strong(("5.2", "4.7", "3.8").at(i))), size: 0.65em)
    lbl((x + 1.8, -0.5), strong(n), size: 0.8em); lbl((x + 1.8, -1.15), g, size: 0.65em, fill: muted)
    lbl((x + 1.8, -2.2), [*#s* faster], size: 0.95em)
  }
  draw.line((0.4, 0), (20.5, 0), stroke: 1pt + muted)
  for (i, (c, t)) in ((luma(170), [normal pass]), (dark, [guess]), (accent, [check, and *tokens gained*])).enumerate() { draw.rect((21.2, 4 - i * 0.8), (21.65, 3.55 - i * 0.8), fill: c, stroke: none); lbl((21.9, 3.78 - i * 0.8), t, anchor: "west", size: 0.7em) }
})
#key[More users leave less spare compute for checking guesses.]
#src[Time per round. A normal pass gains 1 token per request. Speedups include everything around the rounds. Same model and drafter as before. Checking 4 guesses for 32 users means 160 tokens per pass instead of 32, so computing takes longer. @wan_uno_2026, tables 2 and 3]
#speaker-note[With one request, checking 11 extra tokens adds 3 ms. With 32 requests, checking only 4 extra tokens each adds 9 ms. So good servers shorten the guess under load, and some switch it off. On mixture-of-experts models checking costs more, since each guess may need other experts, but in DICE Nemotron 3.5 Super still gained about 2x at 64 requests.]

== Three ways to guess
#lead[The guesses have to be cheap. Where do they come from?]
#fig(s: 86%, {
  let col(x, t, sub) = { lbl((x + 3.7, 4.4), strong(t), size: 0.9em); lbl((x + 3.7, -2.4), sub, size: 0.68em) }
  let four(x, y, c, f) = for i in range(4) { bx((x + 0.95 + i * 1.85, y), 1.6, 0.95, f(i), c: c, solid: true, size: 0.7em) }
  col(0, [One after another], [*MTP, EAGLE* \ Qwen4, GLM-5.3, Nemotron 3.5])
  bx((3.7, 2.9), 7, 1, [tiny model, run 4 times], c: dark, size: 0.7em)
  four(0, 0.4, blue, i => [#(i + 1)])
  for i in range(4) { arr((0.95 + i * 1.85, 2.3), (0.95 + i * 1.85, 0.95), w: 1.2pt) }
  for i in range(3) { draw.bezier((1.1 + i * 1.85, -0.1), (2.65 + i * 1.85, -0.1), (1.4 + i * 1.85, -1), (2.4 + i * 1.85, -1), stroke: 1.3pt + dark, mark: (end: ">", fill: dark)) }
  col(9.3, [A whole block at once], [*DFlash, DSpark* \ DeepSeek V4.1, Beam])
  bx((13, 2.9), 7, 1, [small model, run once], c: dark, size: 0.7em)
  four(9.3, 0.4, accent, i => [1])
  for i in range(4) { arr((10.25 + i * 1.85, 2.3), (10.25 + i * 1.85, 0.95), w: 1.2pt) }
  col(18.6, [Copy from the text], [*no neural network* \ code edits, repeated output])
  lbl((22.3, 2.9), [... #box(fill: green.lighten(70%), outset: 3pt)[`def load(path)`] ...], size: 0.75em)
  arr((22.3, 2.3), (22.3, 0.95), c: green, w: 2pt)
  lbl((22.3, 0.4), [`def` #sym.arrow.r #box(fill: green.lighten(70%), outset: 3pt)[`load(path)`]], size: 0.75em)
})
#key[One after another: each guess can build on the last. At once: faster to draft.]
#src[In the squares: which run of the drafter makes the token. MTP: multi-token prediction @gloeckle_better_2024. The others are product names: EAGLE @li_eagle3_2025, DFlash @chen_dflash_2026, DSpark @cheng_dspark_2026. Models: GLM-5.3 (August 2026), DeepSeek V4.1 (September), Nemotron 3.5 and Beam (October), Qwen4 (December).]
#speaker-note[The first two kinds are so small, one to a few layers, because they read the big model's internal state instead of starting from the text. MTP is trained together with the model, EAGLE is added afterwards. Measured on Qwen3.8-27B: MTP needs 4.4 ms for 5 guesses, DFlash 2 needs 2.0 ms for 11. The weakness of whole blocks: "of course" and "no problem" are both likely, so independent guesses can produce "of problem". DSpark adds a quick pass that makes neighbours fit, and DFlash 2 picks one coherent path. A separate small model also works, but I found no 2026 flagship that uses one. Drafts can also branch into a tree, which costs more checking.]

== Which method is fastest?
#lead[The guessing methods from the last slide, all tested on the same model.]
#fig(s: 88%, {
  let rows = (([no guessing], 1, [1x], [1x], luma(170)), ([MTP], 1.96, [2.0x], [--], blue), ([DFlash 2], 2.12, [2.1x], [1.0x], accent), ([DSpark], 2.16, [2.2x], [0.9x], accent), ([EAGLE-4], 2.43, [2.4x], [1.0x], blue))
  lbl((0, 1.4), [*one request:* tokens/s compared with no guessing], anchor: "west", size: 0.75em)
  lbl((20, 1.4), [*64 requests*], size: 0.75em)
  hbars(rows.map(((n, v, s, l, c)) => (n, v, s, c)), 2.43, 13, h: 0.95, gap: 0.4, size: 0.8em)
  for (i, (n, v, s, l, c)) in rows.enumerate() { lbl((20, -i * 1.35), l, size: 0.8em) }
  lbl((0, -6.6), [#text(fill: blue)[■] one after another #std.h(1em) #text(fill: accent)[■] a whole block at once], anchor: "west", size: 0.7em)
})
#key[All of them give about 2x alone. The load matters more than the method.]
#src[Same model, engine and hardware: Qwen3.8-27B (August 2026) on 4 H200s. A different test than the one with 3.3x: longer answers, temperature 1. MTP was only measured with one request. @zeng_speculative_2026]
#speaker-note[DICE's authors propose their own method on top of EAGLE-4. The drafters were trained on different data. When another group retrained all methods on the same data, the gap between best and worst shrank from 4.6 to 1.5 (arXiv 2610.24993). This test uses temperature 1 and long outputs, so the numbers are lower than on the other slides, which use temperature 0 and at most 256 tokens.]

== Predictable text gains the most
#lead[The gain also depends on what the model is writing.]
#fig({
  let rows = (([answers from documents], 5.87, [1.6x]), ([code], 5.58, [1.6x]), ([maths], 5.41, [1.6x]), ([summaries], 4.85, [1.4x]), ([creative writing], 3.66, [1.1x]), ([roleplay], 3.33, [1.0x]))
  lbl((0, 1.4), [*tokens per round,* 16 guesses each], anchor: "west", size: 0.75em); lbl((17.5, 1.4), [*how much faster?*], size: 0.75em)
  hbars(rows.map(((n, v, s)) => (n, v, [#calc.round(v, digits: 1)], blue)), 5.87, 12, h: 0.85, gap: 0.35, size: 0.8em)
  for (i, (n, v, s)) in rows.enumerate() { lbl((17.5, -i * 1.2), strong(s), size: 0.85em) }
})
#key[In roleplay, 3 tokens per round only just pay for checking 16 guesses.]
#src[Qwen3.6-35B-A3B (April 2026) with DFlash, one request. Less gain per token than in the dense model before: each guess can need other experts, so checking costs more. Measured by Meta in November 2026 @wang_hybridspec_2026, table 1]
#speaker-note[Choosing the number of guesses adaptively helps: roleplay then gains 1.4x and code 2x.]

== Two drafters together: copy what stays, guess what is new
#lead[When code is edited, most of the file stays the same. That part can simply be copied.]
#fig({
  let sy(v) = v * 0.62
  for (i, (t, vs)) in (([*small edit:* under 5% of the file changes], (7.4, 5.0, 8.0)), ([*rewrite:* 65--70% changes], (1.8, 4.5, 4.8))).enumerate() {
    let x = i * 12.5
    lbl((x + 4.3, 6.4), t, size: 0.8em)
    for (j, (n, c)) in (([copying], green), ([DSpark], accent), ([both], dark)).enumerate() {
      let v = vs.at(j)
      draw.rect((x + 0.6 + j * 2.7, 0), (x + 2.8 + j * 2.7, sy(v)), fill: c, stroke: none)
      lbl((x + 1.7 + j * 2.7, sy(v) + 0.4), [*#v;x*], size: 0.8em); lbl((x + 1.7 + j * 2.7, -0.45), n, size: 0.75em)
    }
    draw.line((x + 0.2, 0), (x + 8.7, 0), stroke: 1pt + muted)
  }
})
#key[Both together beat either one alone, because they catch different tokens.]
#src[Speedup when editing code, with a small Qwen3-4B (April 2025). Measured by Cohere in November 2026 @ranjan_hybridspark_2026, table 11]
#speaker-note[Other combinations. 4-bit models: works, 2x to 3x on top for Beam in NVFP4 with DFlash 2. Prefix caching: independent, one saves prefill, the other decode. Separate prefill servers: works. Big batches: compete for the same idle compute.]
