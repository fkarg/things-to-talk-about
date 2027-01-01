#import "../theme.typ": *

= Inference economics: how fast prices fall
#sofar[Better architectures, fewer bits, smarter batching and scale all cut inference work.][What does that do to the price over time?]

== Language models get cheaper faster than computers did
#lead[Many technologies got cheaper over time. How do language models compare?]
#fig(s: 86%, {
  let (w, h) = (16, 7.2)
  let sx = scale-fn((0, 20), w)
  let sy = scale-fn((0.000002, 1), h, log: true)
  axes(w, h, (0, 5, 10, 15, 20).map(v => (v, [#v])), ((1, [\$100]), (0.1, [\$10]), (0.01, [\$1]), (0.001, [10 ct]), (0.0001, [1 ct]), (0.00001, [0.1 ct])), sx, sy, xlabel: [years later], ylabel: [what \$100 worth of it costs later (log scale)])
  let line(ps, c, t) = draw.line(..ps.map(((x, y)) => (sx(x), sy(y))), stroke: t + c)
  line(((0, 1), (5, 0.981), (10, 0.779), (15, 0.46), (20, 0.385)), muted, 2pt)
  line(((0, 1), (1, 0.802), (2, 0.639), (3, 0.729), (4, 0.684), (5, 0.576), (6, 0.494), (7, 0.397), (8, 0.301), (9, 0.292), (10, 0.204), (11, 0.146), (12, 0.113), (13, 0.101), (14, 0.0871), (15, 0.0746), (16, 0.0712), (17, 0.0747), (18, 0.0665), (19, 0.0598), (20, 0.057)), green, 2pt)
  line(((0, 1), (1, 1), (2, 0.351), (3, 0.078), (5, 0.078), (6, 0.0464), (8, 0.0464), (9, 0.00578), (12, 0.00578), (13, 0.00119), (14, 0.00119), (15, 0.000399), (19, 0.000399), (20, 0.000142)), blue, 2pt)
  line(((0, 1), (1, 0.632), (2.08, 0.405), (2.58, 0.203), (3.09, 0.18), (4.08, 0.13), (5.08, 0.0967), (6.08, 0.0632), (6.34, 0.0269), (6.58, 0.0117), (6.83, 0.00641), (7.09, 0.003), (7.58, 0.00135), (8.08, 0.000604), (8.58, 0.00027), (9.08, 0.000247), (9.58, 0.000139), (10.08, 0.0000635), (11.09, 0.0000534), (12.08, 0.0000406), (13.08, 0.0000451), (13.83, 0.0000107), (15.17, 0.0000104), (16.17, 0.0000139), (17.17, 0.0000103), (18.17, 0.00000501), (19.17, 0.00000364), (20.17, 0.00000367)).slice(0, -1), violet, 2pt)
  line(((0, 1), (3.17, 0.00032)), accent, 4pt)
  draw.line((sx(3.17), sy(0.00032)), (sx(3.17), 0), stroke: (paint: accent, thickness: 1pt, dash: "dashed"))
  lbl((sx(3.17), -0.45), [*3.2*], size: 0.6em, fill: accent)
  draw.circle((sx(3.17), sy(0.00032)), radius: 0.2, fill: accent, stroke: 1pt + white)
  lbl((sx(3.17) + 0.3, sy(0.00032) - 0.15), box(fill: rgb("#fafafa"), inset: 2pt)[*language models:* \ 3 cents after 3.2 yr], anchor: "west", size: 0.7em)
  for (v, t) in ((0.385, [*electricity,* from 1892]), (0.057, [*lithium batteries,* from 1991]), (0.000142, [*computing,* from 1940]), (0.00000364, [*DNA sequencing,* from 2001])) { lbl((w + 0.3, sy(v)), t, anchor: "west", size: 0.7em) }
})
#key[Language model work for \$100 in 2023 costs about 3 cents in 2026.]
#src[Language models: average rate for reaching the same scores, 2023--2026, drawn as a line. Epoch AI, September 2026 @epoch_plunging_2026, data: @roodman_inferencecost_2026]
#speaker-note[Adjusted for inflation by Epoch. Average rates over the whole series: language models 13x a year, DNA 1.84x a year, computing 1.51x, batteries 1.16x, electricity 1.05x. DNA sequencing fell even faster than language models for a while, around 2007 to 2010.]

== The price of answering a hard science question
#lead[One example: what does it cost to reach a certain score in a science test?]
#fig({
  let (w, h) = (18, 7.6)
  let sx = scale-fn((0, 2.65), w)
  let sy = scale-fn((0.00005, 1), h, log: true)
  axes(w, h, ((0, [Jan 2024]), (0.5, [Jul]), (1, [Jan 2025]), (1.5, [Jul]), (2, [Jan 2026]), (2.5, [Jul])), ((1, [\$1]), (0.1, [10 ct]), (0.01, [1 ct]), (0.001, [0.1 ct]), (0.0001, [0.01 ct])), sx, sy, ylabel: [lowest price per question to reach this score (log scale)])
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
  n(0.2, 0.075, [Claude 3 Opus (Mar 2024)], "west"); n(0.64, 0.0005, [WizardLM-2 (Apr)], "east"); n(0.87, 0.00033, [Gemini 1.5 Flash (May 2024)], "west")
  n(1.3, 0.3, [o3 (Apr 2025)], "east"); n(1.47, 0.0052, [Gemini 2.5 Pro (Jun 2025)], "west"); n(2.2, 0.0014, [Qwen3.5-Flash (Feb 2026)], "east"); lbl((sx(2.55), sy(0.00038)), [GPT-5.6 Luna (Jul 2026)], anchor: "east", size: 0.6em, fill: accent.darken(15%))
  n(1.97, 0.14, [Gemini 3 Pro (Nov 2025)], "west")
  lbl((w + 0.3, sy(0.00603)), [*88% right*], anchor: "west", size: 0.75em, fill: violet)
  lbl((w + 0.3, sy(0.000412)), [*81% right*], anchor: "west", size: 0.75em, fill: accent)
  lbl((w + 0.3, sy(0.000085)), [*44% right*], anchor: "west", size: 0.75em, fill: blue)
})
#key[81% right: from 30 cents to 0.04 cents in 15 months.]
#src[Test: GPQA Diamond (graduate-level, "Google-proof" questions), multiple choice, guessing gives 25%. Each point: a new cheapest model, on the day its price was recorded. In brackets: its release. Calculated from Epoch AI's data @roodman_inferencecost_2026]
#speaker-note[The levels look odd because guessing already gives 25 percent: 44 and 81 percent mean knowing a quarter and three quarters of the answers. Epoch's article dates o3 to January 31, 2025. That is o3-mini's release date: their script matches names by prefix. The full o3 came out on April 16, 2025. This chart uses exact model names.]

