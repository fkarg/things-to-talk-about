#import "../theme.typ": *

= Inside the transformer
#sofar[The model gets token numbers and returns a probability for every possible next token.][What happens in between?]

== The original Transformer Architecture, 2017
#lead[Modern LLMs inherit their core layout from the decoder half of this 2017 architecture.]
#fig({
  let h = 10.6
  let w = h * 1060 / 1140
  draw.content((0, 0), image("../img/transformer.png", height: h * 1cm), anchor: "north-west")
  let cover(x1, y1, x2, y2) = draw.rect((x1 * w, -y1 * h), (x2 * w, -y2 * h), fill: rgb(255, 255, 255, 205), stroke: none)
  cover(0.14, 0.355, 0.512, 0.96); cover(0.535, 0.372, 0.75, 0.515)
  lbl((w + 0.4, -2.6), [*Decoder:* writes one token at a time. \ This half became the language model.], anchor: "west", size: 0.85em)
  arr((w + 0.3, -2.6), (0.775 * w, -3.2), c: accent, w: 2pt)
  lbl((w + 0.4, -5.2), [*Faded:* reading a separate input, \ such as the sentence to translate. \ Language models dropped it.], anchor: "west", size: 0.85em)
  lbl((w + 0.4, -7.9), [Encoders alone live on in the embedding \ models used for search.], anchor: "west", size: 0.75em, fill: muted)
})
#src[Figure 1 of @vaswani_attention_2017, faded parts added. Left column: the encoder.]

== Attention is a lookup
#lead[To understand "it", the model has to find out what "it" stands for. Attention fetches that from the earlier tokens.]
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

== The formula
#skippable
#fig({
  lbl((0, 0), $ "softmax"( (Q K^T) / sqrt(d_k) ) V $, size: 1.6em)
  arr((-5.2, 3), (0.3, 1.25), c: blue); lbl((-5.4, 3.5), [compare every query with every key])
  arr((-7, -3), (-3.2, -0.8), c: green); lbl((-7, -3.5), [turn scores into weights that add up to 1])
  arr((4, -3), (1.0, -1.35), c: violet); lbl((4.6, -3.5), [keep the numbers in range])
  arr((7, 3), (4.7, 0.75), c: accent); lbl((7.4, 3.5), [average the values with these weights])
})
#key[Q, K, V pack the queries, keys, and values of all tokens into matrices.]
#src[@vaswani_attention_2017]
#speaker-note[d_k is the length of a query or key vector of one head. Dividing by sqrt(d_k) keeps dot products from growing with vector size and saturating softmax.]

== Many heads: several lookups at the same time
#lead[A layer runs several attention lookups in parallel, each tracking a different relationship.]
#fig({
  let words = ("The", "cat", "sat", "because", "it")
  let head(y, name, ws, c) = {
    for (i, w) in words.enumerate() {
      let x = 5.6 + i * 3
      bx((x, y), 2.6, 0.9, w, c: if i == 4 { c } else { luma(150) }, size: 0.72em)
      if i < 4 and ws.at(i) > 0 { draw.bezier((17.6, y + 0.5), (x, y + 0.5), (17.6, y + 0.9 + (4 - i) * 0.35), (x, y + 0.9 + (4 - i) * 0.35), stroke: (paint: c, thickness: ws.at(i) * 1pt)) }
    }
    lbl((3.4, y), name, anchor: "east", size: 0.8em)
    arr((19.1, y), (20.5, -2.9 + (y + 2.9) * 0.25), c: c)
  }
  head(0, [*Head 1*], (0.6, 7, 1.2, 0.6), accent)
  head(-2.9, [*Head 2*], (0.4, 0.4, 1, 7), blue)
  head(-5.8, [*Head 3*], (2.2, 2.2, 2.2, 2.2), green)
  bx((22.5, -2.9), 3.6, 2.9, [joined into one result for "it"], c: dark, size: 0.7em)
})
#key[Each head has its own queries, keys and values, so each can look for something else.]
#src[Invented weights. Nobody assigns these roles, they emerge in training. Qwen4-35B (December 2026) has 16 heads per layer. @vaswani_attention_2017]

