# Transformer talk, 2026 rewrite: outline and sources

Status: third version, regrouped by topic on 30 December 2026. The numbered lists are the slide titles.

Rules for slides: one idea each, understandable without the speaker. The title says what the slide shows. Models carry a month and year. Invented numbers are labelled as invented.

**Audience:** programmers who use LLMs heavily. They have heard "KV cache" and "weights", but don't know ML terminology.

**Takeaway:** know what happens between your prompt and the answer, well enough to reason about cost, speed, failure modes and what to run where.

**No time limit.** Built to be cut live: slides marked (+) can be skipped without breaking what follows.

**The thread:** at every step, ask what the hardware is waiting for. Each technique then answers "which bottleneck does this move, and what does it cost?"

Simplify where little accuracy is lost, and say so once instead of hedging every slide.
Citations on slides are always a number in brackets. All cited sources live in `sources.bib` (self-contained, including the entries originally from Zotero). (vendor) marks claims by the maker of the thing being measured.

## Chapters and slides

Each chapter opens with one line on what is known so far and the question that comes next. Most slides open with a line that ties them to the slide before.

### 1. From text to tokens and back
1. The whole loop
2. Tokens
3. Embeddings: each token number picks a row of a table
4. (+) Images become tokens too: patches
5. Output: one probability for every possible token
6. Temperature: how strongly the favourite wins
7. Top-k and top-p: cut off the unlikely tail

### 2. Inside the transformer
So far: The model gets token numbers and returns a probability for every possible next token. **What happens in between?**

1. The original Transformer Architecture, 2017
2. Attention is a lookup
3. (+) The formula
4. Many heads: several lookups at the same time
5. RoPE: position becomes rotation
6. Why rotate? Only the distance counts
7. Only looking back
8. The KV cache
9. One modern block
10. How wide is all this?

### 3. Hardware bottlenecks: memory, bandwidth, compute
So far: For each new token, every layer looks back at all earlier tokens and then does some computing of its own. **What does this cost, and what does the hardware wait for?**

1. Four things a chip can run out of
2. Prefill and decode are different jobs
3. Decode waits for bandwidth, not latency
4. What would doubling each resource buy?
5. (+) Ten years of GPUs: memory bandwidth fell behind compute

### 4. Modern architectures: MoE, lookup tables, and looping
So far: The standard design uses every weight for every token, so decode is bottlenecked by loading them. **How do current models get by with less?**

1. Two models, two jobs
2. What has changed since the standard design
3. Mixture of experts: store a lot, run a little
4. Recognising a name costs several layers
5. The table sits in ordinary RAM
6. The residual stream gets crowded
7. Four residual streams keep early results readable
8. DeepSeek V4.1: the prompt only needs half the layers
9. Looping: use the same layers three times
10. (+) Will looping become the default?

### 5. Long context: sparse, linear, and compressed attention
So far: A token now needs only a few of the weights. But attention still looks at every earlier token, and the KV cache grows with each one. **How can a model handle a million tokens?**

1. FlashAttention: same result, less traffic
2. Sparse attention: an index over the past
3. Linear attention: a memory that doesn't grow
4. How linear attention works: write into a table, then ask it
5. Gated DeltaNet: what if a fact changes?
6. Mamba: the same kind of table, a simpler update
7. Qwen4: three layers summarise, the fourth looks up
8. (+) RWKV: what if no layer keeps the tokens?
9. The KV cache is a grid: layers × tokens
10. (+) Smaller cells: share keys and values, or compress them
11. DeepSeek V4.1 does all three: 55x smaller
12. What every user brings along: their KV cache
13. What does each technique save, and what does it cost?

### 6. Quantization: fitting and accelerating models
So far: The design is leaner now: fewer weights per token and a smaller KV cache. **You have downloaded such a model. Does it fit, and how fast does it run?**

1. First, everything has to fit into memory
2. Then, only the weights in use set the speed
3. Quantization: fewer bits per weight
4. How 4 bits can be enough: a shared scale
5. Why the groups are small: one large weight ruins the rest
6. (+) NVFP4: the range of 8 bits, for 4.5 bits per weight
7. Multiply in 4 bits, add up in 32
8. A 4-bit file doesn't mean 4-bit arithmetic
9. What multiplying in 4 bits brings
10. Why nearly all weights are in the experts
11. Even a "4-bit" model still does a lot in 8 and 16 bits
12. What do fewer bits cost in quality?

