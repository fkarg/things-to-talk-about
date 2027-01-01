#import "../theme.typ": *

= Cyber defence: who gets an unfiltered model?
#sofar[AI agents can break into other people's systems, and in July 2026 they did.][What do the defenders have? (My own take on where this leaves Europe.)]

== July 2026: the defenders were locked out
#lead[Looking at the Hugging Face break-in again, this time from the defenders' side.]
#fig({
  lbl((-0.4, 2.2), [*Attacker*], anchor: "east", size: 0.9em)
  bx((2.6, 2.2), 5, 1.8, [OpenAI's agents], c: red)
  arr((5.3, 2.2), (18.2, 2.2), c: red, w: 4pt)
  lbl((11.8, 2.9), [safety filters switched off for the test], size: 0.8em)
  bx((21, 2.2), 5.4, 1.8, [*inside \ Hugging Face*], c: red, solid: true, size: 0.75em)
  lbl((-0.4, -1.6), [*Hugging Face*], anchor: "east", size: 0.9em)
  bx((2.6, -1.6), 5, 1.8, [attack logs \ to analyse], c: blue)
  arr((5.3, -1.6), (7.9, -1.6), c: blue, w: 4pt)
  bx((10.6, -1.6), 5, 1.8, [Claude Opus, Fable], c: dark)
  draw.line((13.2, -1.6), (15.4, -1.6), stroke: (paint: muted, thickness: 2pt, dash: "dashed"))
  lbl((18, -1.6), text(fill: red)[*× mostly refused*], size: 0.9em)
  arr((2.6, -2.6), (2.6, -4.6), (7.9, -4.6), c: green, w: 4pt)
  bx((10.6, -4.6), 5, 1.8, [GLM-5.2, on \ their own servers], c: green)
  arr((13.3, -4.6), (18.2, -4.6), c: green, w: 4pt)
  bx((21, -4.6), 5.4, 1.8, [*most of the attack decoded*], c: green, solid: true, size: 0.75em)
})
#key[The filter could not tell defenders from attackers.]
#src[A filter checks from outside, a refusal is trained into the weights. GLM-5.2: June 2026. Hugging Face doesn't name the exact Claude versions. Told by Hugging Face: @huggingface_disclosure_2026 @huggingface_timeline_2026]
#speaker-note[Hugging Face: "their safety guardrails treated reverse-engineering an exploit the same as launching one." They also say: "This is not an argument against safety measures on hosted models."]

== Who had a top hacking model, and when?
#lead[Some models can break into networks on their own. Claude Mythos 5 was only given to approved organisations.]
#fig(s: 84%, {
  let k = 2.6
  for (i, m) in ([June], [Jul], [Aug], [Sep], [Oct], [Nov], [Dec]).enumerate() {
    lbl((i * k + k / 2, 1.6), m, fill: muted)
    draw.line((i * k, 1.1), (i * k, -5.6), stroke: 0.5pt + luma(215))
  }
  let row(y, start, name, body, c) = {
    lbl((-0.4, y), name, anchor: "east", size: 0.8em)
    draw.rect((start * k, y - 0.7), (7 * k, y + 0.7), fill: c, stroke: none)
    lbl((start * k + 0.3, y), text(fill: white, body), anchor: "west", size: 0.7em)
  }
  row(0, 0.87, [*Approved US organisations*], [Claude Mythos 5], dark)
  draw.rect((0.3 * k, -0.7), (0.4 * k, 0.7), fill: dark, stroke: none); lbl((0.63 * k, 0), [off], size: 0.6em, fill: muted)
  row(-2.2, 3.33, [*EU cyber agency*], [Mythos 5, to test], blue)
  row(-4.4, 5.15, [*Anyone at all*], [Kimi K3.1 weights], red)
  lbl((0, -6.7), [Full takeover of a test network: *Kimi 3 of 10* tries, *Mythos 2 of 10*], anchor: "west", size: 0.75em)
})
#key[Eight weeks after the EU agency, anyone could download an equal.]
#src[All dates in 2026. Claude Mythos 5: June, "off": suspended by order of the US government. Test by the UK AI Security Institute @aisi_kimi_2026, which "cannot rule out modest differences". EU: @euronews_mythos_2026, and it already had an OpenAI cyber model. Kimi K3.1 Pro: released in October, weights in November @csa_kimi_2026.]
#speaker-note[The test networks had no active defenders, Mythos ran with its safeguards off, and Kimi refused nothing. The bar starts on June 26: it launched on June 9 and was shut down on June 12, see the next slide. ENISA had access to OpenAI's GPT-5.6-Cyber before Mythos 5.]

