#import "../theme.typ": *

= Long context: sparse, linear, and compressed attention
#sofar[A token now needs only a few of the weights. But attention still looks at every earlier token, and the KV cache grows with each one.][How can a model handle a million tokens?]

== FlashAttention: same result, less traffic
#lead(n: 5)[*Attention.* Every token is scored against all earlier ones. First, do that efficiently: the table of scores is too big for the small, fast memory inside the chip.]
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
  lbl((9.7, -5.1), [keep running totals, \ drop the tile], size: 0.65em, fill: muted)
})
#key[Exact attention: every score is still computed, but the full score matrix never hits GPU memory.]
#src[For 100,000 tokens the table would take 20 GB per head (16-bit). First version 2022 @dao_flashattention_2022, version 4 for the B200 in March 2026 @zadouri_flashattention4_2026]
#speaker-note[It saves HBM bandwidth rather than FLOPs: doubling the sequence length still quadruples the number of scores. FlashAttention-4 (March 2026) reaches up to 1,613 trillion 16-bit operations per second on a B200, 71 percent of peak. It was needed because the B200 doubled matrix-multiply throughput while leaving exponential/softmax units and on-chip shared-memory bandwidth behind, turning them into the bottleneck. NVIDIA's own library is about as fast by now.]

== Sparse attention: an index over the past
#lead(n: 5)[*Attention.* FlashAttention moves less data, but still computes every score. Sparse attention skips most of them.]
#fig({
  let hit = (0, 1, 7, 15, 16, 28, 37, 38, 47)
  let row(y, title, f) = {
    lbl((0, y + 0.85), title, anchor: "west", size: 0.85em)
    cells((0, y + 0.3), 48, 48, 0.45, f)
    bx((23.8, y), 2.2, 1, [new], c: accent)
  }
  row(0, [*Full attention:* read every earlier token], i => blue)
  row(-5, [], i => if i in hit { blue } else { luma(225) })
  lbl((0, -6.1), [*Sparse attention:* read only the best matches], anchor: "west", size: 0.85em)
  bx((10.8, -2.6), 11, 1.1, [*indexer:* cheap first look at all of them], c: green)
  for i in hit { draw.line((10.8, -3.15), (i * 0.45 + 0.2, -4.7), stroke: 1pt + green) }
})
#key[Scan everything cheaply, then read only what looks relevant.]
#src[Qwen4 (December 2026) reads up to 2,048 tokens @qiu_design_2026. DeepSeek V4.1 (September 2026) reads 512 entries of one or two tokens, plus always the last 128 tokens @deepseekai_deepseekv41flash_2026.]

== Linear attention: a memory that doesn't grow
#lead(n: 5)[*Attention.* Sparse attention reads less, but still has to store every token. Linear attention doesn't even do that.]
#fig({
  let cols = (([512 tokens], 1.0, [1 MB]), ([10,000 tokens], 3.2, [20 MB]), ([1 million tokens], 11, [2 GB]))
  let xs = (5.4, 9.6, 15)
  for ((t, w, m), x) in cols.zip(xs) {
    lbl((x, 3.6), strong(t), anchor: "west", size: 0.75em)
    let n = calc.max(1, int(w / 0.5))
    for i in range(n) { draw.rect((x + i * 0.5, 1.2), (x + i * 0.5 + 0.42, 2.4), fill: accent, stroke: none) }
    lbl((x, 0.65), m, anchor: "west", size: 0.75em)
    draw.rect((x, -2.5), (x + 1, -1.5), fill: blue, stroke: none)
    lbl((x, -3.05), [1 MB], anchor: "west", size: 0.75em)
  }
  lbl((4.7, 1.8), [*Normal attention* \ keeps every token], anchor: "east", size: 0.8em)
  lbl((4.7, -2), [*Linear attention* \ keeps one table \ and updates it], anchor: "east", size: 0.8em)
})
#key[Past 512 tokens, the fixed-size state table is always smaller than a KV cache.]
#src[Memory of a single layer in Qwen4-35B, 16-bit, calculated from its config. Drawn sizes are not to scale. "Linear": the total work grows in step with the text, not with its square. @yang_gated_2024]
#speaker-note[Normal: 2 key/value heads x 256 numbers x 2 (key and value) x 2 bytes = 2 kB per token. Gated DeltaNet: 32 heads, each with a table of 128 x 128 numbers x 2 bytes = 1 MB, regardless of length. One serving catch: a standard KV cache can be sliced at any token boundary for prefix caching, whereas a recurrent fixed-size table overwrites itself in place and must be snapshotted at checkpoints if you want to reuse a prefix mid-conversation.]