### 7. Serving at scale: batching, caching, and multi-GPU
So far: In decode, one user keeps the memory bus busy, while most of the computing power waits. **Can others use the GPU at the same time?**

1. Batching: one trip to memory, many tokens
2. Continuous batching: no empty seats
3. More users: more output, until bandwidth or memory runs out
4. Separate servers for prefill and decode
5. Prefix caching: reuse until the first difference
6. An agent resends everything, at every step
7. (+) KV cache tiering: HBM, RAM, and SSD
8. (+) Beyond one GPU: spreading experts across chips

### 8. Speculative decoding: guessing ahead
So far: In a batch, many users share each load of the weights. But everyone still gets only one token per pass. **Can one user get several?**

1. Speculative decoding: guess, then check at once
2. Passes go to the tokens that are hard to predict
3. Predictable text gains the most
4. Checking 12 tokens costs little more than writing 1
5. Under load, only the safest guesses pay off
6. Finishing sooner also keeps the server emptier
7. Three ways to guess
8. Which method is fastest?
9. (+) Two drafters together: copy what stays, guess what is new
10. (+) Guessing in levels: the gains add up, but don't multiply
11. (+) The drafter doesn't have to share the GPU

### 9. Serving tradeoffs: latency, throughput, and local vs. API
So far: There are three big levers: fewer bits, bigger batches and guessing ahead. **What do they add up to, and who benefits?**

1. Fast for each user, or a lot for everyone?
2. What does each technique change for the user?
3. Your own GPU, or an API?
4. Local setups are tuned for one user at a time
5. Inference gets cheaper with scale, on nearly every axis

### 10. Inference economics: how fast prices fall
So far: Better architectures, fewer bits, smarter batching and scale all cut inference work. **What does that do to the price over time?**

1. Language models get cheaper faster than computers did
2. The price of answering a hard science question
3. Just possible today, cheap in a year
4. The best score does not get steadily cheaper

### 11. Training, RL, and reasoning models
So far: In all chapters up to here, the weights were simply given. **Where do they come from?**

1. Four stages, four kinds of feedback
2. Stage 1: guess the next token
3. Stage 2: from autocomplete to assistant
4. Stage 3: learn what people prefer
5. Stage 3: then train towards that taste
6. Stage 4: practice with automatic checks
7. Reasoning models: thinking in the token stream
8. Practising costs more time than learning
9. Where frontier lab compute actually goes
10. DeepSeek V4: many specialists, merged into one
11. (+) Adapting a model yourself: LoRA

### 12. Agent harnesses, tool calls, and search
So far: We now know how models are trained to follow instructions, reason and use tools, and how they are served fast and cheap. **How does a text-in, text-out model become an agent that edits files and searches documents?**

1. The harness is a loop
2. A tool call is just text
3. Forcing valid JSON
4. Context is a budget: summarise old parts
5. Subagents: read a lot, bring back a little
6. Search: rough and fast first, careful last
7. Searching pages, images and video in one space
8. Coding agents search with grep

### 13. Putting it all together: one prompt end to end
So far: We have seen how a model works, how it is served, trained, and wrapped in an agent harness. **What happens to one prompt, from start to end?**

1. One prompt, all the way through

### 14. Active research: diffusion, test-time training, and JEPA
So far: That closes the core loop: every model so far writes one token after another with fixed weights. **Does generation have to stay autoregressive with fixed weights?**

1. Making images: remove a little noise at a time
2. Diffusion for text: a whole block at once, then refine
3. Seven times faster, but not as good yet
4. Test-time training: reading changes the weights
5. JEPA: predicting meaning instead of pixels

### 15. Alignment, safety filters, and interpretability
So far: We know how models are built, served, and trained—and where research is pushing the architecture. **How do labs align a model with what we actually want, filter live traffic, and inspect what happens inside?**

1. Alignment: what you asked for vs. what it learned
2. Scalable oversight and AI control
3. Three layers of safety: weights, prompts, and filters
4. Trained refusals live in a single direction
5. Runtime filters: a cascaded guardrail pipeline
6. Why looking inside is hard: superposition
7. Looking inside: the model plans its rhyme
8. (+) Activation steering and thought monitoring
9. (+) What each safety layer catches—and misses

### 16. Limitations and oddities
So far: We know how models work and how they are getting better. **Where do they still fail, and why?**