== Whose model defends Europe?
#lead[If a company in Europe wants such a model for its defence, where can it come from?]
#fig(s: 90%, {
  let col(x, who, model, good, bad, c) = {
    bx((x, 2.6), 7.6, 2, [#text(size: 1.2em)[*#who*] \ #model], c: c, solid: true, size: 0.8em)
    bx((x, -0.1), 7.6, 2.4, [*✓* #good], c: green, size: 0.75em)
    bx((x, -3.2), 7.6, 3, [*×* #bad], c: red, size: 0.66em)
  }
  col(0, [US], [Claude, GPT], [GPT-6.2 Astra solved 12/12 on UK AISI's hardest range], [can be switched off, like Fable 5 and Mythos 5 in June, by order of Washington], dark)
  col(8.6, [China], [Kimi, GLM], [strong, and runs on \ our own servers], [hidden behaviour \ can't be ruled out], dark)
  col(17.2, [Europe], [Mistral Large 4], [runs on our own servers, \ and we may modify it], [helps with defence, but refuses 97% of attack requests. Hacking version: partners only], blue)
})
#key[Neither Washington nor Beijing should decide whether we can defend ourselves.]
#src[GPT-6.2 Astra: Nov 2026, UK AISI "Zero Energy" test @aisi_zeroenergy_2026. Fable 5 and Mythos 5: June @anthropic_statement_2026. China: no planted backdoor is publicly known @manhattaninstitute_openweights_2026. Mistral Large 4: Oct 2026 @mistral_large4_2026]
#speaker-note[On 1 December 2026, UK AISI reported its "Zero Energy" range—a hardened corporate network with SSO, EDR, and no planted paths. GPT-6.2 Astra went 12/12 autonomously (median 15.4 h / \$168, fastest 5 h 18 m / ~\$50), up from 0/12 for GPT-5.6 Sol just months earlier. In July, Hugging Face had to use the Chinese model because the American ones refused. The June order covered foreign nationals; Anthropic couldn't tell who was one, so it switched the models off for everyone. Mistral Large 4: open weights since October 29, trained in Europe, ENISA is testing it. No independent cyber comparison with Kimi or Mythos found.]

== What defenders need: a sovereign model
#lead[All three have a catch. *Sovereign* means: nobody else can switch it off, change it or read along.]
#fig({
  bx((5.2, 1.6), 11, 1.5, [*Public service*], c: dark, solid: true, size: 0.9em)
  bx((5.2, -2.2), 11, 5.4, [ChatGPT, Claude, ... \ #v(0.2em) millions of anonymous users \ #v(0.5em) #text(size: 1.15em)[*filters stay on*]], c: dark, size: 0.85em)
  bx((18.6, 1.6), 13, 1.5, [*A company's own defence team*], c: blue, solid: true, size: 0.9em)
  bx((18.6, -2.2), 13, 5.4, [own hardware, own copy of the weights \ known staff, everything logged \ nobody else can switch it off \ #v(0.5em) #text(size: 1.15em)[*no filters, no refusals*]], c: blue, size: 0.85em)
})
#key[Attackers already run without refusals; defenders need the same capability under their own control.]
#src[Removing the trained-in refusals is called ablation or _abliteration_ @arditi_refusal_2024. Have the model "vetted and ready before an incident": Hugging Face @huggingface_disclosure_2026]
#speaker-note[Sovereign means: self-hosted, self-controlled, nobody else can switch it off, change it or read along. This is not a call to drop the filters on public services.]

== The obvious objections
#skippable
#lead[Four standard counterarguments, and why I think they do not settle the question.]
#text(size: 0.78em)[
#table(columns: (1fr, 1.35fr), row-gutter: 0.22em,
  [Objection], [Response],
  [Unfiltered models help attackers too], [Attackers already have them: Kimi K3.1 Pro refused none of the attack tasks it was given.],
  [So drop filters everywhere?], [No—public APIs keep their filters. This is about self-hosted models for dedicated defence teams.],
  [What if it leaks or gets misused?], [Handle it like any other offensive security tool: restricted access, audit logs, isolated network.],
  [Patching matters more], [True—and a model allowed to read exploits directly helps teams find what needs patching.],
)
]
#key[Keeping filters on public APIs and giving defenders an unfiltered local model are not contradictory.]
#src[Own argument. Kimi K3.1 Pro: October 2026 @aisi_kimi_2026]
