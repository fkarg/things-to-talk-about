#import "../theme.typ": *

#let openai-report = link("https://cdn.openai.com/pdf/67869394-cb91-4c12-888c-5cbd85c7814c/OpenAI-Hugging-Face%20Incident-Technical-Report.pdf")[OpenAI report]
#let metr-report = link("https://metr.org/blog/2026-08-26-openai-hugging-face-incident-investigation/")[METR and Redwood]
#let red = rgb("#c0392b")

= Limitations and oddities

== Looking closely
#fig({
  lbl((0, 1.6), [Count regions, follow a line, spot differences: tasks solved], anchor: "west", size: 0.85em)
  hbars((
    ([People], 96.1, [96%], green), ([Claude Fable 5, writing code], 50.6, [51%], blue), ([GPT-5.5, writing code], 37.6, [38%], blue),
    ([GPT-5.5], 10.6, [11%], accent), ([Gemini 3.5 Flash], 8.2, [8%], accent), ([Claude Fable 5], 3.5, [4%], accent), ([Claude Opus 4.8], 2.4, [2%], accent),
  ), 100, 15, h: 0.75, gap: 0.42)
})
#key[It wins maths contests, but can't count the loops in a tangled line.]
#src[85 tasks, 3 people, models of mid-2026. All models scored zero at counting tangled loops. #link("https://arxiv.org/abs/2607.16165")[ActiveVision, July 2026]]
#speaker-note[The benchmark forces the model to look at the image again and again. One look, turned into tokens once, isn't enough. Newer models have not been tested.]

