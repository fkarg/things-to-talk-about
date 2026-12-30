#import "../theme.typ": *

= Two current models in detail

== Two models, two jobs
#fig({
  let k = 0.34
  let sq(x, y, v, c, solid: true) = draw.rect((x, y), (x + k * calc.sqrt(v), y + k * calc.sqrt(v)), fill: if solid { c } else { c.lighten(70%) }, stroke: 1pt + c)
  lbl((0, 9.2), [*Qwen4-35B-A3B*], anchor: "west", size: 0.9em)
  lbl((0, 8.4), [a good workstation], anchor: "west", fill: muted)
  sq(0, 0, 35, blue, solid: false); sq(0, 0, 3, accent)
  lbl((1, 2.5), [35B])
  sq(3.2, 0, 20, violet, solid: false); lbl((3.96, 2.5), [20B])
  lbl((10.5, 9.2), [*DeepSeek-V4.1-Flash*], anchor: "west", size: 0.9em)
  lbl((10.5, 8.4), [data centres serving agents], anchor: "west", fill: muted)
  sq(10.5, 0, 552, blue, solid: false); sq(10.5, 0, 16, accent)
  lbl((14.5, 4.5), [552B], size: 0.9em)
  sq(19.2, 0, 196, violet, solid: false); lbl((21.6, 2.4), [196B], size: 0.9em)
  draw.rect((0, -1.4), (0.5, -0.9), fill: blue.lighten(70%), stroke: 1pt + blue); lbl((0.7, -1.15), [stored weights], anchor: "west")
  draw.rect((7, -1.4), (7.5, -0.9), fill: accent, stroke: none); lbl((7.7, -1.15), [used per token: 3B and 16B], anchor: "west")
  draw.rect((17, -1.4), (17.5, -0.9), fill: violet.lighten(70%), stroke: 1pt + violet); lbl((17.7, -1.15), [n-gram table], anchor: "west")
})
#src[Areas to scale. #link("https://huggingface.co/Qwen/Qwen4-35B-A3B")[Qwen4 model card], @deepseekai_deepseekv41flash_2026]
#speaker-note[Both have 40 layers and a context of 1M tokens. DeepSeek uses 8B per token in prefill and 16B in decode.]

== Mixture of experts: store a lot, run a little
#fig({
  let on = (19, 44, 78, 101, 139, 170, 205, 238)
  bx((0, 0), 3, 1.5, [token], size: 0.85em)
  arr((1.6, 0), (3.2, 0))
  bx((5, 0), 3.4, 1.5, [*router*], c: accent, size: 0.85em)
  cells((10, 3.9), 256, 16, 0.49, i => if i in on { accent } else { blue.lighten(70%) })
  for i in on {
    draw.line((6.8, 0), (10 + calc.rem(i, 16) * 0.49, 3.9 - calc.quo(i, 16) * 0.49 - 0.2), stroke: 1pt + accent)
  }
  arr((18.1, 0), (19.6, 0))
  bx((21.4, 0), 3.4, 1.5, [combine], size: 0.85em)
  lbl((13.9, 4.5), [256 experts in this layer, *8* do the work])
})
#key[Per token: compute for 3B weights, memory for 35B.]
#src[Qwen4-35B. DeepSeek: 6 of 384. Chosen again in every layer, for every token. So a big batch loads nearly all experts, but shares that load. @shazeer_outrageously_2017 @dai_deepseekmoe_2024]
#speaker-note["35B-A3B" means 35 billion weights stored, about 3 billion active per token.]

