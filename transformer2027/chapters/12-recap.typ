#import "../theme.typ": *

= Recap

== One prompt, all the way through
#fig({
  let st(x, y, t, d, wait, c) = {
    bx((x, y), 6.4, 2.2, [#text(size: 1.15em)[*#t*] \ #d], c: c, size: 0.75em)
    lbl((x, y - 1.6), [waits for *#wait*], size: 0.7em)
  }
  st(0, 0, [Harness], [builds the context], [your tools], blue)
  st(9.4, 0, [Prefill], [processes the prompt], [compute], green)
  st(18.8, 0, [Decode], [generates token by token], [memory bandwidth], accent)
  st(18.8, -5.2, [Tool call], [text the harness runs], [the outside world], dark)
  st(4.7, -5.2, [Next round], [reuses the cache], [memory capacity], violet)
  arr((3.4, 0), (6, 0), w: 3pt); arr((12.8, 0), (15.4, 0), w: 3pt)
  arr((22.2, 0), (23.4, 0), (23.4, -5.2), (22.2, -5.2), w: 3pt)
  arr((15.4, -5.2), (8.1, -5.2), w: 3pt)
  arr((1.3, -5.2), (-4.4, -5.2), (-4.4, 0), (-3.4, 0), w: 3pt)
})
#key[Ask what the hardware is waiting for, and most of the rest follows.]

#focus-slide[What are your questions?]
