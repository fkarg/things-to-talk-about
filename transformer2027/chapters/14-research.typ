#import "../theme.typ": *

= Active research: diffusion, test-time training, and JEPA
#act("Act IV · Frontier, failures, and politics")
#sofar[That closes the core loop: every model so far writes one token after another with fixed weights.][Does it have to stay that way? And what goes on inside?]

== Making images: remove a little noise at a time
#lead[Many image generators start from pure noise instead of writing token by token.]
#fig({
  let n = 18
  let s = 0.235
  let pic(c, r) = {
    if calc.pow(c - 13, 2) + calc.pow(r - 4, 2) < 7 { rgb("#f2b134") }
    else if r > 10 + 2.6 * calc.sin(c * 0.42rad) { rgb("#488145") }
    else { rgb("#a9cdee") }
  }
  let rnd(i) = calc.rem(calc.abs(calc.sin(i * 12.9898rad) * 43758.5453), 1.0)
  for (k, noise) in (1.0, 0.75, 0.5, 0.25, 0.0).enumerate() {
    let x0 = k * 5.2
    for r in range(n) { for c in range(n) {
      let g = rnd(r * n + c + 1)
      let grey = rgb(int(255 * g), int(255 * rnd(r * n + c + 700)), int(255 * rnd(r * n + c + 1500)))
      let col = if noise == 0 { pic(c, r) } else { color.mix((grey, noise * 100%), (pic(c, r), (1 - noise) * 100%), space: rgb) }
      draw.rect((x0 + c * s, -r * s), (x0 + (c + 1) * s, -(r + 1) * s), fill: col, stroke: 0.2pt + col)
    } }
    if k < 4 { arr((x0 + 4.35, -2.1), (x0 + 5.1, -2.1)) }
  }
  bx((12.5, 2.9), 13, 1.1, ["a green hill under the sun"], c: accent, size: 0.8em)
  for k in range(4) { arr((7.4 + k * 3.4, 2.3), (4.75 + k * 5.2, -1.7), c: accent, w: 1.2pt) }
  lbl((0, 0.7), [pure noise], anchor: "west"); lbl((25, 0.7), [picture], anchor: "east")
})
#key[Your text steers every step.]
#src[Schematic. Real models work in a compressed latent space rather than directly on pixels. @rombach_highresolution_2022 @esser_scaling_2024]
#speaker-note[This is called diffusion. In some models a separate network removes the noise, as in Stable Diffusion 3. In others the language model itself does it, as in HunyuanImage 3.0, so you can talk about the picture.]

== Diffusion for text: a whole block at once, then refine
#lead[Image models refine the whole picture at once. Can text be written that way too?]
#fig({
  let words = ([the], [cat], [sat], [on], [the], [mat])
  let cell(i, y, w, c) = bx((i * 1.75, y), 1.6, 0.95, w, c: c, size: 0.65em)
  lbl((-0.8, 1.2), [*Usual:* 6 passes through the model], anchor: "west", size: 0.85em)
  for r in range(6) { for (i, w) in words.enumerate() { cell(i, -r * 1.15, if i <= r { w } else [?], if i <= r { blue } else { luma(170) }) } }
  draw.translate((14, 0))
  lbl((-0.8, 1.2), [*Diffusion:* 3 passes], anchor: "west", size: 0.85em)
  for (r, ws) in (([?], [cat], [?], [?], [the], [dog]), ([the], [cat], [?], [on], [the], [dog]), words).enumerate() { for (i, w) in ws.enumerate() { cell(i, -r * 1.15, w, if w == [?] { luma(170) } else if w == [dog] or (r == 2 and i == 5) { accent } else { blue }) } }
  arr((8.75, -3.9), (8.75, -2.9), c: accent); lbl((9.3, -4.4), [any word can still change], anchor: "east", size: 0.72em)
})
#key[Fewer passes make it fast for one user.]
#src[Schematic. Idea: @nie_large_2025. The same idea drafts guesses in speculative decoding (DFlash) @chen_dflash_2026]

