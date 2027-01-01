#import "../theme.typ": *

= Quantization: fitting and accelerating models
#act("Act II · Making it fast and cheap")
#sofar[The design is leaner now: fewer weights per token and a smaller KV cache.][You have downloaded a model like that. Does it fit in memory, and how fast does it run?]

== First, everything has to fit into memory
#lead[Before a model can generate a single token, its weights and tables have to fit in memory.]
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
#lead[Once it fits, generation speed depends on how many weights have to be read per token.]
#fig({
  cells((0, 3.2), 35, 7, 0.95, i => if i < 3 { accent } else { blue.lighten(70%) })
  lbl((3.3, 3.8), [35 billion weights], size: 0.8em)
  lbl((3.3, -2.2), [#text(fill: accent)[■] read for this token: *3 billion*], size: 0.75em)
  draw.translate((14.5, 1.9))
  lbl((-4.4, 1.5), [Limit if memory delivers 100 GB/s:], anchor: "west", size: 0.8em)
  hbars((([all 35B read], 4.6, [5 tokens/s], luma(170)), ([only 3B read], 53.3, [53 tokens/s], accent)), 53.3, 7, h: 1.2, gap: 0.8)
})
#key[Total weights determine whether the model fits; active weights determine how fast it runs.]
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
#key[Keeping groups small limits the rounding loss, at a cost of 0.25 to 0.5 extra bits per weight.]
#src[Same invented weights plus one large one. Blue: 4-bit weight, orange: 8-bit scale. The two common formats: NVFP4 by NVIDIA, and the open standard MXFP4 (MX: microscaling). @nvidia_pretraining_2025 @rouhani_microscaling_2023]
#speaker-note[NVFP4 is NVIDIA's format: every 16 FP4 weights share an 8-bit floating-point scale (FP8 E4M3), plus one FP32 scale for the whole tensor so values stay inside FP8's range. MXFP4 is an open microscaling standard (also supported by AMD): every 32 FP4 weights share an 8-bit power-of-two exponent scale (E8M0, with no mantissa bits). Quality still drops a little: Reflection reports 0.45 points on average for Beam (October 2026) with only the experts in FP4.]

== NVFP4: the range of 8 bits, for 4.5 bits per weight
#skippable
#lead[How close does 4-bit storage with shared scales get to 8-bit floating point (FP8)? Range and precision behave very differently.]
#fig(s: 92%, {
  let cx = (7.0, 12.2)
  lbl((cx.at(0), 1.85), [*bits per weight*], size: 0.72em)
  lbl((cx.at(1), 2.1), [*range*], size: 0.72em); lbl((cx.at(1), 1.3), [across groups \ (12 within a group)], size: 0.58em, fill: muted)
  lbl((16.2, 2.1), [*precision*], anchor: "west", size: 0.72em); lbl((16.2, 1.45), [typical rounding error (lower is better)], anchor: "west", size: 0.6em, fill: muted)
  for (i, (n, sub, b, r, e, c)) in (
    ([FP8], [], [8], [230,000], 2.65, blue),
    ([NVFP4], [16 weights share a scale], [4.5], [2,800,000], 8.6, accent),
    ([MXFP4], [32 weights share a scale], [4.25], [$approx 10^(77)$], 11.2, accent.lighten(35%)),
    ([FP4], [a whole row shares a scale], [4], [12], 11.6, luma(165)),
  ).enumerate() {
    let y = -i * 1.5
    lbl((4.6, y + (if sub == [] { 0 } else { 0.25 })), strong(n), anchor: "east", size: 0.85em); lbl((4.6, y - 0.4), sub, anchor: "east", size: 0.6em, fill: muted)
    lbl((cx.at(0), y), b, size: 0.85em); lbl((cx.at(1), y), r, size: 0.85em)
    draw.rect((16.2, y - 0.42), (16.2 + e * 0.6, y + 0.42), fill: c, stroke: none); lbl((16.2 + e * 0.6 + 0.25, y), [*#calc.round(e, digits: 1)%*], anchor: "west", size: 0.75em)
  }
  draw.line((16.2, 0.7), (16.2, -5.2), stroke: 1pt + muted)
})
#key[Shared scales restore the range across groups, while each group of 16 or 32 weights still spans only 12x.]
#src[Range of NVFP4: across groups. Within one group it stays at 12. Precision: own measurement on 12 expert matrices of Nemotron 3.5 Super (October 2026), as published in 16 bits @nvidia_nemotron35_2026. Formats: @nvidia_pretraining_2025 @rouhani_microscaling_2023]
#speaker-note[Range: FP8 (E4M3) runs from 2^-9 to 448. NVFP4 pairs each block of 16 FP4 weights with an FP8 E4M3 scale (smallest value 0.5 times smallest scale 2^-9, up to 6 times 448) plus one FP32 scale for the whole tensor. MXFP4 pairs each block of 32 FP4 weights with an E8M0 power-of-two scale from 2^-127 to 2^127. Error: root mean square of the rounding error relative to the weights, measured over 64 rows per matrix using the best scale per group (FP8 with one scale per row). In downstream quality, NVFP4 often comes close to FP8; the next slides show how.]

