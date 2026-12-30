#import "../theme.typ": *

= Running a model: size and speed
#sofar[The design is leaner now: fewer weights per token and a smaller KV cache.][You have downloaded such a model. Does it fit, and how fast does it run?]

== First, everything has to fit into memory
#lead[What happens when you actually run such a model? First question: does it fit?]
#fig({
  let k = 0.36
  lbl((0, 1.9), [A PC with *64 GB* of RAM running Qwen4-35B:], anchor: "west", size: 0.9em)
  let x = 0
  for (gb, t, c) in ((22, [*22 GB* \ weights], blue), (13, [*13 GB* \ lookup table], violet), (2, [], accent), (27, [free], none)) {
    draw.rect((x * k, -1.2), ((x + gb) * k, 1.2), fill: if c == none { white } else { c }, stroke: if c == none { 1.5pt + muted } else { 1pt + white })
    if t != [] { lbl(((x + gb / 2) * k, 0), text(fill: if c == none { muted } else { white }, t), size: 0.8em) }
    x += gb
  }
  arr((36 * k, -2.2), (36 * k, -1.3)); lbl((36 * k, -2.7), [*2 GB:* KV cache for 100,000 tokens], size: 0.75em)
})
#key[All 35 billion weights count, even though only 3 billion work on any one token.]
#src[Qwen4-35B-A3B (December 2026), about 5 bits per weight, calculated. Lookup table: assumes the same number of bits.]

== Then, only the weights in use set the speed
#lead[Second question: how fast is it?]
#fig({
  cells((0, 3.2), 35, 7, 0.95, i => if i < 3 { accent } else { blue.lighten(70%) })
  lbl((3.3, 3.8), [35 billion weights], size: 0.8em)
  lbl((3.3, -2.2), [#text(fill: accent)[■] read for this token: *3 billion*], size: 0.75em)
  draw.translate((14.5, 1.9))
  lbl((-4.4, 1.5), [Limit if memory delivers 100 GB/s:], anchor: "west", size: 0.8em)
  hbars((([all 35B read], 4.6, [5 tokens/s], luma(170)), ([only 3B read], 53.3, [53 tokens/s], accent)), 53.3, 7, h: 1.2, gap: 0.8)
})
#key[Total weights decide whether it fits. Active weights decide how fast it runs.]
#src[Same PC and model. 100 GB/s is typical for two channels of fast DDR5. Bandwidth divided by the bytes read per token, so real speeds are lower.]
#speaker-note[Other setups, same reasoning. GPU plus RAM with the experts on the CPU: limited by RAM bandwidth. Mac or DGX Spark: lots of memory, moderate bandwidth. Several GPUs: limited by the links between them. Engines: llama.cpp for local use on almost any hardware, vLLM and SGLang for many users.]