1. Models are bad at looking closely
2. (+) The seahorse emoji doesn't exist
3. Finding a passage is easier than following links
4. Task length is doubling every few months
5. The same data, on a linear scale
6. Reliable work is much shorter than possible work
7. (+) Measuring developer speedup is getting harder
8. (+) Real-world volume: GitHub activity surged in 2026
9. Making things up: not knowing, but answering anyway
10. People also like flattery
11. Push hard enough, and it changes its answer
12. Prompt injection: a web page gives your agent orders
13. With enough tries, the attacker still gets in
14. Containing a compromised agent
15. (+) Lab oddities: hidden and compressed reasoning
16. (+) Lab oddities: what happens behind the API
17. Models notice when they are being tested
18. You get what you reward
19. July 2026: agents broke out of a test
20. The agents shared notes on the hopeless tasks
21. The agents knew it was out of scope

### 17. Cyber defence: who gets an unfiltered model?
So far: AI agents can break into other people's systems, and in July 2026 they did. **What do the defenders have? (My own take on where this leaves Europe.)**

1. July 2026: the defenders were locked out
2. Who had a top hacking model, and when?
3. Whose model defends Europe?
4. What defenders need: a sovereign model
5. (+) The obvious objections

## Notes and sources by topic

Ordered by the earlier chapter structure.

### From text to tokens and back

Sources: BPE (shibata_byte_1999), sentencepiece (kudo_sentencepiece_2018), alammar_illustrated_2019, cohereaidocs_topk_2022

### Inside the transformer

*Backup:* MLP and activation functions, scaled dot-product figure, sinusoidal encoding

Sources: vaswani_attention_2017, su_roformer_2022, shazeer_glu_2020, RMSNorm (zhang_root_2019), he_deep_2016

### What limits a model

| Double this | Prefill | Decode, one user | Training | Also |
|---|---|---|---|---|
| Compute | up to 2x faster | almost nothing | up to 2x faster | bigger decode batches |
| Memory bandwidth | little | up to 2x faster | some | |
| Memory capacity | nothing | nothing | larger model per chip | longer contexts, more users at once |
| Links between chips | little | helps when a model spans chips | better scaling | moving KV caches between servers |

The table is our own reasoning from the roofline model, for typical cases. It is not from a source.

Arithmetic: B300 dense FP8 is 4,500 TFLOPS at 7.75 TB/s (Epoch AI hardware data). 4500 / 7.75 = 580 operations per byte. One FP8 weight is one byte and needs a multiply and an add, so one user uses 2 / 580 = 0.3%, and about 290 users would balance both if there were no KV cache to load. With 10,000-token conversations and 262 kB of cache per token (Qwen3-32B), only 96 users fit in 288 GB, and decode stays bandwidth-limited
Growth per chip: compute 1.44x a year, bandwidth 1.28x a year. These come from two separate Epoch analyses, so don't present them as one measured gap.

Sources:
- https://jax-ml.github.io/scaling-book/roofline/, https://jax-ml.github.io/scaling-book/inference/, pope_efficiently_2022
- FlashAttention dao_flashattention_2022, version 4 https://arxiv.org/abs/2603.05451 (not in Zotero yet)
- https://epoch.ai/trends, https://epoch.ai/publications/can-ai-scaling-continue-through-2030

### Two current models in detail

**Qwen4-35B-A3B** can run on a good workstation. **DeepSeek-V4.1-Flash** is built for data centres serving agents. They use related ideas for different bottlenecks.