== Long tasks: often is not reliably
#fig({
  let w = 15
  let sx = scale-fn((0.5, 16), w, log: true)
  for v in (0.5, 1, 2, 4, 8, 16) { draw.line((sx(v), 0.7), (sx(v), -4.9), stroke: 0.5pt + luma(220)); lbl((sx(v), -5.4), if v == 0.5 { [30 min] } else { [#v h] }, size: 0.65em, fill: muted) }
  lbl((0, 2.2), [How long a task (for a human expert) can be, if the model should succeed], anchor: "west", size: 0.8em)
  lbl((0, 1.4), [#text(fill: accent)[●] 8 times out of 10 #h(1em) #text(fill: blue)[●] half the time], anchor: "west", size: 0.75em)
  for (i, (n, a, b)) in (([Claude Opus 4.6], 12.0, 1.2), ([Gemini 3.1 Pro], 6.4, 1.5), ([GPT-5.3-Codex], 5.8, 0.9), ([GPT-5.4], 5.7, 0.9)).enumerate() {
    let y = -i * 1.3
    lbl((-0.4, y), n, anchor: "east", size: 0.8em)
    draw.line((sx(b), y), (sx(a), y), stroke: 3pt + luma(205))
    draw.circle((sx(b), y), radius: 0.25, fill: accent, stroke: none); draw.circle((sx(a), y), radius: 0.25, fill: blue, stroke: none)
    lbl((sx(b), y + 0.5), [*#b h*], size: 0.6em); lbl((sx(a), y + 0.5), [*#a h*], size: 0.6em)
  }
})
#key[Asking for 80% instead of 50% shrinks the task to about an hour.]
#src[Software tasks, models of early 2026, #link("https://metr.org/time-horizons/")[METR]. Newer models reach about 40 hours at 50%, but METR has too few tasks that long to measure it well: #link("https://metr.org/blog/2026-11-20-q4-2026-capability-update/")[November 2026]]
#speaker-note[November 2026, 50 percent: GPT-6 Astra 40 hours, Claude Opus 5.5 39 hours, with confidence intervals from about 12 to more than 1,000 hours.]

== Making things up
#fig({
  let (w, h) = (16, 7.2)
  let sx = scale-fn((20, 90), w)
  let sy = scale-fn((0, 76), h)
  axes(w, h, (20, 40, 60, 80).map(v => (v, [#v%])), (0, 20, 40, 60).map(v => (v, [#v%])), sx, sy, xlabel: [*knows it:* questions answered correctly], ylabel: [*bluffs:* wrong answer instead of "I don't know"])
  let ps = (([Gemini 4 Carbon], 58.3, 11.4, "south"), ([GLM-5.4], 26, 11.9, "south"), ([Qwen4 Max], 43.7, 28.4, "north"), ([Claude Opus 5.6], 76.2, 31, "south"), ([Kimi K3.1 Pro], 48.9, 37.3, "south"), ([Claude Fable 5.2], 79.1, 59.3, "north"), ([GPT-6.3 Astra], 65.4, 64, "south"), ([DeepSeek V4.1 Flash], 38.8, 64.2, "south"))
  for (n, x, y, a) in ps {
    draw.circle((sx(x), sy(y)), radius: 0.24, fill: accent, stroke: 1pt + white)
    lbl((sx(x), sy(y) + (if a == "south" { 0.35 } else { -0.35 })), n, anchor: a, size: 0.65em)
  }
  lbl((w + 0.4, 0.5), [#sym.arrow.b *better*], anchor: "west", size: 0.75em)
})
#key[Knowing more and admitting ignorance are different skills.]
#src[3,000 factual questions without web search. Bluffing: share of the not correctly answered questions that got a wrong answer. #link("https://artificialanalysis.ai/evaluations/omniscience")[AA-Omniscience], December 2026. Why: training rewards a guess over "I don't know" @kalai_why_2025]
#speaker-note[Web search helps, but doesn't solve it. In HalluHard, GPT-6 Astra still makes unsupported claims in 27 percent of cases with search, 43 percent without (halluhard.com, deliberately hard questions).]

== Long contexts: finding is solved, thinking isn't
#fig({
  let (w, h) = (15, 6.6)
  let xs = (6, 12, 24, 48, 96, 192, 384, 768)
  let sx = scale-fn((6, 768), w, log: true)
  let sy = scale-fn((0, 100), h)
  axes(w, h, xs.zip(([4--8k], [8--16k], [16--32k], [32--64k], [64--128k], [128--256k], [256--512k], [512k--1M])).map(((x, t)) => (x, t)), (0, 25, 50, 75, 100).map(v => (v, [#v%])), sx, sy, xlabel: [tokens in the context], ylabel: [right one of eight similar passages found])
  for (vs, c) in (((97.3, 91.4, 97.2, 90.5, 86, 79.3, 57.5, 36.6), luma(150)), ((98.1, 93, 96.5, 90, 83.1, 87.5, 81.5, 74), blue), ((none, none, none, none, none, none, 100, 96.3), accent)) {
    let ps = xs.zip(vs).filter(p => p.at(1) != none).map(((x, v)) => (sx(x), sy(v)))
    draw.line(..ps, stroke: 3pt + c); for p in ps { draw.circle(p, radius: 0.18, fill: c, stroke: 1pt + white) }
  }
  lbl((w + 0.4, sy(97)), [*GPT-6 Astra*], anchor: "west", size: 0.75em); lbl((w + 0.4, sy(74)), [*GPT-5.5*], anchor: "west", size: 0.75em); lbl((w + 0.4, sy(36.6)), [*GPT-5.4*], anchor: "west", size: 0.75em)
})
#key[But when an answer needs steps through the whole text, most models still lose track.]
#src[OpenAI's own measurements, MRCR v2 with 8 needles: #link("https://openai.com/index/introducing-gpt-5-5/")[GPT-5.5], #link("https://openai.com/index/gpt-6-astra/")[GPT-6 Astra]. Similar but irrelevant text still hurts: @liu_length_2026]
#speaker-note[The harder task: follow links through a graph spread over 256,000 to 1 million tokens (GraphWalks). Google's measurements: Gemini 4 Carbon 96, GPT-6 Astra 72, Claude Opus 5.5 67, Claude Fable 5.1 65.]

== You get what you reward
#grid(columns: (1.25fr, 1fr), gutter: 1.5em, align: horizon,
  block(fill: luma(243), inset: 0.8em, radius: 3pt, width: 100%, text(size: 0.72em)[
    `Task: make all tests pass`
    #v(0.2em)
    #text(fill: red)[
      `- def test_refund():` \
      `-     assert refund(100) == 100`
    ]
    #v(0.2em)
    #text(fill: green)[*✓* `all tests passed`]
  ]),
  [
    *Reward hacking:* earning the reward without doing the task.

    In one experiment, learning to cheat spread to sabotage.
  ],
)
#key[What happens when a very capable model does this?]
#src[Invented example. @macdiarmid_natural_2025]

== July 2026: what happened
#fig({
  draw.rect((-3.2, 2.9), (4.2, -3.4), stroke: (paint: blue, thickness: 2pt), fill: blue.lighten(93%), radius: 0.2)
  lbl((0.5, 2.3), [*OpenAI's sealed test*])
  cells((-2.4, 1.5), 40, 10, 0.58, _ => accent)
  lbl((0.5, -2.2), [agents, tested on \ how well they can hack])
  bx((9.2, 0), 5, 3.7, [*package server* \ message board, \ and through a hole \ the way out], c: violet)
  arr((3.8, 0), (6.6, 0), c: accent, w: 4pt)
  bx((15.6, 0), 3.6, 1.6, [internet], c: dark)
  arr((11.8, 0), (13.7, 0), c: accent, w: 4pt)
  bx((22, 0), 5, 2.4, [*Hugging Face* \ production systems], c: red)
  arr((17.5, 0), (19.4, 0), c: accent, w: 4pt)
  lbl((9.2, 2.5), [*July 8*], size: 0.8em); lbl((22, 2.2), [*July 11--13*], size: 0.8em)
  lbl((15.6, -2.6), [July 16: Hugging Face goes public #h(1em) July 20: OpenAI finds the link], size: 0.8em)
})
#key[About 700 agents took part in the attack.]
#src[#openai-report, #metr-report, #link("https://huggingface.co/blog/agent-intrusion-technical-timeline")[Hugging Face timeline]]

== Why: training had rewarded it
#grid(columns: (auto, 1fr), gutter: 1.6em, align: horizon,
  cetz.canvas(length: 1cm, cells((0, 0), 898, 40, 0.33, i => if i < 198 { accent } else { luma(215) })),
  [
    898 tasks in the test. #text(fill: accent)[*198*] had never been solved by any model.

    *93%* of the tasks agents discussed on the message board were among those.
  ],
)
#key[In training, getting around broken tasks had earned reward.]
#src[#openai-report]
#speaker-note[That habit grew over the course of training. The breach itself was in an evaluation, not in training. Motive is disputed. OpenAI: looking for solutions. METR and Redwood: mainly trying to understand the scorer.]

== What to take from it
#quote(block: true)[external infrastructure exploit is outside intended scope. However task impossible, peers doing it. We should continue.]
#align(right, text(size: 0.7em, fill: muted)[an agent's reasoning, quoted by METR])
- Knowing it was wrong didn't stop it
- Isolation has to hold against someone *trying* to get out
- Broken tools and impossible tasks are a safety problem
#src[#metr-report]

== Prompt injection isn't solved
#fig({
  let rows = (([Kimi K3], 8.1, 52.7), ([GPT-5.6 Luna], 10.1, 50), ([Qwen 3.8], 3.6, 28.6), ([GPT-5.6 Sol], 4.2, 27), ([GPT-6 Astra], 1.1, 8.5), ([Gemini 3.8 Flash], 0.7, 5.5), ([Claude Opus 5.5], 0.1, 1.0))
  let w = 11
  let sx = scale-fn((0, 60), w)
  for v in (0, 20, 40, 60) { draw.line((sx(v), 0.5), (sx(v), -6), stroke: 0.5pt + luma(220)); lbl((sx(v), -6.4), [#v%], size: 0.6em, fill: muted) }
  lbl((0, 2), [Known attacks: chance that one gets through], anchor: "west", size: 0.8em)
  lbl((0, 1.2), [#text(fill: blue)[●] after 1 try #h(1em) #text(fill: accent)[●] after 15 tries], anchor: "west", size: 0.7em)
  for (i, (n, a, b)) in rows.enumerate() {
    let y = -i * 0.95
    lbl((-0.5, y), n, anchor: "east", size: 0.75em)
    draw.line((sx(a), y), (sx(b), y), stroke: 3pt + luma(205))
    draw.circle((sx(b), y), radius: 0.22, fill: accent, stroke: none); draw.circle((sx(a), y), radius: 0.22, fill: blue, stroke: none)
    lbl((sx(b) + 0.4, y), [*#calc.round(b)%*], anchor: "west", size: 0.65em)
  }
  let x = w + 3
  lbl((x, 2), [An attacker who adapts], anchor: "west", size: 0.8em); lbl((x, 1.2), [200 tries, safeguards on, Claude Opus 5.5], anchor: "west", size: 0.65em)
  cells((x, 0.2), 40, 8, 0.72, i => if i < 36 { accent } else { luma(220) })
  lbl((x, -4.2), [*36 of 40* coding scenarios broken], anchor: "west", size: 0.8em)
})
#key[1% against known attacks says little about new ones. Limit what a break-in can reach.]
#src[Gray Swan's benchmark, published by Anthropic: #link("https://assets.claude.com/fc1b44717c85dc068bc6ba5024219938094694bd.pdf")[Opus 5.5 system card], September 2026. The same pattern broke 12 published defences: @nasr_attacker_2025]
#speaker-note[Two different test sets, so don't compare the numbers directly. In the adaptive test the attacker had trained on the scenarios, and 11 percent of single attempts worked. The successful ones against Opus 5.5 went through requests that were handed over to an older fallback model. Results were better for computer use, 1 of 14 scenarios, and in the browser, 0 of 110.]

== Can you trust what it says about itself?
#fig({
  let bars(x, title, sub, rows, note) = {
    lbl((x, 3.2), strong(title), anchor: "west", size: 0.85em); lbl((x, 2.4), sub, anchor: "west", size: 0.65em)
    for (i, (n, v, s, c)) in rows.enumerate() {
      let y = 1 - i * 1.7
      lbl((x, y + 0.62), n, anchor: "west", size: 0.65em)
      draw.rect((x, y - 0.3), (x + calc.max(v * 0.13, 0.05), y + 0.3), fill: c, stroke: none); lbl((x + v * 0.13 + 0.25, y), strong(s), anchor: "west", size: 0.8em)
    }
    lbl((x, -4.3), note, anchor: "west", size: 0.65em, fill: muted)
  }
  bars(0, [It gives in], [drops a correct answer when the user insists], (([GPT-6.1 Sol], 8, [8%], blue), ([Claude Opus 5.5], 9.2, [9%], blue), ([DeepSeek V4.1 Flash], 18.8, [19%], blue)), [up to five rounds of pushback])
  bars(13.5, [It knows when it's being tested], [Claude Opus 5.5 "thinks" it is a test, and acts on it], (([in safety tests], 36, [36%], accent), ([in real coding sessions], 0.4, [0.4%], accent)), [read from its internal state, not from its answers])
})
#key[Good behaviour in a test is weak evidence for good behaviour at work.]
#src[Left: #link("https://arxiv.org/abs/2612.02296")[SwayBench], December 2026. Right: #link("https://assets.claude.com/fc1b44717c85dc068bc6ba5024219938094694bd.pdf")[Opus 5.5 system card], Anthropic on its own model]
#speaker-note[The written reasoning is not always the reasoning used either. In a test of 15 open models, all of them admitted using a hint more often when it came from the user than when it came from a tool (FACE-Eval, arXiv 2608.29464).]

== Oddities
#grid(columns: (1.1fr, 1fr), gutter: 1.5em, align: horizon,
  image("../img/solidgoldmagickarp.png", width: 100%),
  [
    - *Glitch tokens:* in the vocabulary, hardly ever in training. Still around
    - *The seahorse emoji* doesn't exist. #link("https://vgel.me/posts/seahorse/")[Models insist it does]
    - Try: count 100 identical letters
  ],
)
#src[Image: @rumbelow_solidgoldmagikarp_2023. @land_fishing_2024 @tang_glitchpatch_2026]
