#import "../theme.typ": *

= Inside the transformer

== The original Transformer Architecture, 2017
#grid(columns: (auto, 1fr), gutter: 2em, align: horizon,
  image("../img/transformer.png", height: 88%),
  [
    *Encoder* (left) reads. \ Lives on in search.

    *Decoder* (right) writes. \ Became the language model.
    #src[Image: @vaswani_attention_2017]
  ],
)

== Attention is a lookup
#fig({
  let words = (("The", 0), ("cat", 3.6), ("sat", 7.2), ("because", 11.2), ("it", 15.2), ("was", 18.8), ("tired", 22.4))
  let ws = (0.8, 9, 2.2, 0.8)
  for i in range(4) {
    let (x1, x0) = (words.at(i).at(1), 15.2)
    let up = 1.2 + (x0 - x1) * 0.28
    draw.bezier((x0, 0.8), (x1, 0.8), (x0, up + 0.8), (x1, up + 0.8), stroke: (paint: accent, thickness: ws.at(i) * 1pt))
  }
  for (i, (w, x)) in words.enumerate() {
    if i > 4 { bx((x, 0), 3, 1.4, text(fill: muted, w), c: luma(190), dash: "dashed", size: 0.9em) }
    else { bx((x, 0), 3, 1.4, w, c: if i == 4 { accent } else { blue }, size: 0.9em) }
  }
  lbl((15.2, -1.6), [*Query:* what am I looking for?])
  lbl((3.6, -1.6), [*Key:* what can I be found by?])
  lbl((3.6, -2.7), [*Value:* what do I pass on?])
  lbl((20.6, 1.3), [later tokens: hidden], fill: muted)
})
#key[A soft dictionary lookup: "it" receives a weighted average of all values, mostly that of "cat".]
#src[Line width = weight, invented for illustration. The weights add up to 1. A token also looks at itself (not drawn).]
#speaker-note[Queries, keys and values are vectors, computed from the token's current state by three learned matrices. The questions are an intuition. Nobody programs what a head looks for.]

== What a match looks like
#grid(columns: (auto, 1fr), gutter: 2em, align: horizon,
  image("../img/neural-alignment.png", height: 85%),
  [One row per French word written. Bright: English words with a high attention weight.
  #src[Image: @bahdanau_neural_2016, a translation model from before the transformer]],
)

== The formula
#skippable
#fig({
  lbl((0, 0), $ "softmax"( (Q K^T) / sqrt(d_k) ) V $, size: 1.6em)
  arr((-5.2, 3), (-0.7, 1.4), c: blue); lbl((-5.4, 3.5), [compare every query with every key])
  arr((-7, -3), (-3.2, -0.8), c: green); lbl((-7, -3.5), [turn scores into weights that add up to 1])
  arr((3, -3), (0.7, -1.4), c: violet); lbl((4.6, -3.5), [keep the numbers in range])
  arr((7, 3), (3.9, 0.8), c: accent); lbl((7.4, 3.5), [fetch the matching values])
})
#src[@vaswani_attention_2017]
#speaker-note[d_k is the length of a query or key vector of one head.]

== Many heads
#grid(columns: (auto, 1fr), gutter: 2em, align: horizon,
  image("../img/multi_head_attention.png", height: 85%),
  [Several lookups in parallel. Each has its own learned matrices for query, key and value, so each can look for something else.
  #src[Image: @vaswani_attention_2017]],
)

== Only looking back
#fig({
  let words = ("The", "cat", "sat", "because", "it", "was")
  let s = 1.25
  for r in range(6) {
    lbl((-0.4, -(r + 0.5) * s), words.at(r), anchor: "east", size: 0.75em)
    for c in range(6) {
      draw.rect((c * 2.3, -r * s), (c * 2.3 + 2.2, -r * s - s + 0.1), stroke: none,
        fill: if c > r { luma(238) } else if r == 5 { accent } else { blue.lighten(45%) })
    }
  }
  for c in range(6) { lbl((c * 2.3 + 1.1, 0.5), words.at(c), size: 0.75em) }
  lbl((-0.4, 1.4), [this token #sym.arrow.b], anchor: "east", size: 0.65em, fill: muted)
  lbl((6.9, 1.4), [... may look at these keys], size: 0.65em, fill: muted)
  lbl((14.6, -2.4), [*Earlier rows* never change \ when text is added], anchor: "west", size: 0.8em)
  lbl((14.6, -6.8), [*New token:* one new row], anchor: "west", size: 0.8em)
})
#key[A token can't see what comes after it. So what was computed for it stays valid.]
#speaker-note[This is the causal mask. Encoders do not have it: there, every token sees every other.]

