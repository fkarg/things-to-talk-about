#import "../theme.typ": *

= Modern architectures: MoE, lookup tables, and looping
#sofar[The standard design uses every weight for every token, so decode is bottlenecked by loading them.][How do current models get by with less?]

== Two models, two jobs
#lead[One model you could run yourself, one for a data centre. Both serve as examples from here on.]
#fig(s: 88%, {
  let k = 0.3
  let sq(x, y, v, c, solid: true) = draw.rect((x, y), (x + k * calc.sqrt(v), y + k * calc.sqrt(v)), fill: if solid { c } else { c.lighten(70%) }, stroke: 1pt + c)
  lbl((0, 8.6), [*Qwen4-35B-A3B*], anchor: "west", size: 0.9em)
  lbl((0, 7.85), [December 2026, for a good workstation], anchor: "west", fill: muted)
  sq(0, 0, 35, blue, solid: false); sq(0, 0, 3, accent)
  lbl((1, 2.5), [35B])
  sq(3.2, 0, 20, violet, solid: false); lbl((3.96, 2.5), [20B])
  lbl((10.5, 8.6), [*DeepSeek-V4.1-Flash*], anchor: "west", size: 0.9em)
  lbl((10.5, 7.85), [September 2026, for data centres], anchor: "west", fill: muted)
  sq(10.5, 0, 552, blue, solid: false); sq(10.5, 0, 16, accent)
  lbl((14.2, 4.3), [552B], size: 0.9em)
  sq(19.2, 0, 196, violet, solid: false); lbl((21.6, 2.4), [196B], size: 0.9em)
  draw.rect((0, -1.4), (0.5, -0.9), fill: blue.lighten(70%), stroke: 1pt + blue); lbl((0.7, -1.15), [stored weights], anchor: "west")
  draw.rect((7, -1.4), (7.5, -0.9), fill: accent, stroke: none); lbl((7.7, -1.15), [used per token: 3B and 16B], anchor: "west")
  draw.rect((17, -1.4), (17.5, -0.9), fill: violet.lighten(70%), stroke: 1pt + violet); lbl((17.7, -1.15), [lookup table (explained soon)], anchor: "west")
})
#key[Most of the weights go unused for any single token.]
#src["35B-A3B": 35 billion weights, about 3 billion active per token. From here on just Qwen4-35B. Areas to scale. @qwen_qwen4_2026 @deepseekai_deepseekv41flash_2026]
#speaker-note[Both have 40 layers and a context of 1M tokens. DeepSeek uses 8B per token in prefill and 16B in decode.]