== Just possible today, cheap in a year
#lead[How fast does the price fall after a model reaches a new score for the first time?]
#fig(s: 90%, {
  let (w, h) = (17, 7)
  let sx = scale-fn((0, 24), w)
  let sy = scale-fn((0.5, 200), h, log: true)
  axes(w, h, (0, 3, 6, 12, 18, 24).map(v => (v, [#v])), (1, 10, 100).map(v => (v, [\$#v])), sx, sy, xlabel: [months after a score was first reached], ylabel: [lowest price for the same score (log scale)])
  let ps = ((0, 100), (3, 37.5), (6, 16.8), (9, 8.5), (12, 4.7), (15, 2.8), (18, 1.7), (21, 1.1), (24, 0.75))
  draw.line(..ps.map(((x, y)) => (sx(x), sy(y))), stroke: 3pt + accent)
  for (x, y) in ps { draw.circle((sx(x), sy(y)), radius: 0.17, fill: accent, stroke: 1pt + white) }
  for (x, y, t) in ((0, 100, [*\$100*]), (3, 37.5, [*\$37*]), (6, 16.8, [*\$17*]), (12, 4.7, [*\$4.70*]), (24, 0.75, [*75 cents*])) { lbl((sx(x) + 0.35, sy(y) + 0.3), t, anchor: "west", size: 0.8em) }
})
#key[If something is only just affordable, wait a few months.]
#src[Follows a score from the day it is first reached across five benchmarks: rates fitted by Epoch AI @epoch_plunging_2026, accumulated over time; local open-weight lag: @epoch_laptop_2026. Retail API prices reflect competition, margins and subsidies alongside compute cost.]
#speaker-note[The drop is fastest at the start: about 75x a year when a score is brand new, 9x after one year, under 5x after two. Open-weight models that fit on a 48 GB laptop now lag the frontier by just 11.2 months. Keep in mind these are retail API prices rather than raw serving costs—price wars, shrinking margins, and loss-leading subsidies push prices down faster than efficiency alone. And while per-token prices fell over 80% in 2026, total developer bills often stayed flat or rose as agentic loops and reasoning traces burned far more tokens.]

== The best score does not get steadily cheaper
#lead[Holding the bar fixed, prices fall fast. What happens if you always want the highest score?]
#fig(s: 88%, {
  let (w, h) = (16.5, 6.6)
  let sx = scale-fn((0.9, 2.75), w)
  let sy = scale-fn((0.001, 100), h, log: true)
  axes(w, h, ((1, [Jan 2025]), (1.5, [Jul]), (2, [Jan 2026]), (2.5, [Jul])), ((100, [\$100]), (10, [\$10]), (1, [\$1]), (0.1, [10 ct]), (0.01, [1 ct]), (0.001, [0.1 ct])), sx, sy, ylabel: [price per hard maths problem (log scale)])
  // Diverging bands: frontier price envelope (orange) vs fixed-bar collapse (blue)
  draw.line((sx(1.336), sy(0.731)), (sx(1.834), sy(9.15)), (sx(2.248), sy(22.1)), (sx(2.587), sy(22.1)), (sx(2.587), sy(0.625)), (sx(1.613), sy(0.262)), close: true, fill: accent.lighten(86%), stroke: none)
  let ps = ((1.336, 0.638), (1.613, 0.128), (2.248, 0.113), (2.338, 0.0874), (2.541, 0.0699), (2.587, 0.0021))
  let fpts = ((1.336, 0.731, [36%: o4-mini], "east"), (1.613, 0.262, [47%: GPT-5 mini], "west"), (1.834, 9.15, [56%: GPT-5 Pro], "west"), (2.168, 2.39, [66%: Claude Opus 4.6], "east"), (2.248, 22.1, [82%: GPT-5.4 Pro], "west"), (2.541, 0.625, [89%: GPT-5.6 Sol], "east"))
  draw.line(..fpts.map(((x, y, ..)) => (sx(x), sy(y))), stroke: (paint: accent, thickness: 1.4pt, dash: "dashed"))
  let line = ()
  for (i, (x, y)) in ps.enumerate() { if i > 0 { line.push((sx(x), sy(ps.at(i - 1).at(1)))) }; line.push((sx(x), sy(y))) }
  line.push((w, sy(0.0021)))
  draw.line(..line, stroke: 2.5pt + blue)
  for (x, y) in ps { draw.circle((sx(x), sy(y)), radius: 0.15, fill: blue, stroke: 1pt + white) }
  lbl((sx(1.336) - 0.35, sy(0.36)), [64 ct], anchor: "east", size: 0.6em, fill: blue)
  lbl((w + 0.25, sy(0.0021)), [*0.2 ct* \ (300x cheaper)], anchor: "west", size: 0.62em, fill: blue)
  for (x, y, n, a) in fpts {
    draw.circle((sx(x), sy(y)), radius: 0.23, fill: accent, stroke: 1pt + white)
    lbl((sx(x) + (if a == "west" { 0.38 } else { -0.38 }), sy(y)), n, anchor: a, size: 0.58em)
  }
  lbl((0.8, sy(50)), [#text(fill: accent)[●] *frontier model,* and its score], anchor: "west", size: 0.72em)
  lbl((0.8, sy(0.012)), [#text(fill: blue)[●] *cheapest solving a third* \ (what the best managed in Apr 2025)], anchor: "west", size: 0.72em)
  // Late-2026 callout on the right
  bx((w + 3.2, sy(3.2)), 5.4, 4.1, [*Late 2026:* \ Tiers 1--3 hit 95--98% \ (saturated). \ Research problems \ (Erdős) now scale to \ *\$300--\$9,600* / problem.], c: accent, size: 0.56em)
})
#key[Reaching a fixed bar got 300x cheaper, while the frontier price keeps jumping up and down.]
#src[FrontierMath tiers 1--3, shown on the day prices were recorded. Released: o4-mini Apr 2025, GPT-5 mini Aug, GPT-5 Pro Oct, Claude Opus 4.6 Feb 2026, GPT-5.4 Pro Mar, GPT-5.6 Sol Jul. Data: @roodman_inferencecost_2026; Erdős follow-up: @epoch_erdos_2026]
#speaker-note[Deflation only applies when you hold the target capability constant. Every time a lab pushes the frontier higher—often by spending far more inference-time compute on reasoning—the price of the best available answer can jump tenfold before eventually falling back down. Two December 2026 updates: FrontierMath Tiers 1–3 reached ~95–98% and Tier 4 hit 100%; and in Epoch's \$4.5M follow-up on 68 open Erdős problems, a \$300 run on GPT-6.2 Astra beat a \$9,600 run on GPT-6 Astra—one generation wiped out a 32x inference-spend lead—while communicating 32-agent swarms kept improving where independent retries plateaued.]
