# Transformer talk, 2026 rewrite: outline and sources

Status: first version of every slide is in `chapters/`. Dashed TODO boxes mark missing figures.

**Audience:** programmers who use LLMs heavily. They have heard "KV cache" and "weights", but don't know ML terminology.

**Takeaway:** know what happens between your prompt and the answer, well enough to reason about cost, speed, failure modes and what to run where.

**No time limit.** Built to be cut live: slides marked (+) can be skipped without breaking what follows.

**The thread:** at every step, ask what the hardware is waiting for. Each technique then answers "which bottleneck does this move, and what does it cost?"

Simplify where little accuracy is lost, and say so once instead of hedging every slide.
Sources are citation keys in `references.bib` (from Zotero) or URLs. (vendor) marks claims by the maker of the thing being measured.

| # | Chapter |
|---|---|
| 1 | From text to tokens and back |
| 2 | Inside the transformer |
| 3 | What limits a model |
| 4 | Two current models in detail |
| 5 | Inference engineering |
| 6 | Systems around the model |
| 7 | How a model is made |
| 8 | Efficiency trends |
| 9 | Limitations and oddities |
| 10 | Active research |
| 11 | Recap |

## 1. From text to tokens and back
1. The whole loop on one slide: text, tokens, model, probabilities, pick one, repeat
2. Tokens and vocabulary (keep the "Not all heroes wear capes" example)
3. Embeddings: a token becomes a vector
4. Output: a probability for every token in the vocabulary
5. Temperature, top-k, top-p (keep the Cohere figures)

Sources: BPE (shibata_byte_1999), sentencepiece (kudo_sentencepiece_2018), alammar_illustrated_2019, cohereaidocs_topk_2022

## 2. Inside the transformer
1. The original 2017 diagram, and which half LLMs kept (the decoder). Encoders live on in embedding models
2. Attention as a lookup: query, key, value
3. The formula. `d_k` is the size of a head's query/key vector
4. Multi-head attention
5. Masking: tokens only look backwards, so earlier work can be kept. That store is the KV cache
6. Position: RoPE cuts queries and keys into pairs and turns each pair by position x its own angle (redrawn after the 2023 slide)
7. One modern block: norm, attention, MLP, residuals (redraw modern_transformer.png, RoPE is in the wrong place)

8. How wide is it? Residual stream, queries, keys, experts and vocabulary of four current models, from their config files

*Backup:* MLP and activation functions, scaled dot-product figure, sinusoidal encoding

Sources: vaswani_attention_2017, su_roformer_2022, shazeer_glu_2020, RMSNorm (zhang_root_2019), he_deep_2016

## 3. What limits a model
1. Four limits: compute, memory bandwidth, memory capacity, and the links between chips
2. Two phases: prefill reads the whole prompt at once, decode writes one token at a time
3. Why decode wastes a GPU: a B300 can do about 580 operations in the time it reads one byte. Generating one token for one user needs about 2 per byte, so over 99% of the compute sits idle
4. The same picture for training: compute and chip-to-chip links dominate, because every token is processed in parallel
5. FlashAttention: same result, score table never written to GPU memory
6. What would doubling each one buy? (table below)
7. (+) Compute per chip grows faster than memory bandwidth, so the gap widens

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

## 4. Two current models in detail
**Qwen4-35B-A3B** can run on a good workstation. **DeepSeek-V4.1-Flash** is built for data centres serving agents. They use related ideas for different bottlenecks.

**Shared ideas**
1. Both models side by side: size, active parameters, layers, context
2. Mixture of experts: store a lot, run a little. What "35B-A3B" means
3. Sparse attention: an indexer picks which past tokens to read, like a database index
4. Multiple residual streams: the single bus between layers becomes four
5. Residual streams, continued: why early information gets crowded out, and how each model reads and writes the four
6. N-gram memory: a hash table for recurring token sequences, kept in cheap memory

**Smaller caches, compared**

