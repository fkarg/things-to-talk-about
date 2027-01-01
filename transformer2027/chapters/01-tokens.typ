#import "../theme.typ": *

= From text to tokens and back
#act("Act I · How a model works")
// (+) in the corner marks slides that can be skipped live.

== The whole loop
#fig({
  let xs = (0, 5.2, 10.4, 15.6, 20.8)
  for (x, s, c) in xs.zip(([text], [tokens], [*model*], [probabilities], [pick one]), (dark, dark, accent, dark, dark)) {
    bx((x, 0), 3.8, 1.5, s, c: c, size: 0.8em)
  }
  for i in range(4) { arr((xs.at(i) + 2, 0), (xs.at(i + 1) - 2, 0)) }
  arr((20.8, -0.85), (20.8, -3), (5.2, -3), (5.2, -0.85), c: accent, w: 2.5pt)
  lbl((13, -2.45), [append the chosen token and run the model again], size: 0.8em)
})
#key[The model only outputs probabilities for the next token. The loop around it writes the text.]
#speaker-note[The model keeps no state between requests: everything it sees is in the prompt and the tokens generated so far. Tokens are decoded back to text only for display.]

== Tokens
#fig(s: 90%, {
  let row(y, sentence, toks) = {
    let total = toks.map(t => t.at(2)).sum() + (toks.len() - 1) * 0.35
    let x = -total / 2
    lbl((0, y + 1.55), sentence, size: 0.95em)
    for (i, (s, id, w)) in toks.enumerate() {
      let c = (blue, green, violet).at(calc.rem(i, 3))
      bx((x + w / 2, y), w, 1.15, raw(s), c: c, size: 0.8em)
      arr((x + w / 2, y - 0.65), (x + w / 2, y - 1.25), w: 1.2pt)
      lbl((x + w / 2, y - 1.65), str(id), size: 0.78em)
      x += w + 0.35
    }
  }
  row(2.4, ["How many r's in strawberry?"], (("How", 4199, 2.3), ("␣many", 1599, 3.2), ("␣r", 427, 1.9), ("'s", 579, 1.7), ("␣in", 303, 2.2), ("␣strawberry", 70135, 5.8), ("?", 30, 1.4)))
  row(-2.3, ["Transformers operate on tokenized text."], (("Transform", 8692, 4.7), ("ers", 382, 2.1), ("␣operate", 14061, 4.3), ("␣on", 383, 2.2), ("␣token", 3817, 3.4), ("ized", 1452, 2.5), ("␣text", 1414, 3.0), (".", 13, 1.3)))
})
#key[A token is roughly a syllable or common word—the model only sees the IDs, never the letters.]
#speaker-note[Think of a token as roughly a syllable or a common word. Frequent words like `␣strawberry` get a single opaque ID (`70135`), while longer or less common words split into subword pieces (`Transform` + `ers`, `␣token` + `ized`)—and inside quotes without a leading space, `strawberry` itself splits into `str` + `aw` + `berry`. That is why spelling and character-counting questions trip models up, and numbers also split arbitrarily into multi-digit chunks. The vocabulary is fixed (248,320 entries for Qwen4-35B), typically built by BPE—repeatedly merging frequent byte pairs. Because training data skews toward English prose, non-English languages and spaces/indentation in code often burn more tokens per character. Vocabularies also reserve special tokens such as `<|im_start|>`, `<tool_call>`, and `<think>` to mark chat roles, tool calls, and reasoning blocks.]
#src[Token numbers of Qwen4-35B (December 2026), the example model in most of this talk. Every model family has its own list. @shibata_byte_1999]