== How linear attention works: write into a table, then ask it
#lead(n: 5)[*Attention.* The idea stays the same: a query looks for a matching key and gets its value. Only the storage is different.]
#fig({
  bx((2.6, 0), 5.2, 2.4, ["My cat is 3. \ My dog is 8."], c: dark, size: 0.85em); lbl((2.6, 1.8), [text], size: 0.7em, fill: muted)
  arr((5.4, 0), (8.4, 0), w: 2.5pt); lbl((6.9, 0.6), [write], size: 0.75em)
  lbl((10.2, 1.8), [key], size: 0.7em, fill: muted); lbl((12.9, 1.8), [value], size: 0.7em, fill: muted)
  for (i, (k, v)) in (([cat's age], [3]), ([dog's age], [8])).enumerate() { let y = 0.65 - i * 1.3; bx((10.2, y), 3.2, 1.15, k, c: luma(150), size: 0.75em); bx((12.9, y), 1.9, 1.15, strong(v), c: blue, solid: true, size: 0.85em) }
  lbl((11.2, -1.8), [table of fixed size], size: 0.7em)
  arr((17.6, 0.65), (14.1, 0.65), c: accent, w: 2.5pt); lbl((15.9, 1.2), [ask], size: 0.75em)
  arr((14.1, -0.65), (17.6, -0.65), c: blue, w: 2.5pt); lbl((15.9, -1.2), [*3*], size: 0.9em)
  bx((20.8, 0), 6.2, 2.4, ["How old is the cat?"], c: accent, size: 0.85em); lbl((20.8, 1.8), [query], size: 0.7em, fill: muted)
})
#key[Once a token is written into the table, the token itself is discarded.]
#src[Simplified. A real table has no named rows: keys, values and queries are vectors, and all facts are stored on top of each other in one grid of numbers. @yang_gated_2024]
#speaker-note[Normal attention keeps a separate key and value for each token and compares the query with all of them. Here, key times value (an outer product) is added into a matrix, and reading is a multiplication of that matrix with the query. Each head has its own table.]

== Gated DeltaNet: what if a fact changes?
#lead(n: 5)[*Attention.* Next sentence: *"My cat is now 4."* The variant of linear attention in Qwen4 is built to handle this.]
#fig(s: 88%, {
  let tab(x, y, a, b, ca, cb) = for (i, (k, v, c)) in (([cat's age], a, ca), ([dog's age], b, cb)).enumerate() {
    let yy = y + 0.6 - i * 1.2
    bx((x + 1.45, yy), 2.9, 1.05, k, c: luma(150), size: 0.7em); bx((x + 3.9, yy), 1.8, 1.05, strong(v), c: c, size: 0.8em)
  }
  let pale = blue.lighten(45%)
  tab(0, -1, [3], [8], blue, blue); lbl((2.4, 0.75), [table so far], size: 0.7em, fill: muted)
  arr((5.1, -0.6), (7.4, 1.4), w: 2pt); arr((5.1, -1.4), (7.4, -3), w: 2pt)
  lbl((7.8, 3), [*Older linear attention* just adds], anchor: "west", size: 0.78em)
  tab(7.8, 1.4, [7], [8], red, blue); lbl((13, 2), [3 + 4 = 7: *wrong*], anchor: "west", size: 0.75em)
  lbl((7.8, -1.4), [*Gated DeltaNet* fades, then corrects], anchor: "west", size: 0.78em)
  tab(7.8, -3, [2.7], [7.2], pale, pale); lbl((10.2, -4.6), [1. everything × 0.9], size: 0.68em)
  arr((13, -3), (17.6, -3), w: 2pt); lbl((15.3, -2.45), [2. from 2.7 go], size: 0.68em); lbl((15.3, -3.5), [90% of the way to 4], size: 0.68em)
  tab(18, -3, [3.87], [7.2], accent, pale); lbl((20.4, -4.6), [*nearly right*], size: 0.75em)
})
#key[New facts overwrite old ones, at the cost of unmentioned facts slowly fading.]
#src[Invented numbers. *Gated:* for every token, the model decides how much to fade and how strongly to write. *Delta:* it writes only the difference to what is already stored. @yang_gated_2024 @qiu_design_2026]
#speaker-note[As code: table *= fade; error = new_value - table[key]; table[key] += strength * error. In Qwen4-35B a key is a vector of 128 numbers, and similar keys blur into each other. Kimi K3.1 Pro uses a close relative in 69 of its 93 layers.]