== RoPE: position becomes rotation
#lead[Attention on its own ignores word order. RoPE (rotary position embedding) encodes position by rotating queries and keys.]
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
#key[Each pair of numbers is turned by position × its own angle.]
#src[Redrawn after figure 1 of @su_roformer_2022. Left: a query or key, cut into pairs. Right: the angle each pair is turned by.]
#speaker-note[Every pair j has a fixed angle theta_j. The first pairs turn fast and tell neighbours apart, while the last ones turn very slowly and cover long distances. Attention itself has no notion of order: without positions, a sentence would be a bag of words. The rotation happens in every attention layer of most models, applied to queries and keys only (leaving values untouched). Qwen4 rotates only a quarter of each head: 64 of 256 numbers, or 32 pairs.]

== Why rotate? Only the distance counts
#fig({
  let dial(x0, y0, t1, t2, title) = {
    let r = 2.5
    let at(a, q) = (x0 + q * calc.cos(a), y0 + q * calc.sin(a))
    draw.circle((x0, y0), radius: r, stroke: 1pt + luma(200), fill: white)
    arr((x0, y0), at(t1, r), c: blue, w: 3.5pt); arr((x0, y0), at(t2, r), c: accent, w: 3.5pt)
    draw.arc(at(t1, 1.25), start: t1, stop: t2, radius: 1.25, stroke: 2pt + dark)
    lbl(at((t1 + t2) / 2, 1.8), $3 theta$, size: 0.8em)
    lbl((x0, y0 + 3.6), title, size: 0.85em)
  }
  dial(4, 0, 30deg, 75deg, [near the start])
  dial(19, 0, 150deg, 195deg, [100 tokens later])
  let l(x, y, a, b, c, an) = { lbl((x, y), strong(a), anchor: an, size: 0.75em, fill: c); lbl((x, y - 0.6), b, anchor: an, size: 0.62em, fill: muted) }
  l(6.9, 1.5, ["cat"], [position 2], dark, "west"); l(6.9, 3.0, ["it"], [position 5], dark, "west")
  draw.rect((9.1, 1.7), (9.55, 1.3), fill: blue, stroke: none); draw.rect((9.1, 3.2), (9.55, 2.8), fill: accent, stroke: none)
  l(22, 1.5, ["cat"], [position 102], dark, "west"); l(22, 3.0, ["it"], [position 105], dark, "west")
  draw.rect((24.2, 1.7), (24.65, 1.3), fill: blue, stroke: none); draw.rect((24.2, 3.2), (24.65, 2.8), fill: accent, stroke: none)
  arr((9.4, 0), (14.6, 0), w: 2.5pt); lbl((12, 0.6), [both turn further], size: 0.7em); lbl((12, -0.6), [same angle between them], size: 0.7em)
})
#key[Because both vectors rotate together, their dot product depends only on relative distance ("3 tokens apart").]
#src[One pair of numbers, drawn as if both arrows started out identical. @su_roformer_2022]
#speaker-note[In formulas: turning the query by m theta and the key by n theta leaves only (m - n) theta in their dot product. Long-context extension methods like YaRN and RoPE scaling work by slowing down these rotation angles so longer sequences stay within the phase range seen during training.]

== Only looking back
#lead[During generation, future tokens do not exist yet, so each token can only attend to earlier ones.]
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
#key[Because a token cannot see future tokens, its intermediate results stay valid when more text is appended.]
#speaker-note[This is the causal mask. Encoders do not have it: there, every token sees every other.]

== The KV cache
#lead[Because earlier keys and values never change, the model caches them instead of recomputing them on every step.]
#fig(s: 90%, {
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
#src[KV: key and value. Normally every layer has its own cache, and so does every conversation. The new token also looks at its own key.]
#speaker-note[Keys are cached after RoPE rotation, which bakes each token's position into the cached vector. That is why you cannot shift cached tokens to a new position—prefix caching (Ch. 7) only works when the prefix matches from position 0. Attention weights are not cached, and queries are used once and discarded.]