== Embeddings: each token number picks a row of a table
#lead[A token ID is an arbitrary index, so the model's first step is a lookup table.]
#fig({
  let rows = ("0", "1", "2", "...", "70135", "...", "248,319")
  let (x0, s, n) = (9.6, 0.62, 12)
  bx((2.4, -3.04), 5.6, 1.2, raw("␣strawberry"), c: blue, size: 0.85em)
  arr((5.35, -3.04), (6.15, -3.04))
  lbl((7.25, -3.04), strong("70135"), size: 0.85em)
  arr((8.35, -3.04), (9.35, -3.04), c: accent)
  for (i, r) in rows.enumerate() {
    let y = -i * 0.76
    if i != 4 { lbl((x0 - 0.2, y), r, anchor: "east", size: 0.6em, fill: muted) }
    if r != "..." { for c in range(n) { draw.rect((x0 + c * s, y - 0.29), (x0 + c * s + s * 0.86, y + 0.29), stroke: none, fill: if i == 4 { accent } else { blue.lighten(75%) }) } }
    else { lbl((x0 + n * s / 2, y), [...], fill: muted) }
  }
  draw.line((x0, 0.7), (x0 + n * s - 0.1, 0.7), stroke: 1.5pt + muted)
  lbl((x0 + n * s / 2, 1.15), [2,048 learned numbers per row], size: 0.7em)
  lbl((x0 + n * s / 2, -5.45), [one row for each of the 248,320 token numbers], size: 0.7em)
  arr((x0 + n * s + 0.2, -3.04), (x0 + n * s + 1.4, -3.04), c: accent, w: 2.5pt)
  lbl((x0 + n * s + 1.7, -3.04), [the token's *vector:* \ what the model works with], anchor: "west", size: 0.75em)
})
#v(0.3em)
#key[From here on, a token is a list of 2,048 numbers.]
#src[Sizes of Qwen4-35B]
#speaker-note[The rows are learned during training. Tokens used in similar ways end up with similar rows.]

== Images become tokens too: patches
#skippable
#lead[Multimodal models reuse the same transformer: slice an image into small square patches and project each one into a vector the same width as a text token.]
#fig(s: 90%, {
  // Left: 4x4 stylized image grid with patch boundaries
  let patch-cols = (
    blue.lighten(45%), blue.lighten(45%), blue.lighten(45%), accent.lighten(15%),
    blue.lighten(60%), blue.lighten(60%), blue.lighten(60%), blue.lighten(45%),
    green.lighten(35%), green.lighten(20%), green.lighten(35%), green.lighten(45%),
    green.lighten(10%), green.lighten(10%), green.lighten(20%), green.lighten(15%),
  )
  let ps = 0.9
  for i in range(16) {
    let col = calc.rem(i, 4)
    let row = calc.quo(i, 4)
    let x = col * ps
    let y = 1.8 - row * ps
    draw.rect((x, y), (x + ps, y - ps), fill: patch-cols.at(i), stroke: 1.2pt + white)
  }
  draw.rect((0, 1.8), (3.6, -1.8), fill: none, stroke: 1.2pt + dark)
  lbl((1.8, 2.35), [image (4 × 4 patches)], size: 0.72em)
  lbl((1.8, -2.3), [16 patches], size: 0.65em, fill: muted)

  // Patch encoder
  arr((3.9, 0), (5.3, 0))
  bx((7.3, 0), 3.6, 1.8, [*patch* \ *encoder*], c: accent, size: 0.78em)
  arr((9.3, 0), (10.7, 0))

  // Right: unified token stream (image patch vectors + text token vectors)
  let vec(x, c) = {
    for j in range(5) {
      draw.rect((x - 0.28, -0.15 - j * 0.34), (x + 0.28, -0.43 - j * 0.34), fill: c.lighten(15% * calc.rem(j, 3)), stroke: none)
    }
  }
  let items = (
    (11.8, 1.55, raw("[img]"), blue),
    (13.6, 1.55, raw("[img]"), accent),
    (16.5, 1.55, raw("[img]"), green),
    (18.55, 1.85, raw("What"), dark),
    (20.45, 1.35, raw("is"), dark),
    (22.35, 1.85, raw("this?"), dark),
  )
  for (x, w, t, c) in items {
    bx((x, 1.0), w, 0.95, t, c: c, size: 0.68em)
    arr((x, 0.45), (x, -0.05), w: 1.1pt, c: muted)
    vec(x, if c == dark { violet } else { c })
  }
  lbl((15.05, 1.0), [...], size: 0.85em, fill: muted)
  lbl((15.05, -0.95), [...], size: 0.85em, fill: muted)
  lbl((14.15, 1.9), [image patch tokens], size: 0.65em, fill: blue)
  lbl((20.45, 1.9), [text tokens], size: 0.65em, fill: muted)
  draw.line((11.0, -2.05), (23.3, -2.05), stroke: 1.2pt + muted)
  lbl((17.15, -2.5), [one shared stream of 2,048-number vectors #sym.arrow.r transformer], size: 0.7em)
})
#key[A single screenshot can turn into hundreds or thousands of tokens—and fine details smaller than a patch get blurred together.]
#src[Schematic. Patch embeddings: @dosovitskiy_vit_2020. Sets up why screenshots eat context and why fine visual counting is hard (chapter 15).]
#speaker-note[A 1080p screenshot can easily cost 1,000 to 2,000+ input tokens once sliced into patches. Because each patch is compressed into a single vector before entering the transformer, tiny details—such as counting overlapping lines or reading very small text—get blurred together, which we revisit in chapter 15.]