== Mamba: the same kind of table, a simpler update
#lead(n: 5)[*Attention.* Mamba comes from another line of research, but ends up with a similar table. The same sentence, *"My cat is now 4"*, in all three:]
#fig(s: 92%, {
  let tab(x, y, a, b, ca) = for (i, (k, v, c)) in (([cat's age], a, ca), ([dog's age], b, blue.lighten(45%))).enumerate() {
    let yy = y - i * 1.15
    bx((x + 1.45, yy), 2.9, 1.02, k, c: luma(150), size: 0.7em); bx((x + 3.95, yy), 1.9, 1.02, strong(v), c: c, size: 0.8em)
  }
  for (i, (n, how, a, b, c)) in (([Older linear attention], [add], [7], [8], red), ([Mamba], [fade, then add], [6.7], [7.2], violet), ([Gated DeltaNet], [fade, then correct], [3.87], [7.2], accent)).enumerate() {
    let x = i * 8.6
    lbl((x + 2.45, 1.9), strong(n), size: 0.78em); lbl((x + 2.45, 1.15), how, size: 0.7em)
    tab(x, 0, a, b, c)
  }
  lbl((0, -2.8), [*Memory of one layer* in Nemotron 3.5 Super (October 2026)], anchor: "west", size: 0.78em)
  for (i, (n, a, b, c)) in (([attention], [1 MB after 1,000 tokens], [1 GB after a million], accent), ([Mamba], [2 MB after 1,000 tokens], [2 MB after a million], violet)).enumerate() {
    let y = -3.8 - i * 0.95
    lbl((3.6, y), strong(n), anchor: "east", size: 0.72em); bx((7.8, y), 7.4, 0.8, a, c: c, size: 0.68em); bx((16, y), 7.4, 0.8, b, c: c, solid: true, size: 0.68em)
  }
})
#key[Like DeltaNet, Mamba uses a fixed-size state table, but old entries only clear through global decay.]
#src[Same invented numbers as before: fade × 0.9. Real models learn the fading anew for every token. Mamba-2 (2024), after @yang_gated_2024. Memory calculated from the config @nvidia_nemotron35_2026, 16-bit.]
#speaker-note[To replace the cat's age completely, Mamba has to fade strongly, and then the dog's age fades as well: the decay applies to the whole table of a head. Gated DeltaNet can correct one entry. Nemotron: Mamba state 128 heads x 64 x 128 numbers x 2 bytes = 2.1 MB per layer. Attention: 2 key/value heads x 128 x 2 x 2 bytes = 1 kB per token and layer.]

== Qwen4: three layers summarise, the fourth looks up
#lead(n: 5)[*Attention.* Fixed-size tables lose fine detail while sparse attention still needs a growing cache, so Qwen4 combines both.]
#fig(s: 85%, {
  for i in range(40) {
    draw.rect((i * 0.6, 6.2), (i * 0.6 + 0.5, 6.9), stroke: none, fill: if calc.rem(i, 4) == 3 { accent } else { blue })
  }
  lbl((0, 7.4), [40 layers: 30 with #text(fill: blue)[*Gated DeltaNet*], 10 with #text(fill: accent)[*sparse attention*]], anchor: "west", size: 0.75em)
  let (w, h) = (15, 4.4)
  let sx = scale-fn((1000, 1000000), w, log: true)
  let sy = scale-fn((0.01, 100), h, log: true)
  axes(w, h, ((1000, [1k]), (10000, [10k]), (100000, [100k]), (1000000, [1M])), ((0.01, [10 MB]), (0.1, [100 MB]), (1, [1 GB]), (10, [10 GB]), (100, [100 GB])), sx, sy, xlabel: [tokens in the conversation (log scale)], ylabel: [memory per conversation (log scale)])
  let l(f, c, d) = draw.line((0, sy(f(1000))), (w, sy(f(1000000))), stroke: (paint: c, thickness: 3pt, dash: d))
  l(n => n * 81920 / 1e9, muted, "dashed"); l(n => n * 20480 / 1e9, accent, none); l(n => 0.0315, blue, none)
  lbl((w + 0.3, sy(82)), [if all 40 had attention: 86 GB], anchor: "west", fill: muted)
  lbl((w + 0.3, sy(20)), [*10 attention layers:* 21 GB], anchor: "west")
  lbl((w + 0.3, sy(0.0315)), [*30 DeltaNet layers:* 0.03 GB], anchor: "west")
})
#key["Attention is All You Need"—in Qwen4, only a quarter of the layers still use standard attention.]
#src[Qwen4-35B (December 2026), at 1 million tokens. Calculated from its config, 16-bit numbers. @yang_gated_2024 @qwen_qwen4_2026]
#speaker-note[At 1M tokens, the 30 DeltaNet layers hold ~30 MB combined while the 10 sparse-attention layers take 21 GB—four times less than an all-attention 40-layer model at 86 GB.]