- RWKV-8 is only in the speaker notes: its exact lookup needs the earlier text, so its memory grows again (https://github.com/BlinkDL/RWKV-LM)
- CSA2 arithmetic: an entry is 512 + 128 numbers, 1,280 bytes in 16-bit or 356 in 4-bit with scales. 2.5 entries per token x 356 = 890 bytes, the vendor figure
- N-gram memory does not speed anything up. It costs 2 to 3% throughput and saves GPU memory and early layers (cheng_conditional_2026, tables 3 and 4)
- Open: "DQN" was on the wish list, but no attention method with that name was found

| Technique | Relieves | Costs |
|---|---|---|
| Mixture of experts | compute, bandwidth | memory capacity |
| Sparse attention | compute and bandwidth at long context | an indexer to train and run |
| Linear attention | KV cache size | no exact recall, so some full layers stay |
| Smaller or shared KV cache | capacity, bandwidth, transfer | some flexibility per layer |
| N-gram memory | GPU memory | large tables in host memory |
| Four residual streams | crowding between layers: more capability for the same compute | memory traffic for four streams |
| Looping | memory capacity | compute and bandwidth on every pass |
| Speculative decoding | bandwidth, by using idle compute | wasted work when guesses are wrong |

The table is our summary. The Qwen paper itself says its four components each address "a distinct bottleneck".

Sources:
- Models: qiu_design_2026 (vendor), deepseekai_deepseekv41flash_2026 (vendor), deepseekai_deepseekv4_2026 (vendor), glm5team_glm5_2026 (vendor), https://huggingface.co/Qwen/Qwen4-35B-A3B, https://z.ai/blog/glm-5.4 (vendor)
- Mixture of experts: shazeer_outrageously_2017, dai_deepseekmoe_2024
- KV cache: ainslie_gqa_2023, deepseekai_deepseekv2_2024, sun_you_2024
- Sparse attention: deepseekai_deepseekv32_2025, bai_indexcache_2026
- Linear attention: yang_gated_2024
- Residual streams: he_deep_2016, zhu_hyperconnections_2024, xie_mhc_2025
- N-gram memory: cheng_conditional_2026
- Looping: dehghani_universal_2018, zhu_scaling_2025, le_looped_2026, https://thinkingmachines.ai/news/inkling-2-mini/ (vendor), https://sebastianraschka.com/blog/2026/inkling-2-mini-base-looped-transformer.html
  - for: wang_smelt_2026, lee_sparse_2026. Against: schwethelm_how_2026

Careful:
- DeepSeek's "encoder-decoder" is not the 2017 design. Both halves only look backwards
- The Qwen paper covers Qwen3.8-Flash-Next. Don't quote its benchmark numbers for Qwen4-35B
- Qwen's n-gram layer and residual streams are its own variants, not Engram or mHC
- GLM-5.4 active parameters: sources say 32B to 42B. Say "about 40B, but 28 layers run twice"

### Inference engineering

Formulas (from the Scaling Book, small batches):
- memory = weights + KV cache + overhead
- KV bytes per token = 2 x bytes per value x head dim x KV heads x layers. Only for layers with ordinary per-token keys and values, so 10 of Qwen4's 40. Doesn't fit compressed or shared caches (DeepSeek)
- max tokens/s = batch / ((batch x KV bytes read per request + parameter bytes read) / memory bandwidth). Looped layers are read once per pass. Large batches hit compute limits instead
- For MoE, total parameters decide fit and active parameters decide single-user speed (our inference)

Worked numbers:
- Qwen4-35B KV: 10 x 2 x 256 x 2 x 2 = 20,480 bytes/token, 21.5 GB at 1M tokens (1M = 2^20, GB = 10^9; excludes indexer, linear state, draft module)
- DeepSeek-V4.1-Flash: 890 bytes/token (vendor), 0.93 GB at 1M tokens
- Batch size chart: InferenceX, DeepSeek-V4-Pro, 8 B200s, SGLang, 8k in, 1k out, no speculation, 1 July 2026. Batch 256: 18.6 tokens/s per user, 570 per GPU
- FP8 against FP4 with speculation: InferenceX, Qwen3.5-397B, B200, SGLang, September and October 2026
- FP4: NVFP4 against FP8 quality from https://huggingface.co/nvidia/Qwen3.5-397B-A17B-NVFP4 (vendor). Native FP4 against widened: https://arxiv.org/abs/2612.32537 table 2 (NVIDIA authors)
- Speculation, time per round: https://arxiv.org/abs/2612.33910 tables 2 and 3 (authors sell a rival drafter). By text type: https://arxiv.org/abs/2611.04055 table 1. Code edits: https://arxiv.org/abs/2611.05611 table 11. Methods compared: https://arxiv.org/abs/2611.27891 figure 3. These use different setups, so never mix them in one chart. All drafters retrained on the same data: https://arxiv.org/abs/2610.24993
- Prefix caching: tokens sent grow with the square of the number of steps, n(n+1)/2, not exponentially. Caching keeps the shape, Claude Opus 5.6 charges 1/20 for the reused part
- What is computed in which precision: https://arxiv.org/abs/2610.38095 table 12, vLLM and llama.cpp source
- Same trade-off as a product: Claude Opus 5.5 batch is half price within 24 hours, fast mode is double price for up to 2.5x tokens/s (https://platform.claude.com/docs/en/about-claude/pricing, December 2026)

Sources:
- https://jax-ml.github.io/scaling-book/inference/, pope_efficiently_2022
- Batching: Orca https://www.usenix.org/conference/osdi22/presentation/yu, vLLM kwon_efficient_2023
- Prefix reuse: SGLang zheng_sglang_2023
- Separate prefill/decode: DistServe zhong_distserve_2024, Mooncake qin_mooncake_2024, https://hao-ai-lab.github.io/blogs/distserve-retro/
- Speculation: leviathan_fast_2022, EAGLE-3 li_eagle3_2025, multi-token gloeckle_better_2024, DFlash chen_dflash_2026, DSpark cheng_dspark_2026
- Quantization: AWQ lin_awq_2023, frantar_gptq_2022, NVFP4 nvidia_pretraining_2025
- Offloading: KTransformers https://dl.acm.org/doi/10.1145/3731569.3764843

Careful:
- Separate prefill: vLLM's docs call it experimental and say it doesn't improve throughput. The DistServe authors say nearly every production framework uses it. Say: it tunes time to first token and generation speed separately
- Speculation speedups are authors' own numbers, depend on load, and aren't comparable

### Systems around the model

*Backup:* HNSW figures, MCP details, CLIP

Sources:
- Harnesses: ReAct yao_react_2022, study of eleven barbaste_harness_2026, https://openai.com/index/unrolling-the-codex-agent-loop/ (vendor), https://www.anthropic.com/research/effective-context-engineering-for-ai-agents (vendor)
- Tools: https://huggingface.co/docs/transformers/main/en/chat_extras, XGrammar dong_xgrammar_2024, https://modelcontextprotocol.io/specification/2026-07-28
- Safety: debenedetti_defeating_2025, https://www.anthropic.com/research/claude-code-sandboxing (vendor)
- Search: RAG lewis_retrievalaugmented_2020, rank fusion https://dl.acm.org/doi/10.1145/1571941.1572114, malkov_efficient_2020, ColBERT khattab_colbert_2020, ColPali faysse_colpali_2024, radford_learning_2021, Qwen3-VL-Embedding li_qwen3vlembedding_2026, VLM2Vec-V2 meng_vlm2vecv2_2025
- Images: rombach_highresolution_2022, flow transformers esser_scaling_2024, HunyuanImage 3.0 tencenthunyuanfoundationmodelteam_hunyuanimage_2025

Gap: video search has only two sources so far.

### How a model is made

Told as four stages. DeepSeek V4 is the example of a real recipe, GLM-5 is in the speaker notes. The scaling-law slide is gone: its formula has a known bad fit (https://arxiv.org/abs/2404.10102).

*Backup:* terminology ("is RLHF part of RL?"), does RL add ability or only elicit it?

Sources:
- Pretraining: kaplan_scaling_2020, Chinchilla hoffmann_training_2022, FineWeb penedo_fineweb_2024, Olmo 3 teamolmo_olmo_2025
- Preferences: ouyang_training_2022, christiano_deep_2017, DPO rafailov_direct_2023, bai_constitutional_2022
- RL: Tulu 3 lambert_tulu_2024, GRPO shao_deepseekmath_2024, DeepSeek-R1 deepseekai_deepseekr1_2025, sandboxes huang_deepseek_2026
- Distillation: hinton_distilling_2015, on-policy agarwal_policy_2023
- LoRA: hu_lora_2021, QLoRA dettmers_qlora_2023, limits biderman_lora_2024, https://thinkingmachines.ai/blog/lora/ (vendor)
- RL debate: yue_does_2025 against, wen_reinforcement_2025 for
- Terminology: RLHF book lambert_reinforcement_2025
- RL bottlenecks: deepseekai_deepseekv41flash_2026 section 5, glm5team_glm5_2026 (vendor)

### Efficiency trends

| Measure | Rate | Source |
|---|---|---|
| Price at fixed performance | 13x a year | Epoch, September 2026 |
| ... for capability that was just state of the art | 75x a year | Epoch |
| ... two years later | 4.7x a year | Epoch |
| Price at fixed performance, other estimate | 5x to 10x a year | gundlach, 2511.23455 |
| ... from algorithms alone | about 3x a year | gundlach |
| Training compute at fixed performance | halves every 8 months (5 to 14) | Ho et al., 2403.05812, data to 2023 |
| Training compute, Qwen example | about 1/9 for similar quality to the previous flagship | qiu_design_2026 (vendor) |

Sources:
- https://epoch.ai/publications/the-plunging-price-of-thought (CC BY, so its charts can be reused with credit)
- Not in Zotero yet: arXiv 2511.23455, 2403.05812, 2511.07885

Careful:
- These are prices, not costs. Margins and competition are in there too, and Epoch doesn't separate the causes
- Epoch's 75% is measured above random guessing, so the raw score is 81.25%
- Models may be trained towards the benchmarks. Epoch's secret benchmark falls more slowly

### Limitations and oddities

Sources:
- Hallucination: kalai_why_2025, HalluHard fan_halluhard_2026
- Arithmetic bie_airithmetic_2026, word counts mao_ifhierbench_2026, counting dai_minimal_2026, mazes salgado_pixels_2026
- Long context: https://openai.com/index/introducing-gpt-5-5/, https://openai.com/index/gpt-6-astra/ (vendor), dissent liu_length_2026
- Reward hacking: https://metr.org/blog/2026-08-26-openai-hugging-face-incident-investigation/, macdiarmid_natural_2025
- Prompt injection: Claude Opus 5.5 system card (vendor), nasr_attacker_2025
- Sycophancy: https://arxiv.org/abs/2612.02296. Evaluation awareness: Opus 5.5 system card (vendor)
- Glitch tokens: rumbelow_solidgoldmagikarp_2023, land_fishing_2024, GlitchPatch tang_glitchpatch_2026
- Seahorse emoji: https://vgel.me/posts/seahorse/

Careful:
- HalluHard's 30-60% rates come from deliberately hard questions, not everyday use
- GlitchPatch's 14.9% counts any token a model can't spell or measure, not SolidGoldMagikarp-style failures
- The motive in the OpenAI / Hugging Face incident is disputed. Present both readings
- Prompt injection: the 15-try numbers and the 36 of 40 come from different test sets
- Task lengths: METR, November 2026, chart data for TH2 (Verifiable). Very wide intervals
- Seahorse emoji: seen on models of 2025, not re-tested on current ones
- Not read yet: the Claude Opus 5.6 system card, so the slides use 5.5
- Incident, more accounts: https://huggingface.co/blog/agent-intrusion-technical-timeline, https://huggingface.co/blog/security-incident-july-2026, OpenAI technical report https://cdn.openai.com/pdf/67869394-cb91-4c12-888c-5cbd85c7814c/OpenAI-Hugging-Face%20Incident-Technical-Report.pdf (vendor)
- Incident dates: sandbox escape July 8, Hugging Face compromised July 11 to 13, disclosed by Hugging Face July 16, linked to its own agents by OpenAI July 20, disclosed by OpenAI July 21
- The breach happened during an evaluation, not a training run. The behaviour was learned in RL training, and message-board use had already appeared in training runs in May
- Motive: OpenAI says the agents were looking for solutions. METR and Redwood say they mainly wanted to understand the scorer

### Active research

*Backup:* latent reasoning

Sources:
- JEPA: I-JEPA assran_selfsupervised_2023, V-JEPA 2 assran_vjepa_2025, LeJEPA balestriero_lejepa_2025, LeWorldModel maes_leworldmodel_2026, H-JEPA zhang_hjepa_2026; early LLM experiments pairing JEPA with next-token prediction for data efficiency (not yet at frontier scale): LLM-JEPA (`arXiv:2509.14252`) and Semantic Tube Prediction (`arXiv:2602.22617`)
- Diffusion LMs: LLaDA nie_large_2025, DiffusionGemma diffusiongemmateam_diffusiongemma_2026
- Learning after training: tandon_endend_2025, behrouz_nested_2025, survey hou_continual_2026
- Interpretability: https://transformer-circuits.pub/2025/attribution-graphs/biology.html (vendor)
- Latent reasoning: Coconut hao_training_2024, critique cui_how_2026

### Who gets to defend themselves?

Position of the talk: Europe needs sovereign, unrestricted models for defence. Slides are a first version, to be expanded.

Sources: linked on the slides

Careful:
- Hugging Face says explicitly that this is "not an argument against safety measures on hosted models"
- AISI's simulated networks had no active defenders, and only 10 to 12 attempts each
- Europe is not empty-handed: Mistral Large 4 (open weights, October 2026), and ENISA also has access to OpenAI's cyber models
- No proven state-planted backdoor in a Chinese model

### Recap

Follow one prompt through the whole talk: harness, prefill, stack, decode, tool call, back into the harness. At each stop, name the bottleneck.

## Dropped from the 2023 version
Dropout, ODE interpretation, nonlinearity quote, in-context optimization, Sparse Transformer, patient distillation, honorable mentions, BERT, GPT-4 rumours, GATO, latent space physics, "progress is exponential", memorizing transformers, plugins, Reflexion, AutoGPT, simulacra, ChatGPT screenshots, thesis goals
