#import "../theme.typ": *

#let red = rgb("#c0392b")
#let hf-post = link("https://huggingface.co/blog/security-incident-july-2026")[Hugging Face]
#let hf-timeline = link("https://huggingface.co/blog/agent-intrusion-technical-timeline")[technical timeline]
#let aisi-post = link("https://www.aisi.gov.uk/blog/kimi-k3-1-pro-performs-comparably-to-claude-mythos-5-on-our-new-cyber-ranges")[UK AI Security Institute]

= Who gets to defend themselves?

== Back to July: who was locked out?
#fig({
  lbl((-0.4, 2.2), [*Attacker*], anchor: "east", size: 0.9em)
  bx((2.6, 2.2), 5, 1.8, [OpenAI's agents], c: red)
  arr((5.3, 2.2), (18.2, 2.2), c: red, w: 4pt)
  lbl((11.8, 2.9), [no usage policy], size: 0.8em)
  bx((21, 2.2), 5.4, 1.8, [*inside*], c: red, solid: true, size: 0.9em)
  lbl((-0.4, -1.6), [*Hugging Face*], anchor: "east", size: 0.9em)
  bx((2.6, -1.6), 5, 1.8, [attack logs \ to analyse], c: blue)
  arr((5.3, -1.6), (7.9, -1.6), c: blue, w: 4pt)
  bx((10.6, -1.6), 5, 1.8, [Claude Opus, Fable], c: dark)
  draw.line((13.2, -1.6), (15.4, -1.6), stroke: (paint: muted, thickness: 2pt, dash: "dashed"))
  lbl((17.2, -1.6), text(fill: red)[*× refused*], size: 0.9em)
  arr((2.6, -2.6), (2.6, -4.6), (7.9, -4.6), c: green, w: 4pt)
  bx((10.6, -4.6), 5, 1.8, [GLM-5.2, on \ their own servers], c: green)
  arr((13.3, -4.6), (18.2, -4.6), c: green, w: 4pt)
  bx((21, -4.6), 5.4, 1.8, [*attack decoded*], c: green, solid: true, size: 0.9em)
})
#key[The filter could not tell the victim from the attacker.]
#src[#hf-post, #hf-timeline]
#speaker-note[Hugging Face: "their safety guardrails treated reverse-engineering an exploit the same as launching one." They also say: "This is not an argument against safety measures on hosted models."]

== Who had it, and when?
#fig({
  let k = 2.6
  for (i, m) in ([Jun 2026], [Jul], [Aug], [Sep], [Oct], [Nov], [Dec]).enumerate() {
    lbl((i * k + k / 2, 1.6), m, fill: muted)
    draw.line((i * k, 1.1), (i * k, -5.6), stroke: 0.5pt + luma(215))
  }
  let row(y, start, name, body, c) = {
    lbl((-0.4, y), name, anchor: "east", size: 0.8em)
    draw.rect((start * k, y - 0.7), (7 * k, y + 0.7), fill: c, stroke: none)
    lbl((start * k + 0.3, y), text(fill: white, body), anchor: "west", size: 0.7em)
  }
  row(0, 0.87, [*Partners Anthropic selected*], [Claude Mythos 5], dark)
  row(-2.2, 3.33, [*EU cyber agency*], [Mythos 5, to test], blue)
  row(-4.4, 5.15, [*Anyone at all*], [Kimi K3.1 Pro], red)
})
#key[Two months between Europe's defenders and everybody else.]
#src[Both models did about equally well in simulated network attacks (3 vs 2 of 10 runs on one), and Kimi refused nothing: #aisi-post. EU: #link("https://www.euronews.com/2026/09/10/the-eu-got-access-to-anthropics-most-powerful-model-three-months-later")[Euronews], and it already had an OpenAI cyber model. Kimi weights: #link("https://labs.cloudsecurityalliance.org/research/csa-research-note-open-weight-cyber-parity-kimi-k31-20261210/")[CSA].]
#speaker-note[The simulated networks had no active defenders. The bar starts on June 26: it launched on June 9 and was shut down on June 12, see the next slide. ENISA had access to OpenAI's GPT-5.6-Cyber before Mythos 5.]

