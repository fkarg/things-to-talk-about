#import "../theme.typ": *

= Serving tradeoffs: latency, throughput, and local vs. API
#sofar[There are three big levers: fewer bits, bigger batches and guessing ahead.][What do they add up to, and who benefits?]

== Fast for each user, or a lot for everyone?
#lead[Every provider picks a point: fast answers for a few, or many users at once.]
#fig(s: 75%, {
  let (w, h) = (17.5, 7.4)
  let sx = scale-fn((30, 6000), w, log: true)
  let sy = scale-fn((35, 500000), h, log: true)
  axes(w, h, ((30, [30]), (100, [100]), (300, [300]), (1000, [1,000]), (3000, [3,000])), ((100, [100]), (1000, [1,000]), (10000, [10,000]), (100000, [100,000])), sx, sy, xlabel: [*tokens per second for each user* (log scale)])
  lbl((-2.6, h + 0.65), [*tokens per second* \ *from each GPU* (log)], size: 0.65em, anchor: "west")
  // Limits: loading 8 GB per pass on 4 GPUs, and 94 billion operations per answer token.
  let lim(..p, c) = draw.line(..p, stroke: (paint: c, thickness: 2pt, dash: "dashed"))
  lim((0, sy(160000)), (sx(3900), sy(160000)), (sx(3900), 0), blue)
  lim((0, sy(370000)), (w, sy(370000)), green)
  lbl((w, sy(370000) + 0.32), [*compute limit*, Rubin: 370,000], anchor: "east", size: 0.62em)
  lbl((sx(3900) - 0.2, sy(160000) - 0.75), [*compute limit*, GB300: 160,000], anchor: "east", size: 0.62em)
  lbl((sx(3900) - 0.2, sy(6000)), [*bandwidth limit*, \ one user on \ 4 GB300s: 3,900], anchor: "east", size: 0.62em)
  let curve(ps, c) = {
    draw.line(..ps.map(((n, x, y)) => (sx(x), sy(y))), stroke: 3pt + c)
    for (n, x, y) in ps { draw.circle((sx(x), sy(y)), radius: if n == none { 0.1 } else { 0.18 }, fill: c, stroke: 1pt + white) }
  }
  curve(((none, 456.6, 42.6), (none, 450.5, 51.6), (none, 446.4, 63.6), (none, 359.7, 110.4), (none, 268.8, 176.2), (none, 188.0, 327.4), (16, 75.7, 599.6)), luma(150))
  curve(((1, 869.6, 50), (none, 793.7, 151), (none, 757.6, 199), (none, 671.1, 287), (none, 625, 385), (12, 483.1, 612), (none, 243.9, 1590), (50, 212.8, 2179), (none, 164.2, 3314), (none, 100.8, 4659), (none, 63, 5914), (256, 40.8, 6464)), blue)
  curve(((30, 625, 1528), (none, 571.4, 2303), (none, 492.6, 3625), (none, 337.8, 5481), (none, 238.1, 7439), (none, 221.7, 7986), (none, 164.2, 9044), (281, 131.8, 9937)), violet)
  curve(((14, 1075.3, 750), (none, 885, 1141), (150, 595.2, 7502), (none, 425.5, 11776), (none, 273.2, 18485), (494, 199.6, 21216)), green)
  draw.line((sx(200), 0), (sx(200), sy(35000)), stroke: (paint: muted, thickness: 1pt, dash: "dashed"))
  lbl((sx(200), -0.45), [*200*], size: 0.65em)
  for (y, c) in ((21000, green), (8300, violet), (2500, blue), (294, luma(150))) { draw.circle((sx(200), sy(y)), radius: 0.14, fill: white, stroke: 1.5pt + c) }
  let n(x, y, dx, dy, a, t) = lbl((sx(x) + dx, sy(y) + dy), t, anchor: a, size: 0.58em)
  n(75.7, 599.6, -0.3, 0, "east", [16]); n(456.6, 42.6, 0.25, 0.1, "west", [4 H200s])
  n(869.6, 50, 0.3, 0, "west", [1 agent alone]); n(483.1, 612, -0.3, -0.1, "east", [12]); n(212.8, 2179, 0.25, 0.15, "west", [50]); n(40.8, 6464, -0.1, 0.65, "west", [256 agents \ per GPU])
  n(131.8, 9937, -0.3, 0.1, "east", [281]); n(625, 1528, -0.3, -0.15, "east", [30])
  n(199.6, 21216, -0.3, 0.1, "east", [494]); n(595.2, 7502, 0.3, 0.1, "west", [150]); n(1075.3, 750, 0.3, 0, "west", [14])
  let x = w + 0.6
  lbl((x, 7.0), [*At 200 tokens/s for \ each user, one GPU gives*], anchor: "west", size: 0.66em)
  for (i, (c, v, t)) in ((green, [21,000], [Vera Rubin (2026), separate prefill]), (violet, [8,300], [GB300 (2025), separate prefill]), (blue, [2,500], [4 GB300s (shared prefill + decode)]), (luma(150), [300], [4 H200s (2024, no native FP4)])).enumerate() {
    let y = 5.4 - i * 1.75
    draw.rect((x, y + 0.25), (x + 0.4, y - 0.15), fill: c, stroke: none)
    lbl((x + 0.6, y + 0.05), strong(v), anchor: "west", size: 0.85em); lbl((x + 0.6, y - 0.42), t, anchor: "north-west", size: 0.56em)
  }
})
#key[Batch size moves along a curve; native FP4, new silicon, and serving setup shift the whole curve by 70x.]
#src[DeepSeek V4.1-Flash (September 2026) in FP4 with DSpark. Coding agents, many of them waiting for tools at any moment. Prefill GPUs count too. InferenceX, November and December 2026 @semianalysis_inferencex_2026. Limits: calculated, without guessing, after @alderson_economics_2026]
#speaker-note[GB300 is the B300 in a server with NVIDIA's own CPU. Both axes are logarithmic: every line is ten times the one before. Numbers at the dots: agents per GPU. At 200 tokens per second the values are read between two points.
Points: 4 H200s with vLLM (same FP4 checkpoint, widened on the fly since Hopper lacks native FP4 Tensor Cores — ~294 output tok/s/GPU at 200 tok/s/user); 4 GB300s with vLLM (8.5x over H200 on the same 4-GPU setup); GB300 racks with TileRT (up to 9,400 agents) and SGLang, 30 to 56 GPUs; Rubin with vLLM, 14 to 44 GPUs (70x over 4 H200s). The violet and green curves connect setups of different size, each tuned for its point. InferenceX normally divides by the decode GPUs only, here all GPUs count.
Limits. Bandwidth: 16 billion active weights in 4 bits are 8 GB per pass, 4 GPUs load 31 TB/s. Compute: 15 and 35 PFLOP/s in FP4. An answer token needs 32 billion operations, plus about 4 new prompt tokens at 16 billion each: 135 prompt tokens per answer token, 97 percent of them from the cache. Attention, rejected guesses and links are not counted.
Why is one user so far below the limit? SemiAnalysis blames latency: a pass consists of thousands of small steps that have to be started and synchronised one after another @semianalysis_tilert_2026.]

