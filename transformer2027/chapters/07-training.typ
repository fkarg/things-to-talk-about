#import "../theme.typ": *

= How a model is made

== Three stages
#flow(node(fill: blue)[base model], node(fill: green)[preferences], node(fill: accent)[RL])
#v(0.8em)
#table(columns: 3,
  [Stage], [Learns from], [Result],
  [Base model], [trillions of tokens of text], [continues any text],
  [Preferences (RLHF)], [people comparing answers], [a helpful assistant],
  [RL on checkable results], [tests that pass or fail], [reasoning, agents],
)
#src[Simplified. Real recipes mix these, more on that at the end.]

== The base model: guess the next token
#fig({
  bx((3.5, -1.6), 8, 1.4, [The capital of France is ...], c: dark, size: 0.85em)
  arr((7.7, -1.6), (9.4, -1.6))
  draw.group({
    draw.translate((13, 0))
    hbars((([Paris], 62, [62%], green), ([a], 9, [9%], luma(190)), ([located], 6, [6%], luma(190)), ([not], 3, [3%], luma(190))), 62, 9, h: 0.75, gap: 0.35)
  })
  arr((17, -4.4), (17, -5.6), (3.5, -5.6), (3.5, -2.5), c: accent, w: 3pt)
  lbl((10.2, -6.3), [the text said "Paris": adjust all weights slightly, so that "Paris" gets more likely. Repeat for trillions of tokens.])
})
#key[Waits for: compute, links between thousands of chips, and good data.]
#src[Percentages invented for illustration. @penedo_fineweb_2024 @teamolmo_olmo_2025]

== How big a model for a given budget?
#skippable
#fig({
  let (w, h) = (17, 6.6)
  let loss(n, c) = 1.69 + 406.4 / calc.pow(n, 0.34) + 410.7 / calc.pow(c / (6 * n), 0.28)
  let sx = scale-fn((1e9, 1e12), w, log: true)
  let sy = scale-fn((1.8, 2.6), h)
  axes(w, h, ((1e9, [1B]), (1e10, [10B]), (1e11, [100B]), (1e12, [1000B])), ((1.8, [1.8]), (2.0, [2.0]), (2.2, [2.2]), (2.4, [2.4]), (2.6, [2.6])), sx, sy, xlabel: [weights in the model], ylabel: [error (loss), lower is better])
  for (c, col, name) in ((1e22, blue.lighten(45%), [small budget]), (1e23, blue, [10x budget]), (1e24, dark, [100x budget])) {
    let ns = range(0, 121).map(i => calc.pow(10.0, 9 + i / 40)).filter(n => loss(n, c) <= 2.6)
    draw.line(..ns.map(n => (sx(n), sy(loss(n, c)))), stroke: 2.5pt + col)
    let best = ns.sorted(key: n => loss(n, c)).first()
    draw.circle((sx(best), sy(loss(best, c))), radius: 0.22, fill: accent, stroke: 1.5pt + white)
    lbl((w + 0.3, sy(loss(ns.last(), c)) + (if ns.last() < 9e11 { 0.3 } else { 0 })), name, anchor: "west")
  }
  draw.circle((w + 0.6, 0.4), radius: 0.22, fill: accent, stroke: none); lbl((w + 1.1, 0.4), [best size], anchor: "west")
})
#key[Too small can't learn enough. Too big sees too little data.]
#src[Formula fitted by @hoffmann_training_2022, after @kaplan_scaling_2020. In practice models get more data than this: you train once and run forever.]

== From autocomplete to assistant
#fig({
  bx((11, 0), 12, 1.3, [What is the capital of France?], c: dark, size: 0.85em)
  arr((8, -0.8), (5, -2.3)); arr((14, -0.8), (17, -2.3))
  lbl((5, -2.9), [*Base model* continues the text], size: 0.8em)
  bx((5, -5), 9.6, 3, [What is the capital of Spain? \ What is the capital of Italy? \ What is ...], c: luma(130), size: 0.8em)
  lbl((17, -2.9), [*After fine-tuning* it answers], size: 0.8em)
  bx((17, -5), 9.6, 3, [Paris.], c: green, size: 0.95em)
})
#key[Fine-tuning: show it many good conversations.]
#src[Invented example. @ouyang_training_2022]

== Preferences: RLHF
#fig({
  bx((0, 0), 3.4, 1.4, [prompt], c: dark)
  arr((1.8, 0.2), (3.7, 1.5)); arr((1.8, -0.2), (3.7, -1.5))
  bx((5.6, 1.6), 3.6, 1.4, [answer A], c: blue); bx((5.6, -1.6), 3.6, 1.4, [answer B], c: blue)
  arr((7.5, 1.5), (9.4, 0.3)); arr((7.5, -1.5), (9.4, -0.3))
  bx((11.4, 0), 3.8, 1.8, [*a person* \ picks one], c: accent)
  arr((13.4, 0), (15.3, 0))
  bx((17.6, 0), 4.4, 1.8, [*reward model* \ learns their taste], c: violet)
  arr((17.6, -1), (17.6, -4.4), (13.6, -4.4), c: violet)
  bx((10.8, -4.4), 5.4, 1.6, [*the model* \ is trained for high scores], c: green)
  arr((8, -4.4), (0, -4.4), (0, -0.8), c: green)
  lbl((4, -5), [generates new answers])
  lbl((18, -2.7), [scores], anchor: "west")
})
#key[Waits for: good judgement.]
#src[Simplified from @ouyang_training_2022]
#speaker-note[DPO (Rafailov 2023) skips the reward model. Constitutional AI (Bai 2022) replaces most human labels with AI feedback on written principles.]