== Seven times faster, but not as good yet
#lead[The same model in both versions: normal, and turned into a diffusion model.]
#fig({
  lbl((0, 2), [*Tokens/s for one user*], anchor: "west", size: 0.8em)
  draw.group({ draw.translate((0.2, 0.6)); hbars((([Gemma 4 26B], 204, [204], blue), ([with speculative \ decoding], 303, [303], blue), ([DiffusionGemma], 1456, [1,456], accent)), 1456, 6.2, h: 1, gap: 0.55, size: 0.7em) })
  let x = 13.6
  lbl((x, 2), [*Test scores*], anchor: "west", size: 0.8em)
  lbl((x + 3.9, 1.98), [#text(fill: blue)[■] Gemma 4 #std.h(0.6em) #text(fill: accent)[■] DiffusionGemma], anchor: "west", size: 0.6em)
  for (i, (n, a, b)) in (([maths (AIME)], 88.3, 69.1), ([science (GPQA)], 82.3, 73.2), ([code (LiveCodeBench)], 77.1, 69.1)).enumerate() {
    let y = 0.6 - i * 1.75
    lbl((x + 3.6, y - 0.2), n, anchor: "east", size: 0.65em)
    draw.rect((x + 3.9, y), (x + 3.9 + a * 0.05, y + 0.5), fill: blue, stroke: none); draw.rect((x + 3.9, y - 0.6), (x + 3.9 + b * 0.05, y - 0.08), fill: accent, stroke: none)
    lbl((x + 4.1 + a * 0.05, y + 0.25), [*#calc.round(a)*], anchor: "west", size: 0.65em); lbl((x + 4.1 + b * 0.05, y - 0.34), [*#calc.round(b)*], anchor: "west", size: 0.65em)
  }
})
#key[Its speed advantage is for a single user; past about 32 concurrent users, the normal model wins.]
#src[Blue: Gemma 4 (April 2026), orange: DiffusionGemma (June 2026), made from it. AIME: a US maths competition. GPQA: hard science questions. On one H100 (2022), measured by Google. @diffusiongemmateam_diffusiongemma_2026]
#speaker-note[For a single user, normal decoding is memory-bandwidth bound, so refining a whole block at once uses spare GPU compute and runs much faster. Because diffusion runs full-block compute on every refinement step, it spends more total FLOPs per token. Once roughly 32 concurrent users saturate the GPU's compute—the same roofline crossover as speculative decoding—those extra FLOPs catch up and the normal model delivers higher throughput.]

== Test-time training: reading changes the weights
#lead[Linear attention squeezes a long text into a small table. This goes further: the model learns the text as it reads.]
#fig({
  let xs = (6, 10.5, 15, 19.5)
  for (x, t) in xs.zip(([1,000 tokens], [8,000], [32,000], [128,000 tokens read])) { lbl((x, 3.3), t, anchor: "west", size: 0.7em) }
  lbl((5.3, 1.5), [*Today:* store it \ in the KV cache], anchor: "east", size: 0.8em); lbl((5.3, -2), [*Test-time training:* \ learn it], anchor: "east", size: 0.8em)
  for (i, x) in xs.enumerate() {
    draw.rect((x, 0.5), (x + 1.3, 2.5), fill: blue, stroke: none); draw.rect((x + 1.4, 0.5), (x + 1.4 + (0.12, 0.5, 1.3, 2.6).at(i), 2.5), fill: luma(180), stroke: none)
    draw.rect((x, -3), (x + 1.3, -1), fill: blue, stroke: none); draw.rect((x + 1.4, -3), (x + 1.8, -1), fill: accent.lighten((75%, 50%, 25%, 0%).at(i)), stroke: none); draw.rect((x + 1.9, -3), (x + 2.1, -1), fill: luma(180), stroke: none)
  }
  for (x, c, t) in ((-1.5, blue, [fixed weights]), (3, accent, [weights that change while reading]), (12.6, luma(180), [KV cache (below: only the last tokens)])) { draw.rect((x, -3.8), (x + 0.45, -4.25), fill: c, stroke: none); lbl((x + 0.65, -4.02), t, anchor: "west", size: 0.7em) }
})
#key[Memory stays fixed no matter how long the text gets, though so far this is only shown in small models.]
#src[Block sizes schematic. Idea: @tandon_endend_2025. Survey: @hou_continual_2026]
#speaker-note[Test-time training updates a small set of fast weights while reading a single long context, acting as a richer, fixed-size alternative to a KV cache. Those updates are discarded when the session ends; permanent continual learning across conversations without forgetting earlier knowledge is a separate open problem. So far this has only been demonstrated in small research models, with no large release.]