== What does each technique change for the user?
#lead[All techniques for running a model, from the user's point of view.]
#fig({
  let rows = (
    ([Bigger batches], ([later], -1), ([slower], -1), ([much cheaper], 1), none),
    ([Prefix caching], ([sooner], 1), none, ([much cheaper], 1), none),
    ([Speculative decoding], none, ([faster], 1), ([cheaper], 1), ([can be worse], -1)),
    ([Separate prefill servers], ([can be later], -1), ([faster], 1), none, none),
    ([FP4 instead of FP8], ([sooner], 1), ([faster], 1), ([cheaper], 1), ([can be worse], -1)),
  )
  let heads = (([First token], [how long until it starts?]), ([Speed], [tokens/s for one user]), ([Price], [per token]), ([Quality], [of the answer]))
  let cx(j) = 9.6 + j * 4.8
  for (j, (a, b)) in heads.enumerate() { lbl((cx(j), 1.9), strong(a), size: 0.85em); lbl((cx(j), 1.2), b, size: 0.6em, fill: muted) }
  for (i, (name, ..vs)) in rows.enumerate() {
    let y = -i * 1.3
    lbl((6.9, y), name, anchor: "east", size: 0.8em)
    for (j, v) in vs.enumerate() {
      if v == none { bx((cx(j), y), 4.6, 1.1, [], c: luma(225)) }
      else if v.at(1) == 0 { bx((cx(j), y), 4.6, 1.1, text(fill: muted, v.at(0)), c: luma(200), size: 0.66em) }
      else { bx((cx(j), y), 4.6, 1.1, strong(v.at(0)), c: if v.at(1) > 0 { blue } else { accent }, solid: v.at(1) > 0, size: 0.72em) }
    }
  }
})
#key[Only fewer bits change the answers, and only slightly. Bigger batches trade your speed for a lower price.]
#src[Own summary. Empty: no clear effect. FP4: on chips that multiply in 4 bits.]
#speaker-note[Why does speculative decoding say "depends on load" for price? Every accepted token still runs through the big model once during verification, plus drafter and rejected-guess work, so total FLOPs per token actually go up slightly. What drops is HBM bytes loaded per token—and therefore GPU-seconds per token whenever the GPU is memory-bandwidth-bound. At low to moderate load that raises tokens per GPU-hour and lowers cost; once batching already saturates compute, servers dial draft length down so it stays roughly cost-neutral.]