== Sparse attention: an index over the past
#fig({
  let hit = (0, 1, 7, 15, 16, 28, 37, 38, 47)
  let row(y, title, f) = {
    lbl((0, y + 0.85), title, anchor: "west", size: 0.85em)
    cells((0, y + 0.3), 48, 48, 0.45, f)
    bx((23.8, y), 2.2, 1, [new], c: accent)
  }
  row(0, [*Full:* read everything before you], i => blue)
  row(-5, [], i => if i in hit { blue } else { luma(225) })
  lbl((0, -6.1), [*Sparse:* read what the index picked], anchor: "west", size: 0.85em)
  bx((10.8, -2.6), 8, 1.1, [*indexer:* small, scores the past], c: green)
  for i in hit { draw.line((10.8, -3.15), (i * 0.45 + 0.2, -4.7), stroke: 1pt + green) }
})
#key[Reads up to 2,048 tokens (Qwen4) or 512 (DeepSeek), out of a million.]
#src[@deepseekai_deepseekv32_2025 @bai_indexcache_2026]

== The residual stream gets crowded
#fig({
  for n in range(1, 9) {
    let x = (n - 1) * 3
    for j in range(n) {
      draw.rect((x, 6 * j / n), (x + 1.7, 6 * (j + 1) / n), stroke: 1pt + white,
        fill: if j == 0 { accent } else { blue.lighten(35% + 7% * calc.rem(j, 4)) })
    }
    lbl((x + 0.85, -0.6), [layer #n])
  }
  lbl((0, 6.7), [Whose contributions make up the sum after each layer], anchor: "west", size: 0.85em)
  lbl((24, 0.4), [#sym.arrow.l input \ + layer 1], anchor: "west", size: 0.65em)
})
#key[Layers can only add to the same vector. Early parts get harder to pick out.]
#src[Schematic, as if all contributions were equally large. @he_deep_2016 @qiu_design_2026]

== Four streams instead of one
#fig({
  let panel(x, title, mix) = {
    lbl((x + 5.5, 4.4), title, size: 0.85em)
    let cs = (accent, blue, green, violet)
    for (i, c) in cs.enumerate() {
      let y = 3 - i * 0.8
      arr((x, y), (x + 11, y), c: c, w: 4pt)
      draw.line((x + 1.2 + i * 0.35, y), (x + 1.2 + i * 0.35, -1.5), stroke: (paint: c, thickness: (4pt, 1pt, 2.5pt, 0.7pt).at(i)))
    }
    bx((x + 3.5, -2.4), 5.6, 1.7, [layer], size: 0.85em)
    arr((x + 6.4, -2.4), (x + 7.4, -2.4), (x + 7.4, 3.2), c: dark)
    if mix { bx((x + 9, 1.8), 1.5, 3.2, [mix], c: dark, size: 0.75em) }
    lbl((x + 0.9, -0.6), [read], anchor: "east", size: 0.65em)
    lbl((x + 7.6, -0.6), [write], anchor: "west", size: 0.65em)
  }
  panel(0, [*Qwen4:* a gate sets how much to read], false)
  panel(14, [*DeepSeek:* streams also mix], true)
})
#key[More room between layers for almost no compute. The cost is memory traffic.]
#src[Gated Residual @qiu_design_2026, mHC @xie_mhc_2025, both after @zhu_hyperconnections_2024]
#speaker-note[In mHC the mixing is constrained so that training stays stable. DeepSeek-V4.1-Flash uses a simplified variant.]

== N-gram memory: look it up instead
#fig({
  for (i, s) in ("Alexander", "the", "Great").enumerate() { bx((0, 2 - i * 1.6), 4, 1.3, raw(s), c: blue, size: 0.8em) }
  for i in range(3) { draw.line((2.1, 2 - i * 1.6), (3.7, 0.4), stroke: 1.5pt + dark) }
  bx((5, 0.4), 2.6, 1.5, [*hash*], size: 0.85em)
  draw.rect((8.2, 3.9), (17.4, -3.4), stroke: (paint: violet, dash: "dashed", thickness: 1.5pt))
  lbl((12.8, 4.4), [huge table in ordinary RAM])
  for r in range(9) { for c in range(12) {
    draw.rect((8.8 + c * 0.67, 3.3 - r * 0.7), (9.4 + c * 0.67, 2.75 - r * 0.7), stroke: none, fill: if r == 4 { accent } else { violet.lighten(75%) })
  } }
  arr((6.4, 0.4), (8.7, 0.25), c: accent)
  arr((17, 0.25), (19.4, 0.25), c: accent)
  bx((21.8, 0.25), 4.4, 1.8, [residual stream, on the GPU], c: accent)
})
#key[Known phrases are looked up in RAM instead of computed on the GPU.]
#src[DeepSeek calls it Engram @cheng_conditional_2026. Qwen4 uses its own variant.]
#speaker-note[Without it, common names and phrases are recomputed from scratch every time.]