== JEPA: predicting meaning instead of pixels
#lead[Training could change too. JEPA (joint-embedding predictive architecture) predicts an abstract representation instead of the raw input.]
#fig(s: 90%, {
  let scene(x, y, ball, leaves) = {
    draw.rect((x - 2, y - 1.2), (x + 2, y + 1.2), fill: white, stroke: 1pt + muted)
    draw.line((x - 2, y - 0.75), (x + 2, y - 0.75), stroke: 1pt + muted)
    draw.circle((x + ball, y - 0.42), radius: 0.32, fill: accent, stroke: none)
    for (a, b) in leaves { draw.circle((x + a, y + b), radius: 0.11, fill: green, stroke: none) }
  }
  let l1 = ((0.8, 0.8), (1.2, 0.4), (1.5, 0.8), (0.5, 0.3)); let l2 = ((0.6, 0.6), (1.4, 0.2), (1.1, 0.9), (0.2, 0.1))
  let code(x, y, c) = for i in range(6) { draw.rect((x + i * 0.62, y - 0.32), (x + i * 0.62 + 0.55, y + 0.32), fill: c.lighten((10%, 60%, 35%, 70%, 20%, 50%).at(i)), stroke: none) }
  scene(2, 2.2, -1.2, l1); lbl((2, 3.8), [now], size: 0.75em)
  scene(2, -2, 0.2, l2); lbl((2, -3.6), [a moment later], size: 0.75em)
  for y in (2.2, -2) { arr((4.2, y), (5.6, y)); bx((7.5, y), 3.6, 1.2, [describe], c: violet, size: 0.75em); arr((9.4, y), (10.7, y)) }
  code(11, 2.2, blue); code(11, -2, blue)
  arr((14.9, 2.2), (16.5, 2.2), c: accent); bx((18.4, 2.2), 3.6, 1.2, [*predict*], c: accent, solid: true, size: 0.8em); arr((20.3, 2.2), (21.4, 2.2), c: accent); code(21.6, 2.2, accent)
  draw.line((14.9, -2), (23.4, -2), stroke: 1.6pt + dark); arr((23.4, -2), (23.4, 1.7))
  lbl((23.1, -0.1), [compare here, \ not in the picture], anchor: "east", size: 0.72em)
  lbl((13.6, -2.9), [where the ball is, not every leaf], size: 0.65em, fill: muted)
})
#key[Proven on video and robots; early LLM experiments pair it with next-token prediction, though not yet at frontier scale.]
#src[Schematic. Video and robots: @assran_vjepa_2025, @maes_leworldmodel_2026. Early LLM work: @huang_llmjepa_2025, @huang_stp_2026]
#speaker-note[Predicting every pixel wastes effort on things nobody can predict, such as single leaves. V-JEPA 2 watched over a million hours of video, then needed less than 62 hours of robot recordings to pick up and place objects in two labs it had never seen. For language models, LLM-JEPA (2025) and Semantic Tube Prediction (2026) add a JEPA regulariser alongside next-token prediction and report large data-efficiency gains at research scale, though no frontier base model ships with it yet.]

== Looking inside: the model plans its rhyme
#lead[Even a standard token-by-token model can plan ahead. Here is its internal state as it starts the second line of a poem:]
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
