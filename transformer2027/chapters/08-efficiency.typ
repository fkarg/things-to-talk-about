#import "../theme.typ": *

= Efficiency trends

== The price of thought
#fig({
  let (w, h) = (16, 7.2)
  let sx = scale-fn((0, 20), w)
  let sy = scale-fn((0.000002, 1), h, log: true)
  axes(w, h, (0, 5, 10, 15, 20).map(v => (v, [#v])), ((1, [\$100]), (0.1, [\$10]), (0.01, [\$1]), (0.001, [10 ct]), (0.0001, [1 ct]), (0.00001, [0.1 ct])), sx, sy, xlabel: [years later], ylabel: [what \$100 worth of it costs later])
  let line(ps, c, t) = draw.line(..ps.map(((x, y)) => (sx(x), sy(y))), stroke: t + c)
  line(((0, 1), (5, 0.981), (10, 0.779), (15, 0.46), (20, 0.385)), muted, 2pt)
  line(((0, 1), (1, 0.802), (2, 0.639), (3, 0.729), (4, 0.684), (5, 0.576), (6, 0.494), (7, 0.397), (8, 0.301), (9, 0.292), (10, 0.204), (11, 0.146), (12, 0.113), (13, 0.101), (14, 0.0871), (15, 0.0746), (16, 0.0712), (17, 0.0747), (18, 0.0665), (19, 0.0598), (20, 0.057)), green, 2pt)
  line(((0, 1), (1, 1), (2, 0.351), (3, 0.078), (5, 0.078), (6, 0.0464), (8, 0.0464), (9, 0.00578), (12, 0.00578), (13, 0.00119), (14, 0.00119), (15, 0.000399), (19, 0.000399), (20, 0.000142)), blue, 2pt)
  line(((0, 1), (1, 0.632), (2.08, 0.405), (2.58, 0.203), (3.09, 0.18), (4.08, 0.13), (5.08, 0.0967), (6.08, 0.0632), (6.34, 0.0269), (6.58, 0.0117), (6.83, 0.00641), (7.09, 0.003), (7.58, 0.00135), (8.08, 0.000604), (8.58, 0.00027), (9.08, 0.000247), (9.58, 0.000139), (10.08, 0.0000635), (11.09, 0.0000534), (12.08, 0.0000406), (13.08, 0.0000451), (13.83, 0.0000107), (15.17, 0.0000104), (16.17, 0.0000139), (17.17, 0.0000103), (18.17, 0.00000501), (19.17, 0.00000364), (20.17, 0.00000367)).slice(0, -1), violet, 2pt)
  line(((0, 1), (3.17, 0.00032)), accent, 4pt)
  draw.circle((sx(3.17), sy(0.00032)), radius: 0.2, fill: accent, stroke: 1pt + white)
  lbl((sx(3.17) - 0.1, sy(0.00032) - 0.55), [*language models* \ 13x a year], anchor: "north", size: 0.75em)
  for (v, t) in ((0.385, [*electricity,* from 1892]), (0.057, [*lithium batteries,* from 1991]), (0.000142, [*computing,* from 1940]), (0.00000364, [*DNA sequencing,* from 2001])) { lbl((w + 0.3, sy(v)), t, anchor: "west", size: 0.7em) }
})
#key[Three years of thinking match fifteen years of computing.]
#src[Language models: average rate for reaching the same scores, 2023--2026, drawn as a line. #link("https://epoch.ai/publications/the-plunging-price-of-thought")[Epoch AI, "The plunging price of thought"], September 2026, and its #link("https://github.com/droodman/inference-cost")[data]]
#speaker-note[Adjusted for inflation by Epoch. Average rates over the whole series: DNA 1.84x a year, computing 1.51x, batteries 1.16x, electricity 1.05x. DNA sequencing fell even faster than language models for a while, around 2007 to 2010.]

== One very hard science question
#fig({
  let (w, h) = (18, 7.6)
  let sx = scale-fn((0, 2.65), w)
  let sy = scale-fn((0.00005, 1), h, log: true)
  axes(w, h, ((0, [Jan 2024]), (0.5, [Jul]), (1, [Jan 2025]), (1.5, [Jul]), (2, [Jan 2026]), (2.5, [Jul])), ((1, [\$1]), (0.1, [10 ct]), (0.01, [1 ct]), (0.001, [0.1 ct]), (0.0001, [0.01 ct])), sx, sy, ylabel: [lowest price per question to reach this score])
  let stairs(ps, c) = {
    let line = ()
    for (i, (x, y)) in ps.enumerate() {
      if i > 0 { line.push((sx(x), sy(ps.at(i - 1).at(1)))) }
      line.push((sx(x), sy(y)))
    }
    line.push((w, sy(ps.last().at(1))))
    draw.line(..line, stroke: 2.5pt + c)
    for (x, y) in ps { draw.circle((sx(x), sy(y)), radius: 0.17, fill: c, stroke: 1pt + white) }
  }
  stairs(((0.233, 0.0366), (0.296, 0.0197), (0.465, 0.0102), (0.679, 0.000623), (0.843, 0.000145), (1.046, 0.000108), (1.12, 0.000089), (2.541, 0.000085)), blue)
  stairs(((1.336, 0.299), (1.426, 0.0129), (1.93, 0.00882), (2.248, 0.00217), (2.428, 0.00121), (2.587, 0.000412)), accent)
  stairs(((1.93, 0.0971), (2.018, 0.0453), (2.248, 0.0277), (2.338, 0.0103), (2.428, 0.00603)), violet)
  let n(x, y, s, a) = lbl((sx(x), sy(y)), s, anchor: a, size: 0.6em)
  n(0.2, 0.075, [Claude 3 Opus], "west"); n(0.64, 0.0005, [WizardLM-2], "east"); n(0.8, 0.00013, [Gemini 1.5 Flash], "east")
  n(1.3, 0.3, [o3], "east"); n(1.47, 0.021, [Gemini 2.5 Pro], "west"); n(2.2, 0.0014, [Qwen3.5-Flash], "east"); n(2.55, 0.00028, [GPT-5.6 Luna], "east")
  n(1.97, 0.14, [Gemini 3 Pro], "west")
  lbl((w + 0.3, sy(0.00603)), [*88% right*], anchor: "west", size: 0.75em)
  lbl((w + 0.3, sy(0.0006)), [*81% right*], anchor: "west", size: 0.75em)
  lbl((w + 0.3, sy(0.000085)), [*44% right*], anchor: "west", size: 0.75em)
})
#key[81% right: from 30 cents to 0.04 cents in 15 months.]
#src[GPQA Diamond, multiple choice, guessing gives 25%. Each point: a new cheapest model, on the day its price was recorded. Calculated from #link("https://github.com/droodman/inference-cost")[Epoch AI's data]]
#speaker-note[Epoch's article dates o3 to January 31, 2025. That is o3-mini's release date: their script matches names by prefix. The full o3 came out on April 16, 2025. This chart uses exact model names.]