== Three ways to shrink the KV cache
#fig({
  let s = 0.5
  // rows = layers, columns = tokens
  let sheet(x, on, w: 0.88, h: 0.88) = for r in range(6) { for c in range(12) {
    let v = on(r, c)
    draw.rect((x + c * s, -r * s), (x + c * s + s * 0.88, -r * s - s * 0.88), stroke: none, fill: if v == 2 { accent } else if v == 1 { accent.lighten(60%) } else { luma(234) })
  } }
  let head(x, t, d) = { lbl((x + 3, 2.1), strong(t), size: 0.9em); lbl((x + 3, 1.2), d, size: 0.65em, fill: muted) }
  head(0, [Smaller entries], [fewer numbers per token]); head(9, [Fewer entries], [several tokens share one]); head(18, [Fewer layers], [reuse, or do without])
  for r in range(6) { for c in range(12) {
    draw.rect((c * s, -r * s), (c * s + s * 0.88, -r * s - s * 0.88), stroke: none, fill: luma(234))
    draw.rect((c * s, -r * s - s * 0.6), (c * s + s * 0.88, -r * s - s * 0.88), stroke: none, fill: accent)
  } }
  sheet(9, (r, c) => if calc.rem(c, 4) == 3 { 2 } else { 0 })
  sheet(18, (r, c) => if r == 1 { 2 } else { 0 })
  lbl((-0.3, -1.4), [layers], anchor: "east", size: 0.65em, fill: muted); lbl((3, -3.4), [tokens], size: 0.65em, fill: muted)
  let item(x, y, a, b) = { lbl((x, y), strong(a), anchor: "west", size: 0.72em); lbl((x, y - 0.6), b, anchor: "west", size: 0.62em) }
  item(0, -4.4, [GQA:] + [ heads share keys], [Qwen4: 16 query heads, 2 key heads])
  item(0, -5.9, [MLA:] + [ compress both], [GLM-5.4: 512 numbers per layer])
  item(9, -4.4, [CSA:] + [ merge neighbours], [DeepSeek V4: 4 tokens per entry])
  item(9, -5.9, [HCA:] + [ merge a lot], [DeepSeek V4: 128 tokens per entry])
  item(18, -4.4, [CSA2:] + [ layers share], [DeepSeek V4.1: 4 of 40 build one])
  item(18, -5.9, [Gated DeltaNet:] + [ no cache], [Qwen4: 30 of its 40 layers])
})
#key[The three multiply. DeepSeek V4.1 uses all of them.]
#src[@ainslie_gqa_2023 @deepseekai_deepseekv2_2024 @deepseekai_deepseekv4_2026 @deepseekai_deepseekv41flash_2026 @yang_gated_2024 @qiu_design_2026]
#speaker-note[Sparse attention is a separate lever: it reads less of the cache, but stores all of it. CSA2 merges less than CSA, 2 tokens per entry in the first half of the layers and none in the second, but shares across layers. GLM-5.4's keys and values are rebuilt from the 512 numbers when needed.]

