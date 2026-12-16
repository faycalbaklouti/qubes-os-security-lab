# Making LLM-written prose clearer: what the evidence says

Research report for the PR, issue, commit-message and mail writing pipeline. Compiled 15 Dec 2026.

How to read this. Every quote was copied from the page as fetched on 15 Dec 2026 (arXiv abstract or HTML pages, ACL Anthology, PMC, vendor docs). Where a number sits in an arXiv page's math markup, I read it from that markup and say so. Pages I could not fetch are listed at the end and are not quoted. Most academic results come from 2023-2025 models (GPT-4/4o, Claude 3.x, Llama 3, Qwen); the vendor pages describe the models our writers run now (Claude Fable 5.1/5.2, Opus 5/5.5, GPT-6.3). Evidence labels used: peer-reviewed (venue named), preprint, vendor guidance (the vendor's own testing, not independently checked), community catalogue, practitioner documentation.

## Bottom line

1. The number of rules is itself a defect. Compliance with all of N instructions falls roughly as the product of per-instruction success. With 10 simple rules, prompt-level compliance checked by code was 0.213 in Harada et al.'s judge-comparison table, while a GPT-4o judge reported 0.657 for the same outputs; at 500 rules the best 2025 model met 68% of them, and most failures were silent omissions (IFScale). Coding-agent context files are obeyed, yet do not raise task success and add over 20% cost (Gloaguen et al. 2026).
2. The vendors of our writer models tell us to delete much of what our files contain: hard style limits that "can make its prose choppy", accumulated cautions, absolute "never" rules without scope and reason, and anti-formatting language (Anthropic's Fable 5.2 and 5.1 guides). OpenAI's GPT-6.3 guide says to remove broad formatting instructions one at a time and compare.
3. Prohibitions are the weakest form for wording rules. Naming a forbidden word or topic primes it, and the rebound grows with longer, distracting context (five independent studies, all on older or small models).
4. Prompt style leaks into output style (Anthropic guidance; LLMs over-converge to the style of their input). Rule files written as bold-label bullets with long parentheticals model the register we don't want.
5. Surface tells are symptoms. They drift between model versions (Wikipedia now lists em dashes as a "historical" indicator) and removing them hides the real problem. What expert readers call slop tracks relevance, density and verbosity (Shaib et al.), and LLM prose differs in grammar (participial clauses, nominalisations) that word lists do not catch (Reinhart et al., PNAS).
6. LLM judges are weak and biased where our council and A/B judges operate: near chance on writing quality, with a preference for AI text (Chakrabarty et al., COLM 2025); style bias toward markdown is the largest judge bias measured (TMLR 2026); judges favour models similar to themselves, so a judge from another family is not enough (Goel et al. 2025); pairwise verdicts flip under distractors in about 35% of cases versus 9% for absolute scores.
7. Critique-and-revise loops drift away from human judgment, vague "improve it" feedback plateaus or reverses, and LLM editors rewrite more than asked and change meaning. Anthropic: a reviewer asked to find problems "will always find something".
8. Comprehension can be tested cheaply, but model readers over-estimate it. Simulated readers "found" information that humans said was not there, and LLM-written summaries rated as good as human ones led to worse human comprehension.
9. The maintainers' complaint is measurable: agent PR descriptions had a median of 355 words against 56 for human PRs in the same projects (Watanabe et al. 2025). Length against a human baseline from the target repository is a cheap metric.

## 1. Instruction load

### 1.1 IFScale: "How Many Instructions Can LLMs Follow at Once?" (Jaroslawicz, Whiting, Shah, Maamari)
URL: https://arxiv.org/abs/2507.11538 (HTML https://arxiv.org/html/2507.11538). 2025. Preprint.

Finding: "even the best frontier models only achieve 68% accuracy at the max density of 500 instructions." "Models overwhelmingly err toward omission errors as instruction density increases." Bias toward early instructions starts near zero; primacy effects "peak around 150-200 instructions, then level off or decrease at extreme densities", and "while packing more important instructions towards the beginning of a prompt may help, it becomes a less effective strategy once extreme densities are reached." Three decay shapes: threshold (o3, gemini-2.5-pro, near-perfect "through 150 or more instructions"), linear (gpt-4.1, claude-3.7-sonnet), exponential (gpt-4o, llama-4-scout). Report coherence mostly held, except for o3 and o4-mini.

Measured: 20 models from 7 providers; 10 to 500 keyword-inclusion instructions in a business-report task; regex scoring; 5 seeds.

Strength: controlled and deterministic, but simple instructions. The authors: results "may not generalize to other task types or domains, or more complex instruction types." No newer models have been published; Benchmark Almanac lists the last model added in June 2025 (https://www.benchmarkalmanac.com/benchmarks/ifscale/).

Implication for our pipeline: a writer given hundreds of rules drops some without telling us, so rule count, not only wording, has to come down.

### 1.2 ManyIFEval and StyleMBPP: "When Instructions Multiply" (Harada et al.)
URL: https://aclanthology.org/2025.findings-emnlp.896/ and https://arxiv.org/abs/2509.21051. 2025. Peer-reviewed (Findings of EMNLP 2025). The ICLR 2025 "Curse of Instructions" page on OpenReview (https://openreview.net/forum?id=mJa2rDzIRw) could not be fetched (see the end), so this paper by Harada et al. on the same question is used in its place.

Finding: "performance consistently degrades as the number of instructions increases." A rule that is easy alone becomes hard in company: the "Characters per line" rule is met 99% (Gemini 1.5 Pro) and 97% (Claude 3.5) of the time alone, but "their performance drops dramatically to 20% and 2% respectively when this instruction is combined with five other instructions." One of its estimators treats all-rules success as the product of per-rule success; a logistic model on instruction count predicts it "with approximately 10% error". LLM judging hides the decline: at 10 instructions, rule-based prompt-level accuracy is 0.213 while a GPT-4o judge of the same outputs reports 0.657; "LLM-as-a-Judge tends to inflate accuracy scores".

Measured: 10 LLMs, including Gemini 1.5 Pro, Claude 3.5, Gemma 2 and Llama 3.1; up to 10 non-conflicting, programmatically verifiable instructions for text and 6 for code.

Strength: peer-reviewed and controlled; instructions are format constraints, not prose quality.

Implication for our pipeline: by the product model (my arithmetic), 300 rules each followed 99% of the time give about a 5% chance of a fully compliant text, and LLM critics asked "were the rules followed?" will overstate compliance, so checkable rules belong in code.

### 1.3 "Evaluating AGENTS.md: Are Repository-Level Context Files Helpful for Coding Agents?" (Gloaguen, Mündler-Sasahara, Müller, Raychev, Vechev)
URL: https://arxiv.org/abs/2602.11988. 2026 (v3, Sep 2026). Preprint.

Finding: "providing context files does not generally improve task success rates, while increasing inference cost by over 20% on average." The instructions were obeyed and obeying them cost effort: "instructions in context files are well followed. This leads to increased exploration, testing, and reasoning by coding agents". "We hypothesize that these additional instructions make the task harder" (LLM-generated files raised GPT-5.2 reasoning tokens by 22% on SWE-bench). Advice: "Human-written context files should only include instructions required for coding agents that are not already present in the README". A separate ablation (Khatri, https://arxiv.org/abs/2607.27250, 2026, 288 runs) found context strategy "does not measurably move correctness on either agent".

Measured: SWE-bench with generated files, plus a new set of issues from repositories with developer-written files; several agents and models.

Strength: two preprints agreeing; coding tasks, not writing.

Implication for our pipeline: standing instruction files can be followed faithfully and still not improve the result, so each rule should be kept only if it measurably changes our texts.

### 1.4 Long inputs: the middle is used least, and quality drops early
Sources: Liu et al., "Lost in the Middle", https://arxiv.org/abs/2307.03172 (TACL; arXiv 2023); Levy, Jacoby, Goldberg, "Same Task, More Tokens", https://arxiv.org/abs/2402.14848 (ACL 2024); Hong, Troynikov, Huber, "Context Rot", https://research.trychroma.com/context-rot (Chroma technical report, 14 Jul 2025).

Finding: "performance is often highest when relevant information occurs at the beginning or end of the input context, and significantly degrades when models must access relevant information in the middle of long contexts, even for explicitly long-context models." Levy: models "quickly degrade in their reasoning capabilities, even on input length of 3000 tokens", with an average "drop in accuracy from 0.92 to 0.68" (numbers from the page's math markup). Chroma, 18 models including GPT-4.1, Claude 4 and Gemini 2.5: "model performance degrades as input length increases, often in surprising and non-uniform ways."

Measured: retrieval, QA and reasoning with padded inputs; not instruction following.

Strength: peer-reviewed (first two) plus an industry report; a well-replicated effect.

Implication for our pipeline: 40,000 words of rules (on the order of 50,000 tokens) puts most rules in the region models use least; put the facts, the task and the few writing rules last and leave the rest out of the writer's context.

### 1.5 Constraint order (Zeng et al., "Order Matters")
URL: https://arxiv.org/abs/2502.17204. 2025. Preprint.

Finding: "LLMs are more performant when presented with the constraints in a ``hard-to-easy'' order." (quote marks as on the abstract page)

Measured/strength: a probing task with a constraint-difficulty index, across LLMs of several sizes; preprint.

Implication for our pipeline: whatever rules survive should be ordered by difficulty, hardest first.

### 1.6 Negative instructions ("don't do X")
Sources and quotes:
- Jang, Ye, Seo, "Can Large Language Models Truly Understand Prompts? A Case Study with Negated Prompts", https://arxiv.org/abs/2209.12711 (2022, preprint). OPT, GPT-3 and InstructGPT on 9 tasks: "all LM types perform worse on negated prompts as they scale".
- Castricato et al., "Suppressing Pink Elephants with Direct Principle Feedback", https://arxiv.org/abs/2402.07896 (2024, preprint): "Paradoxically, mentioning that topic in the LLM’s prompt makes the model more likely to mention it even when instructed not to". Baseline OpenHermes models "bring up the Pink Elephant as often or more often when told to avoid it". Fine-tuning (DPF) fixed this for a 13B model.
- Mann et al., "Don't Think of the White Bear", https://arxiv.org/abs/2511.12381 (2025, preprint): "rebound consistently arises immediately after negation and intensifies with longer or semantic distractors, while repetition supports suppression."
- Rana, "Semantic Gravity Wells: Why Negative Constraints Backfire", https://arxiv.org/abs/2601.08070 (2026, single author, one model, Qwen2.5-7B-Instruct, 40,000 samples): violations rise "from 5% of samples at low pressure to 44% at high pressure"; "Naming a forbidden word can prime the model to produce it, but most failures are better described as suppression that never takes hold in the final layers."
- Potham, https://arxiv.org/abs/2506.02357 (2025, workshop preprint): "P3 (positively framed) achieved near-perfect adherence across all models, while negatively framed P1/P2 showed high variance." Confounded: different rules, not a controlled framing test.

Strength: same direction across five independent studies, but small or older models and no study of a frontier model given a long ban list for prose. A well-supported mechanism, not an effect size for our writers.

Implication for our pipeline: a ban list in the writer's prompt names the very phrases we don't want, so it belongs in the checker; the writer should get positive descriptions and examples.

## 2. Prompt style shaping output style

### 2.1 Anthropic, "Prompting best practices"
URL: https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/claude-prompting-best-practices. Current page (accessed 15 Dec 2026). Vendor guidance.

Finding: "Tell Claude what to do instead of what not to do Instead of: “Do not use markdown in your response” Try: “Your response should be composed of smoothly flowing prose paragraphs.”" "The formatting style used in your prompt might influence Claude’s response style." "For example, removing markdown from your prompt can reduce the volume of markdown in the output." On reasons: "Providing context or motivation behind your instructions, such as explaining to Claude why such behavior is important, can give Claude more information about your goals". Its example replaces "NEVER use ellipses" with a sentence saying the text goes to a text-to-speech engine, and adds: "Claude can generalize from the explanation." On examples: "Examples are one of the most reliable ways to steer Claude’s output format, tone, and structure." "Diverse: Cover edge cases and vary enough that Claude doesn’t pick up unintended patterns." "Include 3–5 examples for best results." On placement: "Queries at the end can improve response quality by up to 30 percent in tests, especially with complex, multidocument inputs." On emphasis: Claude Opus 4.5 and 4.6 "are also more responsive to the system prompt than previous models", so prompts written against undertriggering "might now overtrigger", and "The fix is to soften any aggressive language."

Measured: internal testing; one number given (30%).

Strength: vendor guidance for the models we use; not peer-reviewed.

Implication for our pipeline: our files go against most of this (mostly prohibitions, written in the dense bullet style we don't want back, heavy emphasis, parentheticals that record who asked rather than why it helps the reader), so a rewrite in plain, positive, reasoned prose with 3-5 real examples is the vendor-backed fix.

### 2.2 Anthropic, "Prompting Claude Fable 5.2"
URL: https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-fable-5-2. 2026. Vendor guidance with some effect sizes.

Finding: "Style rules for writing: Claude Fable 5.2 follows them closely, so a hard limit such as “one instruction per sentence, in 20 words or fewer” can make its prose choppy. Remove the rules you no longer need". "Memory files, notes, and instruction files collect cautions over time, and the model might have written some of them itself. Before you migrate, delete cautions whose reason no longer holds, and rewrite absolute rules with their scope and reason." "The model treats an instruction that contains “never” as absolute." Rules reach past their scope: listing outside messages as needing approval "led the model to hold back about half of its routine requests", and "A rule that limits scope doesn’t cancel it" (code was still consolidated "in more than half of runs" despite "No drive-by refactors, renames or cleanups"). Its suggested writing block starts "Write for an intelligent but low-context reader. The person reading has not seen your tool calls, your reasoning or the files you opened" and asks to "Put the key points in the first few sentences." "In Anthropic’s testing on agentic tasks, the text made final reports less dense and reduced the number of semicolons." Also: "A closing PR summary from Claude Fable 5.2 often left out small changes, so review the reported diff and the summary." "Early testers rated Claude Fable 5.2’s writing above Claude Fable 5.1’s and similar in clarity to Claude Opus 5.5’s."

Strength: vendor's own testing on the exact model.

Implication for our pipeline: our sentence-length caps and many "never" rules are the kind this page says to delete or rewrite with scope and reason. Its default reader is "low-context", but maintainers know the code and lack only our investigation, so the audience sentence must be ours.

### 2.3 Anthropic, "Prompting Claude Fable 5.1"
URL: https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-fable-5-1. 2026. Vendor guidance (also checked by the requester).

Finding: "Claude Fable 5.1’s writing has few stock phrases and little unexplained jargon. In some cases, though, its prose is denser than Claude Fable 5’s: sentences run longer and there are fewer paragraph breaks. An instruction that defines the anti-pattern, mannered prose, helps." The suggested definition carries its reason: "The phrases exist to display the writer, not to convey the idea, and readers can tell." On formatting: "Earlier models overused bullets and bold in chat, and many prompts carry anti-formatting rules written to reduce that. Claude Fable 5.1 tends toward the opposite", so "If your prompt contains anti-formatting language, remove it or replace it with a rule that says when specific formatting is appropriate". For another behaviour (unmarked quoting of sources) it recommends "one complete example of a correct response" plus "a sentence explaining why the response is correct."

Strength: vendor testing on the exact model; no numbers for these items.

Implication for our pipeline: on Fable 5.1 our anti-tell and anti-formatting rules target defects the model rarely has, while its real defect (long, dense sentences) needs one defined anti-pattern.

### 2.4 Anthropic, "Prompting Claude Opus 5"
URL: https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-opus-5. 2026. Vendor guidance. The Opus 5.5 page (prompting-claude-opus-5-5) lists differences from Opus 5 in effort, thinking and progress updates; I found no newer length guidance there.

Finding: "Claude Opus 5’s default user-facing responses run longer than prior Opus models’." "lowering effort can reduce thinking volume without reliably shortening the visible response." "In a long system prompt, pair the instruction with a short reminder near the end of the prompt". "Positive examples of the communication style you want tend to be more effective than instructions about what not to do." "files that Claude Opus 5 writes to disk (reports, Markdown documents, summaries) are often longer than on prior models." Explicit verification steps "cause over-verification on Claude Opus 5, and removing them reduces wasted tokens with no loss in quality."

Strength: vendor testing; no numbers given.

Implication for our pipeline: Opus-written texts need a positive length target at the end of the prompt (for example "about as long as the example PRs") and examples rather than bans.

### 2.5 Claude Code, "Best practices"
URL: https://code.claude.com/docs/en/best-practices. Accessed 15 Dec 2026. Vendor documentation.

Finding: "Claude Code loads CLAUDE.md into every session, which means every line in it takes a little of Claude’s attention on every task, whether it’s relevant or not." "The memory guide recommends staying under 200." "If Claude keeps ignoring a line that is in CLAUDE.md, adding IMPORTANT probably won’t fix it. Either the file has grown long enough that the line gets lost, or the line is a rule that can’t have exceptions, in which case it belongs in a hook." On review loops: "A reviewer that’s asked to find problems will always find something. If you fix every finding, you end up with extra abstraction layers and tests for cases that can’t happen."

Strength: vendor documentation from product experience; no data shown.

Implication for our pipeline: about 200 lines is the vendor's ceiling for always-loaded instructions; rules without exceptions belong in deterministic checks; and a council told to find problems will always produce edits, so "answer every point" grows texts.

### 2.6 Anthropic, "Effective context engineering for AI agents"
URL: https://www.anthropic.com/engineering/effective-context-engineering-for-ai-agents. 29 Sep 2025. Vendor engineering blog (experience, no data).

Finding: "Context, therefore, must be treated as a finite resource with diminishing marginal returns." "teams will often stuff a laundry list of edge cases into a prompt in an attempt to articulate every possible rule the LLM should follow for a particular task. We do not recommend this. Instead, we recommend working to curate a set of diverse, canonical examples".

Implication for our pipeline: replace most of the rule text with a few canonical texts per output type.

### 2.7 OpenAI, "GPT-5 prompting guide"
URL: https://developers.openai.com/cookbook/examples/gpt-5/gpt-5_prompting_guide. 7 Aug 2025 (now marked archived). Vendor guidance.

Finding: "a new API parameter called verbosity, which influences the length of the model’s final answer, as opposed to the length of its thinking." "GPT-5 is trained to respond to natural-language verbosity overrides in the prompt for specific contexts". "poorly-constructed prompts containing contradictory or vague instructions can be more damaging to GPT-5 than to other models, as it expends reasoning tokens searching for a way to reconcile the contradictions rather than picking one instruction at random." Cursor's fix for verbose status text: low verbosity globally, high verbosity only inside code tools.

Measured: partner experience (Cursor); no numbers.

Implication for our pipeline: big rule sets collect tensions (for example "keep it short" next to "include anything that helps a reviewer verify"), and a model that tries to satisfy both adds text.

### 2.8 OpenAI, "Using GPT-6.3"
URL: https://developers.openai.com/api/docs/guides/latest-model. Accessed 15 Dec 2026. Vendor guidance.

Finding: "Start with your existing prompt. Try removing broad instructions about formatting, coding style, and frontend design one at a time." "Compare each change on the same tasks with the reasoning settings you use in production." "When your application turns internal notes into a message, include the intended audience and purpose with the request." "Distinguish between context that helps you write and information that belongs in the communication. Leave out irrelevant background, internal deliberations, and information the user would not reasonably intend to share with this audience."

Measured: none reported; vendor guidance for its current model.

Implication for our pipeline: hand the writer a separate list of facts meant for the maintainer, mark lane notes as background, and ablate our rules one at a time on a fixed item set.

### 2.9 Google, Technical Writing Two: "Using large language models (LLMs) in technical writing"
URL: https://developers.google.com/tech-writing/two/llms. Last updated 30 Sep 2025. Course material (expert guidance, no data).

Finding: "LLM responses are typically a lot of bulleted lists connected by short paragraphs." "LLM responses tend to be too long." "Prompts should specify the target audience." "if you like the style of another document, you can attach that document to the prompt and tell the LLM to mimic its style". "it can be more efficient to edit the very good response yourself rather than endlessly refine the prompt." "Clear technical writing is the byproduct of clear technical thought."

Implication for our pipeline: name the reader concretely (the maintainer of this package, who knows the code) and attach real texts from that repository as the style model.

### 2.10 Research on style carry-over
- Blevins, "Accommodation Goes Both Ways", https://arxiv.org/abs/2605.29278 (2026, preprint): on WildChat, "LLMs significantly overconverge toward their users on both function word and open-class features across eight languages"; "LLMs dramatically overfit to their users’ style". Measured on user turns, not system prompts.
- Freeburg, "The Last Fingerprint: How Markdown Training Shapes LLM Prose", https://arxiv.org/abs/2603.27006 (2026, preprint; 12 models, 5 providers): "when models are instructed to avoid markdown formatting, overt features (headers, bullets, bold) are eliminated or nearly eliminated, but em dashes persist"; "even explicit em dash prohibition fails to eliminate the artifact in some models".

Strength: preprints. I found no controlled study of system-prompt style carrying into output; that claim rests on vendor guidance (2.1).

Implication for our pipeline: writing instructions in the register we want back is cheap and plausible; overt formatting responds to an instruction, subtle tells do not, so subtle tells are better handled after generation.

## 3. Catalogues and measurements of LLM tells

### 3.1 Wikipedia, "Wikipedia:Signs of AI writing"
URL: https://en.wikipedia.org/wiki/Wikipedia:Signs_of_AI_writing. Living page (accessed 15 Dec 2026). Community catalogue from editors' cleanup work.

Finding: LLM output "tends to regress to the mean ; that is, the result tends toward the most statistically likely result that applies to the widest variety of cases." "The patterns listed here are also only potential signs of a problem, not the problem itself." "Please do not merely treat these signs as the problems to be fixed; that could just make detection harder." The page now files "Overuse of em dashes (2022–September 2026)" under historical indicators, "common in text generated by older AI models, but are much less frequent in newer models." It also notes LLM output "skews positive and verbose by default."

Strength: observational, large, maintained; no measurements.

Implication for our pipeline: tell lists age as vendors patch them, and scrubbing tells without fixing generic content just hides the problem that maintainers react to.

### 3.2 Kobak, González-Márquez, Horvát, Lause, "Delving into LLM-assisted writing in biomedical publications through excess vocabulary"
URL: https://arxiv.org/abs/2406.07016. Science Advances 11(27), 2025. Peer-reviewed.

Finding: "at least 13.5% of 2024 abstracts were processed with LLMs"; "the 2023–2024 excess words were not content-related nouns, but rather style-affecting verbs and adjectives that LLMs prefer." Excess frequency ratios: delves r=28.0, underscores r=13.8, showcasing r=10.7 (from the page's math markup).

Measured: over 15 million PubMed abstracts, 2010-2024.

Implication for our pipeline: the words readers link to LLMs are style words, so a word list is a valid checker input, but it is a corpus-level signal, not proof about one text.

### 3.3 Juzek and Ward, "Why Does ChatGPT “Delve” So Much?"
URL: https://arxiv.org/abs/2412.11385. COLING 2025. Peer-reviewed.

Finding: 21 focal words. "We fail to find evidence that lexical overrepresentation is caused by model architecture, algorithm choices, or training data." "While the model testing is consistent with RLHF playing a role, our experimental results suggest that participants may be reacting differently to “delve” than to other focal words"; "participants became wary of the word “delve” in the first sentence".

Measured: Llama 2 base versus chat per-word entropy; an exploratory online preference study.

Strength: suggestive; the authors call the experiment inconclusive.

Implication for our pipeline: if preference tuning creates the tells, banned words return as synonyms; bans treat the symptom.

### 3.4 Reinhart et al., "Do LLMs write like humans? Variation in grammatical and rhetorical styles"
URL: https://arxiv.org/abs/2410.16107. PNAS 122 (2025) e2422455122. Peer-reviewed.

Finding: "the instruction-tuned LLMs used present participial clauses at 2 to 5 times the rate of human text" and "nominalizations at 1.5 to 2 times the rate of humans"; GPT-4o "uses the agentless passive voice at roughly half the rate as human texts". These are "typical markers of more informationally dense, noun-heavy style of writing". Differences "are larger for instruction-tuned models than base models." A random forest on Biber features reached 66% on a 7-way source task (chance 14%), mostly confusing sizes of the same model.

Measured: parallel human and LLM corpora (Llama 3 variants, GPT-4o) from the same prompts.

Implication for our pipeline: much of the "LLM feel" is grammatical (participial add-on clauses, noun-heavy sentences), which a regex word list misses; the checker can count "-ing" add-on clauses and nominalisations per sentence, and examples should show verb-led sentences.

### 3.5 Shaib, Chakrabarty, Garcia-Olano, Wallace, "Measuring AI “Slop” in Text"
URL: https://arxiv.org/abs/2509.19163. 2025 (v3 Oct 2026). Preprint.

Finding: an expert-derived taxonomy with Information Utility (density, relevance), Information Quality (factuality, bias) and Style Quality (repetition, templatedness, coherence, fluency, verbosity, word complexity, tone). "binary “slop” judgments are (somewhat) subjective, but such determinations nonetheless correlate with latent dimensions such as coherence and relevance." In news: "Annotators find text that is verbose, off-topic, or that contains tonal/framing issues". "standard text metrics fail to capture annotator preferences, but that syntactic features can recover some performance." "capable reasoning LLMs also fail to reliably extract and identify “slop” in text".

Measured: span-level expert annotation of 150 news articles and 100 QA passages.

Implication for our pipeline: "too verbose" and "written for newcomers" are best read as relevance and density failures, which LLM critics detect poorly; test relevance directly by asking which maintainer question each sentence answers.

### 3.6 Shaib, Elazar, Li, Wallace, "Detection and Measurement of Syntactic Templates in Generated Text"
URL: https://arxiv.org/abs/2407.00211. EMNLP 2024. Peer-reviewed.

Finding: "most (76%) templates in model-generated text can be found in pre-training data (compared to only 35% of human-authored text), and are not overwritten during fine-tuning processes such as RLHF."

Measured: part-of-speech templates in model output against human references across tasks and models.

Implication for our pipeline: repeated sentence shapes are deep defaults; measure them with part-of-speech templates and counter them with varied examples.

### 3.7 Antislop framework, slop score and EQ-Bench (Paech et al.)
URLs: https://arxiv.org/abs/2510.15061 (2025, preprint); https://github.com/sam-paech/antislop-sampler ; https://github.com/sam-paech/slop-forensics ; https://eqbench.com/about.html (benchmark documentation).

Finding: "some slop patterns appear over 1,000x more frequently in LLM output than human text. The Antislop Sampler successfully suppresses 8,000+ patterns while maintaining quality, whereas token banning becomes unusable at just 2,000." "FTPO achieves 90% slop reduction while maintaining or improving performance"; "DPO suffers significant degradation in writing quality and lexical diversity despite achieving weaker suppression." The sampler "uses a backtracking mechanism to go back and retry with adjusted token probabilities when it encounters a disallowed word or phrase." EQ-Bench warns that "judges favour certain kinds of slop" and "What looks like slop to us may look like shakespeare to the judge"; the benchmark says it measures "one dimension of slop (overused phrases, via the slop score)".

Strength: preprint plus open tools; creative writing; the sampler needs logit access.

Implication for our pipeline: ban lists work at decoding time or as a post-hoc filter built against a human baseline from our target repositories; with closed models the equivalent is rejecting and regenerating only the offending sentence.

### 3.8 Sun, Yin, Xu, Kolter, Liu, "Idiosyncrasies in Large Language Models"
URL: https://arxiv.org/abs/2502.12150. ICML 2025. Peer-reviewed.

Finding: "we achieve 97.1% accuracy on held-out validation data in the five-way classification problem involving ChatGPT, Claude, Grok, Gemini, and DeepSeek." "These patterns persist even when the texts are rewritten, translated, or summarized by an external LLM".

Measured: fine-tuned embedding classifiers on outputs of five chat model families.

Implication for our pipeline: a "blind" A/B is not blind to the model family, and a second model's rewrite does not remove the first model's fingerprint.

## 4. Editing LLM text

### 4.1 Chakrabarty, Laban, Wu, "Can AI writing be salvaged?" (CHI 2025)
URL: https://arxiv.org/abs/2409.14509 (DOI https://doi.org/10.1145/3706598.3713559). 2025. Peer-reviewed.

Finding: professional writers agreed on seven defect types: cliché, unnecessary or redundant exposition, purple prose, poor sentence structure, lack of specificity and detail, awkward word choice and phrasing, tense inconsistency. "none of the LLMs used in our study (GPT4o, Claude-3.5-Sonnet, Llama-3.1-70b) outperform each other in terms of writing quality, revealing common limitations across model families"; "all 3 LLMs generate these idiosyncratic words/phrases". Expert edits: "Replacements are most frequent (74%), followed by deletions (18%) and insertions (8%)." Automatic detect-then-rewrite helped but fell short of experts: mean rank (1 = best) over 600 judgments was 2.55 for LLM text, 1.47 for writer-edited, 1.99 for LLM-edited. LLM editors "sometimes replace clichés with other clichés or fail to remove unnecessary exposition", and "The most challenging edit category is Lack of Specificity and Detail".

Measured: 18 writers, 1,057 paragraphs (LAMP corpus), mostly literary fiction.

Strength: peer-reviewed; creative domain, though exposition, structure and specificity transfer to technical text.

Implication for our pipeline: span-level detect-then-rewrite is the tested shape for an editing pass and gets about half way to an expert by mean rank, but the editor cannot supply missing specifics, so those must come from the fact sheet.

### 4.2 Chakrabarty, Laban, Wu, "AI-Slop to AI-Polish?" (COLM 2025)
URL: https://arxiv.org/abs/2504.07532. 2025. Peer-reviewed.

Finding: on the Writing Quality benchmark (4,729 judgments, five datasets) "all the LLMs used in zero-shot settings perform below or a few percentage points above a random baseline of 50%." Overall: GPT-4o 40.9, GPT-4o with five examples 54.3, o1 51.7, DeepSeek-R1 46.0, o3 64.3. "This confirms prior findings that LLMs used in LLM-as-a-judge settings tend to prefer AI-generation over human-writing". More in-context examples "did not lead to further gains". Trained reward models reached 74%, and revisions they selected were preferred by 9 writers "66% overall, and 72.2% when the reward gap is larger than 1 point."

Strength: peer-reviewed; judges are 2024-25 models.

Implication for our pipeline: a model choosing which of two texts is better written may be close to chance; generating several candidates and selecting with a scorer works only if the scorer is calibrated on human preferences.

### 4.3 LLMs do not make minimal edits
- Fang et al., "Is ChatGPT a Highly Fluent Grammatical Error Correction System?", https://arxiv.org/abs/2304.01746 (2023, preprint): fluent output "possibly due to its over-correction tendencies and not adhering to the principle of minimal edits."
- Abdulhai et al., "How LLMs Distort Our Written Language", https://arxiv.org/abs/2603.18161 (2026, preprint): "even when LLMs are prompted with expert feedback and asked to only make grammar edits, they still change the text in a way that significantly alters its semantic meaning."

Strength: two preprints pointing the same way (grammar correction benchmarks; essay revision with feedback).

Implication for our pipeline: a council "revise" step rewrites more than asked and can shift facts; ask critics for span-level cuts and replacements, apply them mechanically, and check facts against the fact sheet afterwards.

### 4.4 Shan, Lee, Hao, "AI Writers Have a Consistent Stylometric Footprint, but AI Editors Do Not"
URL: https://arxiv.org/abs/2608.27855. EMNLP 2026 (main), per the arXiv comment.

Finding: "AI editing, however, does not reproduce the same footprint." "Stylometric features therefore separate AI-edited text from AI-generated text but are substantially less effective at separating it from human-written text."

Measured: stylometric features across 8 LLMs and 5 domains, generated versus edited text.

Implication for our pipeline (my inference): editing a human-shaped skeleton, such as a maintainer-written PR from the same repository used as a template, should leave less "AI" trace than free generation.

### 4.5 Facts first, then prose
- Narayan et al., "Conditional Generation with a Question-Answering Blueprint", https://arxiv.org/abs/2207.00397 (TACL 2023, pre-LLM seq2seq models): "blueprint models are more factual than alternatives which do not resort to planning and allow tighter control of the generation output."
- Adams, Fabbri, Ladhak, Lehman, Elhadad, "From Sparse to Dense: GPT-4 Summarization with Chain of Density Prompting", https://arxiv.org/abs/2309.04269 (2023, preprint; 100 CNN/DailyMail articles): "humans prefer GPT-4 summaries that are more dense than those generated by a vanilla prompt and almost as dense as human written summaries"; "there exists a tradeoff between informativeness and readability."

Strength: blueprint result is peer-reviewed but on older models; the density result is one human study.

Implication for our pipeline: draft from a short list of the questions a maintainer asks (what breaks, for whom, why this fix, how it was checked) with their answers; density has an optimum near human texts, so compare against human PRs from the same repository.

### 4.6 Examples and style imitation
- Min et al., "Rethinking the Role of Demonstrations", https://arxiv.org/abs/2202.12837 (EMNLP 2022): demonstrations work mainly through "(1) the label space, (2) the distribution of the input text, and (3) the overall format of the sequence." Classification tasks, so indirect.
- Wang et al., "Catch Me If You Can? Not Yet", https://arxiv.org/abs/2509.14543 (Findings of EMNLP 2025; 400+ authors, 40,000+ generations per model): "while LLMs can approximate user styles in structured formats like news and email, they struggle with nuanced, informal writing in blogs and forums"; tests of prompting strategies "such as number of demonstrations reveal key limitations in effective personalization."

Strength: peer-reviewed; Min used classification tasks, Wang personal style rather than a community register.

Implication for our pipeline: real maintainer-written PRs and commits reliably transfer format and length; the voice transfers less well, and structured genres like ours sit on the easier side.

### 4.7 Revision loops
- Pan, He, Bowman, Feng, "Spontaneous Reward Hacking in Iterative Self-Refinement", https://arxiv.org/abs/2407.04549 (2024, preprint; essay editing): "iterative self-refinement leads to deviation between the language model evaluator and human judgment"; severity depends on "model size and context sharing between the generator and the evaluator."
- Javaji, Gauri, Zhu, "Another Turn, Better Output?", https://arxiv.org/abs/2509.06770 (2025, preprint; 12-turn loops): "After the first few turns, vague feedback often plateaus or reverses correctness, while targeted prompts reliably shift the intended quality axis"; "code tends to grow in size with little semantic change".
- Laban et al., "LLMs Get Lost In Multi-Turn Conversation", https://arxiv.org/abs/2505.06120 (2025, preprint): "an average drop of 39% across six generation tasks"; "when LLMs take a wrong turn in a conversation, they get lost and do not recover".

Strength: three preprints, different tasks (essay editing; ideation, code and math; six generation tasks), same direction.

Implication for our pipeline: cap revision rounds, give each round one named target (cut, reorder, or add one missing fact), keep the first draft as a candidate, and don't let the writer and critic share context.

## 5. LLM-as-judge for prose

### 5.1 Zheng et al., "Judging LLM-as-a-Judge with MT-Bench and Chatbot Arena"; Wang et al., "Large Language Models are not Fair Evaluators"
URLs: https://arxiv.org/abs/2306.05685 (NeurIPS 2023 Datasets and Benchmarks); https://arxiv.org/abs/2305.17926 (2023, preprint).

Finding: GPT-4 judges reach "over 80% agreement" with human preferences on chat answers. Verbosity: under a "repetitive list" attack the failure rate was 91.3% for Claude-v1 and GPT-3.5 and 8.7% for GPT-4 (23 answers). Position: changing answer order let "Vicuna-13B ... beat ChatGPT on 66 over 80 tested queries with ChatGPT as an evaluator"; the fix is "Balanced Position Calibration, which aggregates results across various orders".

Strength: peer-reviewed or widely replicated; 2023 judges.

Implication for our pipeline: swap order and aggregate, and treat any judge that rewards padding as broken for our purpose.

### 5.2 Self-preference: Panickssery, Bowman, Feng; Wataoka, Takahashi, Ri
URLs: https://arxiv.org/abs/2404.13076 (2024, preprint); https://arxiv.org/abs/2410.21819 (2024, NeurIPS 2024 Safe Generative AI Workshop).

Finding: self-preference is "where an LLM evaluator scores its own outputs higher than others' while human annotators consider them of equal quality"; "we discover a linear correlation between self-recognition capability and the strength of self-preference bias". Wataoka: "LLMs assign significantly higher evaluations to outputs with lower perplexity than human evaluators, regardless of whether the outputs were self-generated."

Strength: preprint and workshop paper; GPT-4 and Llama 2 era, but replicated in direction by 5.3.

Implication for our pipeline: judges prefer text that is familiar to them, which is typical LLM text, so a judge can rank the more generic draft higher even when no judge wrote it.

### 5.3 Similar models: Goel et al., "Great Models Think Alike and this Undermines AI Oversight"; Verga et al., "Replacing Judges with Juries" (PoLL)
URLs: https://arxiv.org/abs/2502.04313 (2025, preprint); https://arxiv.org/abs/2404.18796 (2024, preprint).

Finding: "LLM-as-a-judge scores favor models similar to the judge, generalizing recent self-preference results"; "model mistakes are becoming more similar with increasing capabilities"; "it is not sufficient to just use a held-out LM as the judge; one must account for the confounder of similarity." PoLL: a panel of smaller models "outperforms a single large judge, exhibits less intra-model bias due to its composition of disjoint model families, and does so while being over seven times less expensive."

Strength: preprints; Goel across many judge-model pairs, PoLL across three judge settings and six datasets.

Implication for our pipeline: a cross-family panel is better than one judge, but errors are converging across families, so the panel still needs human anchors.

### 5.4 Length: Dubois et al., "Length-Controlled AlpacaEval"
URL: https://arxiv.org/abs/2404.04475. COLM 2024. Peer-reviewed.

Finding: "AlpacaEval is known to favor models that generate longer outputs." A regression that asks "What would the preference be if the model's and baseline's output had the same length?" raised Spearman correlation with Chatbot Arena "from 0.94 to 0.98." EQ-Bench (3.7) truncates both texts for pairwise judging because "length bias is such a strong factor in pairwise eval".

Strength: peer-reviewed; chat answers, GPT-4-class annotators.

Implication for our pipeline: when the A/B compares texts of different length, control for length (regression, or compare at equal length) before reading the verdict.

### 5.5 Tripathi, Wadhwa, Durrett, Niekum, "Pairwise or Pointwise?"
URL: https://arxiv.org/abs/2504.14716. COLM 2025. Peer-reviewed.

Finding: "pairwise protocols are more vulnerable to distracted evaluation." "Pairwise preferences flip in about 35% of the cases, compared to only 9% for absolute scores."

Measured: generators embedding distractor features to sway LLM judges under both protocols.

Implication for our pipeline: score each text on its own against an anchored rubric, and use pairwise only to break ties.

### 5.6 Soumik, "Judging the Judges: A Systematic Evaluation of Bias Mitigation Strategies in LLM-as-a-Judge Pipelines"
URL: https://arxiv.org/abs/2604.23178. TMLR 2026. Peer-reviewed.

Finding: "Style bias is the dominant bias (0.10-0.76 across models, favoring markdown over plain prose), far exceeding position bias (<=0.04), yet is rarely studied." Verbosity bias varies: "Pro, Flash, and Llama prefer longer answers (+0.24 to +0.44), Claude prefers concise (-0.12), and GPT-4o is neutral (-0.04)". The best configuration reached "71.0%, kappa=0.549" agreement.

Measured: 5 judges from 4 families, 9 debiasing strategies, MT-Bench, LLMBar and a controlled set.

Implication for our pipeline: in a cross-family A/B the markdown-heavy text tends to win regardless of quality, and the size of length bias depends on which family judges, so strip formatting before judging or judge plain-text renderings.

### 5.7 Do LLM judges agree with human readers?
- Chiang and Lee, https://arxiv.org/abs/2305.01937 (ACL 2023): on stories and adversarial-attack texts, "the texts rated higher by human experts are also rated higher by the LLMs."
- Bavaresco et al., JUDGE-BENCH, https://arxiv.org/abs/2406.18403 (ACL 2025; 20 datasets, 11 LLMs): "Models are reliable evaluators on some tasks, but overall display substantial variability depending on the property being evaluated, the expertise level of the human judges, and whether the language is human or model-generated."
- Szymanski et al., https://arxiv.org/abs/2410.20266 (2024, preprint): "SMEs agreed with LLM judges 68% of the time in the dietetics domain and 64% in mental health".
- Wu and Aji, "Style Over Substance", https://arxiv.org/abs/2307.03025 (2023, preprint): "answers with factual errors are rated more favorably than answers that are too short or contained grammatical errors"; they propose scoring dimensions separately "rather than merging all the evaluation aspects into a single score."
- Writing quality specifically: near chance (4.2). Rule compliance: inflated (1.2).

Strength: mixed; peer-reviewed (first two), preprints (last two).

Implication for our pipeline: agreement depends on the property, the judges' expertise and whether the text is model-written, all of which apply to us, and was about two in three with domain experts; validate the judges against real maintainer reactions before trusting them.

## 6. Comprehension tests that can be automated or approximated

### 6.1 Digital.gov, "Paraphrase testing" (US plain-language guide)
URL: https://digital.gov/guides/plain-language/test/paraphrase-testing. Undated guide page (accessed 15 Dec 2026). Practitioner guidance.

Finding: "Conduct between 6 to 9 interviews". "Each time the participant reaches the end of a section, ask them to tell you in their own words what that section means." "Do not correct the participant." "wherever participants misunderstood the message, the content has a problem that you should fix." "Avoid yes or no questions".

Strength: established plain-language practice; no data on the page.

Implication for our pipeline: the automatable version is a reader model that restates the text in its own words, compared with what we meant to say.

### 6.2 Agrawal and Carpuat, "Do Text Simplification Systems Preserve Meaning? A Human Evaluation via Reading Comprehension"
URL: https://aclanthology.org/2024.tacl-1.24/ (arXiv https://arxiv.org/abs/2312.10126). TACL 2024. Peer-reviewed.

Finding: humans answered reading-comprehension questions from each text. "even the best-performing supervised system struggles with at least 14% of the questions, marking them as “unanswerable” based on simplified content." Human-written texts scored "approximately 78%". Automatic QA as a proxy: "Model-based QA achieves moderate-high correlation with human judgments but fails to distinguish closely competing systems."

Implication for our pipeline: "can the reader answer these questions from the text alone, or is it unanswerable?" is a validated protocol; a model reader can rank drafts coarsely but not separate two close drafts.

### 6.3 Guo, Sohn, Leroy, Cohen, "Are LLM-generated plain language summaries truly understandable?"
URL: https://arxiv.org/abs/2505.10409. 2025. Preprint (150 crowd participants, GPT-4 summaries).

Finding: "while LLMs can generate PLSs that appear indistinguishable from human-written ones in subjective evaluations, human-written PLSs lead to significantly better comprehension." "automated evaluation metrics fail to reflect human judgment". "subjective ratings may primarily reflect surface-level fluency rather than the effective communication of scientific content."

Measured: multiple-choice comprehension and recall against Likert ratings, plus 10 automatic metrics.

Implication for our pipeline: ratings of clarity, from humans or models, can look fine while comprehension is worse; measure answers, not impressions.

### 6.4 Model-based proxies: BLANC; readability judged by LMs
- Vasilyev, Dharnidharka, Bohannon, "Fill in the BLANC", https://arxiv.org/abs/2002.09836 (Eval4NLP 2020): an automated cloze test, "measuring the performance boost gained by a pre-trained language model with access to a document summary while carrying out its language understanding task on the document's text", with "as good correlation with human evaluations as do the ROUGE family".
- Cachola, Khashabi, Dredze, "Evaluating the Evaluators", https://aclanthology.org/2025.emnlp-main.1225/ (EMNLP 2025): of 8 readability formulas "most correlate poorly with human judgments, including the most popular metric, FKGL"; "LMs are better judges of readability, with the best-performing model achieving a Pearson correlation of 0.56 with human judgments", and "better capture deeper measures of readability, such as required background knowledge".

Strength: peer-reviewed (workshop and EMNLP); summaries, not technical texts.

Implication for our pipeline: drop grade-level formulas; an LM asked what background a text assumes is a better, still noisy, readability signal.

### 6.5 Simulated readers over-estimate comprehension
- Ma et al., "Large Language Models’ Simulation of Patient Comprehension of Discharge Summaries", https://pmc.ncbi.nlm.nih.gov/articles/PMC13690339/ (J Med Internet Res 2026;28:e89003; peer-reviewed): "All 4 models tended to overestimate how easily patients could extract information from discharge summaries, particularly longer ones." "We refer to this pattern as identification optimism: the model treated information as identifiable when human respondents generally did not." "LLMs underselected “I don’t know” and “Not provided” responses relative to humans".
- Srivatsa, Maurya, Kochmar, https://aclanthology.org/2025.bea-1.75/ (BEA 2025): "strong general-purpose models consistently outperform the average student at every grade", and with grade prompts "no evaluated model–prompt pair fits the bill across subjects and grades".

Strength: peer-reviewed; medical and school domains, persona or grade prompts.

Implication for our pipeline: a strong model reading our PR will infer what we left unsaid; give the reader only the text plus the repository, require "not stated" as an answer option, and treat a long text that "passes" with suspicion.

### 6.6 Jiang, Shi, Luo, "JRE-L: Journalist, Reader, and Editor LLMs in the Loop"
URL: https://aclanthology.org/2025.naacl-long.335/ (arXiv HTML https://arxiv.org/html/2501.16865v1). NAACL 2025. Peer-reviewed.

Finding: the reader is deliberately weaker: "the reader LLM is of a smaller scale and thus has weaker reading comprehension skills, simulating a general reader with limited domain knowledge." Asking it comprehension questions worked worse than note-taking: "the reading comprehension approach yields less efficacy compared to the note-taking strategy", partly because "asking a fixed number of questions narrows the space of textual exploration".

Strength: peer-reviewed system; the notes-versus-quiz result is a preliminary finding without numbers.

Implication for our pipeline: a limited reader that writes notes on what it understood (and what it had to look up) gives better revision signals than a fixed quiz alone.

## 7. Other relevant evidence

### 7.1 Why LLM prose runs long and generic
- Singhal, Goyal, Xu, Durrett, "A Long Way to Go: Investigating Length Correlations in RLHF", https://arxiv.org/abs/2310.03716 (COLM 2024): "improvements in reward to largely be driven by increasing response length, instead of other features"; "even a purely length-based reward reproduces most downstream RLHF improvements".
- Zhang et al., "Verbalized Sampling", https://arxiv.org/abs/2510.01171 (2025, preprint): mode collapse comes from "typicality bias in preference data, whereby annotators systematically favor familiar text".
- Zhang, Das, Zhang, "Verbosity ≠ Veracity", https://arxiv.org/abs/2411.07858 (2024; cited as UncertaiNLP 2025 in 3.5's references): "GPT-4 exhibits a VC frequency of 50.40%"; "verbose responses exhibit higher uncertainty".
- Rooein, Cercas Curry, Hovy, "Know Your Audience", https://arxiv.org/abs/2312.02065 (2023, preprint): "current LLMs have set readability ranges and do not adapt well to different audiences, even when prompted."

Strength: Singhal peer-reviewed (COLM 2024); the rest preprints.

Implication for our pipeline: length and genericness are trained defaults and also a symptom of uncertainty; an adjective like "concise" or "for experts" moves them little, so length targets, examples and facts the writer is sure of do more.

### 7.2 Agent-written pull requests
- Watanabe, Li, Kashiwa, Reid, Iida, Hassan, "On the Use of Agentic Coding: An Empirical Study of Pull Requests on GitHub", https://arxiv.org/abs/2509.14745 (2025, preprint; 567 Claude Code PRs, 157 projects): "APRs contain significantly longer PR descriptions with a median of 355 words, compared to 56 words in HPRs." "One reason behind this could be that the agent is documenting its process, its reasoning, and the changes it made in detail." 83.8% were merged.
- Watanabe et al. (Kan Watanabe), "How AI Coding Agents Communicate", https://arxiv.org/abs/2602.17084 (MSR 2026): "AI coding agents exhibit distinct PR description styles, which are associated with differences in reviewer engagement, response time, and merge outcomes." Observational.
- Xiao, Hata, Treude, Matsumoto, "Generative AI for Pull Request Descriptions", https://arxiv.org/abs/2402.08967 (FSE 2024; 18,256 PRs): AI-assisted descriptions "require less review time and have a higher likelihood of being merged"; "Developers using Copilot for PRs often complement the automated descriptions with their manual input."
- Tian et al., "What Makes a Good Commit Message?", https://arxiv.org/abs/2202.02974 (2022): commit messages are an "audit trail" showing "how the source code of a project has changed-and why"; "circa 44% of messages could be improved".

Strength: observational repository-mining studies; correlations, not causes.

Implication for our pipeline: the measured gap is roughly 6x in length, and the authors' guess at the cause (documenting process and reasoning) is what OpenAI's guide says to leave out ("internal deliberations"); AI-assisted descriptions that developers then edited went with faster reviews, though that study is observational.

## 8. What this suggests for each part of our pipeline

Rule files. Replace the 40,000 words given to the writer with a brief per output type (PR body, issue, commit message, reply, mail) of a few hundred words, written as plain positive paragraphs in the register we want back, each rule with its reason and scope (2.1, 2.2, 2.10). Keep absolute rules only where an exception is truly impossible, and move them into deterministic checks (2.5). Order surviving rules hard-to-easy and repeat the length target at the end (1.5, 2.4). Ablate rules one at a time on a fixed set of past items (2.8, 1.3).

Writer input. Give the writer a fact sheet of maintainer questions and answers (what breaks, who is affected, why this fix, how it was checked, what wasn't tested) and label lane notes and council history as background not to repeat (2.8, 4.5, 7.2). Put long material first and the task last (2.1). Say who the reader is in our own words: the package maintainer who knows the code and has not seen our investigation (2.2, 2.9, 7.1).

Examples. Include 3-5 maintainer-written PR descriptions or commits from the target repository, chosen to differ from each other, plus one annotated "correct" example with a sentence on why (2.1, 2.3, 2.6, 4.6).

Style checker. Keep it as a post-hoc backstop, never as a list shown to the writer (1.6). Build the word list against a human baseline from the target repositories, add grammatical counts (participial add-on clauses, nominalisations, sentence-template repeats) and a length-against-repository-median check, and review the tell list as models change (3.1, 3.4, 3.6, 3.7, 7.2). Regenerate only the flagged sentence.

Council. Ask critics for span-level cuts and replacements with a named target per round, apply them mechanically, cap rounds, keep the first draft as a candidate, and avoid shared context between writer and critic (4.1, 4.3, 4.7). Drop "answer every point" (2.5).

A/B judges. Treat model verdicts on writing quality as weak evidence (4.2, 5.7). If used: absolute rubric scores anchored on real maintainer texts, plain-text rendering to remove markdown style bias, length control, both orders, a cross-family panel, and periodic calibration against maintainer reactions (5.1-5.6).

Comprehension test. For each text, a context-limited reader (repository access, no investigation notes) writes notes on what it understood and answers three questions with "not stated" allowed: what breaks, why this change fixes it, how a maintainer can verify it (6.2, 6.5, 6.6). Compare its paraphrase with the fact sheet (6.1). Expect optimism, so fail texts on any "not stated" key fact, and check a sample against what maintainers actually ask in review.

## Pages not fetched

- OpenReview, ICLR 2025 "Curse of Instructions" (https://openreview.net/forum?id=mJa2rDzIRw and the API): browser check, also through curl-cffi and a Mullvad proxy. The peer-reviewed extension (1.2) was used instead.
- ACM DL page for the MSR 2026 paper in 7.2 (403); the arXiv version was used.
- Europe PMC (bot check); the PMC copy was used.
- PDF-only pages (for example an unofficial PDF copy of the ICLR submission) were not quoted because the fetch tool cannot read PDFs.
