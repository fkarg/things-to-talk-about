#import "../theme.typ": *

= Speculative decoding: guessing ahead
#sofar[In a batch, many users share each load of the weights. But everyone still gets only one token per pass.][Can one user get several?]

== Speculative decoding: guess, then check at once
#lead[Batching amortises weight loading across users; speculative decoding amortises it across multiple tokens for a single user.]
#fig({
  let toks = ("the", "cat", "sat", "on", "my", "bed")
  let x(i) = 7.2 + i * 2.75
  let left(y, t) = lbl((5.2, y), t, anchor: "east", size: 0.8em)
  left(3.6, [a small *drafter* guesses])
  for (i, t) in toks.enumerate() { bx((x(i), 3.6), 2.5, 1.1, raw(t), c: luma(130), size: 0.8em) }
  left(1.6, [the *big model* checks])
  bx((x(2.5), 1.6), 16.25, 1.1, [one pass over all six], c: accent, solid: true, size: 0.8em)
  left(-0.4, [what counts])
  for (i, t) in toks.enumerate() {
    if i < 4 { bx((x(i), -0.4), 2.5, 1.1, raw(t), c: green, solid: true, size: 0.8em) }
    else if i == 4 { bx((x(i), -0.4), 2.5, 1.1, raw("the"), c: accent, solid: true, size: 0.8em) }
    else { bx((x(i), -0.4), 2.5, 1.1, text(fill: muted, strike(raw(t))), c: luma(190), dash: "dashed", size: 0.8em) }
  }
  lbl((x(1.5), -1.4), [4 guesses confirmed], size: 0.7em); lbl((x(4), -1.4), [corrected], size: 0.7em); lbl((x(5), -1.4), [dropped], size: 0.7em, fill: muted)
})
#key[One pass of the big model produces five tokens here, and wrong guesses only waste compute without changing the output distribution.]
#src[Invented example @leviathan_fast_2022]
#speaker-note[Why the output distribution stays exact: the drafter proposes a sequence of k tokens from its distribution q, and the target model computes its own distributions p for all k+1 positions in one parallel pass. Walking left to right, each drafted token x is accepted with probability min(1, p(x)/q(x)). At the first rejection, that token and everything after it are discarded, and a replacement is sampled from the normalised residual distribution norm(max(0, p - q)). If all k guesses pass, the target model also emits one bonus token from p at position k+1. This guarantees every emitted token follows p exactly. At temperature 0, the rule simplifies to keeping a guess iff it matches argmax p. Some engines also offer lossy acceptance thresholds, which do alter the output.]

== Passes go to the tokens that are hard to predict
#lead[What does this do to a longer text? After `for (int i =`, almost everyone can guess `0`. The name of the next variable is a real decision.]
#fig(s: 94%, {
  let ps = ((("for",), 0), (("(", "int", "i", "=", "0", ";", "i", "<", "n"), 8), ((";", "i", "++", ")", "{", "total"), 5), (("+=", "price"), 1), (("[", "i", "]", ";"), none))
  let x = 0
  for (p, (toks, hard)) in ps.enumerate() {
    let x0 = x
    for (i, t) in toks.enumerate() {
      let w = 0.62 + 0.27 * t.len()
      let c = if i == hard { accent } else { green }
      bx((x + w / 2, 0), w, 1.15, text(font: "Latin Modern Mono", t), c: c, solid: true, size: 0.72em)
      x += w + 0.08
    }
    draw.line((x0 + 0.05, -0.95), (x - 0.13, -0.95), stroke: 2pt + dark)
    lbl(((x0 + x) / 2, -1.45), [pass #(p + 1)], size: 0.62em)
    x += 0.28
  }
  draw.rect((0, -2.75), (0.45, -3.2), fill: green, stroke: none); lbl((0.7, -2.97), [guessed, then only checked], anchor: "west", size: 0.75em)
  draw.rect((0, -3.6), (0.45, -4.05), fill: accent, stroke: none); lbl((0.7, -3.82), [decided by the big model], anchor: "west", size: 0.75em)
  lbl((25, -3.4), [22 tokens: *5 passes instead of 22*], anchor: "east", size: 0.9em)
})
#key[The big model only spends a full pass on hard-to-predict tokens, while predictable boilerplate is verified in bulk.]
#src[Invented example. How uncertain the next token is, is called its entropy.]
#speaker-note[The computing per token doesn't shrink: every token still goes through the big model once, plus the rejected guesses. What shrinks is the number of steps one after another. In the last pass all guesses were right, so the big model would add one more token of its own.]