== Whose model defends Europe?
#fig({
  let col(x, who, model, good, bad, c) = {
    bx((x, 2.6), 7.6, 2, [#text(size: 1.2em)[*#who*] \ #model], c: c, solid: true, size: 0.8em)
    bx((x, -0.1), 7.6, 2.4, [*✓* #good], c: green, size: 0.75em)
    bx((x, -3.2), 7.6, 3, [*×* #bad], c: red, size: 0.75em)
  }
  col(0, [US], [Claude, GPT], [the best there is], [can be switched off: \ June 12, 2026, for everyone, \ by order of Washington], dark)
  col(8.6, [China], [Kimi, GLM], [strong, and runs on \ our own servers], [nobody can check \ what it was trained to do], dark)
  col(17.2, [Europe], [Mistral Large 4], [runs on our own servers, \ and we may modify it], [refuses attack work; \ version for hacking tests: \ selected partners only], blue)
})
#key[Neither Washington nor Beijing should decide whether we can defend ourselves.]
#src[US: controls lifted June 30, #link("https://www.marketscale.com/industries/software-and-technology/us-lifts-export-controls-on-anthropics-claude-fable-5-and-mythos-5-ending-19-day-shutdown")[MarketScale]. China: no planted backdoor is publicly known, but none can be ruled out, #link("https://manhattan.institute/article/an-american-answer-to-chinas-open-si-models-a-safe-harbor-for-open-weights")[Manhattan Institute]. Europe: #link("https://mistral.ai/news/mistral-large-4-oss/")[Mistral], which says the model does accept defensive work]
#speaker-note[In July, Hugging Face had to use the Chinese model, because the American ones refused. The June order covered foreign nationals. Anthropic couldn't tell who was one, so it switched the models off for everyone. Mistral Large 4: open weights since October 29, trained in Europe, ENISA is testing it. No independent cyber comparison with Kimi or Mythos found.]

== What defenders need
#fig({
  bx((5.2, 1.6), 11, 1.5, [*Public service*], c: dark, solid: true, size: 0.9em)
  bx((5.2, -2.2), 11, 5.4, [ChatGPT, Claude, ... \ #v(0.2em) millions of anonymous users \ #v(0.5em) #text(size: 1.15em)[*filters stay on*]], c: dark, size: 0.85em)
  bx((18.6, 1.6), 13, 1.5, [*A company's own defence team*], c: blue, solid: true, size: 0.9em)
  bx((18.6, -2.2), 13, 5.4, [own hardware, own copy of the weights \ #v(0.2em) known staff, everything logged \ #v(0.5em) #text(size: 1.15em)[*no filters, refusals removed*]], c: blue, size: 0.85em)
})
#key[Attackers already work without refusals. Defenders must be able to as well, under their own control.]
#src[Removing refusals from the weights is called _ablation_ (#link("https://arxiv.org/abs/2406.11717")[Arditi et al.]). Have the model "vetted and ready before an incident": #hf-post]
#speaker-note[Sovereign means: self-hosted, self-controlled, nobody else can switch it off, change it or read along. This is not a call to drop the filters on public services.]

== The obvious objections
#skippable
#text(size: 0.9em)[
#table(columns: (1fr, 1.25fr), row-gutter: 0.3em,
  [Objection], [Answer],
  [It helps attackers too], [They already have it: Kimi K3.1 Pro refused none of the attack tasks it was given],
  [So drop the filters everywhere?], [No. Public services keep them. This is about what a company runs for itself],
  [What if it leaks or gets misused?], [Treat it like other attack tools: limited access, logs, separate network],
  [Patching matters more], [Also true, and a model that may read exploits helps to find what to patch],
)
#src[Own argument. Kimi: #aisi-post]
]