== Just possible today, cheap in a year
#fig({
  let (w, h) = (17, 7)
  let sx = scale-fn((0, 24), w)
  let sy = scale-fn((0.5, 200), h, log: true)
  axes(w, h, (0, 3, 6, 12, 18, 24).map(v => (v, [#v])), (1, 10, 100).map(v => (v, [\$#v])), sx, sy, xlabel: [months after a score was first reached], ylabel: [lowest price for the same score])
  let ps = ((0, 100), (3, 37.5), (6, 16.8), (9, 8.5), (12, 4.7), (15, 2.8), (18, 1.7), (21, 1.1), (24, 0.75))
  draw.line(..ps.map(((x, y)) => (sx(x), sy(y))), stroke: 3pt + accent)
  for (x, y) in ps { draw.circle((sx(x), sy(y)), radius: 0.17, fill: accent, stroke: 1pt + white) }
  for (x, y, t) in ((0, 100, [*\$100*]), (3, 37.5, [*\$37*]), (6, 16.8, [*\$17*]), (12, 4.7, [*\$4.70*]), (24, 0.75, [*75 cents*])) { lbl((sx(x) + 0.35, sy(y) + 0.3), t, anchor: "west", size: 0.8em) }
})
#key[If something is only just affordable, wait a few months.]
#src[Average of five benchmarks: rates fitted by #link("https://epoch.ai/publications/the-plunging-price-of-thought")[Epoch AI], added up over time by me. Prices, not costs: competition and margins are in there.]
#speaker-note[The drop is fastest at the start: about 75x a year when brand new, 9x after one year, under 5x after two. Another estimate is 5 to 10x a year overall (Gundlach et al., arXiv 2511.23455).]

== Where does it come from?
#fig({
  let parts = (
    ([Hardware], [more bandwidth, \ fewer bits], blue), ([Architecture], [experts, sparse \ attention], violet),
    ([Serving], [batching, caching, \ speculation], green), ([Training], [better data, RL, \ distillation], accent),
  )
  for (i, (t, d, c)) in parts.enumerate() {
    bx((i * 6.6, 0), 5.4, 3.6, [#text(size: 1.2em)[*#t*] \ #d], c: c, size: 0.75em)
    if i > 0 { lbl((i * 6.6 - 3.3, 0), [*×*], size: 1.3em) }
  }
})
#key[Independent gains multiply. Better algorithms alone: about 3x a year.]
#src[Estimate for open models, after removing hardware prices: #link("https://arxiv.org/abs/2511.23455")[Gundlach et al.] Competition lowers prices further, but not costs.]

== The best model has no such trend
#fig({
  let (w, h) = (17, 6.6)
  let sx = scale-fn((0.9, 2.65), w)
  let sy = scale-fn((0.001, 100), h, log: true)
  axes(w, h, ((1, [Jan 2025]), (1.5, [Jul]), (2, [Jan 2026]), (2.5, [Jul])), ((100, [\$100]), (10, [\$10]), (1, [\$1]), (0.1, [10 ct]), (0.01, [1 ct]), (0.001, [0.1 ct])), sx, sy, ylabel: [price per hard maths problem])
  let ps = ((1.336, 0.638), (1.613, 0.128), (2.248, 0.113), (2.338, 0.0874), (2.541, 0.0699), (2.587, 0.0021))
  let line = ()
  for (i, (x, y)) in ps.enumerate() { if i > 0 { line.push((sx(x), sy(ps.at(i - 1).at(1)))) }; line.push((sx(x), sy(y))) }
  line.push((w, sy(0.0021)))
  draw.line(..line, stroke: 2.5pt + blue)
  for (x, y) in ps { draw.circle((sx(x), sy(y)), radius: 0.15, fill: blue, stroke: 1pt + white) }
  for (x, y, n, a) in ((1.336, 0.731, [o4-mini], "east"), (1.613, 0.262, [GPT-5 mini], "west"), (1.834, 9.15, [GPT-5 Pro], "west"), (2.168, 2.39, [Opus 4.6], "east"), (2.248, 22.1, [GPT-5.4 Pro], "west"), (2.541, 0.625, [GPT-5.6 Sol], "east")) {
    draw.circle((sx(x), sy(y)), radius: 0.24, fill: accent, stroke: 1pt + white)
    lbl((sx(x) + (if a == "west" { 0.4 } else { -0.4 }), sy(y)), n, anchor: a, size: 0.6em)
  }
  lbl((1, sy(50)), [#text(fill: accent)[●] *best score so far*], anchor: "west", size: 0.75em)
  lbl((1, sy(0.012)), [#text(fill: blue)[●] *cheapest model solving a third* \ (what the best managed in April 2025)], anchor: "west", size: 0.75em)
})
#key[Yesterday's best got 300x cheaper. A new best costs whatever it takes.]
#src[FrontierMath tiers 1--3, on the day prices were recorded, calculated from #link("https://github.com/droodman/inference-cost")[Epoch AI's data]. Other benchmarks, over a longer time: the best model gets 3--18x more expensive a year, #link("https://arxiv.org/abs/2511.23455")[Gundlach et al.]]

== Local models catch up
#skippable
#fig({
  lbl((0, 1.5), [Everyday questions where a local model does at least as well as a frontier model], anchor: "west", size: 0.8em)
  for (i, (yr, v)) in ((2023, 23.2), (2024, 48.7), (2025, 71.3)).enumerate() {
    let y = -i * 1.8
    lbl((-0.4, y), [*#yr*], anchor: "east", size: 0.85em)
    draw.rect((0, y - 0.55), (18, y + 0.55), fill: luma(232), stroke: none)
    draw.rect((0, y - 0.55), (18 * v / 100, y + 0.55), fill: accent, stroke: none)
    lbl((18.4, y), [*#calc.round(v)%*], anchor: "west", size: 0.95em)
  }
})
#key[And 5.3x more accuracy per watt, from better models and better chips.]
#src[Single questions, best local model of each year. #link("https://arxiv.org/abs/2511.07885")[Intelligence per Watt]]