== What has changed since the standard design
#fig(s: 94%, {
  let num(x, y, n) = { draw.circle((x, y), radius: 0.42, fill: accent, stroke: 1.5pt + white); lbl((x, y), text(fill: white, strong[#n]), size: 0.75em) }
  draw.rect((0, 1.4), (12.6, -4.4), stroke: (paint: muted, dash: "dashed")); lbl((12.4, -4.95), [one layer, #sym.times 40], anchor: "east", size: 0.7em, fill: muted)
  draw.line((-0.9, 0.4), (13, 0.4), stroke: 6pt + accent); arr((13, 0.4), (14, 0.4), c: accent, w: 6pt)
  lbl((3.1, 1), [residual stream], size: 0.65em)
  for (x, t, c) in ((3.1, [attention], green), (9.3, [MLP], blue)) {
    arr((x - 1.6, 0.4), (x - 1.6, -1.1)); bx((x - 0.2, -1.7), 4, 1.2, t, c: c, size: 0.75em); arr((x + 1.2, -1.1), (x + 1.2, 0.25))
  }
  bx((2.9, -3.5), 4, 1, [KV cache], c: violet, size: 0.7em); arr((2.9, -2.95), (2.9, -2.35), c: violet)
  bx((2.3, -5.8), 4.6, 1.1, [lookup table], c: violet, size: 0.7em); arr((0.45, -5.2), (0.45, 0.2), c: violet)
  arr((11.8, 1.5), (11.8, 2.5), (0.8, 2.5), (0.8, 1.5), c: dark)
  num(9.3 + 1.8, -1.7, 1); num(4.6, -5.8, 2); num(5.2, 0.95, 3); num(4.9, -1.7, 5); num(4.9, -3.5, 6); num(6.3, 2.5, 4)
  let row(i, t, d) = { let y = 2.2 - (i - 1) * 1.45; num(16, y, i); lbl((16.8, y + 0.28), strong(t), anchor: "west", size: 0.74em); lbl((16.8, y - 0.37), d, anchor: "west", size: 0.62em) }
  row(1, [Mixture of experts], [run only a small part of the MLP])
  row(2, [Lookup table], [look up names, don't work them out])
  row(3, [Four residual streams], [so that early results stay readable])
  row(4, [Skip or repeat layers], [less work, or fewer weights])
  row(5, [Cheaper attention], [move or read less of the past])
  row(6, [Smaller KV cache], [more conversations fit on a GPU])
})
#key[The 2017 structure is still intact, with a cheaper replacement for almost every part.]
#src[Schematic. 1 to 4 are this chapter, 5 and 6 the next. Both models use 1, 2, 3, 5 and 6, each in its own way. Skipping layers is from DeepSeek, repeating them from other models.]

== Mixture of experts: store a lot, run a little
#lead(n: 1)[*MLP.* Most of a model's weights live here. Splitting it into many small "experts" lets each token activate only a handful.]
#fig(s: 88%, {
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
  lbl((13.9, 4.5), [256 experts in this layer, *8* chosen for this token])
})
#key[Per token: compute for 3B weights, memory for 35B.]
#src[An expert is a small MLP. Drawn: Qwen4-35B, plus one expert that always runs. DeepSeek V4.1: 6 of 384. Chosen again in every layer, for every token. With many users at once, nearly all experts are loaded, but the users share that load. @shazeer_outrageously_2017 @dai_deepseekmoe_2024]
#speaker-note["35B-A3B" means 35 billion weights stored, about 3 billion active per token. Routing has to stay balanced: without load-balancing during training, a few experts capture all the traffic while the rest collapse, and at inference GPUs stall waiting on whichever expert is hottest. The always-on shared expert handles common patterns every token needs, letting the routed experts specialise instead of duplicating the basics.]

== Recognising a name costs several layers
#lead(n: 2)[*Lookup table.* Layers also spend work on things that never change, like the meaning of a name.]
#fig(s: 86%, {
  lbl((0, 5.2), [The model reads "Diana, Princess of *Wales*". What does it take "Wales" for?], anchor: "west", size: 0.85em)
  let w = 3.7
  let xs = range(6).map(i => 3.2 + i * w)
  let lane(y, c) = for (i, x) in xs.enumerate() {
    bx((x + w / 2 - 0.2, y), w - 0.4, 0.9, [layer #(i + 1)], c: c.at(i), solid: true, size: 0.65em)
    if i < 5 { arr((x + w - 0.42, y), (x + w - 0.02, y), w: 1.2pt) }
  }
  lbl((2.8, 3.3), [*Normal \ model*], anchor: "east", size: 0.75em)
  lane(3.3, (blue,) * 6)
  let say(i, n, t) = { let a = xs.at(i); let b = xs.at(i + n - 1) + w - 0.4; draw.line((a, 2.55), (b, 2.55), stroke: 1.5pt + muted); lbl(((a + b) / 2, 1.85), t, size: 0.62em) }
  say(0, 2, [a country in the UK]); say(2, 1, [a country \ in Europe]); say(3, 1, [a royal title]); say(4, 1, [wife of the \ Prince of Wales]); say(5, 1, [*Diana*])
  lbl((2.8, -0.9), [*With a \ lookup table*], anchor: "east", size: 0.75em)
  lane(-0.9, (blue, accent, green, green, green, green))
  bx((8.8, -3.2), 9.6, 1.1, [table entry for "Princess of Wales"], c: violet, size: 0.68em)
  arr((xs.at(1) + 1.6, -2.6), (xs.at(1) + 1.6, -1.45), c: violet, w: 2.5pt)
  lbl(((xs.at(2) + xs.at(5) + w) / 2, -1.9), [free for other work], size: 0.7em, fill: green)
})
#key[Static phrases always mean the same thing—store them in a table instead of recomputing them every time.]
#src[Top: read out of a 13B model, shortened. Bottom: schematic. DeepSeek calls its table Engram. The technical term is n-gram memory: n-gram means n words in a row. @cheng_conditional_2026]
#speaker-note[Attention and MLP in the early layers slowly combine the words into one meaning. The table does that in one step. It only sees the last two to four tokens, so it returns the title "Princess of Wales", not Diana. A learned gate decides whether to use the entry, since most word combinations are not names. In the paper, layer 5 with the table looks like about layer 12 without it. When the table is switched off afterwards, trivia questions keep only 29% of their score, but reading comprehension 81 to 93%: the table holds facts.]

== The table sits in ordinary RAM
#lead(n: 2)[*Lookup table.* The table is huge, yet each token only needs a few rows—small enough to live in host RAM instead of GPU memory.]
#fig(s: 85%, {
  bx((3.6, 0), 7.2, 4.6, [*ordinary RAM* \ \ table: 196 GB], c: violet, size: 0.85em)
  arr((7.5, 0), (13.7, 0), c: violet, w: 2.5pt)
  lbl((10.6, 1), [*12 kB* per token], size: 0.75em); lbl((10.6, -1), [fetched while \ layer 1 is running], size: 0.65em)
  bx((17.6, 0), 7.6, 4.6, [*GPU* \ \ use the entry or ignore it: \ a learned gate decides], c: accent, size: 0.8em)
  draw.translate((8.4, -4.2))
  hbars((([no table], 6316, [6,316 tokens/s], luma(170)), ([table in RAM], 6140, [6,140 tokens/s], violet)), 6316, 9.5, h: 0.8, gap: 0.3)
})
#key[This buys extra factual knowledge in cheap host RAM, with almost no cost to speed or GPU memory.]
#src[Top: DeepSeek-V4.1-Flash (September 2026), transfer calculated from its config. Bottom: 8B test model with a 100B table. @deepseekai_deepseekv41flash_2026 @cheng_conditional_2026]
#speaker-note[Deterministic n-gram hashing maps the raw token sequence directly to host RAM addresses before layer 1 finishes, so the runtime can prefetch the rows over PCIe in the background and hide the transfer latency—costing under 3 percent of throughput. At the same weight count and compute, a 27B model with the table scored 3.4 points higher on MMLU and 3 points higher on HumanEval. Qwen4 has its own 20B variant.]

== The residual stream gets crowded
#lead(n: 3)[*Residual stream.* All layers pass on their results through one vector per token.]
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
#key[Every layer adds into the same vector, so early contributions get drowned out.]
#src[Schematic, as if all contributions were equally large. @he_deep_2016 @qiu_design_2026]

== Four residual streams keep early results readable
#lead(n: 3)[*Residual stream.* Both models now carry four vectors per token instead of one.]
#fig({
  let cs = (accent, blue, green, violet)
  let rw = (3.5pt, 1pt, 2.2pt, 0.7pt); let ww = (0.8pt, 3.2pt, 1pt, 2pt)
  for (i, c) in cs.enumerate() {
    let y = 3 - i * 0.8
    arr((0, y), (11.5, y), c: c, w: 4pt)
    draw.line((1.6 + i * 0.4, y), (1.6 + i * 0.4, -1), stroke: (paint: c, thickness: rw.at(i)))
    arr((7.6 + i * 0.5, -1), (7.6 + i * 0.5, y - 0.1), c: dark, w: ww.at(i))
  }
  bx((5.4, -1.8), 8.6, 1.5, [layer], size: 0.85em)
  lbl((1.3, -0.3), [reads: \ a bit of each], anchor: "east", size: 0.65em); lbl((9.7, -0.3), [writes: \ a bit to each], anchor: "west", size: 0.65em)
  draw.translate((18, 1.7))
  lbl((-1.9, 1.9), [What layer 15 reads: \ *how much of it came from layer 1?*], anchor: "west", size: 0.72em)
  hbars((([one stream], 2, [2%], luma(170)), ([four streams], 13.8, [14%], accent)), 13.8, 5.2, h: 1, gap: 0.6)
})
#key[Layer 15 retains 14% of layer 1's output instead of 2%.]
#src[Hardly any extra compute, but more memory traffic. Right: one selected example from a Qwen research model, measured by its makers @qiu_design_2026. DeepSeek's version also mixes the streams, called manifold-constrained hyper-connections (mHC) @xie_mhc_2025. Original idea: @zhu_hyperconnections_2024. Alternative: Attention Residuals @kimi_attnres_2026.]
#speaker-note[Line width: how strongly it reads or writes, learned and schematic here. Qwen reports an average of 54.7 instead of 50.9 on nine benchmarks. In mHC the mixing is constrained so that training stays stable. Kimi's Attention Residuals (March 2026) un-crowd the stream another way: rather than widening it into four streams, each layer attends selectively over earlier layer outputs.]

