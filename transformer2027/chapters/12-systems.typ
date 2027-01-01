#import "../theme.typ": *

= Agent harnesses, tool calls, and search
#sofar[We now know how models are trained to follow instructions, reason and use tools, and how they are served fast and cheap.][How does a text-in, text-out model become an agent that edits files and searches documents?]

== The harness is a loop
#lead[Claude Code, Codex and others are programs around a model. Such a program is called a harness.]
#fig(s: 92%, {
  draw.rect((-3.2, 2), (19.2, -6.6), stroke: (paint: blue, dash: "dashed", thickness: 1.5pt), radius: 0.2)
  lbl((-2.9, 2.5), [*harness*], anchor: "west", size: 0.85em)
  bx((0, 0), 5, 1.8, [build the context], c: blue, size: 0.8em)
  bx((8, 0), 5, 1.8, [*model*], c: accent, solid: true, size: 0.9em)
  bx((16, 0), 5, 1.8, [tool call?], c: blue, size: 0.8em)
  bx((16, -4.6), 5, 1.8, [allowed?], c: blue, size: 0.8em)
  bx((8, -4.6), 5, 1.8, [run it], c: green, size: 0.8em)
  bx((0, -4.6), 5, 1.8, [add the result], c: blue, size: 0.8em)
  arr((2.6, 0), (5.4, 0)); arr((10.6, 0), (13.4, 0)); arr((16, -1), (16, -3.6)); arr((13.4, -4.6), (10.6, -4.6)); arr((5.4, -4.6), (2.6, -4.6)); arr((0, -3.6), (0, -1))
  arr((16, -5.6), (16, -6.2), (0, -6.2), (0, -5.6), c: muted); lbl((8, -5.95), [no], size: 0.65em, fill: muted)
  arr((18.6, 0), (21, 0), c: green); lbl((21.2, 0), [no: done], anchor: "west", size: 0.8em)
  lbl((16.4, -2.3), [yes], anchor: "west")
})
#key[The harness handles the loop, the permissions, and every tool call around the model.]
#src[Basic idea: @yao_react_2022. Eleven harnesses: @barbaste_harness_2026. ARC-AGI-3 harness effect: @arcprize_opus56_2026]
#speaker-note[On ARC-AGI-3 in December 2026, swapping only the harness—same weights—lifted Claude Opus 5.6 from 86.6% (~\$12K) to 100% (~\$7.6K), and GPT-6.3 Astra from 83.0% to 100%. On interactive tasks, harness engineering can matter as much as the weights.]