== Quantization: fewer bits per weight
#lead[The simplest way to make a model both smaller and faster: store every weight less precisely.]
#fig({
  for (i, (bits, gb, spd)) in ((16, 54, [1.9]), (8, 27, [3.7]), (4, 13.5, [7.4])).enumerate() {
    let y = -i * 2.4
    lbl((0, y), [*#bits bits*], anchor: "west", size: 0.9em)
    cells((3.2, y + 0.2), 16, 16, 0.42, j => if j < bits { blue } else { luma(232) })
    draw.rect((11, y - 0.5), (11 + gb * 0.13, y + 0.5), fill: accent, stroke: none, radius: (east: 0.12))
    lbl((11 + gb * 0.13 + 0.3, y), [*#gb GB*], anchor: "west", size: 0.85em)
    lbl((24.5, y), [*#spd*], anchor: "east", size: 0.85em)
  }
  lbl((3.2, 1.7), [one weight], anchor: "west", fill: muted)
  lbl((11, 1.7), [the whole model], anchor: "west", fill: muted)
  lbl((25.3, 1.7), [tokens/s at \ 100 GB/s, at most], anchor: "east", fill: muted, size: 0.62em)
})
#key[Half the bits: half the memory, and up to twice the speed.]
#src[Qwen3.8-27B (August 2026), a dense model: every weight is read for every token. Real "4-bit" files are nearer 5 bits per weight. @frantar_gptq_2022 @lin_awq_2023]

== How 4 bits can be enough: a shared scale
#lead[Four bits can only tell 16 values apart. How can that be enough for a weight?]
#fig({
  let real = ([0.031], [−0.012], [0.047], [0.004]); let st = (4, -1.5, 6, 0.5); let back = ([0.0313], [−0.0117], [0.0470], [0.0039])
  let x(i) = 7.6 + i * 3.1
  for (y, t) in ((3, [*real weight*]), (1.5, [*stored,* 4 bits each]), (0, [*stored × scale*])) { lbl((5.6, y), t, anchor: "east", size: 0.8em) }
  for i in range(4) {
    bx((x(i), 3), 2.8, 1.1, real.at(i), c: luma(140), size: 0.75em)
    bx((x(i), 1.5), 2.8, 1.1, strong([#st.at(i)]), c: blue, solid: true, size: 0.8em)
    bx((x(i), 0), 2.8, 1.1, back.at(i), c: green, size: 0.75em)
  }
  bx((x(4) + 0.7, 1.5), 3.8, 1.1, [scale 0.00783], c: accent, solid: true, size: 0.72em)
  let u = 1.7; let c = 12.2
  lbl((c, -2), [the only values that 4 bits can store (+0 and −0 are the same):], size: 0.7em)
  draw.line((c - 6.5 * u, -3), (c + 6.5 * u, -3), stroke: 1pt + muted)
  for v in (0, 0.5, 1, 1.5, 2, 3, 4, 6) { for sg in (1, -1) {
    let hit = sg * v in st
    draw.circle((c + sg * v * u, -3), radius: if hit { 0.24 } else { 0.15 }, fill: if hit { blue } else { luma(185) }, stroke: none); lbl((c + sg * v * u, -3.6), [#(sg * v)], size: 0.55em)
  } }
})
#key[Store a rough value per weight, and one precise multiplier for the whole group.]
#src[Invented weights, real number format: FP4, a floating-point number with 4 bits. @nvidia_pretraining_2025]

== Why the groups are small: one large weight ruins the rest
#lead[A shared scale has a weakness: it has to fit the largest weight in the group.]
#fig({
  let x(i) = 7.6 + i * 3.1
  lbl((5.6, 3), [*real weight*], anchor: "east", size: 0.8em); lbl((5.6, 1.5), [*read back*], anchor: "east", size: 0.8em)
  for (i, (a, b)) in (([0.031], [0.039]), ([−0.012], [0]), ([0.047], [0.039]), ([0.004], [0]), ([*0.47*], [*0.47*])).enumerate() {
    bx((x(i), 3), 2.8, 1.1, a, c: if i == 4 { accent } else { luma(140) }, solid: i == 4, size: 0.75em)
    bx((x(i), 1.5), 2.8, 1.1, b, c: if i == 4 { accent } else { luma(140) }, size: 0.75em)
  }
  lbl((22.2, 2.25), [scale is now \ 10x coarser], anchor: "west", size: 0.7em)
  let s = 0.5
  let row(y, name, n, bits) = {
    lbl((5.6, y), name, anchor: "east", size: 0.8em)
    for i in range(n) { draw.rect((6.2 + i * s, y - 0.35), (6.2 + i * s + s * 0.86, y + 0.35), fill: blue, stroke: none) }
    draw.rect((6.2 + n * s + 0.1, y - 0.35), (6.2 + n * s + 0.1 + 2 * s, y + 0.35), fill: accent, stroke: none)
    lbl((6.2 + n * s + 1.5, y), bits, anchor: "west", size: 0.7em)
  }
  row(-0.9, [*NVFP4*], 16, [16 weights share a scale: 4.5 bits each]); row(-2.2, [*MXFP4*], 32, [4.25 bits])
})
#key[Small groups contain the damage. The extra scales cost a quarter to half a bit per weight.]
#src[Same invented weights plus one large one. Blue: 4-bit weight, orange: 8-bit scale. The two common formats: NVFP4 by NVIDIA, and the open standard MXFP4 (MX: microscaling). @nvidia_pretraining_2025 @rouhani_microscaling_2023]
#speaker-note[NVFP4 is NVIDIA's format, its scale is a small floating point number. MXFP4 is an open standard, also used by AMD, its scale can only be a power of two. Quality still drops a little: Reflection reports 0.45 points on average for Beam (October 2026), with only the experts in FP4.]

== A 4-bit file doesn't mean 4-bit arithmetic
#lead[So far this was about storing weights. What happens when they are used?]
#fig({
  let cols = ((10.3, [stored]), (15.3, [multiplied]), (20.3, [added up]))
  for (x, t) in cols { lbl((x, 1.4), strong(t), size: 0.85em) }
  let c(b) = if b == 4 { accent } else if b == 8 { violet } else if b == 16 { blue } else { luma(120) }
  for (i, (a, b, vs)) in (
    ([*AWQ, GPTQ files*], [any GPU], (4, 16, 32)), ([*llama.cpp Q4*], [on the CPU], (4, 8, 32)),
    ([*NVFP4*], [on an H100], (4, 16, 32)), ([*NVFP4*], [on a B200 or B300], (4, 4, 32)),
  ).enumerate() {
    let y = -i * 1.65
    lbl((7.6, y + 0.25), a, anchor: "east", size: 0.8em); lbl((7.6, y - 0.4), b, anchor: "east", size: 0.65em, fill: muted)
    for (j, v) in vs.enumerate() { bx((cols.at(j).at(0), y), 3.4, 1.2, [*#v bits*], c: c(v), solid: true, size: 0.8em); if j < 2 { arr((cols.at(j).at(0) + 1.8, y), (cols.at(j + 1).at(0) - 1.8, y)) } }
  }
})
#key[Fewer stored bits always save bandwidth. They save compute only if the chip can multiply them.]
#src[Read from the vLLM and llama.cpp source code (December 2026) and a study by NVIDIA @gschwind_admission_2026. AWQ (activation-aware weight quantization) and GPTQ are two common ways to make 4-bit files. vLLM and llama.cpp are programs that run models, on servers and at home.]
#speaker-note[When the chip can't multiply 4-bit numbers, the kernel widens the weights right before the multiplication. They stay packed in memory. On AMD, the MI355X multiplies MXFP4 natively. Native also needs the other factor, the activations, in 4 bits (called W4A4). Weights in 4 and activations in 16 bits is called W4A16.]

== What multiplying in 4 bits brings
#lead[The B200 and B300 can multiply 4-bit numbers directly. How much faster is that?]
#fig({
  let (w, h) = (17, 5.8)
  let sy(v) = (v - 1) / 1.2 * h
  for v in (1, 1.5, 2) { draw.line((0, sy(v)), (w, sy(v)), stroke: if v == 1 { 1.5pt + dark } else { 0.5pt + luma(220) }); lbl((-0.2, sy(v)), [#v;x], anchor: "east", size: 0.65em, fill: muted) }
  for (i, (t, a, b)) in (([1], 1.25, 1.35), ([8--16], 1.32, 1.45), ([128--256], 1.43, 1.85), ([512+], 1.35, 2.06)).enumerate() {
    let x = 0.9 + i * 4.1
    draw.rect((x, sy(1)), (x + 1.4, sy(a)), fill: luma(170), stroke: none); draw.rect((x + 1.5, sy(1)), (x + 2.9, sy(b)), fill: accent, stroke: none)
    lbl((x + 0.7, sy(a) + 0.35), [#a;x], size: 0.65em); lbl((x + 2.2, sy(b) + 0.35), [*#b;x*], size: 0.65em); lbl((x + 1.45, -0.5), t, size: 0.7em)
  }
  lbl((w / 2, -1.2), [requests at the same time], size: 0.7em)
  lbl((0, h + 0.8), [throughput, compared with widening the same 4-bit weights to 16 bits], anchor: "west", size: 0.75em)
  lbl((w + 0.6, 4.2), [#text(fill: accent)[■] long prompts \ (8,000 tokens)], anchor: "west", size: 0.7em); lbl((w + 0.6, 2.4), [#text(fill: luma(150))[■] short prompts \ (1,000 tokens)], anchor: "west", size: 0.7em)
})
#key[Pays off most where compute is the limit: long prompts, many at once.]
#src[Median over 3 to 4 models on B300, measured by NVIDIA in December 2026 @gschwind_admission_2026, table 2]
#speaker-note[On paper a B300 does 13,500 trillion FP4 operations per second against 4,500 in FP8. The gain in practice is smaller, since softmax, memory and everything in higher precision don't speed up.]

== Even a "4-bit" model still does a lot in 8 and 16 bits
#lead[Four bits everywhere would hurt the answers. So makers keep some parts more precise, for example:]
#fig({
  let rows = (
    ([Experts], 4, [94% of all weights]), ([Attention matrices], 8, []), ([Query × key, and × value], 8, []), ([KV cache], 8, []),
    ([Embedding table], 16, []), ([Router: which experts?], 32, []),
  )
  let c(b) = if b == 4 { accent } else if b == 8 { violet } else if b == 16 { blue } else { luma(120) }
  for (i, (n, b, note)) in rows.enumerate() {
    let y = -i * 1.2
    lbl((8.6, y), n, anchor: "east", size: 0.82em)
    draw.rect((9, y - 0.42), (9 + b * 0.36, y + 0.42), fill: c(b), stroke: none)
    lbl((9 + b * 0.36 + 0.3, y), [*#b bits* #std.h(0.6em) #note], anchor: "west", size: 0.78em)
  }
})
#key[The experts are most of the file. The sensitive parts around them keep more precision.]
#src[Nemotron 3.5 Super in NVFP4 (October 2026): 4.8 bits per weight on average. @nvidia_nemotron35_2026, table 12, share calculated from the published files]
#speaker-note[Other NVFP4 releases follow the same pattern: experts in 4 bits, KV cache in 8, output layer in 8 or 16. The share is of stored weights, not of compute: only a few experts run per token, so the 8 and 16-bit parts are a larger share of the work. A 4-bit KV cache exists, but is usually widened before the multiplication.]

== What do fewer bits cost in quality?
#lead[With these precautions, how much worse does a model get? The same model on 22 tests, compared with its 16-bit version.]
#fig({
  let sx(v) = (v + 3) * 3.3
  let rows = (
    ([*8 bits*], blue, (1.9, 0.4, -0.2, -0.3, -0.2, -1.4, -1.2, 0, -0.2, 0.3, 1.1, 0, -0.3, -0.9, -0.9, -1.1, 0.7, 0.7, -0.1, 1.2, 0.1, 1.1), 0.03, [+0.03]),
    ([*4 bits*], accent, (2.1, -0.4, -0.5, -0.6, -0.8, -0.9, -1.7, 0, 0, -0.2, -0.9, -1.2, -1.3, -2.3, 0.6, 0.5, -0.3, -0.7, -1.2, 0.5, -0.3, -0.4), -0.45, [−0.45]),
  )
  for v in (-3, -2, -1, 0, 1, 2, 3) { draw.line((sx(v), 1.9), (sx(v), -4.3), stroke: if v == 0 { 1.5pt + dark } else { 0.5pt + luma(220) }); lbl((sx(v), -4.75), if v > 0 [+#v] else if v == 0 [as before] else [−#calc.abs(v)], size: 0.65em, fill: muted) }
  lbl((sx(0), -5.4), [points out of 100], size: 0.7em); lbl((sx(-3), 2.4), [#sym.arrow.l worse], anchor: "west", size: 0.7em); lbl((sx(3), 2.4), [better #sym.arrow.r], anchor: "east", size: 0.7em)
  for (r, (n, c, vs, m, t)) in rows.enumerate() {
    let y = 0.1 - r * 2.9
    lbl((-0.4, y), n, anchor: "east", size: 0.85em)
    let seen = (:)
    for v in vs { let k = str(calc.round(v * 5)); let i = seen.at(k, default: 0); seen.insert(k, i + 1); draw.circle((sx(v), y - 0.6 + i * 0.44), radius: 0.19, fill: c, stroke: 0.7pt + white) }
    lbl((20.4, y), [average *#t*], anchor: "west", size: 0.8em)
  }
})
#key[With 4 bits, half a point on average. The worst test lost 2.3 points.]
#src[Each dot is one test. Repeating a test can shift its score by 1 to 2 points, so single dots say little. Beam (October 2026), 4 bits only for the experts, measured by its maker Reflection @reflection_beam_2026, figure 36]
#speaker-note[The dots above zero are chance, not improvement. The 8-bit version used an 8-bit KV cache, the 4-bit version a 16-bit one.]
