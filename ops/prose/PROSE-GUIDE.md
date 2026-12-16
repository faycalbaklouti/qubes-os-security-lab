# Prose guide for the audit pipeline

16 Dec 2026. For the user and the orchestrator. It draws on our own records (posting logs, council records, the 14 Dec feedback analysis and the status room) and on three research reports in [`prose-research/`](prose-research/). Nothing here is wired in yet. Section 8 lists what needs the user's decision.

## The short version

Our texts cost maintainers more time than they should, and the pipeline is why. The 18 texts our posting tools checked on 14 and 15 Dec averaged 386 visible words. Merged PRs in the same repositories have a median of 12 to 37 words, and replies that maintainers approve have 13. A writer that follows our rules loads about 39,000 words of them. The critics then add to each draft, and the style check that should flag the result was skipped on all 18 texts.

Projects that hit this problem settled on the same few fixes. An accountable person writes a short lead in their own words. The description says what changes and why, and everything else sits one click away. Testing gets a line or two of facts, disclosure gets one sentence, and volume is paced. Writing programmes that lasted keep a short core of rules, a linter that blocks only on near-certain checks, and a second reader who tests what the text says. Research on LLM writers points the same way: fewer rules, phrased as what to do and why, real examples, a reader test, and critique that cuts.

Section 5 turns this into nine changes, cheapest first.

## 1. What maintainers asked for