== Output: one probability for every possible token
#fig({
  lbl((3.6, 1.9), [The name of that country is the ...], size: 0.85em)
  arr((3.6, 1.3), (3.6, 0.4))
  bx((3.6, -0.5), 4, 1.5, [*model*], c: accent, size: 0.85em)
  arr((5.8, -0.5), (7.4, -0.5))
  draw.translate((12.4, 1.9))
  hbars((([United], 12, [12%], blue), ([Netherlands], 2.7, [2.7%], blue), ([Czech], 1.9, [1.9%], blue), ([U], 1.8, [1.8%], blue), ([all the others together], 81.6, [81.6%], luma(185))), 81.6, 9.5, h: 0.85, gap: 0.35)
})
#key[The model outputs a probability for every token in the vocabulary.]
#src[Percentages: example by @cohereaidocs_topk_2022. Vocabulary sizes differ: Qwen4 has 248,320 entries, DeepSeek V4.1 (September 2026) 129,280.]
#speaker-note[Internally, the model first produces raw unnormalised scores called logits—one per vocabulary entry—and converts them to probabilities via softmax. API fields like `logprobs` and `logit_bias` operate directly on these scores.]

== Temperature: how strongly the favourite wins
#lead[Before sampling the next token, temperature reshapes the distribution.]
#fig({
  let p = (0.40, 0.25, 0.15, 0.10, 0.06, 0.04)
  for (j, (T, name)) in ((0.5, [*temperature 0.5*]), (1, [*1:* unchanged]), (1.5, [*temperature 1.5*])).enumerate() {
    let q = p.map(v => calc.pow(v, 1 / T)); let z = q.sum()
    let x0 = j * 8.7
    for (i, v) in q.enumerate() {
      let h = v / z * 9
      draw.rect((x0 + i * 1.15, 0), (x0 + i * 1.15 + 0.95, h), fill: if i == 0 { accent } else { blue }, stroke: none)
      lbl((x0 + i * 1.15 + 0.48, h + 0.35), [#calc.round(v / z * 100)%], size: 0.6em)
      lbl((x0 + i * 1.15 + 0.48, -0.4), ("A", "B", "C", "D", "E", "F").at(i), size: 0.6em, fill: muted)
    }
    draw.line((x0 - 0.1, 0), (x0 + 6.9, 0), stroke: 1pt + muted)
    lbl((x0 + 3.4, -1.3), name, size: 0.8em)
  }
})
#key[Temperature adjusts how sharply the favourite leads without changing the ranking.]
#src[Six possible next tokens, invented probabilities. In practice, temperature divides the raw logits before softmax—mathematically equivalent to raising probabilities to 1/T and renormalising.]
#speaker-note[At temperature 0 the highest-scoring token always wins (greedy decoding). Even then, outputs can differ between runs because floating-point addition order on the GPU changes with batch size. API options like `logprobs` and `logit_bias` expose the underlying logits.]

== Top-k and top-p: cut off the unlikely tail
#lead[The second setting: which tokens may be drawn at all?]
#fig({
  let p = (40, 25, 15, 10, 6, 4)
  let panel(x0, title, keep, extra) = {
    lbl((x0, 5.6), title, anchor: "west", size: 0.8em)
    for (i, v) in p.enumerate() {
      let c = if i < keep { accent } else { luma(215) }
      draw.rect((x0 + i * 1.6, 0), (x0 + i * 1.6 + 1.35, v * 0.105), fill: c, stroke: none)
      lbl((x0 + i * 1.6 + 0.68, v * 0.105 + 0.35), [#v%], size: 0.65em, fill: if i < keep { dark } else { muted })
      if extra != none { lbl((x0 + i * 1.6 + 0.68, -0.45), [#p.slice(0, i + 1).sum()], size: 0.65em, fill: if i < keep { dark } else { muted }) }
    }
    draw.line((x0 - 0.1, 0), (x0 + 9.5, 0), stroke: 1pt + muted)
  }
  panel(0, [*top-k = 3:* always the best three], 3, none)
  panel(13.5, [*top-p = 0.85:* until 85% is reached], 4, true)
  lbl((13.2, -0.45), [sum so far], anchor: "east", size: 0.6em, fill: muted)
})
#key[Sample one of the orange tokens at random, weighted by its probability.]
#src[Invented probabilities. Defaults of Qwen4-35B: temperature 1.0, top-k 20, top-p 0.95. @cohereaidocs_topk_2022]