== Preferences: what can go wrong
#fig({
  bx((11, 0), 17, 1.3, ["I quit my job to sell ice in winter. Good plan?"], c: dark, size: 0.8em)
  bx((5, -3.2), 10, 2.6, ["What a bold vision! You clearly have a gift for business."], c: accent, size: 0.8em)
  bx((17, -3.2), 10.6, 2.6, ["Risky. Demand is lowest in winter. Do you have savings?"], c: blue, size: 0.8em)
  lbl((5, -5.3), text(fill: green)[*✓ people prefer this one*], size: 0.85em)
  lbl((17, -5.3), text(fill: muted)[*more useful*], size: 0.85em)
})
#key[It learns what people like to hear. That isn't always what is true.]
#src[Invented example of _sycophancy_ @sharma_towards_2023. Variants: compare directly @rafailov_direct_2023, or let an AI judge by written principles @bai_constitutional_2022]

== RL on checkable results
#fig({
  let ok = (2, 5, 11)
  bx((0, -1.2), 4, 1.6, [*task* \ fix this bug], c: dark)
  arr((2.2, -1.2), (4.3, -1.2))
  lbl((9.2, 1.7), [16 attempts, tests decide], size: 0.8em)
  for i in range(16) {
    let hit = i in ok
    bx((5.4 + calc.rem(i, 8) * 1.1, 0.1 - calc.quo(i, 8) * 1.3 - 0.5), 0.95, 1.1, if hit [*✓*] else [×], c: if hit { green } else { luma(170) }, solid: hit, size: 0.8em)
  }
  arr((14, -1.2), (16.1, -1.2), c: green)
  bx((19, -1.2), 5.4, 1.8, [make what the *3* did \ more likely], c: green)
  arr((19, -2.3), (19, -4), (0, -4), (0, -2.2), c: accent, w: 3pt)
  lbl((9.5, -4.6), [next task, slightly better model])
})
#key[No human in the loop, so it scales. Works where checking is easy.]
#src[Maths, code, tool use. @shao_deepseekmath_2024 @lambert_tulu_2024 @deepseekai_deepseekr1_2025]

== RL needs a lot of inference
#fig({
  bx((3, 0), 7, 2.6, [*Inference* \ generates attempts], c: accent, size: 0.85em)
  bx((13.5, 0), 7, 2.6, [*Sandboxes* \ run tools and tests], c: blue, size: 0.85em)
  bx((23.4, 0), 6, 2.6, [*Training* \ adjusts weights], c: green, size: 0.85em)
  arr((6.7, 0), (9.8, 0), w: 3pt); arr((17.2, 0), (20.2, 0), w: 3pt)
  arr((23.4, 1.5), (23.4, 2.8), (3, 2.8), (3, 1.5), w: 3pt)
  lbl((13, 3.4), [new weights])
  lbl((3, -2), [memory bandwidth], fill: muted); lbl((13.5, -2), [the slowest attempt], fill: muted); lbl((23.4, -2), [compute, links], fill: muted)
})
#key[Faster inference also means faster training.]
#src[Below each box: what it waits for. Own summary. @huang_deepseek_2026 @deepseekai_deepseekv41flash_2026 @glm5team_glm5_2026]

== How it really goes
#fig({
  bx((0, 0), 3.8, 1.6, [base model], c: blue)
  arr((2, 0), (3, 0))
  bx((5, 0), 3.8, 1.6, [mid-training], c: blue)
  arr((7, 0), (8, 0))
  bx((9.9, 0), 3.6, 1.6, [fine-tuning], c: green)
  for (y, s) in ((2.6, [RL: maths]), (0, [RL: code]), (-2.6, [RL: agents])) {
    arr((11.8, y * 0.1), (13.5, y)); bx((15.4, y), 3.6, 1.5, s, c: accent); arr((17.3, y), (19, y * 0.1))
  }
  bx((21, 0), 3.8, 1.8, [*distil* \ into one model], c: violet)
  draw.line((21, -1.1), (21, -4.4), (9.9, -4.4), stroke: (paint: muted, thickness: 1.6pt, dash: "dashed"))
  arr((9.9, -4.4), (9.9, -1), c: muted, dash: "dashed")
  lbl((15.4, -4.9), [and again], fill: muted)
})
#key[Train specialists, then teach one model to imitate them all.]
#src[@agarwal_policy_2023 @deepseekai_deepseekv4_2026. "RL" and "RLHF" are used loosely: RLHF is a kind of RL too @lambert_reinforcement_2025]

== Doing it yourself: LoRA
#skippable
#grid(columns: (auto, 1fr), gutter: 2em, align: horizon,
  image("../img/lora1.png", height: 60%),
  [
    Freeze the model, train a small add-on.

    #text(fill: green)[*✓*] style, format, narrow tasks

    #text(fill: accent)[*×*] lots of new knowledge
    #src[Image: @hu_lora_2021. On one GPU with quantization @dettmers_qlora_2023. Limits: @biderman_lora_2024]
  ],
)