| When | Who | What they said |
|---|---|---|
| 15 Dec | marmarek, status room | "PR descriptions are definitely too long. It should have a concise description what the change (is supposed to) do and why. Info about all the testing done may be later included, but should be clearly separated (maybe even collapsed section?) to not waste time of reviewers." |
| 15 Dec | marmarek | "given the volume of PRs (both in terms of numbers, and in terms of time needed to analyze each one), such detailed descriptions are rather harmful. The target audience is maintainer of the package, not an intern who see the project first time." |
| 15 Dec | marmarek, on [core-admin-linux#251](https://github.com/QubesOS/qubes-core-admin-linux/pull/251) | "4 lines or rather obvious change, accompanied with wall of text" |
| 15 Dec | ben | "can you use your bot account to write yourself the PR description and commit messages? At least for the repositories Marta maintains? Yes, it takes some time for you to do it, but it also takes more time for the reviewer to understand what AI wrote than what you wrote." |
| 15 Dec | marmarta | Closed [qubes-manager#487](https://github.com/QubesOS/qubes-manager/pull/487) and [#488](https://github.com/QubesOS/qubes-manager/pull/488) |
| 14 Dec | marmarek | "AI-assisted is one thing, but unfiltered LLM output is another" |
| 10 Dec | ben, [core-admin#1006](https://github.com/QubesOS/qubes-core-admin/pull/1006) | "Could you please write the PR description and commit messages instead of making AI do it? It is pretty hard to read those things as it is." |
| 10 Dec | marmarta, [qubes-manager#484](https://github.com/QubesOS/qubes-manager/pull/484) | "please do write as a person, the AI-written stuff is hard to read" |

The Qubes OS policy names the risk itself: "it is easy for even a single GenAI-assisted contributor to overwhelm the entire project's human review capacity" ([How to contribute](https://doc.qubes-os.org/en/latest/introduction/contributing.html)). The 14 Dec feedback analysis found six threads saying our text was hard to read. None asked for more detail.

## 2. What the pipeline produces

| Measure | Ours | For comparison |
|---|---|---|
| Visible words in the 18 texts checked by `post_apply.py` and `resubmit_apply.py`, 14 Dec 19:20 to 15 Dec 16:27 UTC | 130 to 762, mean 386 | Merged-PR medians in those repositories: 12 to 37. Approved replies: 13. Human bug reports: 144. |
| Another AI-assisted contributor's merged Qubes PRs | | 72 to 218 visible words with no folds: [core-admin-linux#249](https://github.com/QubesOS/qubes-core-admin-linux/pull/249), [qubes-manager#482](https://github.com/QubesOS/qubes-manager/pull/482), [desktop-linux-manager#360](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/360), [core-admin#982](https://github.com/QubesOS/qubes-core-admin/pull/982) |
| Agent-written PRs in 157 other projects (Watanabe et al. 2025) | | Median 355 words, against 56 for human PRs in the same projects |
| The body of qubes-manager#488 | 65,176 bytes, 557 visible words | GitHub's body limit is 65,536 characters |
| Council records for #488, [core-admin#1041](https://github.com/QubesOS/qubes-core-admin/pull/1041) and [mgmt-salt-dom0-virtual-machines#102](https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/pull/102) | 6, 7 and 9 rounds with three or four critics each, and 15,800 to 23,400 words of critique per item | The rule then said "at most four rounds in all". Since late on 15 Dec it is one critic per round and at most three rounds. |
| Visible words from the first draft the council saw to the posted text, counted the same way each round | 440 to 505, 282 to 339, 270 to 308. The whole bodies grew to 61 to 65 KB. | |
| Linguistic detectors run at posting | 0 of 18. spaCy is missing where the posting tools run, and every log still ends "0 failures, 0 warnings". | |
| Rules a writer loads when it follows our instructions | About 39,400 words in 7 files, with roughly 690 negations, 450 bold spans and 1,300 parentheses | The text it writes is 100 to 200 words |
| Our open PRs | 154 | |

Length doesn't stop a change that matters. Since 14 Dec, Marek merged [core-admin-linux#254](https://github.com/QubesOS/qubes-core-admin-linux/pull/254), which has 657 visible words and builds on his own design suggestion. He also merged [core-admin-client#540](https://github.com/QubesOS/qubes-core-admin-client/pull/540), whose 661 words describe a template install cut from 246 s to 113 s. But every complaint in section 1 is about reading cost. That cost adds up across 154 open PRs, and Marta closed two of ours on the same day.

## 3. Why the pipeline writes this way

### 3.1 The brief asks for everything

Our rules tell writers to "include anything that helps a reviewer verify" and to carry "the full test traces". They also say no "arbitrary size limits" may cut anything. A model told to include everything does exactly that, which is why the 14 Dec analysis found our descriptions grew after the first complaints. The motive is real. The user wants maintainers who distrust AI work to see everything it rests on (status room, 15 Dec).

The projects that dealt with distrust built trust from accountability and accuracy, not from volume. Linux says "You are expected to understand and to be able to defend everything you submit." LLVM's golden rule is that "a contribution should be worth more to the project than the time it takes to review it." Zulip asks you to present "your final work product, _not_ the path you took to get there". Model defaults push the other way. Google's course says "LLM responses tend to be too long". Watanabe et al. suspect that agent PRs run long because "the agent is documenting its process, its reasoning, and the changes it made in detail."

### 3.2 The writer has too many rules, written the wrong way

Instruction following gets worse as instructions pile up. In IFScale, "even the best frontier models only achieve 68% accuracy at the max density of 500 instructions", and most failures were silent omissions. In Harada et al. (EMNLP Findings 2025), a GPT-4o judge reported 0.657 compliance on outputs where code measured 0.213. Agents do follow repository instruction files, but providing them "does not generally improve task success rates, while increasing inference cost by over 20%" (Gloaguen et al. 2026).

How the rules are written matters too. Naming a banned word in the prompt makes it more likely to appear (Castricato et al. 2024, "pink elephants"). Anthropic's guide says "Tell Claude what to do instead of what not to do". It also notes that the prompt's own formatting "might influence Claude's response style", and that "Examples are one of the most reliable ways to steer Claude's output format, tone, and structure."

The guides for our writer models say the same:

- Fable 5.2 follows style rules closely, "so a hard limit such as 'one instruction per sentence, in 20 words or fewer' can make its prose choppy". It "treats an instruction that contains 'never' as absolute". Old cautions should be deleted or rewritten "with their scope and reason".
- Fable 5.1's actual weakness is density: "sentences run longer and there are fewer paragraph breaks". Anti-formatting rules written for older models should be removed or replaced.
- Opus 5 runs long by default, and "Positive examples of the communication style you want tend to be more effective than instructions about what not to do."

Our files are mostly prohibitions, written in dense bold-label bullets with long parentheticals. A writer also loads the rules for hosts, Matrix, money and lanes, none of which it uses.

### 3.3 We check obedience, not understanding

The council critiques drafts against our skills, and the 14 Dec A/B test judged two writers against the same skills. Neither asks what a maintainer would understand, and model judges are weak at exactly that. On writing quality GPT-4o scored 40.9%, where guessing scores 50%, and model judges "tend to prefer AI-generation over human-writing" (Chakrabarty et al., COLM 2025). The largest judge bias measured is style bias, "favoring markdown over plain prose" (TMLR 2026). Judges also favour models similar to themselves, so "it is not sufficient to just use a held-out LM as the judge" (Goel et al. 2025).

Plain-language practice learned this long ago. When the US Veterans Benefits Administration asked readers whether a letter was clear, "they all said that it was clear. Yet several would have done something other than what VBA wanted". The test that works asks readers to say in their own words what the text means.

### 3.4 Critique adds text

Anthropic's Claude Code guide says it plainly: "A reviewer that's asked to find problems will always find something. If you fix every finding, you end up with extra abstraction layers and tests for cases that can't happen." Our council asks critics to find problems and the writer to answer every point, and the text grew in all three records in section 2.

Research agrees. Iterative self-refinement drifts away from human judgment (Pan et al. 2024). LLM editors asked only for grammar fixes "still change the text in a way that significantly alters its semantic meaning" (Abdulhai et al. 2026). Professional editors mostly replace and delete: 74% of their edits are replacements, 18% deletions and 8% insertions (Chakrabarty et al., CHI 2025).

### 3.5 Volume

154 open PRs from one account is the situation the Qubes policy describes, and Marek tied his length complaint to it directly. Other communities set pacing rules for this. Seth Larson of the PSF advises: "open a handful of reports and then WAIT". Debian's 2026 resolution asks for "prior discussion and consensus" before mass bug filing. At the 2026 Linux Maintainers Summit, a burst of patches from a new identity was described as "the obvious output of an unleashed bot and best ignored".

## 4. What other projects did

| Project | What they did | Lesson for us |
|---|---|---|
| Qubes OS | Requires disclosure and makes the author fully accountable. AI-assisted text is allowed. The stated worry is review capacity. | Volume and reading cost matter more than polish |
| Linux | The changelog is written by the human. "Convince the reviewer that there is a problem worth fixing and that it makes sense for them to read past the first paragraph." A long description is "a sign that you probably need to split up your patch". AI-found bugs must "Indicate what could not be done". The Assisted-by tag was dropped in October 2026, when only about 10% of commits carried it. | Lead with the problem, state what wasn't tested, treat length as a sign of scope creep |
| Xen | `AGENTS.md` (8 Dec 2026): "explain *why*, then *how*. Describe the behaviour, not the diff." "Say what you did and did not verify." "The human is the author and the sender." The per-step Assisted-by tag was dropped on 9 Dec 2026. | Their `AGENTS.md` is the spec for our Xen bug reports |
| curl | "They always use too many words." "In a good report, the human writes a first paragraph explaining the problem briefly and then they submit the full report." The only project with numbers: confirmed reports are back to 15-16% in 2026. | A short human lead above the full AI material |
| LLVM | PR descriptions must be written by a person. Other AI text must be "clearly marked and not mixed with human-written text", for example "I asked Claude about it, and it provided this root cause analysis:" followed by a fold. | Mark AI material and keep it apart |
| Rust | "Write your own PR description and comments." "Do NOT report which UI tests you ran in the PR description ... If you did manual testing or benchmarking, do report that". Disclose "the *extent* and *purpose*", not the model. "the origin sets the initial style, and that style is very hard to change once it's set." | Start from a human-shaped text; report only testing that tells the reviewer something |
| Zulip | Leave out anything "obvious from looking at your changes directly" and "the path you took to get there". If an LLM cleans up the style, make sure "it does _not_ make it longer". "if you can't make yourself **carefully** read it, nobody else wants to read it either." | A deletion test before posting |
| QEMU, Kubernetes | A one-line disclosure (`AI-used-for:`, or "This PR was written in part with the assistance of generative AI"). QEMU: "do not specify the exact AI model or tool". "LLMs are allowed as a tool to write *better*, not *faster*." | Disclosure says what the AI did |
| Wikipedia | Keeps a catalogue of signs of AI writing, with a warning: "Please do not merely treat these signs as the problems to be fixed; that could just make detection harder." Reassurance about what was "preserved" or "ensured" is one of the signs. | Fix the content, not the tells |
| GOV.UK | "2i" review by "someone who hasn't been involved in the writing process", moved earlier in 2017 ("we review as we go"). The user needs are agreed before writing starts. | A reader who didn't write the text, and a plan before the draft |
| digital.gov | Paraphrase testing: the reader says what each section means and what they would do next. Never ask "is it clear?". | The reader test in 5.5 |
| GitLab, Red Hat (Vale) | Only error-level rules fail CI. New rules start as warnings and are promoted after cleanup. Only changed text is linted, and every rule has test fixtures. GitLab weighs "the noise it creates" before adding any rule. | Severity levels and precision for `style_check.py` |
| Vale's AI-review guide | Sorts each rule by whether it needs a reader, and gives the AI reviewer the linter's results. "A rule belongs in the style when it reports nothing in the corpus and reports the drafts you would reject." Revision stops "after three passes". | Calibrate checks on maintainer texts; cap the passes |
| Google, Microsoft, US Army | A one-page core over a long reference: Highlights, Top 10 tips, the Army's "two critical changes" and four-item quick screen. "This guide contains guidelines, not rules." | A short writer card |
| Stripe | "sample documents are more useful than fill-in-the-blank templates" | Full example texts, not section templates |

Few of these programmes measured whether their rules worked, and the results that exist are about readers. In Nielsen's 1997 study, concise text scored 58% higher on usability and objective text 27% higher. Bettenburg et al. found that "The biggest causes of delay are not wrong information, but absent information." Across 80,000 PRs, explaining the code and asking for a specific kind of feedback went with merging (Pirouzkhah et al. 2026). A 2026 study of 385 projects with AI policies found that policies built on transparency and responsibility did better than restrictive ones. All of these are observational.

Projects disagree about naming models. Ghostty, Django and NumPy want the tool named. QEMU, Mesa, Rust and Kubernetes don't.

## 5. The changes, cheapest first

### 5.1 Make the check real

A skipped linguistic detector should fail the check for every kind of text we post. Either change that in `style_check.py`, or have the two posting tools hold the post when the output says "detectors skipped". Then run the posting check where spaCy exists. That means installing spaCy 3.8 and `en_core_web_sm` on this machine, or calling the check on the lane host, which already has the `venv-style` environment. `council.py` refuses rounds above 4. Make that 3, to match the rule the user set on 15 Dec.

A check that skips silently is worse than no check, because its logs say the text is clean. Vale's guide puts it this way: "A check that blocks a merge has to give the same answer every time, or people learn to re-run it until it passes and then switch it off."

You'll know it worked when every posting log shows the detectors ran.

### 5.2 Split each submission into three texts for three readers

| Text | Reader | What it holds | Size |
|---|---|---|---|
| Description | The maintainer deciding whether to review | What breaks and for whom, what the change does, why this way if they would ask, the one limitation that changes the decision, and the review you need | For a one-commit PR, the commit message body plus at most one sentence |
| Testing and verification fold | The maintainer checking our claim | Where it ran, before and after, the normal use checked, what wasn't tested, the proof link | Usually three to five sentences; a reference, not a limit |
| Proof page | Anyone who wants everything | Full commands and logs, versions, other runs, screenshots, the investigation | No limit |

Trace folds get the decisive lines of each run, a few dozen lines at most, with the full logs linked. Rule 6b already lets full traces be "folded or linked", so this only makes linking the default for anything long. Two more reasons go beyond reading cost. In repositories whose merge commits copy the PR body (79 of 163 recent merges in the desktop repositories), the folds end up in signed history. And #488 came within a few hundred characters of GitHub's 65,536-character body limit.

This answers the user's question of whether to omit important details: nothing is lost. Each fact moves to where the reader who needs it looks, as Marek asked: "That information is useful, but should not be mixed with the actual description."

### 5.3 Give writers a one-page brief and real examples

The writer card in Appendix A replaces the RULES section of the writer briefs. It comes with three complete texts from the target repository, picked by kind. Most should be merged PRs written by maintainers. Where the framing helps, add one of hippalectryon-0's AI-assisted PRs. Marek wrote of that contributor's work: "Most are nice, you clearly reviewed what LLM produced" ([qubes-devel](http://www.mail-archive.com/qubes-devel@googlegroups.com/msg06016.html)). The quote tables in the skill's `examples.md` become full texts.

Writer lanes run without the workspace `AGENTS.md` and the posting skills, since they don't post. The ban lists stay in `style_check.py` and out of the writer's prompt. The task and the length target go at the end of the brief.

This follows Anthropic's advice to "Include 3–5 examples for best results" and to "curate a set of diverse, canonical examples" instead of "a laundry list of edge cases". Its guide also reports that putting the query at the end "can improve response quality by up to 30 percent in tests". Stripe found sample documents worked better than templates, and GitHub users complained that templates asked for "excessive and irrelevant information" (Li et al. 2023).

To test it, rewrite ten past items under the old brief and the new one, and compare them on the reader test (5.5) and on visible words.

### 5.4 Write from the facts, top last

The writer still gets the fact sheet, and works in four steps:

1. Pick the three to five facts the maintainer needs.
2. Write the testing fold.
3. Write the description, then its first sentence, then the title, which is the order the kernel's issue-reporting guide uses.
4. Before each push, check the description against the final diff, as Google's CL guide recommends.

For a one-commit PR, start from the commit message and change as little as possible.

Rust's policy explains why the starting text matters: "the origin sets the initial style, and that style is very hard to change once it's set". A commit message or a maintainer's PR gives the draft its shape from the start. Shan et al. (EMNLP 2026) found that AI editing doesn't leave the stylometric footprint that AI drafting does. Bettenburg found that missing facts hurt more than extra ones. So the fact sheet is where completeness gets checked, and the description can stay short.

### 5.5 Test with a reader

Before posting, a model from another family reads only the rendered visible text, with folds collapsed to their summary lines. It can look at the repository and nothing else. It writes notes on what it understood and answers the questions in Appendix B, where "not stated" is an allowed answer.

A wrong or "not stated" answer about what breaks or what the change does fails the text. Sentences the reader says it skipped are deleted, unless they carry a fact the fact sheet marks as required. Never ask the reader whether the text is clear.

This is the paraphrase test from digital.gov and the second reader from GOV.UK. Reading-comprehension questions are a validated way to measure what a text conveys (Agrawal and Carpuat, TACL 2024). Model readers are optimistic: they "underselected 'I don't know' and 'Not provided' responses relative to humans" (JMIR 2026). So a pass is necessary but not sufficient. Once a week, compare a sample of reader results with what maintainers actually asked.

### 5.6 Make the council cut

The user's 15 Dec change already cut the council to one critic per round and three rounds. It didn't change the direction of the rounds: each critic still looks for problems, and the writer still answers every point. Keep that for decisions: whether to fix, where, what to say, and whether to argue.

For prose, make the rounds cut. One cut pass (Appendix C) and the reader test replace rounds that run until the text is clean. The critic returns span-level deletions and shorter replacements, each with a reason. A script applies them, and the facts are checked again against the fact sheet. The critic gets the style checker's findings so it doesn't repeat them.

The visible text may not grow between rounds unless the critic names the maintainer question the addition answers. This follows section 3.4, the stop "after three passes" in the Vale guide, and the Army quick screen, where the writer changes "only the other highlighted problems". While editing the skill, also fix its step 5, which still says "at most four rounds in all" with an arbiter round after them. That contradicts the three-round rule a few lines above it.

You'll know it worked when visible word counts in the council records go down instead of up.

### 5.7 Send less, and follow each maintainer

- Answer open reviews before opening new PRs, as ben asked.
- Prefer issues that users reported, as Marek asked on qubes-devel.
- In each repository, open a new non-security PR only after the previous one has had a maintainer response (decision 6).
- For the repositories Marta maintains, follow the request from ben (decision 4).

### 5.8 Keep the rulebook small

Each new rule removes or merges an old one. A rule says what to do, why, and where it applies. Keep "never" for true absolutes, and move those into a script: the Claude Code guide says rules that can't have exceptions belong in a hook. Delete the anti-formatting rules aimed at older models (Fable 5.1 guide). Keep writing rules apart from operations rules.

Each writing rule gets a date, a source and a test showing it changes our texts. Rules with no measurable effect go. OpenAI's GPT-6.3 guide suggests removing instructions "one at a time" and comparing results. GitLab adds a Vale rule only after weighing "the effort to create and enforce a Vale rule, and the noise it creates."

### 5.9 Measure what maintainers do

Keep one row per posted item: repository, kind, visible words, reader-test result, the maintainer's first response (merge, question, change request, close or complaint) and how long it took. Review the table weekly, and compare the four weeks before these changes with the four after. This is the only measure that settles the question. The A/B test and the council only measured agreement with our own rules.

## 6. One real example: core-admin-linux#251

This is the PR Marek called a "wall of text". The commit message we already wrote says everything a maintainer needs:

> dracut's getarg returns only the last occurrence of an option. With "rd.qubes.hide_pci=03:00.0 rd.qubes.hide_pci=04:00.0" on the kernel command line, 03:00.0 stayed bound to its dom0 driver, without any warning.
>
> Collect the values of all occurrences with getargs.

The PR body adds a four-row results table and a testing paragraph with Xen, kernel and KSM details. It also carries a paragraph on an initramfs harness, a cherry-pick note, and two folds of raw logs full of UUIDs. Under this guide, the whole body would be:

```markdown
With `rd.qubes.hide_pci=` given more than once on the kernel command line, only the last occurrence is used, so the devices listed in the earlier ones silently stay with their dom0 drivers. This collects every occurrence with `getargs`. An invalid value in an earlier occurrence now stops the script, as a single invalid option already does.

<details><summary><strong>Testing and verification</strong></summary>

I built qubes-core-dom0-linux from main and from this branch, added `rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=00:1f.3`, rebuilt the initramfs and rebooted a Qubes OS 4.3.2 dom0 running in a VM. On main, 00:1f.2 stayed on `ahci`. With this change both devices were on `pciback`, and the devices not listed kept their drivers. I didn't test on bare metal, and the single comma-separated form was checked only in an initramfs harness. Logs: (proof link)

</details>

Fixes QubesOS/qubes-issues#11359

Models used: (as now)

Written with AI assistance.
```

That's 57 visible words, plus about 75 in the fold. The table, versions, harness run and logs move to the proof page.

## 7. Where each change lands

| Change | Files |
|---|---|
| 5.1 | `~/.omo/agent/skills/qubes-description-quality/tools/style_check.py`; `ledger/post_apply.py` and `ledger/resubmit_apply.py`; `ledger/council.py` |
| 5.2 | `AGENTS.md` rules 6a and 6b (both copies); `qubes-description-quality` D2.6; the proof README template |
| 5.3, 5.4 | The writer briefs in `ledger/briefs/` (for example `RESUBMIT-PROSE-PR.template.md`); `qubes-description-quality/references/examples.md`; `ledger/run_lane2.sh` for writer lanes without the workspace `AGENTS.md` |
| 5.5 | A new reader-test script next to `council.py`, using the prompt in Appendix B |
| 5.6 | `qubes-submission-council/SKILL.md`; `council.py --kind prose` |
| 5.7 | The lane and judge queues (`ledger/lane_queue.py`) |
| 5.8 | Both `AGENTS.md` files, `clear-human-communication`, `qubes-description-quality` |
| 5.9 | A new ledger table written by `post_apply.py` |

## 8. Decisions for the user

These change standing rules, so they need your decision.

1. **Long traces.** Link the full logs from the proof page and keep only the decisive lines in the folds. Today every PR body carries full folded traces (rules of 12 and 14 Dec).
2. **Prose council.** Your 15 Dec change limits it to one critic and three rounds. The open question is whether prose rounds may only cut, with the reader test as the gate instead of "no critic blocks".
3. **Writer context.** Run writer lanes without the operations rules. Today every lane loads `AGENTS.md`.
4. **Marta's repositories.** One option: you write a two-to-four-sentence lead and the commit message in your own words, from a short fact card, and the AI material goes in a labelled fold below. This is the curl and LLVM shape, and ben asked for it on 15 Dec. The other option is that new PRs there wait.
5. **Disclosure.** Either keep the full model list in the body (14 Dec), or move it to the proof page and say in one sentence what the AI did. Rust, QEMU and Kubernetes ask for the one sentence, and Linux and Xen moved away from per-step tags. Qubes asks for disclosure without setting a format. Marek once asked for "info what was done with AI and what manually" ([desktop-linux-manager#338](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/338)).
6. **Pacing.** Keep one open non-security PR per repository until it gets a response. Today there is no pacing unless a maintainer asks, and Marek has asked in effect: "you are basically doing denial of service on our review" ([vmm-xen#230](https://github.com/QubesOS/qubes-vmm-xen/pull/230)), and the 15 Dec quote in section 1.

## 9. Outside prose, from the same research

- Xen's `AGENTS.md` says a possible security issue goes to security@xenproject.org "first, and nowhere else". Our zero-embargo rule contradicts it.
- Linux treats AI-found bugs as public, but says "do not publicly share a reproducer".
- LLVM, QEMU, Rust, Jellyfin, Servo, Godot, Mesa, NumPy and scikit-learn ban AI-written PR descriptions, commit messages or review replies. Better prose doesn't help there. Only a human author does.

## Appendix A. Writer card (draft)

This is the whole writing brief. Attach the fact sheet, the final diff or commit message, and three example texts from the target repository, then put the task itself last.

```text
Who reads this. The maintainer of this package. They know the code better than we do, have many of our items waiting, and decide from the first screen whether to read on. They haven't seen our investigation, and they don't need Qubes OS explained.

The description. Say what goes wrong for the user, and when. Then say what the change does, in terms of behaviour. Explain why this approach only where the maintainer would otherwise ask, and mention the one limitation that would change their decision. If you need something specific from the review, end with it, for example "please check the locking in X". A one-commit PR rarely needs more than its commit message says, so start from that text and change as little as you can. For a security item, the first sentence names the attacker, what they control and the boundary they cross, and the next one says what was shown.

Testing. Put it in its own fold, <details><summary><strong>Testing and verification</strong></summary>, as three to five plain sentences: where it ran, what happened before and after, the normal use you checked, what you didn't test, and the proof link. Full logs live on the proof page. A fold below it may quote the few decisive lines.

Replies. Give the answer or the decision in the first sentence. Add one reason or one reference if the maintainer needs it. Most replies maintainers approve are one or two sentences.

Issues. Use the six template headings. Steps are commands a maintainer can paste. Expected and Actual are one line each.

How it should sound. Like the examples: plain verbs, one idea per sentence, each sentence picking up where the last one ended. Write "I" for what you did, and "I think" or "probably" for what you infer. Use the project's names for things (qube, net qube, disposable). Name a function or a file only where the reader has to find or type it.

What stays out, and why. What the diff already shows, how we found the bug, other runs, and caveats that don't change the decision. They are true, but each one costs a busy maintainer time and buries the point, and the proof page keeps them one click away. Dense sentences cost the same way: when one carries several names, numbers or asides, split it or move the detail to the fold.

Before you finish. Read the text as the maintainer would, and delete every sentence they wouldn't miss. Check that each claim appears on the proof page. Aim for the length of the examples.
```

One example in the shape the card asks for: [qubes-manager#482](https://github.com/QubesOS/qubes-manager/pull/482), an AI-assisted PR that was merged (135 words).

```markdown
Fixes QubesOS/qubes-issues#11297

*AI-assisted*

If the app owns the clipboard when it exits, Qt gives the data to the clipboard manager while QApplication is being destroyed. For text copied from a text widget (for example the log dialog), Qt then renders it to markdown, which needs the font database, and aborts with "QFontDatabase: Must construct a QGuiApplication before accessing QFontDatabase".
This replaces the owned data with plain text before the app is torn down, so the clipboard manager still keeps the copied text.

-------

Steps to reproduce: in Qube Manager, select a running qube, Qube → Logs, select the log text, Ctrl+C, OK, then Ctrl+Q.

Tested in dom0 (qubes-manager 4.3.24, Qt 6.8.3):
- before: same message and core dump as in the issue
- after: clean exit, and the copied text is still in the clipboard
```

Why it works: the first paragraph is the user-visible failure and its cause, and the second is the fix in behaviour terms. Testing is two lines of before and after, and nothing repeats the diff. Put a sentence like this under each example in the brief.

## Appendix B. Reader test (draft)

Run this on a model family other than the writer's, in a fresh context, on the rendered text with each fold reduced to its summary line.

```text
You maintain {repo}. You know its code well and have many open pull requests today. Below is one PR as it renders on GitHub; collapsed sections show only their summary line. You may open files in the repository, but you know nothing else about this change.

Read it once, then answer:
1. In two or three sentences of your own, what is this PR about?
2. What goes wrong today, and for whom? Write "not stated" if the text doesn't say.
3. What does the change do?
4. Why this approach? "Not stated" is a fine answer.
5. What would you check or ask before merging?
6. Quote each sentence you skimmed or would have skipped.
7. Would you open "Testing and verification"? Why or why not?

Answer only these questions; leave the text as it is.
```

What the pipeline does with the answers:

- If answer 2 or 3 is wrong or "not stated" compared with the fact sheet, rewrite the lead.
- Delete the sentences quoted in answer 6, unless they hold a required fact: the security grounds, a behaviour change, or the one case a reviewer would assume was tested.
- If answer 5 is something a maintainer would block on and the fact sheet answers it, add one clause. Otherwise leave it for review.

## Appendix C. Cut pass (draft)

```text
Below are a draft and the fact sheet it was written from. Make the draft shorter without changing what it says.

Return a list of edits, one per line:
DELETE "<exact text from the draft>" because <reason>
REPLACE "<exact text>" WITH "<shorter plain text>" because <reason>

Look for sentences that restate the title or the diff, explain how Qubes OS works, give a second example of the same point, tell how the bug was found, put testing details outside the testing fold, reassure the reader about what was kept or left unchanged, hedge without a reason, or carry more than two code names.

Each edit removes or shortens text, and every claim stays as it is. If nothing should go, return NO EDITS.
```

A script applies the edits, then checks the result against the fact sheet again.

## Sources

The three research reports quote every source they cite, from pages fetched on 15 Dec 2026:

- [`prose-research/prose-research-oss-policies.md`](prose-research/prose-research-oss-policies.md): 17 projects' AI and contribution-text policies in depth, with 13 more in a table
- [`prose-research/prose-research-style-programs.md`](prose-research/prose-research-style-programs.md): style guides, prose linters, review processes and measured results
- [`prose-research/prose-research-llm-methods.md`](prose-research/prose-research-llm-methods.md): instruction load, prompt style, LLM tells, editing, LLM judges and comprehension tests

The sources this guide leans on most:

| Topic | Links |
|---|---|
| Qubes OS | [How to contribute: Using AI in contributions](https://doc.qubes-os.org/en/latest/introduction/contributing.html) |
| Linux | [Submitting patches](https://docs.kernel.org/process/submitting-patches.html), [Generated content](https://docs.kernel.org/process/generated-content.html), [Coding assistants](https://github.com/torvalds/linux/blob/master/Documentation/process/coding-assistants.rst), [Reporting issues](https://docs.kernel.org/admin-guide/reporting-issues.html), [2026 Maintainers Summit (LWN)](https://lwn.net/Articles/1099594/) |
| Xen | [AGENTS.md](https://github.com/xen-project/xen/blob/staging/AGENTS.md), [Sending patches](https://xenbits.xenproject.org/docs/unstable/process/sending-patches.html) |
| Other projects | [curl](https://daniel.haxx.se/blog/2026/10/22/ignore-the-slop/), [LLVM](https://llvm.org/docs/AIToolPolicy.html), [QEMU](https://gitlab.com/qemu-project/qemu/-/blob/master/docs/devel/llm-usage.rst), [Rust policy](https://forge.rust-lang.org/policies/llm-usage.html), [Rust writing guide](https://github.com/rust-lang/rustc-dev-guide/blob/master/src/llm-guidance/writing.md), [Zulip](https://zulip.readthedocs.io/en/latest/contributing/contributing.html#ai-use-policy-and-guidelines), [Kubernetes](https://www.kubernetes.dev/docs/guide/contributing/), [Wikipedia: Signs of AI writing](https://en.wikipedia.org/wiki/Wikipedia:Signs_of_AI_writing), [Seth Larson](https://sethmlarson.dev/slop-security-reports), [Debian GR 2026/002](https://www.debian.org/vote/2026/vote_002) |
| Writing programmes | [GOV.UK 2i](https://insidegovuk.blog.gov.uk/2017/02/06/talk-more-queue-less-faster-updates-for-gov-uk/), [Paraphrase testing](https://digital.gov/guides/plain-language/test/paraphrase-testing), [GitLab Vale tests](https://docs.gitlab.com/development/documentation/testing/vale/), [Vale at Red Hat](https://redhat-documentation.github.io/vale-at-red-hat/user-guide.html), [Vale AI review](https://docs.vale.sh/guides/ai-review), [Google style highlights](https://developers.google.com/style/highlights), [Microsoft top 10 tips](https://learn.microsoft.com/en-us/style-guide/top-10-tips-style-voice), [US Army DA PAM 600-67](https://www.govinfo.gov/content/pkg/GOVPUB-D101-PURL-LPS69018/pdf/GOVPUB-D101-PURL-LPS69018.pdf), [Google CL descriptions](https://google.github.io/eng-practices/review/developer/cl-descriptions.html), [Stripe (Slab interview)](https://slab.com/blog/stripe-writing-culture/) |
| Measured effects | [Nielsen 1997](https://www.nngroup.com/articles/concise-scannable-and-objective-how-to-write-for-the-web/), [Bettenburg et al. 2008](https://thomas-zimmermann.com/publications/files/bettenburg-fse-2008.pdf), [Pirouzkhah et al. 2026](https://arxiv.org/abs/2602.14611), [AI policies in 385 projects](https://arxiv.org/abs/2608.03329), [Watanabe et al. 2025](https://arxiv.org/abs/2509.14745) |
| Model guidance | [Anthropic prompting best practices](https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/claude-prompting-best-practices), [Fable 5.2](https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-fable-5-2), [Fable 5.1](https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-fable-5-1), [Opus 5](https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-opus-5), [Claude Code best practices](https://code.claude.com/docs/en/best-practices), [Context engineering](https://www.anthropic.com/engineering/effective-context-engineering-for-ai-agents), [OpenAI GPT-6.3](https://developers.openai.com/api/docs/guides/latest-model), [Google: LLMs in technical writing](https://developers.google.com/tech-writing/two/llms) |
| LLM research | [IFScale](https://arxiv.org/abs/2507.11538), [Harada et al.](https://aclanthology.org/2025.findings-emnlp.896/), [Gloaguen et al.](https://arxiv.org/abs/2602.11988), [Pink elephants](https://arxiv.org/abs/2402.07896), [Chakrabarty et al. COLM 2025](https://arxiv.org/abs/2504.07532), [Chakrabarty et al. CHI 2025](https://arxiv.org/abs/2409.14509), [Judge biases, TMLR 2026](https://arxiv.org/abs/2604.23178), [Goel et al.](https://arxiv.org/abs/2502.04313), [Pan et al.](https://arxiv.org/abs/2407.04549), [Abdulhai et al.](https://arxiv.org/abs/2603.18161), [Shan et al.](https://arxiv.org/abs/2608.27855), [Agrawal and Carpuat](https://aclanthology.org/2024.tacl-1.24/), [Simulated readers, JMIR 2026](https://pmc.ncbi.nlm.nih.gov/articles/PMC13690339/) |