== RWKV: what if no layer keeps the tokens?
#skippable
#lead(n: 5)[*Attention.* Qwen4 uses linear attention in most layers. RWKV, an open-source model family, uses a close relative in *all* of them.]
#fig(s: 92%, {
  lbl((9.6, 2.1), [*layers*], size: 0.75em); lbl((16.8, 2.1), [*memory for \ 1 million tokens*], size: 0.7em); lbl((22.6, 2.1), [*a detail from \ far back is ...*], size: 0.7em)
  let row(y, n, sub, f, m, d) = {
    lbl((4.7, y + 0.3), strong(n), anchor: "east", size: 0.8em); lbl((4.7, y - 0.4), sub, anchor: "east", size: 0.62em, fill: muted)
    for i in range(16) { draw.rect((5.4 + i * 0.53, y - 0.45), (5.4 + i * 0.53 + 0.46, y + 0.45), fill: if f(i) { accent } else { blue }, stroke: none) }
    lbl((16.8, y), strong(m), size: 0.95em); lbl((22.6, y), d, size: 0.72em)
  }
  row(0.2, [Only normal attention], [Qwen4-35B, if built that way], i => true, [86 GB], [stored in every layer])
  row(-1.7, [Qwen4-35B], [December 2026], i => calc.rem(i, 4) == 3, [21 GB], [stored in every \ fourth layer])
  row(-3.6, [RWKV-7 13.3B], [December 2026], i => false, [0.03 GB], [there only if it \ survived in the table])
  draw.rect((5.4, -4.9), (5.85, -5.35), fill: accent, stroke: none); lbl((6.1, -5.12), [keeps every token], anchor: "west", size: 0.68em)
  draw.rect((11.6, -4.9), (12.05, -5.35), fill: blue, stroke: none); lbl((12.3, -5.12), [keeps one table of fixed size], anchor: "west", size: 0.68em)
})
#key[No KV cache at all: equally fast after ten tokens and after a million.]
#src[Calculated from the published models, 16-bit. Number of layers not to scale. RWKV is named after its four main parts: receptance (similar to a query), weight (how fast to forget), key and value. @peng_rwkv7_2025 @blinkdl_rwkv7g1_2026]
#speaker-note[RWKV-7's update is a close sibling of Gated DeltaNet: fade, then correct. 13.3B: 61 layers x 66 x 4,096 numbers x 2 bytes = 33 MB. Project under the Linux Foundation AI & Data, started by Bo Peng. The architecture is from March 2025, the weights are updated regularly. RWKV-8 is experimental, without a paper or a large model so far. It adds ROSA: find the longest earlier passage that matches the current one, and suggest what followed it. That needs the earlier text, so its memory grows again.]