== DeepSeek V4.1: the prompt only needs half the layers
#lead(n: 4)[*Whole layers.* Normally every token passes through every layer, but most prompt tokens don't need the full stack.]
#fig({
  cells((0, 3.4), 30, 5, 0.75, i => if i > 28 { accent } else { blue.lighten(35%) })
  lbl((1.9, 4), [prompt])
  arr((4.2, 1.2), (6, 1.2), w: 6pt, c: blue)
  bx((8.8, 1.2), 5.2, 4.6, [*first 20 layers* \ process every token], c: green, size: 0.85em)
  arr((11.6, 0), (15, 0), c: accent, w: 2pt)
  lbl((13.3, -0.95), [only the last \ 128 tokens], size: 0.65em)
  arr((11.6, 2.4), (15, 2.4), c: blue, w: 6pt)
  lbl((13.3, 3.35), [keys and values \ for later layers], size: 0.65em)
  bx((17.8, 1.2), 5.2, 4.6, [*last 20 layers* \ needed for decode], c: violet, size: 0.85em)
  arr((20.6, 1.2), (22.4, 1.2), c: accent); lbl((22.6, 1.2), [answer], anchor: "west", size: 0.8em)
})
#key[Halving prefill compute pays off most for agent workloads, which read far more than they write.]
#src[DeepSeek-V4.1-Flash (September 2026): 8B weights active per prompt token, 16B per generated token. The later layers use keys and values made by the first half. Their own short-range attention needs the last 128 tokens. @deepseekai_deepseekv41flash_2026]
#speaker-note[This works because the later layers build their long-range keys and values from the output of layer 20 rather than from their own input. The paper calls the two halves encoder and decoder, though both are causal (backward-looking), unlike the 2017 encoder-decoder architecture.]