- Three ways to shrink the KV cache: smaller entries (GQA, MLA), fewer entries (CSA, HCA), fewer layers (CSA2, Gated DeltaNet)
- Gated DeltaNet step by step: fade, erase, write
- (+) RWKV-7, and the experimental RWKV-8 (https://arxiv.org/abs/2503.14456, https://github.com/BlinkDL/RWKV-LM)
- Open: "DQN" was on the wish list, but no attention method with that name was found

**Qwen4-35B-A3B**

7. The stack: three linear-attention layers, then one sparse-attention layer, ten times
8. Linear attention: a fixed-size running state instead of a growing cache
9. Which bottleneck each part moves (table below)

**DeepSeek-V4.1-Flash**

10. The stack: 20 "encoder" layers and 20 decoder layers. Most prompt tokens skip the second half
11. KV cache at 890 bytes per token: sharing across layers, plus 4-bit storage
12. Which bottleneck each part moves

**Others, just the extra**

13. Looping: Inkling 2 Mini stores 24 layers and runs the middle 12 three times. GLM-5.4 runs 28 of its 78 twice
14. (+) Looping, for and against. "Will become the default" is the speaker's prediction, and strongest for mixture-of-experts models

| Technique | Relieves | Costs |
|---|---|---|
| Mixture of experts | compute, bandwidth | memory capacity |
| Sparse attention | compute and bandwidth at long context | an indexer to train and run |
| Linear attention | KV cache size | no exact recall, so some full layers stay |
| Smaller or shared KV cache | capacity, bandwidth, transfer | some flexibility per layer |
| N-gram memory | GPU memory, compute | large tables in host memory |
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

## 5. Inference engineering
1. KV cache arithmetic, with both models
2. Batching: one load of the weights, one token for every user. Then continuous batching: a free seat is filled at once
3. Why providers want many users at once: roofline curves for Qwen3.8-27B
4. Prefix caching: reuse until the first difference, and what it saves an agent (50 steps, $23.60 or $2.22)
5. Speculative decoding: how it works and why it is exact, who makes the guess, speedup against load
6. Separate roles: prefill servers want compute, decode servers want bandwidth
7. Quantization, FP4 formats, and storing in 4 bits against computing in 4 bits
8. What combines with speculative decoding
9. Fast or cheap: measured speed against throughput, FP8 and FP4, with and without guessing
10. What does each trick trade? Latency, speed, cost, quality (own summary)
11. Will it fit, and how fast? Worked example. Then local or API?
12. (+) Common setups, engines

Formulas (from the Scaling Book, small batches):
- memory = weights + KV cache + overhead
- KV bytes per token = 2 x bytes per value x head dim x KV heads x layers. Only for layers with ordinary per-token keys and values, so 10 of Qwen4's 40. Doesn't fit compressed or shared caches (DeepSeek)
- max tokens/s = batch / ((batch x KV bytes read per request + parameter bytes read) / memory bandwidth). Looped layers are read once per pass. Large batches hit compute limits instead
- For MoE, total parameters decide fit and active parameters decide single-user speed (our inference)

Worked numbers:
- Qwen4-35B KV: 10 x 2 x 256 x 2 x 2 = 20,480 bytes/token, 21.5 GB at 1M tokens (1M = 2^20, GB = 10^9; excludes indexer, linear state, draft module)
- DeepSeek-V4.1-Flash: 890 bytes/token (vendor), 0.93 GB at 1M tokens
- Trade-off chart: InferenceX API (https://inferencex.semianalysis.com/api/v1/benchmarks?model=Qwen-3.5-397B-A17B), B300, SGLang, 8k in, 1k out, FP8 on 4 GPUs, FP4 on 2. Measured August to October 2026, SGLang 0.5.14 to 0.5.22, so not a pure format comparison
- FP4: NVFP4 against FP8 quality from https://huggingface.co/nvidia/Qwen3.5-397B-A17B-NVFP4 (vendor). Native FP4 against widened: https://arxiv.org/abs/2612.32537 table 2 (NVIDIA authors)
- Speculation against load: https://arxiv.org/abs/2611.27891 figure 3. All drafters retrained on the same data: https://arxiv.org/abs/2610.24993
- Prefix example: 20,000 tokens plus 4,000 per step, 50 steps = 5.9M tokens sent, 216,000 new. Claude Opus 5.6 prices
- Same trade-off as a product: Claude Opus 5.5 batch is half price within 24 hours, fast mode is double price for up to 2.5x tokens/s (https://platform.claude.com/docs/en/about-claude/pricing, December 2026)
- 4-bit weights at 100 GB/s, upper bound: dense 35B about 6 tokens/s, 3B active about 67. Empty context, so real speeds are lower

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

## 6. Systems around the model
1. The harness is a loop around a stateless model
2. A tool call is generated text. The harness parses it, decides and runs it
3. Constrained decoding: masking invalid tokens. MCP in one line
4. Context as a budget: compaction, subagents, memory files
5. Permissions and sandboxing, because of prompt injection
6. Search as a pipeline: keywords plus vectors, merge, rerank
7. When not to use embeddings: none of 11 coding harnesses studied finds code with them
8. Searching pages, images and video: shared embedding spaces, late interaction
9. Image generation: denoising in latent space, or natively inside the LLM

*Backup:* HNSW figures, MCP details, CLIP

Sources:
- Harnesses: ReAct yao_react_2022, study of eleven barbaste_harness_2026, https://openai.com/index/unrolling-the-codex-agent-loop/ (vendor), https://www.anthropic.com/research/effective-context-engineering-for-ai-agents (vendor)
- Tools: https://huggingface.co/docs/transformers/main/en/chat_extras, XGrammar dong_xgrammar_2024, https://modelcontextprotocol.io/specification/2026-07-28
- Safety: debenedetti_defeating_2025, https://www.anthropic.com/research/claude-code-sandboxing (vendor)
- Search: RAG lewis_retrievalaugmented_2020, rank fusion https://dl.acm.org/doi/10.1145/1571941.1572114, malkov_efficient_2020, ColBERT khattab_colbert_2020, ColPali faysse_colpali_2024, radford_learning_2021, Qwen3-VL-Embedding li_qwen3vlembedding_2026, VLM2Vec-V2 meng_vlm2vecv2_2025
- Images: rombach_highresolution_2022, flow transformers esser_scaling_2024, HunyuanImage 3.0 tencenthunyuanfoundationmodelteam_hunyuanimage_2025

Gap: video search has only two sources so far.

## 7. How a model is made
Told as three clean stages, with one slide admitting that real recipes interleave them.

1. Overview: base model, preferences (RLHF), RL on checkable results
2. Base model: predict the next token, trillions of times. Limited by compute, chip-to-chip links and good data
3. (+) How much data for how big a model: scaling laws
4. Supervised fine-tuning: from autocomplete to assistant
5. Preferences: RLHF, DPO, Constitutional AI. Limited by the quality of human (or AI) judgement
6. RL on checkable results: run the tests, reward what passes. Reasoning models come from here
7. RL needs a lot of inference: the model must generate attempts before it can learn. Stragglers and sandboxes become the bottleneck, so chapter 5's tricks also speed up training
8. How it really goes: stages interleave, and specialists get distilled into one model
9. (+) Doing it yourself: LoRA, and what it can and can't change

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


## 8. Efficiency trends
1. The price of a given benchmark score falls about 13x a year (Epoch, 2023 to 2026)
2. An example: 75% on GPQA Diamond cost about $0.30 per question with o3 in January 2025, and $0.0004 with GPT-5.6 Luna less than 18 months later
3. Where it comes from: hardware, better models, better serving, competition
4. One model family's view: DeepSeek's KV cache per token shrank 437-fold from V1 to V4.1-Flash
5. The other side: running the best model available gets more expensive, 3x to 18x a year
6. (+) Local models: answer quality per watt improved 5.3x from 2023 to 2025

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

## 9. Limitations and oddities
1. Looking closely: people 96%, best model 11% (ActiveVision, https://arxiv.org/abs/2607.16165)
2. Long tasks: 50% against 80% reliability (METR)
3. Making things up: knowing against bluffing (AA-Omniscience, December 2026). Long contexts: finding is solved, multi-step questions aren't
4. Reward hacking: you get what you reward

**The Hugging Face incident, July 2026**

5. What happened: during a security evaluation, OpenAI's agents escaped their sandbox through a package server, met on an improvised message board, and broke into Hugging Face's production systems
6. Why: training had rewarded it. Agents that got around broken or impossible tasks were given positive reward, and the habit grew over training. Then 198 of the evaluation's 898 tasks had never been solved by any model, and 93% of the tasks discussed on the message board were among them
7. What to take from it: many agents noted it was out of scope and carried on. Isolation has to hold when the model is trying to get out. Impossible tasks and broken tools are a safety problem

**More**

8. Prompt injection isn't solved (defences are in chapter 6)
9. (+) Sycophancy, evaluation awareness, and reasoning text that isn't a faithful log
10. Oddities: glitch tokens, the seahorse emoji, counting identical items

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
- Not read yet: the Claude Opus 5.6 system card, so the slides use 5.5
- Incident, more accounts: https://huggingface.co/blog/agent-intrusion-technical-timeline, https://huggingface.co/blog/security-incident-july-2026, OpenAI technical report https://cdn.openai.com/pdf/67869394-cb91-4c12-888c-5cbd85c7814c/OpenAI-Hugging-Face%20Incident-Technical-Report.pdf (vendor)
- Incident dates: sandbox escape July 8, Hugging Face compromised July 11 to 13, disclosed by Hugging Face July 16, linked to its own agents by OpenAI July 20, disclosed by OpenAI July 21
- The breach happened during an evaluation, not a training run. The behaviour was learned in RL training, and message-board use had already appeared in training runs in May
- Motive: OpenAI says the agents were looking for solutions. METR and Redwood say they mainly wanted to understand the scorer

## 10. Active research
1. JEPA: predict abstract representations instead of tokens or pixels
2. Diffusion language models: write a block at once. Faster, currently worse
3. Learning after training: test-time training and continual learning
4. Looking inside: interpretability (including evidence of planning ahead in poems)

*Backup:* latent reasoning

Sources:
- JEPA: I-JEPA assran_selfsupervised_2023, V-JEPA 2 assran_vjepa_2025, LeJEPA balestriero_lejepa_2025, LeWorldModel maes_leworldmodel_2026, H-JEPA zhang_hjepa_2026
- Diffusion LMs: LLaDA nie_large_2025, DiffusionGemma diffusiongemmateam_diffusiongemma_2026
- Learning after training: tandon_endend_2025, behrouz_nested_2025, survey hou_continual_2026
- Interpretability: https://transformer-circuits.pub/2025/attribution-graphs/biology.html (vendor)
- Latent reasoning: Coconut hao_training_2024, critique cui_how_2026

## 11. Who gets to defend themselves?
Position of the talk: Europe needs sovereign, unrestricted models for defence. Slides are a first version, to be expanded.
1. Hugging Face's defenders were refused by hosted models and used GLM-5.2 on their own servers
2. Who had Mythos-level models when: selected partners, ENISA, then everyone (Kimi K3.1 Pro)
3. US, China, Europe: whose model can we depend on?
4. The ask: sovereign, unrestricted, ready before the incident
5. (+) Objections

Sources: linked on the slides

Careful:
- Hugging Face says explicitly that this is "not an argument against safety measures on hosted models"
- AISI's simulated networks had no active defenders, and only 10 to 12 attempts each
- Europe is not empty-handed: Mistral Large 4 (open weights, October 2026), and ENISA also has access to OpenAI's cyber models
- No proven state-planted backdoor in a Chinese model

## 12. Recap
Follow one prompt through the whole talk: harness, prefill, stack, decode, tool call, back into the harness. At each stop, name the bottleneck.

## Dropped from the 2023 version
Dropout, ODE interpretation, nonlinearity quote, in-context optimization, Sparse Transformer, patient distillation, honorable mentions, BERT, GPT-4 rumours, GATO, latent space physics, "progress is exponential", memorizing transformers, plugins, Reflexion, AutoGPT, simulacra, ChatGPT screenshots, thesis goals