== Multiply in 4 bits, add up in 32
#lead[During matrix multiplication, each weight is multiplied by an input and thousands of products are summed into a single output number.]
#fig(s: 84%, {
  let x(i) = 6.6 + i * 2.7
  let far = 20.6
  let row(y, name, sub, vs, last, c, solid: false) = {
    lbl((4.9, y + 0.22), strong(name), anchor: "east", size: 0.78em); lbl((4.9, y - 0.42), sub, anchor: "east", size: 0.62em, fill: muted)
    for (i, v) in vs.enumerate() { bx((x(i), y), 2.3, 1.05, v, c: c, solid: solid, size: 0.78em) }
    lbl((17.1, y), [...], size: 0.9em, fill: muted)
    bx((far, y), 4, 1.05, last, c: c, solid: solid, size: 0.72em)
  }
  lbl((far, 1.2), [largest possible value \ (sum: after all 2,048)], size: 0.68em, fill: muted)
  row(0, [weight], [4 bits], ([4], [−1.5], [6], [0.5]), [6], accent, solid: true)
  row(-1.45, [× input], [4 bits], ([3], [2], [1], [6]), [6], accent)
  row(-2.9, [#sym.eq product], [8 bits are enough], ([12], [−3], [6], [3]), [36], violet)
  row(-4.75, [running sum], [*32 bits*], ([12], [9], [15], [18]), [*73,728*], luma(110), solid: true)
  for i in range(3) { arr((x(i) + 1.17, -4.75), (x(i + 1) - 1.17, -4.75), w: 1.5pt) }
  for i in range(4) { arr((x(i), -3.45), (x(i), -4.2), w: 1.2pt, c: muted) }
  lbl((4.9, -6.2), [*size in memory*], anchor: "east", size: 0.72em)
  lbl((5.4, -6.2), [2,048 weights: *1,024 bytes*, loaded from GPU memory #std.h(1em) one sum: *4 bytes*, stays on the chip], anchor: "west", size: 0.72em)
})
#key[The sum outgrows 4 bits at once, but one 32-bit accumulator serves thousands of weights.]
#src[Same weights as before, invented inputs, shared scales left out. 2,048 inputs, as in Qwen4-35B. B200 and B300 add up in 32 bits, says NVIDIA @nvidia_pretraining_2025]
#speaker-note[FP4 only goes up to 6, so even 12 doesn't fit. With too few bits, a large sum would also swallow small products: they get rounded away. FP4 products are multiples of 0.25 up to 36, so 8 bits hold them. 2,048 of them need about 19 bits plus a sign, and the shared scales need more precision on top. A wide adder is much cheaper to build than a wide multiplier: an adder grows about linearly with the number of bits, a multiplier about with the square. The finished result is usually rounded to 16 bits before it is passed on.]

== A 4-bit file doesn't mean 4-bit arithmetic
#lead[Each product needs two numbers, a weight and an input, both in a format that the chip can multiply. Many chips can't multiply 4 bits.]
#fig(s: 92%, {
  let cx = (8.6, 13, 18, 23)
  for (x, a, b) in ((cx.at(0), [weight], [as stored]), (cx.at(1), [input], [from the layer before]), (cx.at(2), [multiplied as], [weight × input]), (cx.at(3), [running sum], [one per result])) { lbl((x, 1.85), strong(a), size: 0.8em); lbl((x, 1.2), b, size: 0.6em, fill: muted) }
  let c(b) = if b == 4 { accent } else if b == 8 { violet } else if b == 16 { blue } else { luma(120) }
  for (i, (a, b, w, x, m)) in (
    ([*AWQ, GPTQ files*], [any GPU], 4, 16, 16), ([*NVFP4*], [on an H100], 4, 16, 16),
    ([*llama.cpp Q4*], [on the CPU], 4, 8, 8), ([*NVFP4*], [on a B200 or B300], 4, 4, 4),
  ).enumerate() {
    let y = -i * 1.45
    lbl((6.4, y + 0.25), a, anchor: "east", size: 0.78em); lbl((6.4, y - 0.4), b, anchor: "east", size: 0.62em, fill: muted)
    bx((cx.at(0), y), 3, 1.1, [*#w bits*], c: c(w), solid: true, size: 0.75em); bx((cx.at(1), y), 3, 1.1, [*#x bits*], c: c(x), solid: true, size: 0.75em)
    lbl(((cx.at(0) + cx.at(1)) / 2, y), [×], size: 0.9em)
    arr((cx.at(1) + 1.6, y), (cx.at(2) - 1.9, y)); bx((cx.at(2), y), 3.6, 1.1, [*#m × #m*], c: c(m), solid: true, size: 0.75em)
    arr((cx.at(2) + 1.9, y), (cx.at(3) - 1.6, y)); bx((cx.at(3), y), 3, 1.1, [*32 bits*], c: luma(120), solid: true, size: 0.75em)
  }
})
#key[Storing weights in 4 bits always cuts memory traffic, while only hardware with native FP4 units also multiplies in 4 bits.]
#src[Upper rows: weights are widened just before multiplying. Last row: the input is rounded to 4 bits too, and the shared scales are applied after every 16 products. AWQ (activation-aware weight quantization) and GPTQ: common ways to make 4-bit files. From the code of vLLM and llama.cpp (December 2026) and NVIDIA @gschwind_admission_2026 @nvidia_pretraining_2025 @nvidia_hopper_2022]
#speaker-note[The shorthand names the precision of weights (W) and inputs/activations (A): W4A16 stores 4-bit weights and widens them to 16 bits to multiply with 16-bit activations (AWQ/GPTQ on most GPUs, or NVFP4 on H100); W4A8 widens 4-bit weights to 8 bits to multiply with 8-bit quantized activations (common in llama.cpp Q4 CPU kernels and some FP8 GPU kernels); W4A4 keeps both in 4 bits and multiplies natively (NVFP4 on Blackwell B200/B300, or MXFP4 on AMD MI355X). Rounding activations to 4 bits saves almost no bandwidth—there are far fewer activations than weights—so it only pays off when the chip has native 4-bit multipliers. vLLM and llama.cpp are inference engines.]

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

== Why nearly all weights are in the experts
#lead[Which parts of a model are worth shrinking? An example: Nemotron 3.5 Super. Like Qwen4, it has 40 layers with two jobs each.]
#fig(s: 92%, {
  let at = (3, 7, 11, 16, 21, 26, 31, 35)
  for i in range(40) {
    let x = 6.4 + i * 0.44
    draw.rect((x, 3.4), (x + 0.37, 2.75), fill: violet, stroke: none)
    if i in at { draw.rect((x, 2.68), (x + 0.37, 2.03), fill: green, stroke: none) }
    draw.rect((x, 1.96), (x + 0.37, 1.31), fill: accent, stroke: none)
  }
  lbl((6, 3.07), [*1.* Mamba looks back], anchor: "east", size: 0.7em); lbl((6, 2.35), [*2.* attention too, in 8 layers], anchor: "east", size: 0.7em); lbl((6, 1.63), [*3.* experts], anchor: "east", size: 0.7em)
  arr((6.4, 0.85), (24, 0.85), c: muted, w: 1.2pt); lbl((15.2, 0.45), [a token passes through all 40 layers], size: 0.62em, fill: muted)
  let k = 0.0061
  lbl((0, -0.4), [*Weights per layer*], anchor: "west", size: 0.75em)
  for (i, (n, v, t, c)) in (([Mamba], 109.6, [110 million], violet), ([attention], 35.7, [36 million], green), ([experts], 2873, [2,870 million: 512 experts with 5.5 million each], accent)).enumerate() {
    let y = -1.3 - i * 1.05
    lbl((6, y), strong(n), anchor: "east", size: 0.75em)
    draw.rect((6.4, y - 0.38), (6.4 + v * k, y + 0.38), fill: c, stroke: none)
    if i < 2 { lbl((6.4 + v * k + 0.3, y), t, anchor: "west", size: 0.72em) } else { lbl((6.7, y), text(fill: white, strong(t)), anchor: "west", size: 0.7em) }
  }
})
#key[In every layer, the experts hold 20 to 26 times as many weights as the rest.]
#src[Every layer has its own 512 experts and its own router, which picks 22 of them for each token. Counted in the published files (October 2026) @nvidia_nemotron35_2026. Qwen4-35B is similar: 91% of the weights are experts, without the lookup table @qwen_qwen4_2026.]
#speaker-note[NVIDIA counts every part as a layer of its own and gets 88: 40 Mamba, 8 attention, 40 expert layers. Nothing is shared between layers. If all 40 Mamba parts were attention instead, the experts' share would even rise a little. Attention is so small because 32 query heads share 2 key and value heads (GQA).]

== Even a "4-bit" model still does a lot in 8 and 16 bits
#lead[Quantizing the experts to 4 bits shrinks almost the entire file, leaving the smaller, rounding-sensitive parts at higher precision.]
#fig(s: 92%, {
  // Colours as on the slide before. Pale: belongs to attention, but isn't weights.
  let rows = (
    ([Experts], 4, [94% of the weights], accent), ([Mamba], 8, [3.5%], violet), ([Attention matrices], 8, [0.2%], green), ([KV cache, query × key], 8, [not weights, but part of attention], none),
    ([Output layer], 8, [0.4%], blue), ([Embedding table], 16, [0.4%], blue), ([Router: which experts?], 32, [0.1%], luma(120)),
  )
  for (i, (n, b, note, c)) in rows.enumerate() {
    let y = -i * 1.1
    lbl((8.6, y), n, anchor: "east", size: 0.82em)
    draw.rect((9, y - 0.42), (9 + b * 0.36, y + 0.42), fill: if c == none { green.lighten(75%) } else { c }, stroke: if c == none { 1.5pt + green } else { none })
    lbl((9 + b * 0.36 + 0.3, y), [*#b bits* #std.h(0.6em) #note], anchor: "west", size: 0.78em)
  }
})
#key[Putting only the experts in 4 bits saves most of the memory while keeping sensitive layers in 8 to 32 bits.]
#src[Nemotron 3.5 Super in NVFP4 (October 2026): 4.8 bits per weight on average @nvidia_nemotron35_2026, table 12. Shares counted in the published files. The rest: image input and small parts.]
#speaker-note[Other NVFP4 releases follow the same pattern: experts in 4 bits, KV cache in 8, output layer in 8 or 16. These percentages measure stored weights rather than compute: because only a few experts run per token, the 8- and 16-bit layers account for a larger share of the work. A 4-bit KV cache exists, but is usually widened before multiplication.]

== What do fewer bits cost in quality?
#lead[An "8-bit" or "4-bit" version is always a mixture. How much is lost against 16 bits, in 22 tests?]
#fig(s: 88%, {
  let sx(v) = (v + 2.4) * 3.3 + 0.8
  let rows = (
    ([*"8-bit" version:* 8.0 on average], blue, (1.9, 0.4, -0.2, -0.3, -0.2, -1.4, -1.2, 0, -0.2, 0.3, 1.1, 0, -0.3, -0.9, -0.9, -1.1, 0.7, 0.7, -0.1, 1.2, 0.1, 1.1), 0.03, [+0.03]),
    ([*"4-bit" version:* 4.7 on average], accent, (2.1, -0.4, -0.5, -0.6, -0.8, -0.9, -1.7, 0, 0, -0.2, -0.9, -1.2, -1.3, -2.3, 0.6, 0.5, -0.3, -0.7, -1.2, 0.5, -0.3, -0.4), -0.45, [−0.45]),
  )
  let parts = (
    (([8 bits], violet, [experts, attention, KV cache]), ([16 bits], blue, [embeddings, output layer])),
    (([4 bits], accent, [experts only]), ([16 bits], blue, [everything else, KV cache too])),
  )
  for v in (-2, -1, 0, 1, 2) { draw.line((sx(v), 1.9), (sx(v), -4.3), stroke: if v == 0 { 1.5pt + dark } else { 0.5pt + luma(220) }); lbl((sx(v), -4.75), if v > 0 [+#v] else if v == 0 [as before] else [−#calc.abs(v)], size: 0.65em, fill: muted) }
  lbl((sx(0), -5.4), [points out of 100], size: 0.7em); lbl((sx(-2), 2.4), [#sym.arrow.l worse], anchor: "west", size: 0.7em); lbl((sx(2), 2.4), [better #sym.arrow.r], anchor: "east", size: 0.7em)
  for (r, (n, c, vs, m, t)) in rows.enumerate() {
    let y = 0.1 - r * 2.9
    lbl((-8.4, y + 0.95), n, anchor: "west", size: 0.8em)
    for (k, (b, col, what)) in parts.at(r).enumerate() { let yy = y + 0.15 - k * 0.72; draw.rect((-8.4, yy - 0.27), (-6.8, yy + 0.27), fill: col, stroke: none); lbl((-7.6, yy), text(fill: white, strong(b)), size: 0.55em); lbl((-6.6, yy), what, anchor: "west", size: 0.62em) }
    let seen = (:)
    for v in vs { let k = str(calc.round(v * 5)); let i = seen.at(k, default: 0); seen.insert(k, i + 1); draw.circle((sx(v), y - 0.6 + i * 0.44), radius: 0.19, fill: c, stroke: 0.7pt + white) }
    draw.line((sx(m), y - 0.9), (sx(m), y + 0.95), stroke: (paint: c, thickness: 1.6pt, dash: "dashed"))
    lbl((16.6, y), [average *#t*], anchor: "west", size: 0.8em)
  }
})
#key[4 bits in the experts alone: half a point lost on average.]
#src[Each dot is one test. Repeating a test can shift its score by 1 to 2 points, so single dots say little. Beam (October 2026), measured by its maker Reflection @reflection_beam_2026, table 12 and figure 36. Average bits per weight calculated from the file sizes. 4 bits: NVFP4, where every 16 weights also share an 8-bit scale.]
#speaker-note[This benchmark only measures 4-bit experts, rather than 4-bit quantization across the entire model; in the 4-bit release, the router that picks experts stays in 32 bits. Within each 16-weight NVFP4 group, every weight still has only 16 discrete values even though the shared FP8 E4M3 scale (plus FP32 tensor scale) restores FP8-like range. Dots above zero reflect run-to-run evaluation noise rather than a real quality gain. File sizes: 934, 469, and 274 GiB.]