== The KV cache
#fig({
  let words = ("The", "cat", "sat", "because", "it")
  draw.rect((-0.4, 1), (15.1, -2.7), stroke: (paint: blue, thickness: 1.5pt, dash: "dashed"), radius: 0.15)
  lbl((7.3, -4.3), [*stored: the KV cache*], size: 0.8em)
  for (i, w) in words.enumerate() {
    let x = 1.3 + i * 3
    lbl((x, -3.3), w, size: 0.8em)
    bx((x, 0.2), 2.6, 1.1, [key], c: blue, size: 0.7em)
    bx((x, -1.8), 2.6, 1.1, [value], c: violet, size: 0.7em)
  }
  let x = 20
  lbl((x, -3.3), [*was*], size: 0.8em)
  lbl((x, 3.9), [*computed for the new token*], size: 0.8em)
  bx((x, 2.6), 2.8, 1.1, [query], c: accent, solid: true, size: 0.7em)
  bx((x, 0.2), 2.8, 1.1, [key], c: blue, solid: true, size: 0.7em)
  bx((x, -1.8), 2.8, 1.1, [value], c: violet, solid: true, size: 0.7em)
  draw.line((18.5, 2.6), (1.3, 2.6), stroke: 2pt + accent)
  for i in range(5) { arr((1.3 + i * 3, 2.6), (1.3 + i * 3, 0.85), c: accent) }
  arr((x, 2), (x, 0.8), c: accent)
  arr((18.5, -0.8), (15.3, -0.8), c: dark, w: 3pt); lbl((16.9, -1.4), [append], size: 0.65em)
})
#key[Compute one token, read all the others from memory.]
#src[Every layer has its own cache, for every open conversation. The new token also looks at its own key.]
#speaker-note[Keys and values are cached, not the attention weights. Queries are used once and thrown away.]