== The KV cache is a grid: layers × tokens
#lead(n: 6)[*KV cache.* Layers that keep every token store a key and a value for each. This limits how many conversations fit on a GPU.]
#fig({
  let (sx, sy) = (0.95, 0.7)
  for r in range(7) { for c in range(14) { draw.rect((c * sx, -r * sy), (c * sx + sx * 0.88, -r * sy - sy * 0.86), stroke: none, fill: if r == 2 and c == 13 { accent } else { accent.lighten(65%) }) } }
  lbl((6.6, 0.55), [tokens in the conversation #sym.arrow.r], size: 0.75em); lbl((-0.3, -2.4), [layers], anchor: "east", size: 0.75em)
  draw.line((13.2, -1.7), (15, 0.7), stroke: 1pt + accent); draw.line((13.2, -2), (15, -0.9), stroke: 1pt + accent)
  bx((16.6, -0.1), 3.2, 1.6, [one key + one value], c: accent, size: 0.65em)
  let way(i, n, t, ex) = { let y = -2.2 - i * 1.55; lbl((15, y), [*#n.* #t], anchor: "west", size: 0.8em); lbl((15.7, y - 0.65), ex, anchor: "west", size: 0.62em, fill: muted) }
  way(0, 1, [smaller cells], [fewer or compressed keys and values, fewer bits])
  way(1, 2, [several tokens share a cell], [neighbouring tokens are merged into one entry])
  way(2, 3, [several layers share a row], [a layer reuses what an earlier one stored])
})
#key[Three ways to shrink it, and their savings multiply.]
#speaker-note[Way 1: GQA and MLA, next slide. Way 2: CSA (compressed sparse attention) in DeepSeek V4. Way 3: added by CSA2 in V4.1. Gated DeltaNet goes further and replaces the rows of most layers by a table of fixed size.]

== Smaller cells: share keys and values, or compress them
#lead(n: 6)[*KV cache.* Each layer looks things up with many heads in parallel. Do they all need their own keys and values?]
#skippable
#fig({
  let qs(x0, n, s, c) = for i in range(n) { draw.rect((x0 + i * s, 2), (x0 + i * s + s * 0.84, 3), fill: c, stroke: none) }
  lbl((0, 4.6), [*Share:* grouped-query attention (GQA)], anchor: "west", size: 0.78em)
  qs(0, 16, 0.65, blue)
  for g in range(2) { let cx = 2.55 + g * 5.2; draw.rect((cx - 0.8, -0.6), (cx + 0.8, 0.4), fill: accent, stroke: none); for i in range(8) { draw.line((g * 5.2 + i * 0.65 + 0.27, 1.95), (cx, 0.45), stroke: 0.8pt + muted) } }
  lbl((5.1, 3.5), [16 query heads], size: 0.65em); lbl((5.1, -1.1), [2 key/value heads stored], size: 0.65em)
  lbl((5.1, -2.3), [*8x smaller* in Qwen4-35B (December 2026)], size: 0.85em)
  let x = 14
  lbl((x, 4.6), [*Compress:* multi-head latent attention (MLA)], anchor: "west", size: 0.78em)
  draw.rect((x, 2), (x + 10, 3), fill: blue, stroke: none); lbl((x + 5, 3.5), [keys and values: 32,768 numbers], size: 0.65em)
  draw.line((x, 1.95), (x + 4.9, 0.45), stroke: 0.8pt + muted); draw.line((x + 10, 1.95), (x + 5.1, 0.45), stroke: 0.8pt + muted)
  draw.rect((x + 4.91, -0.6), (x + 5.09, 0.4), fill: accent, stroke: none)
  lbl((x + 5, -1.1), [576 numbers stored], size: 0.65em)
  lbl((x + 5, -2.3), [*57x smaller* in GLM-5.4 (November 2026)], size: 0.85em)
})
#key[Fewer stored numbers per token and layer while keeping the full set of query heads.]
#src[Compared with one key and value per query head. Calculated from the config files. @ainslie_gqa_2023 @deepseekai_deepseekv2_2024]
#speaker-note[MLA rebuilds full keys and values from the compressed vector when they are needed, so it trades compute for memory. GLM: 64 heads x 256 numbers x 2 = 32,768, stored as 512 plus 64 for the position.]

== DeepSeek V4.1 does all three: 55x smaller
#lead(n: 6)[*KV cache.* DeepSeek-V4.1-Flash combines all three ways. What it stores per token, step by step:]
#fig(s: 86%, {
  let rows = (
    ([Each of the 38 layers that look far back keeps its own cache], 48.6, [48.6 kB], luma(170)),
    ([*Layers share a row:* 4 layers build it, the others reuse it], 5.12, [5.1 kB], accent),
    ([*Tokens share a cell:* in 3 of those 4, two tokens per entry], 3.2, [3.2 kB], accent),
    ([*Smaller cells:* 4 bits instead of 16, plus shared scales], 0.89, [*0.89 kB*], accent),
  )
  for (i, (t, v, s, c)) in rows.enumerate() {
    let y = -i * 1.75
    lbl((0, y + 0.6), t, anchor: "west", size: 0.75em)
    draw.rect((0, y - 0.65), (v * 0.44, y + 0.15), fill: c, stroke: none)
    lbl((v * 0.44 + 0.3, y - 0.25), s, anchor: "west", size: 0.8em)
  }
})
#key[Three savings multiply to 55x: 0.9 GB for a million tokens instead of 49 GB.]
#src[DeepSeek calls this compressed sparse attention 2 (CSA2). Calculated from config and paper. The last bar matches DeepSeek's own figure. The bars above are hypothetical versions of the same model. The first 2 of the 40 layers only look at the last 128 tokens. Those are stored extra in every layer. @deepseekai_deepseekv41flash_2026, layer sharing after @sun_you_2024]
#speaker-note[One entry is 512 numbers plus a search key of 128 numbers: 1,280 bytes in 16 bits, 356 in 4 bits including the shared scales. Three of the four layers merge two tokens: 3 x 1/2 + 1 = 2.5 entries per token. 2.5 x 356 = 890 bytes. DeepSeek-V4.1-Flash, September 2026.]

