#import "../theme.typ": *

= Putting it all together: one prompt end to end
#sofar[We have seen how a model works, how it is served, trained, and wrapped in an agent harness.][What happens to one prompt, from start to end?]

== One prompt, all the way through
#fig({
  let st(x, y, t, d, wait, c) = {
    bx((x, y), 6.4, 2.2, [#text(size: 1.15em)[*#t*] \ #d], c: c, size: 0.75em)
    if wait != none { lbl((x + (if x > 18 and y == 0 { 0.6 } else { 0 }), y - 1.6), [limited by *#wait*], size: 0.7em) }
  }
  st(0, 0, [Harness], [builds the context], none, blue)
  st(9.4, 0, [Prefill], [processes the prompt], [compute], green)
  st(18.8, 0, [Decode], [one token at a time], [memory bandwidth], accent)
  st(18.8, -5.6, [Tool call], [text the harness runs], [your tools], dark)
  bx((10.4, -3.3), 9.4, 1.2, [*KV cache:* kept for the next round], c: violet, size: 0.7em); lbl((10.4, -4.3), [limited by *memory capacity*], size: 0.7em)
  arr((3.4, 0), (6, 0), w: 3pt); arr((12.8, 0), (15.4, 0), w: 3pt)
  arr((9.4, -2), (9.4, -2.6), c: violet, w: 2pt); arr((15.5, -0.6), (13.2, -2.6), c: violet, w: 2pt)
  arr((22.2, 0), (23.4, 0), (23.4, -5.6), (22.2, -5.6), w: 3pt)
  arr((15.4, -5.6), (0, -5.6), (0, -1.3), w: 3pt); lbl((6.5, -6.1), [the result goes into the context], size: 0.7em)
})
#key[Each stage hits a different bottleneck—compute, memory, bandwidth, or your tools.]
#src[Prefill and decode of a normal model. With many users guessing ahead, compute becomes the limit in decode too.]
#speaker-note[Walk through one full round of the loop. Reasoning or "thinking" models fit right into the Decode box: they spend more memory-bandwidth-bound decode steps generating internal tokens before emitting a tool call or the final answer, growing the KV cache as they go.]