== Looping: use the same layers three times
#lead(n: 4)[*Whole layers.* The opposite idea: send every token through some layers more than once.]
#fig(s: 82%, {
  let blk(x, n, c) = cells((x, 0.6), n, n, 0.75, _ => c)
  blk(0, 6, dark); blk(5.4, 12, accent); blk(15.3, 6, dark)
  arr((14.2, 0.9), (14.2, 2.4), (5.6, 2.4), (5.6, 0.9), c: accent, w: 3pt)
  lbl((9.9, 3), [*three times through the same 12 layers*], size: 0.8em)
  lbl((20.4, 0.25), [48 passes \ from 24 layers], anchor: "west", size: 0.8em)
  draw.translate((3.4, -2.6))
  lbl((-2, 1.2), [*speed*], anchor: "west", size: 0.7em); hbars((([1 pass], 68, [68 tokens/s], accent.lighten(50%)), ([2 passes], 49, [49], accent.lighten(25%)), ([3 passes], 38, [38], accent)),  68, 6.5, h: 0.85, gap: 0.35)
  draw.translate((13.2, 0))
  lbl((-2, 1.2), [*longest task solved in its head*], anchor: "west", size: 0.7em)
  hbars((([1 pass], 16, [16 seconds], blue.lighten(50%)), ([3 passes], 37, [37 seconds], blue)), 37, 4.6, h: 0.85, gap: 0.35)
})
#key[More compute per token without extra weights, at the cost of slower generation.]
#src[Right: time a person would need for the task, solved without writing out any reasoning. Inkling 2 Mini (November 2026), measured by its maker @thinkingmachines_inkling2mini_2026. GLM-5.4 (November 2026) runs 28 of its 78 layers twice. Speeds: @raschka_inkling_2026. Both charts on a research version with variable loops.]