== Your own GPU, or an API?
#lead[Many users at once make a GPU pay off. What does this mean if you are only one?]
#fig({
  let s = 0.72
  let cs = (blue, green, violet, accent, dark, blue.lighten(35%), green.lighten(35%), violet.lighten(35%))
  for (y, t, f) in ((3, [*your own GPU*], i => if i in (9, 10, 14) { blue } else { luma(232) }), (0.6, [*a provider's GPU*], i => cs.at(calc.rem(i * 3 + calc.quo(i, 8), 8)))) {
    lbl((-0.5, y), t, anchor: "east", size: 0.8em)
    for i in range(24) { draw.rect((i * s, y - 0.55), (i * s + s * 0.88, y + 0.55), fill: f(i), stroke: none) }
  }
  lbl((0, 1.75), [0:00], anchor: "west", size: 0.6em, fill: muted); lbl((24 * s, 1.75), [24:00], anchor: "east", size: 0.6em, fill: muted)
  lbl((24 * s + 0.4, 3), [3 hours \ of work], anchor: "west", size: 0.7em); lbl((24 * s + 0.4, 0.6), [24 hours, \ many users], anchor: "west", size: 0.7em)
  lbl((0, -1.2), [*Run it yourself anyway* if the data must not leave, if there is no internet, \ if you can keep the GPU busy, or if nobody else may switch it off.], anchor: "north-west", size: 0.8em)
})
#key[A GPU costs the same whether it works or waits.]
#src[Invented usage. Each square is one hour, each colour one user. Local quality gap: open-weight models under 40B parameters lag frontier cloud models by 11.2 months on average @epoch_laptop_2026.]
#speaker-note[Running locally is increasingly viable on capability alone: Epoch AI (December 2026) found that open-weight models under 40B parameters—small enough to run on a 48 GB laptop—lag frontier cloud models by only 11.2 months on average on the Epoch Capabilities Index @epoch_laptop_2026. For a single user, the main catch is utilisation and burst concurrency rather than raw model quality.]

== Local setups are tuned for one user at a time
#lead[A personal GPU sits idle most of the day, until you launch 32 agents at once.]
#fig(s: 92%, {
  let (cq, cb, ct) = (6.4, 13.2, 23.6)
  let head(x, a, b, anchor) = { lbl((x, 2.5), strong(a), size: 0.78em, anchor: anchor); lbl((x, 1.85), b, size: 0.6em, fill: muted, anchor: anchor) }
  head(cq, [who is being served?], [each square is one agent], "west"); head(cb, [speed for each agent], [tokens per second], "west"); head(ct, [all done after], [1,000 tokens each], "center")
  let row(y, n, sub, total, active, v, shown, t, c) = {
    lbl((5.7, y + 0.25), strong(n), anchor: "east", size: 0.8em); lbl((5.7, y - 0.4), sub, anchor: "east", size: 0.6em, fill: muted)
    for k in range(total) { draw.rect((cq + calc.rem(k, 16) * 0.36, y + 0.36 - calc.quo(k, 16) * 0.38), (cq + calc.rem(k, 16) * 0.36 + 0.3, y + 0.06 - calc.quo(k, 16) * 0.38), fill: if k < active { c } else { luma(215) }, stroke: none) }
    draw.rect((cb, y - 0.45), (cb + v / 130 * 7, y + 0.45), fill: c, stroke: none)
    lbl((cb + v / 130 * 7 + 0.25, y), strong(shown), anchor: "west", size: 0.85em)
    lbl((ct, y), strong(t), size: 0.85em)
  }
  row(0.7, [1 agent], [Ollama], 1, 1, 130, [130], [8 s], green)
  draw.line((0, -0.35), (25.4, -0.35), stroke: 0.8pt + luma(200))
  row(-1.3, [32 agents], [Ollama], 32, 1, 2.3, [2 on average], [7 min], red)
  row(-2.9, [32 agents], [llama.cpp], 32, 32, 11.5, [12], [1.5 min], accent)
  row(-4.5, [32 agents], [vLLM], 32, 32, 29.3, [29], [34 s], blue)
})
#key[Default local setups optimise for a single stream, so a sudden burst of agents either queues up or drops to a few tokens per second each.]
#src[One RTX 5090 (32 GB), Qwen3.8-27B (August 2026) in 4 bits, short prompts. For this model, Ollama only runs one request at a time. Top row with guessing, the others without. Measured in October 2026 @cfg_localengines_2026, last column calculated]
#speaker-note[Most Ollama backends default to one request at a time, OLLAMA_NUM_PARALLEL changes that for many models. For Qwen3.8 the server ignored the setting in this test. That is a queue: the speed of the one being served stays high, the others wait, 54 seconds until the first token. 2 tokens per second is the total of 74 divided by 32. With guessing Ollama reached 121 tokens per second for 4 requests in total, no more than for one.
Memory for the KV caches is a limit today, but a fading one. With 100,000 tokens per agent, Qwen3.8-27B needs 7.3 GB for each, so only 2 agents fit on this card next to the weights. With caches as small as in DeepSeek V4.1-Flash (0.9 kB per token), all 32 agents together would need about 3 GB. What stays is the shared speed of one GPU.
Even much more expensive hardware only shifts this: two DGX Stations, at least 85,000 dollars each, give 64 agents 53 tokens per second each with DeepSeek V4.1-Flash @catid_dgxstation_2026.]