== Gated DeltaNet: a notebook of fixed size
#fig({
  let s = 0.62
  let shade = (3, 1, 4, 2, 0, 2, 4, 1, 3, 1, 0, 3, 2, 4, 1, 2, 3, 0, 1, 4, 2, 3, 1, 0, 2, 4, 3, 1, 0, 2, 1, 3, 4, 2, 1, 0)
  let state(x, f, hl) = {
    for r in range(6) { for c in range(6) {
      draw.rect((x + c * s, -r * s), (x + c * s + s * 0.9, -r * s - s * 0.9), stroke: none, fill: if hl != none and r == 3 { hl } else { blue.lighten(95% - f * shade.at(r * 6 + c) * 1%) })
    } }
  }
  let step(x, n, t, d) = { lbl((x + 1.85, 1.7), [*#n #t*], size: 0.8em); lbl((x + 1.85, -4.5), d, size: 0.68em) }
  state(0, 19, none); step(0, [], [state so far], [32 tables, 128 × 128, \ however long the text])
  arr((4.1, -1.8), (5.7, -1.8), w: 2.5pt)
  state(6.3, 10, none); step(6.3, [1.], [fade], [everything a little: \ a learned gate decides])
  arr((10.4, -1.8), (12, -1.8), w: 2.5pt)
  state(12.6, 10, white); step(12.6, [2.], [erase], [what was stored \ under this key])
  draw.rect((12.55, -3 * s + 0.03), (12.6 + 6 * s, -4 * s + 0.03), stroke: (paint: accent, dash: "dashed", thickness: 1.5pt))
  arr((16.7, -1.8), (18.3, -1.8), w: 2.5pt)
  state(18.9, 10, accent); step(18.9, [3.], [write], [the new value \ under this key])
})
#key[No cache that grows. But what was faded or overwritten is gone.]
#src[Schematic: real keys overlap, so an update touches more than one row. Used in 30 of Qwen4's 40 layers, @yang_gated_2024 @qiu_design_2026]
#speaker-note[Older linear attention only added to the state, so it filled up with noise. The delta rule replaces instead. Kimi K3.1 Pro uses a close relative, Kimi Delta Attention, in 69 of its 93 layers. All of them keep some normal attention layers for exact lookups.]

== Qwen4: three summaries, then one lookup
#fig({
  for i in range(40) {
    draw.rect((i * 0.6, 6.2), (i * 0.6 + 0.5, 6.9), stroke: none, fill: if calc.rem(i, 4) == 3 { accent } else { blue })
  }
  lbl((0, 7.4), [40 layers: 30 with #text(fill: blue)[*linear attention*], 10 with #text(fill: accent)[*normal attention*] (sparse)], anchor: "west", size: 0.75em)
  let (w, h) = (15, 4.4)
  let sx = scale-fn((1000, 1000000), w, log: true)
  let sy = scale-fn((0.01, 100), h, log: true)
  axes(w, h, ((1000, [1k]), (10000, [10k]), (100000, [100k]), (1000000, [1M])), ((0.01, [10 MB]), (0.1, [100 MB]), (1, [1 GB]), (10, [10 GB]), (100, [100 GB])), sx, sy, xlabel: [tokens in the conversation], ylabel: [memory per conversation])
  let l(f, c, d) = draw.line((0, sy(f(1000))), (w, sy(f(1000000))), stroke: (paint: c, thickness: 3pt, dash: d))
  l(n => n * 81920 / 1e9, muted, "dashed"); l(n => n * 20480 / 1e9, accent, none); l(n => 0.0315, blue, none)
  lbl((w + 0.3, sy(82)), [if all 40 were normal], anchor: "west", fill: muted)
  lbl((w + 0.3, sy(20)), [*10 normal layers:* 21 GB], anchor: "west")
  lbl((w + 0.3, sy(0.0315)), [*30 linear layers:* 0.03 GB], anchor: "west")
})
#key[Linear attention keeps a summary of fixed size. It can forget. The other layers can look things up.]
#src[Calculated from the model's config, 16-bit numbers. @yang_gated_2024, #link("https://huggingface.co/Qwen/Qwen4-35B-A3B")[Qwen4 model card]]

== RWKV: no attention layers at all
#skippable
#fig({
  lbl((0, 3.6), [*RWKV-7:* only a state, in every layer], anchor: "west", size: 0.85em)
  for i in range(7) {
    let x = 1 + i * 3.3
    bx((x, 2.2), 2.3, 1, [state], c: blue, size: 0.7em)
    if i < 6 { arr((x + 1.2, 2.2), (x + 2.1, 2.2)) }
    lbl((x, 0.9), ([the], [cat], [sat], [on], [the], [mat], [...]).at(i), size: 0.75em)
  }
  lbl((0, -0.7), [*RWKV-8 (experimental):* add exact lookup without attention], anchor: "west", size: 0.85em)
  let ws = ([my], [cat], [Tom], [sleeps], [.], [Every], [day], [my], [cat])
  for (i, w) in ws.enumerate() { bx((1 + i * 2.35, -2.2), 2.2, 1, w, c: if i in (0, 1, 7, 8) { green } else if i == 2 { accent } else { luma(170) }, solid: i == 2, size: 0.7em) }
  bx((1 + 9 * 2.35, -2.2), 2.2, 1, [*Tom?*], c: accent, size: 0.7em)
  draw.line((1, -2.8), (1, -3.3), (3.35, -3.3), (3.35, -2.8), stroke: 1.5pt + green); draw.line((17.45, -2.8), (17.45, -3.3), (19.8, -3.3), (19.8, -2.8), stroke: 1.5pt + green)
  lbl((10.4, -3.4), [find the longest earlier match, suggest what followed it], size: 0.7em)
})
#key[Same memory and speed per token after a million tokens as after ten.]
#src[RWKV-7: #link("https://arxiv.org/abs/2503.14456")[Peng et al.], weights up to 13.3B (#link("https://huggingface.co/BlinkDL/rwkv7-g1")[December 2026]). RWKV-8: #link("https://github.com/BlinkDL/RWKV-LM")[project notes], no paper or large model yet.]
#speaker-note[RWKV-7's update is a close sibling of Gated DeltaNet. The price is exact recall over long texts, which a fixed state can't guarantee. The RWKV-8 lookup is called ROSA and uses a suffix automaton.]