== Where am I? Rotary positions
#fig({
  let words = ("The", "cat", "sat", "because", "it")
  let cs = (blue, green, violet)
  let sub = ([1], [2], [n])
  let xs = (0, 2, 4.9)
  // Zoom: one pair of one token, turned by position times its own fixed angle.
  lbl((-0.3, 4.6), [one pair of "cat", position 2], anchor: "west", size: 0.7em)
  for i in range(2) { bx((0.45 + i * 0.9, 3.4), 0.86, 0.95, if i == 0 { $x$ } else { $y$ }, c: blue, solid: true, size: 0.75em) }
  arr((2.2, 3.4), (5.4, 3.4), w: 2pt); lbl((3.8, 3.95), [as a point], size: 0.6em, fill: muted)
  let (ox, oy, r) = (8.3, 2.3, 2.3)
  draw.line((ox - 1.9, oy), (ox + 2.7, oy), stroke: 1pt + muted); draw.line((ox, oy - 0.4), (ox, oy + 2.6), stroke: 1pt + muted)
  let p(a) = (ox + r * calc.cos(a), oy + r * calc.sin(a))
  arr((ox, oy), p(22deg), c: blue.lighten(45%), w: 3pt); arr((ox, oy), p(82deg), c: accent, w: 3pt)
  draw.arc((ox + 1.5 * calc.cos(26deg), oy + 1.5 * calc.sin(26deg)), start: 26deg, stop: 76deg, radius: 1.5, stroke: 1.5pt + dark, mark: (end: ">", fill: dark))
  lbl((ox + 1.95, oy + 1.95), [turn by *2* · $theta_1$], anchor: "west", size: 0.75em)
  arr((13.6, 3.4), (16.4, 3.4), w: 2pt)
  for i in range(2) { bx((17.4 + i * 0.9, 3.4), 0.86, 0.95, if i == 0 { $x'$ } else { $y'$ }, c: accent, solid: true, size: 0.75em) }
  // All tokens, all pairs.
  for (j, x) in xs.enumerate() { lbl((x + 0.75, 1), $theta_#sub.at(j)$, size: 0.7em); lbl((14.3 + x * 1.25 + 0.95, 1), $theta_#sub.at(j)$, size: 0.7em) }
  for (i, w) in words.enumerate() {
    let y = -i * 0.95
    lbl((-0.5, y), w, anchor: "east", size: 0.8em)
    for (j, x) in xs.enumerate() {
      for k in range(2) { draw.rect((x + k * 0.76, y - 0.34), (x + k * 0.76 + 0.7, y + 0.34), fill: cs.at(j).lighten(45%), stroke: none) }
      bx((14.3 + x * 1.25 + 0.95, y), 2.1, 0.72, $#(i + 1) dot theta_#sub.at(j)$, c: cs.at(j), size: 0.65em)
    }
    lbl((4.2, y), [...], fill: muted); lbl((19.6, y), [...], fill: muted)
    lbl((9.4, y), [position *#(i + 1)*], size: 0.75em)
  }
  draw.rect((-0.12, -0.95 - 0.44), (1.58, -0.95 + 0.44), stroke: 2pt + dark)
  arr((11.4, -1.9), (13.6, -1.9), w: 3pt)
})
#key[Position becomes rotation: query · key only depends on how far apart two tokens are.]
#src[RoPE, redrawn after figure 1 of @su_roformer_2022. Left: a query or key, cut into pairs. Right: the angle each pair is turned by.]
#speaker-note[Every pair j has a fixed angle theta_j. The first pairs turn fast and tell neighbours apart, the last ones turn very slowly and cover long distances. Turning query and key by m and n times theta leaves only the difference (m - n) times theta in the dot product. It happens in every attention layer, to queries and keys, not to values. Qwen4 only turns a quarter of each head: 64 of 256 numbers, so 32 pairs.]

== One modern block
#fig({
  draw.line((-1.5, 0), (23, 0), stroke: 7pt + accent, mark: none)
  arr((22.5, 0), (24.2, 0), c: accent, w: 7pt)
  lbl((11, 0.9), [*residual stream*: a shared bus], size: 0.8em)
  for (x, name, sub, c) in ((1, [Attention], [between tokens], green), (12, [MLP], [token by itself], blue)) {
    arr((x, 0), (x, -3), (x + 0.6, -3), c: dark)
    bx((x + 1.6, -3), 2, 1.5, [Norm], c: dark)
    arr((x + 2.7, -3), (x + 3.6, -3))
    bx((x + 5.7, -3), 4, 1.9, [*#name* \ #sub], c: c)
    arr((x + 7.8, -3), (x + 8.6, -3), (x + 8.6, -0.4))
    draw.circle((x + 8.6, 0), radius: 0.42, fill: white, stroke: 1.5pt + dark)
    lbl((x + 8.6, 0), [*+*], size: 0.8em)
    lbl((x + 0.25, -1.5), [read], anchor: "west", size: 0.65em)
    lbl((x + 8.35, -1.5), [write], anchor: "east", size: 0.65em)
  }
  draw.rect((-1, 1.7), (22.4, -4.6), stroke: (paint: muted, dash: "dashed"))
  lbl((22.2, -5.2), [#sym.times 40 or so], anchor: "east", size: 0.8em)
})
#src[@he_deep_2016 @zhang_root_2019 @shazeer_glu_2020]
#speaker-note[Most of the weights live in the MLPs. Norm keeps the numbers in range.]

== How wide is it?
#fig({
  let k = 0.0021
  lbl((0, 1.3), [*Qwen4-35B-A3B*, numbers per token], anchor: "west", size: 0.8em)
  for (j, n) in ([Qwen4], [DeepSeek \ V4.1-Flash], [GLM-5.4], [Kimi \ K3.1 Pro]).enumerate() { lbl((11.6 + j * 3.2, 1.3), strong(n), size: 0.6em) }
  let rows = (
    ([Residual stream], 2048, 1, accent, ([2,048], [5,120], [6,144], [7,168])),
    ([Streams], 0, 1, accent, ([4], [4], [--], [--])),
    ([Queries], 4096, 16, blue, ([16 × 256], [64 × 512], [64 × 256], [96 × 192])),
    ([Keys to store], 512, 2, blue, ([2 × 256], [1 × 512], [512 #super[a]], [512 #super[a]])),
    ([Inside one expert], 512, 1, green, ([512], [2,304], [2,048], [3,072])),
    ([Experts used], 0, 1, green, ([8 of 256], [6 of 384], [8 of 256], [16 of 896])),
    ([Layers], 0, 1, dark, ([40], [40], [78], [93])),
    ([Vocabulary], 0, 1, dark, ([248,320], [129,280], [154,880], [163,840])),
  )
  for (i, (name, v, parts, c, vals)) in rows.enumerate() {
    let y = -i * 0.95
    lbl((-0.3, y), name, anchor: "east", size: 0.7em)
    if v > 0 { for p in range(parts) { draw.rect((p * v * k / parts, y - 0.36), ((p + 1) * v * k / parts, y + 0.36), fill: c, stroke: 0.7pt + white) } }
    for (j, s) in vals.enumerate() { lbl((11.6 + j * 3.2, y), if j == 0 { strong(s) } else { s }, size: 0.7em) }
  }
})
#key[Every part reads from the residual stream and writes back to it.]
#src[Bars to scale. From the official config files. Queries: heads × size per head. Experts: without the shared ones. "--": not listed. #super[a] One compressed vector for both key and value.]
#speaker-note[Heads times head size does not have to equal the stream width: matrices project from one to the other. In Qwen4 an expert goes 2,048 to 512 and back to 2,048. For Qwen4, the attention rows describe its 10 attention layers, the other 30 use linear attention with 16 key heads and 32 value heads of 128. GLM-5.4 runs 28 of its 78 layers twice. Kimi's queries are 128 numbers plus 64 for position.]