== A tool call is just text
#lead[How does a model that only writes text run a tool?]
#fig(s: 94%, {
  // Top lane: Model output stream
  lbl((0.0, 2.85), [*Model output stream* #text(fill: muted, size: 0.88em)[(emitted token by token)]], anchor: "west", size: 0.74em)

  // Prose token chips
  let prose = (("I'll", 1.45), ("look", 1.55), ("at", 1.05), ("the", 1.3), ("file.", 1.65))
  let px = 0.0
  for (tok, w) in prose {
    bx((px + w / 2, 1.55), w, 1.05, raw(tok), c: dark, size: 0.66em)
    px += w + 0.18
  }
  lbl((3.85, 0.74), [normal prose tokens], size: 0.58em, fill: muted)

  // Highlighted special + JSON chips
  bx((9.65, 1.55), 3.15, 1.05, raw("<tool_call>"), c: accent, solid: true, size: 0.62em)
  bx((14.85, 1.55), 6.8, 1.25, raw("{\"name\": \"read_file\",\n \"path\": \"main.typ\"}"), c: accent, size: 0.58em)
  bx((20.15, 1.55), 3.35, 1.05, raw("</tool_call>"), c: accent, solid: true, size: 0.62em)

  // Vertical dashed "model stops here" line
  draw.line((22.15, 2.5), (22.15, 0.55), stroke: (paint: red, thickness: 1.6pt, dash: "dashed"))
  lbl((22.15, 2.85), [*model stops here*], size: 0.66em, fill: red)

  // Bottom lane: Harness (drawn before handoff arrow so the arrow sits on top)
  draw.rect((0.0, -0.55), (22.0, -3.55), radius: 0.18, fill: blue.lighten(96%), stroke: (paint: blue, thickness: 1.3pt, dash: "dashed"))
  lbl((0.35, -0.88), [*Harness*], anchor: "west", size: 0.74em, fill: blue)

  // Handoff arrow from </tool_call> to Harness
  arr((20.15, 0.95), (20.15, 0.15), (3.25, 0.15), (3.25, -1.28), c: blue, w: 1.5pt)
  lbl((11.7, 0.38), [harness spots `</tool_call>` and intercepts], size: 0.62em, fill: blue)

  bx((3.25, -2.25), 5.6, 1.75, [*parse & check* \ `read_file("main.typ")`], c: blue, size: 0.6em)
  arr((6.15, -2.25), (7.05, -2.25), c: blue, w: 1.5pt)

  // Run read_file against a tiny file icon
  draw.rect((7.15, -1.38), (12.65, -3.12), radius: 0.1, fill: blue.lighten(86%), stroke: 1pt + blue)
  lbl((8.95, -1.98), [*run* `read_file`], size: 0.64em, fill: dark)
  lbl((8.95, -2.55), [read from disk], size: 0.58em, fill: muted)
  // Tiny file icon at x=11.05..11.95, y=-1.70..-2.80
  draw.line((11.05, -1.72), (11.68, -1.72), (11.95, -1.99), (11.95, -2.78), (11.05, -2.78), close: true, fill: white, stroke: 1pt + dark)
  draw.line((11.68, -1.72), (11.68, -1.99), (11.95, -1.99), stroke: 0.9pt + dark)
  draw.line((11.2, -2.15), (11.8, -2.15), stroke: 0.7pt + muted)
  draw.line((11.2, -2.36), (11.8, -2.36), stroke: 0.7pt + muted)
  draw.line((11.2, -2.57), (11.65, -2.57), stroke: 0.7pt + muted)

  arr((12.75, -2.25), (13.65, -2.25), c: green, w: 1.5pt)

  // Green <tool_response> chip block
  bx((17.7, -2.25), 7.9, 1.75, [#text(fill: green)[*`<tool_response>`*] \ `...contents of main.typ...` \ #text(fill: green)[*`</tool_response>`*]], c: green, size: 0.57em)

  // Return arrow back to context so model resumes
  arr((21.75, -2.25), (23.75, -2.25), (23.75, 0.95), c: green, w: 1.8pt)
  lbl((23.75, 1.55), [*model* \ *resumes*], size: 0.68em, fill: green)
  lbl((23.95, -0.55), [paste into \ context], anchor: "west", size: 0.58em, fill: green)
})
#key[Nothing happens until the harness runs it.]
#src[Format varies by model. @huggingface_tooluse_2026]
#speaker-note[Those `<tool_call>` and `</tool_call>` markers are usually single special tokens in the model's vocabulary—the same mechanism from chapter 1 that separates system, user, and assistant turns.]

== Forcing valid JSON
#lead[The harness can only run a call that has the right format.]
#fig({
  bx((4.5, 0.4), 9.5, 1.5, raw("{\"path\": "), c: dark, size: 1em)
  lbl((4.5, 1.8), [written so far])
  arr((9.5, 0.4), (11.6, 0.4))
  let rows = (("main", 46, false), ("\"", 31, true), ("the", 14, false), ("null", 9, false))
  lbl((15, 3.6), [what could come next])
  for (i, (s, p, ok)) in rows.enumerate() {
    let y = 2.3 - i * 1.35
    lbl((13.6, y), raw(s), anchor: "east", size: 0.9em, fill: if ok { dark } else { muted })
    draw.rect((14, y - 0.4), (14 + p * 0.13, y + 0.4), fill: if ok { green } else { luma(215) }, stroke: none)
    lbl((14 + p * 0.13 + 0.3, y), if ok { [*#sym.checkmark allowed*] } else { [#sym.times #if s == "null" [wrong type] else [missing quote]] }, anchor: "west", fill: if ok { dark } else { muted })
  }
})
#key[Blocking grammar-breaking tokens guarantees valid JSON, though the arguments themselves can still be wrong.]
#src[The tool expects a string here. Bar lengths invented. Called constrained decoding @dong_xgrammar_2024]
#speaker-note[Overly aggressive constrained decoding can degrade reasoning if it forces JSON before the model has worked out its answer—one reason models emit plain text or reasoning before the structured call. MCP is the other half: a shared protocol so a tool works with every harness.]

== Context is a budget: summarise old parts
#lead[A model can only take in a limited amount of text at once—its context window.]
#fig({
  let bar(y, title, parts) = {
    lbl((0, y + 1.25), title, anchor: "west", size: 0.85em)
    draw.rect((0, y - 0.7), (24, y + 0.7), stroke: 1.5pt + dark, fill: white)
    let x = 0
    for (w, s, c) in parts { bx((x + w / 2, y), w - 0.1, 1.3, s, c: c, solid: true, size: 0.62em); x += w }
  }
  bar(0, [*Nearly full*], ((2.6, [system], dark), (2.6, [tools], blue), (13.7, [old conversation and files], accent), (4.4, [recent], green)))
  bar(-3.8, [*After compaction*], ((2.6, [system], dark), (2.6, [tools], blue), (3, [summary], accent), (4.4, [recent], green)))
  lbl((18.3, -3.8), [free again], fill: muted, size: 0.75em)
})
#key[There is room again, but whatever the summary left out is gone.]
#src[Sizes schematic. @anthropic_context_2025]
#speaker-note[Compaction also throws away your cached prefix. Notes in files are another trick: they outlive the conversation.]

== Subagents: read a lot, bring back a little
#lead[Another way to save context: let a second agent do the reading.]
#fig({
  let bar(y, w, parts) = {
    draw.rect((0, y - 0.7), (24, y + 0.7), stroke: 1.5pt + dark, fill: white)
    let x = 0
    for (w, s, c) in parts { bx((x + w / 2, y), w - 0.1, 1.3, s, c: c, solid: true, size: 0.62em); x += w }
  }
  lbl((0, 1.25), [*Your agent's context*], anchor: "west", size: 0.85em)
  bar(0, 24, ((2.6, [system], dark), (2.6, [tools], blue), (5.4, [conversation], green), (2.6, [*answer*], violet)))
  lbl((12, -6.3), [*The subagent's own context,* thrown away afterwards], anchor: "center", size: 0.85em)
  bar(-4.9, 24, ((2.6, [system], dark), (2.6, [tools], blue), (2.6, [question], green), (13.4, [30 files], accent), (2.6, [*answer*], violet)))
  arr((9, -0.8), (9, -2), (6.6, -2), (6.6, -4.15), c: green, w: 2pt); arr((22.5, -4.1), (22.5, -2), (11.9, -2), (11.9, -0.8), c: violet, w: 2pt)
})
#key[Your main context stays small because only the subagent's final answer comes back.]
#src[Sizes schematic]
#speaker-note[The price: the subagent doesn't know what you know, and you don't see what it overlooked.]

== Search: rough and fast first, careful last
#lead[When your documents don't fit into the context, search first and pass on only the best matches.]
#fig({
  let stage(x, h1, h2, w, c, s, below) = {
    draw.line((x, h1), (x + w, h2), (x + w, -h2), (x, -h1), close: true, fill: c.lighten(75%), stroke: 1pt + c)
    draw.content((x + w / 2, 0), box(width: w * 1cm - 0.3cm, align(center, text(size: 0.75em, s))))
    lbl((x + w / 2, -4.1), below, size: 0.7em, fill: muted)
  }
  stage(0, 3.5, 2.5, 6.4, blue, [*keywords:* exact names \ #v(0.3em) *vectors:* similar meaning], [a million documents])
  stage(6.8, 2.5, 1.8, 5, dark, [*combine* \ both lists], [hundreds])
  stage(12.2, 1.8, 1, 5, green, [*rerank:* read each with the question], [dozens])
  stage(17.6, 1, 0.8, 4.4, accent, [*into the prompt*], [a handful])
})
#key[No single step can both read carefully and look at a million documents.]
#src[Numbers are typical orders of magnitude. Called retrieval-augmented generation (RAG). @lewis_retrievalaugmented_2020 @cormack_reciprocal_2009]

== Searching pages, images and video in one space
#lead[What are these vectors? Each file becomes a point, so that similar things lie close together. This even works across formats.]
#fig(s: 86%, {
  draw.rect((0, 4.6), (15, -4.6), stroke: 1pt + luma(200), fill: white)
  let pt(x, y, c, img, s, a) = {
    if img { draw.rect((x - 0.25, y - 0.25), (x + 0.25, y + 0.25), fill: c, stroke: none) } else { draw.circle((x, y), radius: 0.25, fill: c, stroke: none) }
    lbl((x + (if a == "west" { 0.45 } else { -0.45 }), y), s, anchor: a, size: 0.65em)
  }
  pt(3, 3, blue, true, [photo of a cat], "west"); pt(2.6, 2.1, blue, false, ["a sleeping cat"], "west"); pt(3.6, 1.2, blue, true, [cat video, 0:42], "west")
  pt(9, -1, accent, true, [scanned invoice], "west"); pt(9.6, -1.9, accent, false, ["what did we pay?"], "west")
  pt(2.2, -2.6, green, true, [sales chart], "west"); pt(3, -3.5, green, false, ["revenue by region"], "west")
  draw.rect((8.4, -0.4), (14.6, -2.5), radius: 0.3, stroke: (paint: accent, dash: "dashed", thickness: 1.5pt)); lbl((11.5, -3), [question and best match], size: 0.6em, fill: accent)
  draw.circle((20.2, 3), radius: 0.25, fill: dark, stroke: none); lbl((20.8, 3), [text], anchor: "west", size: 0.8em)
  draw.rect((19.95, 1.75), (20.45, 2.25), fill: dark, stroke: none); lbl((20.8, 2), [image or video], anchor: "west", size: 0.8em)
  lbl((16, -1.6), [Each file and each \ question becomes a point. \ Close together: probably \ relevant to each other.], anchor: "west", size: 0.8em)
})
#key[Search across formats, without turning everything into text first.]
#src[Schematic. @radford_learning_2021 @faysse_colpali_2024 @meng_vlm2vecv2_2025 @li_qwen3vlembedding_2026 @lovr_2025 @mveb_2026]
#speaker-note[Late interaction (ColBERT, ColPali) keeps one vector per piece instead of one per document, which finds details better at higher storage cost. Long-video benchmarks (MVEB, LoVR) show the same pattern: clip-level or late-interaction retrieval beats cramming an entire video into a single vector.]

== Coding agents search with grep
#lead[Do coding agents need vector search too?]
#block(
  width: 100%,
  fill: luma(245),
  stroke: 0.8pt + luma(212),
  radius: 4pt,
  inset: (x: 0.85em, y: 0.45em),
  below: 0.55em,
  text(size: 0.56em)[
    #text(fill: accent)[*0 of 11 coding agents use vector search:*]
    #text(fill: dark)[Claude Code · Codex · Gemini CLI · OpenCode · OpenHands · Aider \ Mistral Vibe · Mini-SWE-Agent · Hermes · Pi · OpenClaw]
  ],
)
#fig(s: 93%, {
  // Query pill
  bx((12.0, 2.75), 9.2, 0.92, [query: `handleAuthError`], c: dark, size: 0.72em)
  arr((9.6, 2.25), (5.6, 1.6), c: red.lighten(15%), w: 1.4pt)
  arr((14.4, 2.25), (18.4, 1.6), c: green, w: 1.4pt)

  // Left: Vector search (red/muted frame)
  draw.rect((0.0, 1.55), (11.2, -3.25), radius: 0.16, fill: red.lighten(95%), stroke: 1.4pt + red.lighten(25%))
  lbl((0.45, 1.12), [*Vector search*], anchor: "west", size: 0.76em, fill: red)
  lbl((10.75, 1.12), [similar meaning], anchor: "east", size: 0.62em, fill: muted)
  draw.line((0.35, 0.75), (10.85, 0.75), stroke: 0.7pt + red.lighten(65%))

  let vhits = (
    ("loginTimeout()", "0.84  fuzzy"),
    ("checkSession()", "0.81  fuzzy"),
    ("auth_config.md", "0.79  fuzzy"),
  )
  for (i, (name, score)) in vhits.enumerate() {
    let y = 0.18 - i * 0.92
    draw.rect((0.45, y + 0.34), (10.75, y - 0.34), radius: 0.08, fill: white, stroke: 0.7pt + luma(215))
    lbl((0.75, y), raw(name), anchor: "west", size: 0.66em, fill: muted)
    lbl((10.45, y), score, anchor: "east", size: 0.6em, fill: muted)
  }
  draw.rect((0.45, -2.35), (10.75, -3.02), radius: 0.08, fill: red.lighten(86%), stroke: 0.8pt + red.lighten(40%))
  lbl((5.6, -2.68), [× misses literal caller `retry.ts:42`], size: 0.66em, fill: red)

  // Right: grep handleAuthError (green frame)
  draw.rect((12.8, 1.55), (24.0, -3.25), radius: 0.16, fill: green.lighten(95%), stroke: 1.4pt + green)
  lbl((13.25, 1.12), [*`grep handleAuthError`*], anchor: "west", size: 0.72em, fill: green)
  lbl((23.55, 1.12), [exact match], anchor: "east", size: 0.62em, fill: green)
  draw.line((13.15, 0.75), (23.65, 0.75), stroke: 0.7pt + green.lighten(55%))

  let ghits = (
    ("api.ts:18", "handleAuthError(res)"),
    ("retry.ts:42", "handleAuthError(err)"),
    ("oauth.ts:91", "return handleAuthError(tok)"),
  )
  for (i, (loc, code)) in ghits.enumerate() {
    let y = 0.18 - i * 0.92
    draw.rect((13.25, y + 0.34), (23.55, y - 0.34), radius: 0.08, fill: white, stroke: 0.8pt + green.lighten(45%))
    lbl((13.55, y), text(fill: green)[*#raw(loc)*], anchor: "west", size: 0.64em)
    lbl((16.75, y), raw(code), anchor: "west", size: 0.6em, fill: dark)
  }

  // Bottom bar inside green frame: every caller + inspect -> refine loop
  lbl((13.35, -2.68), [✓ all callers found], anchor: "west", size: 0.64em, fill: green)
  bx((19.35, -2.68), 1.9, 0.62, [inspect], c: green, size: 0.58em)
  arr((20.4, -2.55), (21.55, -2.55), c: green, w: 1.2pt)
  bx((22.6, -2.68), 1.9, 0.62, [refine], c: green, size: 0.58em)
  arr((21.55, -2.81), (20.4, -2.81), c: green, w: 1.2pt)
})
#key[When you need every caller of `handleAuthError`, exact string search beats vector similarity.]
#src[As of July 2026. @barbaste_harness_2026]
#speaker-note[An agent can grep for `handleAuthError`, inspect the matches, and refine its next search in a loop. Vectors earn their keep on messy prose, images, and cross-language documents where exact names don't exist. OpenClaw uses vectors for chat memory rather than code, and Aider builds a repository map.]