== DeepSeek: most of the prompt stops halfway
#fig({
  cells((0, 3.4), 30, 5, 0.75, i => if i > 28 { accent } else { blue.lighten(35%) })
  lbl((1.9, 4), [prompt])
  arr((4.2, 1.2), (6, 1.2), w: 6pt, c: blue)
  bx((8.8, 1.2), 5.2, 4.6, [*first 20 layers* \ process every token], c: green, size: 0.85em)
  arr((11.6, 0), (15, 0), c: accent, w: 2pt)
  lbl((13.3, -0.7), [only the end], size: 0.65em)
  arr((11.6, 2.4), (15, 2.4), c: blue, w: 6pt)
  lbl((13.3, 3.1), [shared cache], size: 0.65em)
  bx((17.8, 1.2), 5.2, 4.6, [*last 20 layers* \ needed for decode], c: violet, size: 0.85em)
  arr((20.6, 1.2), (22.4, 1.2), c: accent); lbl((22.6, 1.2), [answer], anchor: "west", size: 0.8em)
})
#key[Prefill costs about half. Agents take in far more tokens than they generate.]
#src[@deepseekai_deepseekv41flash_2026]
#speaker-note[The paper says encoder and decoder, but both halves only look backwards. This is not the 2017 design.]

== CSA2: share the cache between layers
#fig({
  let own = (2, 8, 14, 20)
  lbl((0, 2.8), [*Usual:* every layer keeps its own], anchor: "west", size: 0.85em)
  cells((0, 2.1), 40, 40, 0.62, _ => accent)
  lbl((0, 0.4), [*DeepSeek:* four layers build a long-range cache, later layers reuse it], anchor: "west", size: 0.85em)
  cells((0, -0.3), 40, 40, 0.62, i => if i in own { accent } else { accent.lighten(82%) })
  lbl((0, -2.4), [Cache for 1M tokens], anchor: "west", size: 0.85em)
  draw.translate((8, -3.6))
  hbars((([Qwen4-35B], 21.5, [21.5 GB], blue), ([DeepSeek-V4.1-Flash], 0.93, [0.9 GB], accent)), 21.5, 12, h: 0.9, gap: 0.4)
})
#key[Almost 16 times more weights, with a cache 23 times smaller.]
#src[4x of this is number format: 4 bits instead of 16. DeepSeek also compresses keys and values, and each layer keeps a small cache of the last 128 tokens (not counted). Vendor figure @deepseekai_deepseekv41flash_2026. Qwen4: calculated from its config, 16-bit cache. Idea: @sun_you_2024]