== Predictable text gains the most
#lead[Speedup depends directly on how predictable the output is.]
#fig({
  let rows = (([answers from documents], 5.87, [1.6x]), ([code], 5.58, [1.6x]), ([maths], 5.41, [1.6x]), ([summaries], 4.85, [1.4x]), ([creative writing], 3.66, [1.1x]), ([roleplay], 3.33, [1.0x]))
  lbl((0, 1.4), [*tokens per round,* 16 guesses each], anchor: "west", size: 0.75em); lbl((17.5, 1.4), [*how much faster?*], size: 0.75em)
  hbars(rows.map(((n, v, s)) => (n, v, [#calc.round(v, digits: 1)], blue)), 5.87, 12, h: 0.85, gap: 0.35, size: 0.8em)
  for (i, (n, v, s)) in rows.enumerate() { lbl((17.5, -i * 1.2), strong(s), size: 0.85em) }
})
#key[In roleplay, 3 tokens per round only just pay for checking 16 guesses.]
#src[Qwen3.6-35B-A3B (April 2026) with DFlash, one request. With experts, checking costs more than usual, since each guess can need other experts. Measured by Meta in November 2026 @wang_hybridspec_2026, table 1]
#speaker-note[On a Mixture-of-Experts model, verifying k guesses is more expensive than on a dense model: each drafted token can route to different experts, so the target model has to load the union of all activated experts instead of reusing one fixed weight set. Choosing the draft length adaptively helps: roleplay then reaches 1.4x and code 2x.]

== Checking 12 tokens costs little more than writing 1
#lead[Verifying a dozen drafted tokens barely takes longer than generating one because the weights are loaded only once.]
#fig({
  let k = 0.29
  let block(x, y, ms, c, t) = { draw.rect((x * k, y - 0.55), ((x + ms) * k - 0.04, y + 0.55), fill: c, stroke: none); if t != none { lbl(((x + ms / 2) * k, y), text(fill: white, t), size: 0.68em) } }
  let tok(x, y) = draw.rect((x * k - 0.2, y - 0.2), (x * k + 0.2, y + 0.2), fill: green, stroke: none)
  lbl((0, 4.2), [*Without guessing:* one token per pass], anchor: "west", size: 0.82em)
  for i in range(5) { block(i * 15.08, 3, 15.08, accent, [15 ms]); tok(i * 15.08 + 7.5, 2.1) }
  lbl((75.6 * k, 3), [*75 ms*], anchor: "west", size: 0.9em)
  lbl((0, 0.4), [*With guessing*], anchor: "west", size: 0.82em)
  block(0, -0.8, 1.99, dark, none); block(1.99, -0.8, 18.13, accent, [check: 18 ms])
  arr((0.3, -2.1), (0.3, -1.4)); lbl((0, -2.5), [guess 11 tokens: 2 ms], anchor: "west", size: 0.7em)
  for i in range(5) { tok(22.5 + i * 2, -0.8) }
  lbl((34 * k, -0.8), [*20 ms* for 5.2 tokens on average], anchor: "west", size: 0.9em)
  draw.rect((17.4, -2.3), (17.8, -2.7), fill: green, stroke: none); lbl((18.1, -2.5), [one finished token], anchor: "west", size: 0.7em)
})
#key[Verification does the same maths per token as normal decoding, but amortises the weight load across the whole draft.]
#src[Measured: Qwen3.8-27B (August 2026), one request on an H200 (2024). Drafter: DFlash 2, explained soon. 12 = 11 guesses and the last known token. Including prompt processing: 3.3x faster. @wan_uno_2026, tables 2 and 3]
#speaker-note[The authors sell a competing drafter, DFlash 2 is one of their baselines. Eleven guesses plus the last known token make twelve.]

