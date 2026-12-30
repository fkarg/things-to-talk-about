#import "../theme.typ": *

= From text to tokens and back

== The whole loop
#fig({
  let xs = (0, 5.2, 10.4, 15.6, 20.8)
  for (x, s, c) in xs.zip(([text], [tokens], [*model*], [probabilities], [pick one]), (dark, dark, accent, dark, dark)) {
    bx((x, 0), 3.8, 1.5, s, c: c, size: 0.8em)
  }
  for i in range(4) { arr((xs.at(i) + 2, 0), (xs.at(i + 1) - 2, 0)) }
  arr((20.8, -0.85), (20.8, -3), (0, -3), (0, -0.85), c: accent, w: 2.5pt)
  lbl((10.4, -2.45), [append it and go again], size: 0.8em)
})
#key[A language model outputs probabilities for the next token. Everything else is built around that.]
#speaker-note[The model keeps no state between requests. Everything it knows about you is in the text.]

== Tokens
#fig({
  let toks = (("Not", 3673, 2.6), ("␣all", 477, 2.6), ("␣heroes", 10281, 4.6), ("␣wear", 5806, 3.4), ("␣cap", 1451, 2.8), ("es", 274, 1.9), (".", 13, 1.5))
  let x = 0
  lbl((11, 2.6), ["Not all heroes wear capes."], size: 1.1em)
  arr((11, 1.9), (11, 1.1))
  for (i, (s, id, w)) in toks.enumerate() {
    let c = (blue, green, violet).at(calc.rem(i, 3))
    bx((x + w / 2, 0), w, 1.4, raw(s), c: c, size: 0.9em)
    arr((x + w / 2, -0.8), (x + w / 2, -1.6))
    lbl((x + w / 2, -2.1), str(id), size: 0.9em)
    x += w + 0.45
  }
})
#key[The model gets the token numbers, never the letters.]
#speaker-note[That is why spelling questions are hard. The list of possible tokens is fixed: about 248,000 for Qwen4-35B. It is usually learned by merging frequent pairs of characters.]
#src[Token numbers of GPT-2. Every model family has its own list. @shibata_byte_1999]

== Embeddings
#align(center, image("../img/gpt2-token-embeddings-wte-2.png", height: 68%))
A token number picks one row of a learned table. That row, a vector, is what the model works with.
#src[Image: @alammar_illustrated_2019]

== Output: a probability for every token
#align(center, image("../img/decoding_strategy.png", height: 78%))
#src[Image: @cohereaidocs_topk_2022]

== Temperature, top-k and top-p
#align(center, stack(spacing: 0.6em,
  image("../img/decoding_topk.png", height: 40%),
  image("../img/decoding_topp.png", height: 40%),
))
#src[Images: @cohereaidocs_topk_2022]
#speaker-note[Temperature reshapes the probabilities. Top-k and top-p cut off the unlikely tail.]