== Which bottleneck does each part move?
#fig({
  let rows = (
    ([Mixture of experts], (-1, -1, 1)), ([Sparse attention], (-1, -1, 0)), ([Linear attention], (-1, -1, -1)),
    ([Smaller, shared KV cache], (0, -1, -1)), ([N-gram memory], (-1, 0, -1)), ([Four residual streams], (0, 1, 0)),
    ([Looping (next)], (1, 1, -1)), ([Speculative decoding (later)], (1, -1, 0)),
  )
  let notes = ([], [needs an indexer], [forgets details], [], [uses ordinary RAM], [better model], [fewer weights, not less cache], [uses idle compute])
  for (j, c) in ([Compute], [Bandwidth], [GPU memory]).enumerate() { lbl((10.6 + j * 4, 1.1), strong(c), size: 0.75em) }
  for (i, (name, vs)) in rows.enumerate() {
    let y = -i * 1.15
    lbl((8.3, y), name, anchor: "east", size: 0.75em)
    for (j, v) in vs.enumerate() {
      if v == 0 { bx((10.6 + j * 4, y), 3.8, 0.98, [], c: luma(215)) }
      else if v < 0 { bx((10.6 + j * 4, y), 3.8, 0.98, [#sym.arrow.b less], c: green, solid: true) }
      else { bx((10.6 + j * 4, y), 3.8, 0.98, [#sym.arrow.t more], c: accent) }
    }
    lbl((21, y), notes.at(i), anchor: "west", size: 0.65em, fill: muted)
  }
})
#src[Own summary, compared with a model of similar quality without the technique]

== Just the extra: looping
#fig({
  let blk(x, n, c) = cells((x, 0.6), n, n, 0.75, _ => c)
  blk(0, 6, dark); blk(5.4, 12, accent); blk(15.3, 6, dark)
  arr((14.2, 0.9), (14.2, 2.4), (5.6, 2.4), (5.6, 0.9), c: accent, w: 3pt)
  lbl((9.9, 3), [*three times through the same 12 layers*], size: 0.8em)
  lbl((20.4, 0.25), [48 passes \ from 24 layers], anchor: "west", size: 0.8em)
  draw.translate((5.6, -2.4))
  hbars((([1 pass], 68, [68 tokens/s], accent.lighten(50%)), ([2 passes], 49, [49], accent.lighten(25%)), ([3 passes], 38, [38], accent)), 68, 12, h: 0.9, gap: 0.35)
})
#key[More thinking per token without more weights. You pay in speed.]
#src[#link("https://thinkingmachines.ai/news/inkling-2-mini/")[Inkling 2 Mini]. GLM-5.4 runs 28 of its 78 layers twice. Speeds: #link("https://sebastianraschka.com/blog/2026/inkling-2-mini-base-looped-transformer.html")[Raschka], on a research version with variable loops.]

== Will looping become the default?
#skippable
#grid(columns: (1fr, 1fr), gutter: 2em, align: top,
  [
    *For*
    - Same quality for 7--18% less training compute (equal cost per token, weights and cache) @wang_smelt_2026
    - Each pass can pick different experts @lee_sparse_2026
  ],
  [
    *Against*
    - No such advantage for dense models @lee_sparse_2026
    - A repeated layer is worth less than a new one @schwethelm_how_2026
  ],
)
#key[My bet: yes, for mixture-of-experts models.]