== Under load, only the safest guesses pay off
#lead[When many users already share each weight load, the extra compute from verifying guesses becomes noticeable.]
#fig(s: 75%, {
  let groups = (([1 request], 15.08, 1.99, 18.13, [11 guesses], [3.3x]), ([8 requests], 16.49, 2.14, 19.84, [7 guesses], [2.6x]), ([32 requests], 18.78, 2.61, 28.18, [4 guesses], [1.7x]))
  let k = 0.155
  for (i, (n, a, d, c, g, s)) in groups.enumerate() {
    let x = 1 + i * 7.6
    draw.rect((x, 0), (x + 1.7, a * k), fill: luma(170), stroke: none); lbl((x + 0.85, a * k + 0.35), [#calc.round(a) ms], size: 0.65em)
    draw.rect((x + 1.9, 0), (x + 3.6, c * k), fill: accent, stroke: none); draw.rect((x + 1.9, c * k), (x + 3.6, (c + d) * k), fill: dark, stroke: none)
    lbl((x + 2.75, (c + d) * k + 0.35), [#calc.round(c + d) ms], size: 0.65em); lbl((x + 2.75, 0.45), text(fill: white, strong(("5.2 tok", "4.7 tok", "3.8 tok").at(i))), size: 0.58em)
    lbl((x + 1.8, -0.5), strong(n), size: 0.8em); lbl((x + 1.8, -1.15), g, size: 0.65em, fill: muted)
    lbl((x + 1.8, -2.2), [*#s* faster], size: 0.95em)
  }
  lbl((0.4, 5.4), [time per round (ms)], anchor: "west", size: 0.7em, fill: muted)
  draw.line((0.4, 0), (20.5, 0), stroke: 1pt + muted)
  for (i, (c, t)) in ((luma(170), [normal pass]), (dark, [guess]), (accent, [check, and *tokens gained*])).enumerate() { draw.rect((21.2, 4 - i * 0.8), (21.65, 3.55 - i * 0.8), fill: c, stroke: none); lbl((21.9, 3.78 - i * 0.8), t, anchor: "west", size: 0.7em) }
})
#key[Under heavy load, servers shorten the draft length and verify only high-confidence guesses.]
#src[Time per round. A normal pass gains 1 token per request. Speedups include everything around the rounds. Same model and drafter as before. Checking 4 guesses for 32 users means 160 tokens per pass instead of 32, so computing takes longer. @wan_uno_2026, tables 2 and 3. Checking only likely guesses: @cheng_dspark_2026]
#speaker-note[With one request, checking 11 extra tokens adds 3 ms; with 32 requests, checking just 4 extra tokens per request adds 9 ms. Production servers therefore shrink the draft length under load or disable speculation at high batch sizes. On MoE models, verification also increases memory traffic whenever drafted tokens route to different experts, though at large batch sizes most experts are already loaded across the batch—in DICE, Nemotron 3.5 Super still gained about 2x at 64 requests.]

== Finishing sooner also keeps the server emptier
#lead[Tests like the last one fix the number of users. In real use, requests simply arrive, and faster ones are gone sooner.]
#fig(s: 84%, {
  let panel(x, title, len, c, now) = {
    lbl((x, 5.1), title, anchor: "west", size: 0.82em)
    let k = 0.62
    for i in range(12) {
      let on = i <= now and i + len > now
      draw.rect((x + i * k, 4.2 - i * 0.42), (x + (i + len) * k, 3.88 - i * 0.42), fill: if on { c } else { c.lighten(65%) }, stroke: none)
    }
    draw.line((x + (now + 0.5) * k, 4.5), (x + (now + 0.5) * k, -1.2), stroke: (paint: dark, thickness: 1.5pt, dash: "dashed"))
    lbl((x + (now + 0.5) * k, -1.65), [*#len at once*], size: 0.9em)
    arr((x, -2.3), (x + 11, -2.3), c: muted); lbl((x + 11, -2.75), [time], anchor: "east", size: 0.65em, fill: muted)
  }
  panel(0, [*Without guessing:* every answer takes 6 s], 6, luma(120), 8)
  panel(13.5, [*With guessing, 3x faster:* 2 s], 2, accent, 8)
})
#key[Faster completion cuts the number of concurrent requests in flight, keeping the server in the lower-load regime where speculation pays off.]
#src[Invented example: one new request per second, each bar is one answer. Requests at once #sym.eq arrivals per second × seconds per answer (Little's law).]
#speaker-note[It also works the other way round: a smaller batch makes each pass a little faster, and the guesses longer. The limit: if there are always more requests waiting than fit, the batch stays full, and guessing has to pay off at that load. Then the provider needs more GPUs anyway.]

== Three ways to guess
#lead[The guesses have to be cheap. Where do they come from?]
#fig(s: 86%, {
  let col(x, t, sub) = { lbl((x + 3.7, 4.4), strong(t), size: 0.9em); lbl((x + 3.7, -2.4), sub, size: 0.68em) }
  let four(x, y, c, f) = for i in range(4) { bx((x + 0.95 + i * 1.85, y), 1.6, 0.95, f(i), c: c, solid: true, size: 0.7em) }
  col(0, [One after another], [*MTP, EAGLE* \ Qwen4, GLM-5.3, Nemotron 3.5])
  bx((3.7, 2.9), 7, 1, [tiny model, run 4 times], c: dark, size: 0.7em)
  four(0, 0.4, blue, i => [#(i + 1)])
  for i in range(4) { arr((0.95 + i * 1.85, 2.3), (0.95 + i * 1.85, 0.95), w: 1.2pt) }
  for i in range(3) { draw.bezier((1.1 + i * 1.85, -0.1), (2.65 + i * 1.85, -0.1), (1.4 + i * 1.85, -1), (2.4 + i * 1.85, -1), stroke: 1.3pt + dark, mark: (end: ">", fill: dark)) }
  col(9.3, [A whole block at once], [*DFlash, DSpark* \ DeepSeek V4.1, Beam])
  bx((13, 2.9), 7, 1, [small model, run once], c: dark, size: 0.7em)
  four(9.3, 0.4, accent, i => [1])
  for i in range(4) { arr((10.25 + i * 1.85, 2.3), (10.25 + i * 1.85, 0.95), w: 1.2pt) }
  col(18.6, [Copy from the text], [*no neural network* \ code edits, repeated output])
  lbl((22.3, 2.9), [... #box(fill: green.lighten(70%), outset: 3pt)[`def load(path)`] ...], size: 0.75em)
  arr((22.3, 2.3), (22.3, 0.95), c: green, w: 2pt)
  lbl((22.3, 0.4), [`def` #sym.arrow.r #box(fill: green.lighten(70%), outset: 3pt)[`load(path)`]], size: 0.75em)
})
#key[One after another: each guess can build on the last. At once: faster to draft.]
#src[In the squares: which run of the drafter makes the token. MTP: multi-token prediction @gloeckle_better_2024. The others are product names: EAGLE @li_eagle3_2025, DFlash @chen_dflash_2026, DSpark @cheng_dspark_2026. Models: GLM-5.3 (August 2026), DeepSeek V4.1 (September), Nemotron 3.5 and Beam (October), Qwen4 (December).]
#speaker-note[The first two kinds are so small, one to a few layers, because they read the big model's internal state instead of starting from the text. MTP is trained together with the model, EAGLE is added afterwards. Measured on Qwen3.8-27B: MTP needs 4.4 ms for 5 guesses, DFlash 2 needs 2.0 ms for 11. The weakness of whole blocks: "of course" and "no problem" are both likely, so independent guesses can produce "of problem". DSpark adds a quick pass that makes neighbours fit, and DFlash 2 picks one coherent path. A separate small model also works, but I found no 2026 flagship that uses one. Drafts can also branch into a tree, which costs more checking.]

== Which method is fastest?
#lead[The guessing methods from the last slide, all tested on the same model.]
#fig(s: 88%, {
  let rows = (([no guessing], 1, [1x], [1x], luma(170)), ([MTP], 1.96, [2.0x], [--], blue), ([DFlash 2], 2.12, [2.1x], [1.0x], accent), ([DSpark], 2.16, [2.2x], [0.9x], accent), ([EAGLE-4], 2.43, [2.4x], [1.0x], blue))
  lbl((0, 1.4), [*one request:* tokens/s compared with no guessing], anchor: "west", size: 0.75em)
  lbl((20.2, 1.65), [*64 requests*], size: 0.75em)
  lbl((20.2, 1.05), [fixed draft, compute-bound], size: 0.56em, fill: muted)
  hbars(rows.map(((n, v, s, l, c)) => (n, v, s, c)), 2.43, 13, h: 0.95, gap: 0.4, size: 0.8em)
  for (i, (n, v, s, l, c)) in rows.enumerate() {
    let lc = if i == 3 { red } else { muted }
    lbl((20.2, -i * 1.35), if i == 3 { strong(l) } else { l }, size: 0.8em, fill: lc)
  }
  lbl((0, -6.6), [#text(fill: blue)[■] one after another #std.h(1em) #text(fill: accent)[■] a whole block at once], anchor: "west", size: 0.7em)
})
#key[All four methods give about 2x for one user; under heavy load, servers shorten drafts rather than wasting compute.]
#src[Same model, engine and hardware: Qwen3.8-27B (August 2026) on 4 H200s. Fixed draft settings here, so 64 requests hit compute limits; production servers adapt draft length to load. MTP measured at batch 1 only. @zeng_speculative_2026]
#speaker-note[In this fixed-settings benchmark, 64 concurrent requests saturate compute so the speedup disappears (and fixed-length DSpark dips to 0.9x). In production you wouldn't leave a long draft enabled and accept a regression—serving engines adaptively shorten the draft length as load climbs so you keep whatever speedup is free and never fall below 1x. Also note the drafters were trained on different data: retraining all methods on the same data shrank the gap between best and worst from 4.6 to 1.5 (arXiv 2610.24993).]

== Two drafters together: copy what stays, guess what is new
#skippable
#lead[When code is edited, most of the file stays the same. That part can simply be copied.]
#fig(s: 94%, {
  let sy(v) = v * 0.62
  lbl((0.2, 7.2), [speedup over no guessing], anchor: "west", size: 0.72em, fill: muted)
  for (i, (t, vs)) in (([*small edit:* under 5% of the file changes], (7.4, 5.0, 8.0)), ([*rewrite:* 65--70% changes], (1.8, 4.5, 4.8))).enumerate() {
    let x = i * 12.5
    lbl((x + 4.3, 6.4), t, size: 0.8em)
    for (j, (n, c)) in (([copying], green), ([DSpark], accent), ([both], dark)).enumerate() {
      let v = vs.at(j)
      draw.rect((x + 0.6 + j * 2.7, 0), (x + 2.8 + j * 2.7, sy(v)), fill: c, stroke: none)
      lbl((x + 1.7 + j * 2.7, sy(v) + 0.4), [*#v;x*], size: 0.8em); lbl((x + 1.7 + j * 2.7, -0.45), n, size: 0.75em)
    }
    draw.line((x + 0.2, 0), (x + 8.7, 0), stroke: 1pt + muted)
    draw.line((x + 0.2, sy(1)), (x + 8.7, sy(1)), stroke: (paint: muted, thickness: 0.8pt, dash: "dashed"))
    if i == 0 { lbl((x + 0.1, sy(1)), [1x], anchor: "east", size: 0.62em, fill: muted) }
  }
})
#key[Both together beat either one alone, because they catch different tokens.]
#src[Speedup when editing code, with a small Qwen3-4B (April 2025). Measured by Cohere in November 2026 @ranjan_hybridspark_2026, table 11]
#speaker-note[Other combinations. 4-bit models: works, 2x to 3x on top for Beam in NVFP4 with DFlash 2. Prefix caching: independent, one saves prefill, the other decode. Separate prefill servers: works. Big batches: the gain shrinks, see the slide on load.]

== Guessing in levels: the gains add up, but don't multiply
#skippable
#lead[Because a drafter is just another model, you can put an even smaller drafter in front of it.]
#fig(s: 94%, {
  let toks = ("if", "x", "in", "seen", ":", "return", "cache", "[", "key", "]")
  // How far each level gets: 4 accepted by the middle, then corrected, and so on.
  let row(y, name, sub, c, f) = {
    lbl((5.6, y + 0.25), strong(name), anchor: "east", size: 0.8em); lbl((5.6, y - 0.4), sub, anchor: "east", size: 0.62em, fill: muted)
    for (i, t) in toks.enumerate() {
      let (tt, st) = f(i, t)
      bx((7 + i * 1.95, y), 1.8, 1, if st == "bad" { text(fill: muted, strike(raw(tt))) } else { raw(tt) }, c: if st == "bad" { luma(190) } else { c }, solid: st == "fix", dash: if st == "bad" { "dashed" } else { none }, size: 0.68em)
    }
  }
  row(3, [smallest model], [guesses everything], luma(120), (i, t) => if i == 3 { ("list", "bad") } else if i == 6 { ("x", "bad") } else { (t, "ok") })
  row(0.9, [middle model], [checks, corrects two], blue, (i, t) => if i == 3 { (t, "fix") } else if i == 6 { ("data", "bad") } else { (t, "ok") })
  row(-1.2, [big model], [checks, corrects one], accent, (i, t) => if i == 6 { (t, "fix") } else { (t, "ok") })
  for i in (3, 6) { arr((7 + i * 1.95, 2.4), (7 + i * 1.95, 1.5), w: 1.4pt) }
  arr((7 + 6 * 1.95, 0.3), (7 + 6 * 1.95, -0.6), w: 1.4pt)
})
#key[Each level catches tokens that the one below missed. If it catches too few, it only costs time.]
#src[Invented example, simplified. In two studies from 2026, a middle level brought 10--20% on top of good guessing @xian_viasd_2026, while a third checking level made it slower @ma_echo_2026. Both used small, older models.]
#speaker-note[Simplified: in reality everything after a wrong guess is dropped and guessed again. A middle level helps if it is much cheaper than the big model and its guesses are accepted much more often than those of the smallest one. The gains don't multiply, because all levels guess the same easy tokens. VIA-SD uses a slimmed-down path through the big model as the middle level, and accepts some guesses without the big model, so its output can differ slightly. ECHO checks after layer 6, 12 and 32: the extra level caused 19 percent more full checks. I found no test on a large model of 2026.]

== The drafter doesn't have to share the GPU
#skippable
#lead[Until now, the big model has waited while the drafter runs; alternatively, drafting can overlap on a second GPU or the CPU.]
#fig(s: 92%, {
  let bl(x, y, w, c, t) = { draw.rect((x, y - 0.5), (x + w - 0.08, y + 0.5), fill: c, stroke: none); lbl((x + w / 2, y), text(fill: white, t), size: 0.68em) }
  let res(y, t) = lbl((22.4, y), t, anchor: "west", size: 0.85em)
  lbl((22.4, 3.7), [*faster than \ no guessing*], anchor: "west", size: 0.62em, fill: muted)
  lbl((0, 3.6), [*Taking turns*], anchor: "west", size: 0.82em)
  for i in range(4) { bl(3.2 + i * 4.7, 2.5, 1, dark, text(size: 0.75em)[guess]); bl(4.2 + i * 4.7, 2.5, 3.7, accent, [check #(i + 1)]) }
  lbl((2.9, 2.5), [GPU], anchor: "east", size: 0.72em); res(2.5, [*3.4x*])
  lbl((0, 0.8), [*At the same time:* the drafter already prepares the next round], anchor: "west", size: 0.82em)
  for i in range(5) { bl(3.2 + i * 3.7, -0.3, 3.7, accent, [check #(i + 1)]); bl(3.2 + i * 3.7, -1.5, 3.7, dark, [guess for #(i + 2)]) }
  lbl((2.9, -0.3), [GPU], anchor: "east", size: 0.72em); lbl((2.9, -1.5), [drafter], anchor: "east", size: 0.72em)
  lbl((22.4, -0.4), [#text(size: 1.25em)[*3.8x*] second GPU], anchor: "west", size: 0.68em); lbl((22.4, -1.5), [#text(size: 1.25em)[*3.5x*] CPU], anchor: "west", size: 0.68em)
  arr((3.2, -2.6), (21.7, -2.6), c: muted); lbl((21.7, -3.05), [time], anchor: "east", size: 0.65em, fill: muted)
})
#key[Offloading the drafter to a second GPU adds 12% speed, while running it on an idle CPU adds 3% at no extra hardware cost.]
#src[Block lengths schematic. The drafter doesn't know the result yet, so it prepares guesses for several possible outcomes. Gemma 4 26B-A4B (April 2026), one request, on H100s (2022). Measured by IBM in November 2026 @hersche_papaspec_2026, table 4. Similar idea: @kumar_ssd_2026]
#speaker-note[There is little to gain here because the drafter is already fast: if it needs 2 of 20 ms, hiding it saves at most about 10 percent. The time hidden behind the check can also go into better guesses. That is where part of the gain comes from: the drafter runs some of its layers several times. On the CPU there is less time for that, so fewer outcomes are prepared: they contain the right one 54 instead of 85 percent of the time.]