== One modern block
#lead[Attention is half of a transformer block; the other half is an MLP, and a model stacks dozens of them.]
#fig({
  draw.line((-1.5, 0), (23, 0), stroke: 7pt + accent, mark: none)
  arr((22.5, 0), (24.2, 0), c: accent, w: 7pt)
  lbl((11, 0.9), [*residual stream:* one vector per token], size: 0.8em)
  for (x, name, sub, c) in ((1, [Attention], [between tokens], green), (12, [MLP], [each token alone], blue)) {
    arr((x, 0), (x, -3), (x + 0.6, -3), c: dark)
    bx((x + 1.6, -3), 2, 1.5, [rescale \ (norm)], c: dark, size: 0.62em)
    arr((x + 2.7, -3), (x + 3.6, -3))
    bx((x + 5.7, -3), 4, 2, [*#name* \ #sub], c: c, size: 0.65em)
    arr((x + 7.8, -3), (x + 8.6, -3), (x + 8.6, -0.4))
    draw.circle((x + 8.6, 0), radius: 0.42, fill: white, stroke: 1.5pt + dark)
    lbl((x + 8.6, 0), [*+*], size: 0.8em)
    lbl((x + 0.25, -1.5), [read], anchor: "west", size: 0.65em)
    lbl((x + 8.35, -1.5), [write], anchor: "east", size: 0.65em)
  }
  draw.rect((-1, 1.7), (22.4, -4.6), stroke: (paint: muted, dash: "dashed"))
  lbl((22.2, -5.2), [#sym.times 40 (Qwen4-35B) to 93 (Kimi K3.1 Pro, October 2026)], anchor: "east", size: 0.8em)
})
#key[Each part reads the token's vector and adds its result to it.]
#src[MLP (multi-layer perceptron): a small neural network, called "feed forward" in the 2017 figure. Norm: brings the numbers back into a fixed range. @he_deep_2016 @zhang_root_2019 @shazeer_glu_2020]
#speaker-note[The MLP runs independently on each token and holds most of the model's weights. Modern transformers use gated MLPs such as SwiGLU, which have three weight matrices (gate, up, and down projections) instead of two. After the last layer, a norm and an output (unembedding) matrix project the 2,048-wide vector back to 248,320 vocabulary logits—closing the loop with Ch. 1 and Ch. 6.]

== How wide is all this?
#lead[The same layer once more, now with the real sizes of a current model.]
#fig({
  let k = 0.00215
  let bar(x, y, n, c, parts: 1) = for p in range(parts) { draw.rect((x + p * n * k / parts, y - 0.5), (x + (p + 1) * n * k / parts, y + 0.5), fill: c, stroke: 0.7pt + white) }
  let row(y, name, n, c, parts, what) = {
    lbl((0, y + 1.25), name, anchor: "west", size: 0.8em)
    bar(0, y, 2048, accent); arr((4.6, y), (6.2, y))
    bar(6.4, y, n, c, parts: parts)
    let e = 6.4 + n * k
    arr((e + 0.2, y), (e + 1.8, y)); bar(e + 2, y, 2048, accent)
    lbl((2.2, y - 0.9), [2,048], size: 0.65em); lbl((e + 4.2, y - 0.9), [2,048], size: 0.65em)
    lbl((6.4 + n * k / 2, y - 0.9), what, size: 0.65em)
  }
  row(0, [*Attention*], 4096, blue, 16, [16 heads × 256 = 4,096])
  row(-3.4, [*MLP* (here a small one, called an "expert", more on that later)], 512, green, 1, [512])
  lbl((0, -5.9), [*Stream width elsewhere:* #std.h(0.4em) DeepSeek-V4.1-Flash 5,120 #std.h(0.7em) GLM-5.4 6,144 #std.h(0.7em) Kimi K3.1 Pro 7,168], anchor: "west", size: 0.7em)
})
#key[The residual stream has one fixed width. Each part converts to its own width and back.]
#src[Numbers per token in Qwen4-35B-A3B (December 2026). DeepSeek: September 2026, GLM: November, Kimi: October. Bars to scale, from the config files. Arrows: learned matrices. Attention: size of the queries.]
#speaker-note[The attention row describes the 10 normal attention layers of Qwen4. The other 30 use linear attention with 16 key heads and 32 value heads of 128. Each layer has 256 experts, of which 8 work on any one token. Queries per head in the others: DeepSeek 64 × 512, GLM 64 × 256, Kimi 96 × 192.]
