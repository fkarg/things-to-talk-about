#import "../theme.typ": *

= Active research

== JEPA: predict meaning, not pixels
#fig({
  let scene(x, y, ball, leaves) = {
    draw.rect((x - 2, y - 1.3), (x + 2, y + 1.3), fill: white, stroke: 1pt + muted)
    draw.line((x - 2, y - 0.8), (x + 2, y - 0.8), stroke: 1pt + muted)
    draw.circle((x + ball, y - 0.45), radius: 0.33, fill: accent, stroke: none)
    for (a, b) in leaves { draw.circle((x + a, y + b), radius: 0.11, fill: green, stroke: none) }
  }
  lbl((-2, 5), [*Predict pixels:* every leaf has to be right], anchor: "west", size: 0.85em)
  scene(0, 2.8, -1.2, ((0.8, 0.9), (1.2, 0.5), (1.5, 0.9), (0.5, 0.4)))
  arr((2.4, 2.8), (6.4, 2.8))
  scene(8.8, 2.8, 0.2, ((0.6, 0.7), (1.4, 0.2), (1.1, 1), (0.2, 0.2)))
  lbl((-2, 0.6), [*JEPA:* predict a description of what happens], anchor: "west", size: 0.85em)
  scene(0, -1.6, -1.2, ((0.8, 0.9), (1.2, 0.5), (1.5, 0.9), (0.5, 0.4)))
  arr((2.4, -1.6), (6.4, -1.6))
  bx((9.6, -1.6), 5.6, 1.8, [ball rolls right \ leaves: whatever], c: violet, size: 0.8em)
})
#key[Substantially accelerates base model training for language models.]
#src[The real description is a list of numbers, not words. @assran_selfsupervised_2023 @assran_vjepa_2025 @balestriero_lejepa_2025 @maes_leworldmodel_2026 @zhang_hjepa_2026]

== Diffusion for text
#fig({
  let words = ([the], [cat], [sat], [on], [the], [mat])
  let row(y, shown) = for (i, w) in words.enumerate() {
    let s = i in shown
    bx((i * 1.75, y), 1.6, 0.95, if s { w } else [?], c: if s { blue } else { luma(170) }, size: 0.65em)
  }
  lbl((-0.8, 1.2), [*Usual:* one token per step], anchor: "west", size: 0.85em)
  for i in range(6) { row(-i * 1.15, range(i + 1)) }
  draw.translate((14, 0))
  lbl((-0.8, 1.2), [*Diffusion:* a whole block, then refine], anchor: "west", size: 0.85em)
  row(0, ()); row(-1.15, (1, 4)); row(-2.3, (0, 1, 3, 4, 5)); row(-3.45, range(6))
  lbl((4.4, -4.8), [fewer trips to memory], fill: muted, size: 0.8em)
})
#key[Fast for one user, quality still behind. Already used to draft guesses.]
#src[Schematic. @nie_large_2025 @chen_dflash_2026. Google's DiffusionGemma scores below the model it came from @diffusiongemmateam_diffusiongemma_2026]

== Learning after training
#fig({
  let row(y, title, f) = {
    lbl((-0.4, y - 0.4), title, anchor: "east", size: 0.8em)
    for i in range(20) { draw.rect((i * 0.9, y), (i * 0.9 + 0.8, y - 0.85), fill: f(i), stroke: none) }
  }
  let mix(i) = blue.lighten(80% - i * 6%)
  row(0, [*Today*], i => mix(calc.min(i, 9)))
  row(-2.4, [*Test-time training*], i => if i < 10 { mix(i) } else { accent.lighten(75% - (i - 10) * 7.5%) })
  draw.line((9, 1.4), (9, -3.8), stroke: (paint: dark, thickness: 1.5pt, dash: "dashed"))
  lbl((4.4, 1), [training]); lbl((13.5, 1), [in use])
  lbl((9.3, -1.4), [frozen: new things only fit in the context], anchor: "west", size: 0.65em, fill: muted)
  lbl((9.3, -3.8), [some weights keep changing as it reads], anchor: "west", size: 0.65em, fill: muted)
})
#key[Promising in small models. Until then, the harness keeps notes.]
#src[Schematic. @tandon_endend_2025, survey @hou_continual_2026. No large release found.]

== Looking inside: it plans the rhyme
#fig({
  lbl((0, 3.2), [He saw a carrot and had to *grab it*,], anchor: "west", size: 1em)
  lbl((12.6, 3.2), [#sym.arrow.l here, before the next line starts, "rabbit" is already in its state], anchor: "west", size: 0.65em, fill: muted)
  let row(y, title, ws, last, c) = {
    lbl((0, y + 1.05), title, anchor: "west", size: 0.75em)
    for (i, w) in ws.enumerate() { bx((1.2 + i * 2.75, y), 2.6, 1.1, w, c: luma(150), size: 0.75em) }
    bx((1.2 + ws.len() * 2.75 + 0.3, y), 3.1, 1.1, strong(last), c: c, solid: true, size: 0.85em)
  }
  row(0.6, [*left alone*], ([His], [hunger], [was], [like], [a], [starving]), [rabbit], blue)
  row(-2.4, [*"rabbit" changed to "mouse" in its internal state*], ([His], [hunger], [was], [like], [a], [ferocious]), [mouse], accent)
})
#key[It picks the last word first, then writes a line that leads there.]
#src[Claude Opus 4.6. The edit worked about half the time. #link("https://transformer-circuits.pub/2026/nla/")[Natural Language Autoencoders], May 2026, Anthropic studying its own model]
#speaker-note[The method translates an internal state into a short text, and a changed text back into a state. The descriptions are noisy and contain made-up details. The effect was first shown in 2025 on Claude 3.5 Haiku.]