== What every user brings along: their KV cache
#lead(n: 6)[*KV cache.* What did all this shrinking achieve? The same calculation for six models, old and new.]
#fig(s: 88%, {
  let rows = (
    ([DeepSeek V1 67B], [Nov 2023], 389120, [389 kB], [7]), ([Llama 3.1 70B], [Jul 2024], 327680, [328 kB], [8]),
    ([DeepSeek V3], [Dec 2024], 70272, [70 kB], [40]), ([Qwen3-32B], [Apr 2025], 262144, [262 kB], [10]), ([DeepSeek V4.1-Flash], [Sep 2026], 890, [0.9 kB], [3,200]), ([Qwen4-35B], [Dec 2026], 20480, [20 kB], [140]),
  )
  let w = 10.5
  let sx = scale-fn((500, 1000000), w, log: true)
  for (v, s) in ((1000, [1 kB]), (10000, [10 kB]), (100000, [100 kB]), (1000000, [1 MB])) { draw.line((sx(v), 0.7), (sx(v), -5 * 1.15 - 0.6), stroke: 0.5pt + luma(220)); lbl((sx(v), -6.8), s, size: 0.6em, fill: muted) }
  lbl((w / 2, 1.5), [*cache per token*], size: 0.75em); lbl((14.6, 1.5), [*long chats that \ fit on one B300*], size: 0.68em)
  for (i, (n, y, v, s, t)) in rows.enumerate() {
    let yy = -i * 1.15
    lbl((-2.6, yy), n, anchor: "east", size: 0.8em); lbl((-1.35, yy), y, size: 0.65em, fill: muted)
    let c = if n.text.starts-with("DeepSeek") { accent } else { blue }
    draw.line((0, yy), (w, yy), stroke: 0.5pt + luma(225))
    draw.circle((sx(v), yy), radius: 0.24, fill: c, stroke: 1pt + white)
    lbl((sx(v) + 0.45, yy), strong(s), anchor: "west", size: 0.65em)
    lbl((14.6, yy), strong(t), size: 0.85em)
  }
})
#key[DeepSeek's cache (orange) shrank 437x in under three years, about 4x of it from fewer bits.]
#src[Long chat: 100,000 tokens. 288 GB, counting only the caches, not the weights. Each grid line is 10x. V4.1-Flash: vendor figure, 4-bit @deepseekai_deepseekv41flash_2026. Others: calculated from their configs, 16-bit.]
#speaker-note[2 (key, value) x layers x key/value heads x head size x 2 bytes. DeepSeek V3 compresses (MLA): layers x (512 + 64) x 2 bytes. For Qwen4 only the 10 normal-attention layers count. About 3.6x of the 437x comes from storing 4 instead of 16 bits.]

== What does each technique save, and what does it cost?
#lead[The main techniques from this chapter and the one before, compared with the standard design.]
#fig(s: 92%, {
  let rows = (
    ([Mixture of experts], (-1, -1, 1)), ([Sparse attention], (-1, -1, 0)), ([Linear attention], (-1, -1, -1)),
    ([Smaller, shared KV cache], (0, -1, -1)), ([Lookup table for names], (0, 0, -1)), ([Four residual streams], (0, 1, 0)),
    ([Looping], (1, 1, -1)),
  )
  let notes = ([], [needs an indexer], [forgets details], [], [uses ordinary RAM], [better model], [fewer weights, same KV cache])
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
#v(0.2em)
#key[Most of these techniques target memory bandwidth, because decode is bandwidth-bound.]
#src[Own summary. Empty: little or no change. Compared with a model of similar quality without the technique.]