== Inference gets cheaper with scale, on nearly every axis
#lead[Large providers lower cost per token by getting far more output out of every GPU they own.]
#fig(s: 92%, {
  let (ca, cb, cg) = (12.2, 18.4, 24)
  lbl((ca, 2.1), [*small*], size: 0.8em); lbl((cb, 2.1), [*large*], size: 0.8em); lbl((cg, 2.1), [*gain*], size: 0.8em)
  let rows = (
    ([Bigger batches], [weights are loaded once for all], [50 tokens/s], [1 agent on 4 GPUs], [2,200 tokens/s], [200 agents on 4 GPUs], [44x]),
    ([More GPUs together], [separate prefill, experts spread out], [2,500 tokens/s], [4 GPUs], [8,300 tokens/s], [30 to 56 GPUs], [3.3x]),
    ([Fuller days], [users in many time zones], [3 hours a day], [one person], [12 hours a day], [many customers], [4x]),
    ([Cheaper hardware], [one B200 for one hour], [\$7], [rented by the hour], [\$1.70], [owned by a cloud giant], [4x]),
  )
  for (i, (n, why, a, asub, b, bsub, g)) in rows.enumerate() {
    let y = 0.6 - i * 1.75
    lbl((8.6, y + 0.28), strong(n), anchor: "east", size: 0.85em); lbl((8.6, y - 0.42), why, anchor: "east", size: 0.62em, fill: muted)
    bx((ca, y), 5.4, 1.5, [], c: luma(150)); lbl((ca, y + 0.25), strong(a), size: 0.78em); lbl((ca, y - 0.38), asub, size: 0.6em)
    arr((ca + 2.8, y), (cb - 2.8, y), w: 2pt)
    bx((cb, y), 5.4, 1.5, [], c: blue); lbl((cb, y + 0.25), strong(b), size: 0.78em); lbl((cb, y - 0.38), bsub, size: 0.6em)
    lbl((cg, y), text(fill: blue, strong(g)), size: 1.15em)
  }
})
#key[Each step makes a token cheaper, and most of them multiply.]
#src[Tokens/s: output per GB300, DeepSeek V4.1-Flash @semianalysis_inferencex_2026. Second row: both at 200 tokens/s for each user. Hours assumed. Prices from December 2026, the owned one estimated by SemiAnalysis @alderson_economics_2026]
#speaker-note[Bigger batches: each agent gets 213 instead of 870 tokens per second, so part of the gain is paid for with speed. More GPUs together: nothing is paid for it. The same scale can also buy speed: at about 1,550 tokens per second from each GPU, a user gets 625 instead of 244 tokens per second, 2.6x faster. The two setups also use different server software.
Fuller days: Martin Alderson guesses that most providers do well to reach 50 percent. More scale effects without a number here: more shared prefixes in the cache, engineers who tune every model, cheaper power.
Control, privacy, and independence from a provider—rather than raw token price—are the real reasons to self-host.]