== Will looping become the default?
#lead(n: 4)[*Whole layers.* What speaks for reusing layers, and what against it?]
#skippable
#fig(s: 92%, {
  // Left panel: Dense model — Against
  draw.rect((0, -4.55), (12.1, 3.65), radius: 0.18, fill: red.lighten(95%), stroke: 1.2pt + red.lighten(30%))
  lbl((6.05, 3.05), [*Dense model* — #text(fill: red)[*Against*]], size: 0.78em)

  // Solid blue MLP block
  bx((6.05, 0.15), 4.6, 2.2, [*same MLP* \ all weights active], c: blue, solid: true, size: 0.74em)

  // Pass 1 (blue) in and out
  arr((0.65, 0.65), (3.6, 0.65), c: blue, w: 2pt)
  lbl((1.45, 1.05), [pass 1], size: 0.64em, fill: blue)
  draw.line((8.45, 0.65), (9.9, 0.65), stroke: 2pt + blue)

  // Loop-back into Pass 2 (orange)
  arr((9.9, 0.65), (9.9, 2.0), (2.55, 2.0), (2.55, -0.35), (3.6, -0.35), c: accent, w: 2pt)
  lbl((6.2, 2.3), [pass 2 (same weights)], size: 0.64em, fill: accent)
  arr((8.45, -0.35), (11.2, -0.35), c: accent, w: 2pt)

  // Caption bar (left)
  draw.rect((0.55, -4.15), (11.55, -2.35), radius: 0.12, fill: red.lighten(88%), stroke: 0.9pt + red.lighten(40%))
  draw.content((6.05, -3.25), box(width: 10.3cm, align(center, text(size: 0.66em, fill: dark)[
    No advantage without experts; a repeated layer is worth less than a new one
  ])))

  // Right panel: MoE model — For
  draw.rect((13.1, -4.55), (25.2, 3.65), radius: 0.18, fill: green.lighten(95%), stroke: 1.2pt + green)
  lbl((19.15, 3.05), [*MoE model* — #text(fill: green)[*For*]], size: 0.78em)

  // Compact 6x4 expert grid
  let p1 = (1, 10, 13)
  let p2 = (4, 16, 20)
  let (gx, gy, gs) = (18.95, 1.45, 0.64)
  cells((gx, gy), 24, 6, gs, i => if i in p1 { blue } else if i in p2 { accent } else { luma(222) })
  lbl((gx + 3 * gs - 0.05, 1.92), [different experts per pass], size: 0.64em, fill: green)

  // Router pass boxes
  bx((15.3, 0.9), 2.5, 0.95, [*pass 1*], c: blue, size: 0.68em)
  bx((15.3, -0.5), 2.5, 0.95, [*pass 2*], c: accent, size: 0.68em)

  // Routing arrows from Pass 1 (blue) and Pass 2 (orange)
  for i in p1 {
    let tx = gx + calc.rem(i, 6) * gs + gs * 0.43
    let ty = gy - calc.quo(i, 6) * gs - gs * 0.43
    arr((16.6, 0.9), (tx - 0.25, ty), c: blue, w: 1.4pt)
  }
  for i in p2 {
    let tx = gx + calc.rem(i, 6) * gs + gs * 0.43
    let ty = gy - calc.quo(i, 6) * gs - gs * 0.43
    arr((16.6, -0.5), (tx - 0.25, ty), c: accent, w: 1.4pt)
  }

  // Loop-back arrow from Pass 1 output to Pass 2 router
  arr((23.0, 0.9), (24.0, 0.9), (24.0, -1.65), (15.3, -1.65), (15.3, -1.05), c: accent, w: 1.8pt)
  lbl((19.65, -1.95), [loop back], size: 0.6em, fill: accent)

  // Callout bar (right)
  draw.rect((13.65, -4.15), (24.65, -2.35), radius: 0.12, fill: green.lighten(84%), stroke: 1pt + green)
  draw.content((19.15, -3.25), box(width: 10.3cm, align(center, text(size: 0.66em, fill: dark)[
    *7–18% less training compute* for equal weights, KV cache, and quality
  ])))
})
#key[My bet: yes, for mixture-of-experts models.]
#src[Dense vs. MoE looping: @lee_sparse_2026; repeated vs. fresh layers: @schwethelm_how_2026; compute-matched MoE scaling: @wang_smelt_2026.]
