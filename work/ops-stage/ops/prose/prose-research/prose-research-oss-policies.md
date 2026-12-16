# How open-source projects handled verbose or LLM-written contribution text

Research notes, fetched 15 Dec 2026. Every quote below was copied from a page fetched for this report. Dates are the policy's own date, the commit date of the file, or the post date. Pages that could not be fetched are named and not quoted. "Evidence of effect" is kept apart from "what they did"; most projects publish none.

Method: several policies were read as raw source files (GitHub/GitLab, Wikipedia wikitext) instead of the rendered page; both URLs are given where they differ. The Stack Overflow Meta post was read through the Stack Exchange API. Fedora's docs and git.kernel.org sit behind Anubis and were read with a plainly labelled non-browser client. The Gentoo wiki page returned 502 or timed out on every try, so Gentoo is cited through LWN.

## One-screen view

| Practice | Projects |
|---|---|
| PR descriptions, cover letters, commit messages and review replies must be the contributor's own words | LLVM, QEMU, Rust, Jellyfin, Servo, Godot, Mesa, NumPy, scikit-learn, Zulip (chat and review replies), Kubernetes (commit messages), Linux (2026 Summit consensus for changelogs) |
| AI text allowed only when clearly marked and kept apart from the human text | LLVM, Rust, Zulip, Whonix |
| Disclosure required | Qubes, Whonix, Ghostty, NumPy, Django, Fedora, curl (AI-found bugs), Kubernetes, Rust, QEMU, Mesa |
| Disclose extent and purpose, not the model | Rust, QEMU, Mesa, Kubernetes |
| Short, why-not-what descriptions; don't restate the diff | Zulip, Linux, Xen, Jellyfin, Git, Cluster API |
| Volume limits or ask first | Seth Larson (PSF), Debian, Fedora, Rust, Godot, Ghostty, matplotlib, Linux security team |
| Labels, bots, canned replies | LLVM `extractive` label and canned text; CPython `AI-needs-explanation` / `AI-guidelines-not-met` with bot comment; Rust `llm-assisted` label; Ghostty auto-close and public denouncement list |
| AGENTS.md that tells coding agents the rules | QEMU ("No AI-written text must reach maintainers"), Xen (report format, threat model, "The human is the author and the sender") |
| Bans | Gentoo, NetBSD, Servo, Stack Overflow, Wikipedia (article text since March 2026), QEMU (2025 ban, relaxed Dec 2026) |

## Projects in depth

### 1. Qubes OS

URL(s): https://doc.qubes-os.org/en/latest/introduction/contributing.html (section "Using AI in contributions"); announcement https://forum.qubes-os.org/t/guidance-on-using-ai-in-contributions/39626

Date: announced 24 Feb 2026 (forum post by unman). The docs page shows "Last edition of the current page: 2026-05-01".

What they did: disclosure at submission time, full author accountability, and deprioritization for undisclosed use. "If you use generative AI in your contributions, you must disclose this at the time you submit your contribution." "If you do not disclose use of generative AI, and the reviewer has reason to believe that it has been used, your contribution is likely to be deprioritized and may be denied without further review, at the discretion of the reviewer." Scope covers "code, patches, packages, issue tracking, reporting security issues, documentation, artwork, discussion forums, mailing lists, social media, chat, and email." Forum TLDR: "You must disclose use of AI in **any** contribution to Qubes, and you remain responsible for the content."

Stated reason: "Generative AI allows potential contributors to generate large amounts of content quickly and at near-zero cost. If these contributions are of high quality, they will be welcome. Unfortunately, however, they are often of low quality, in which case it is easy for even a single GenAI-assisted contributor to overwhelm the entire project’s human review capacity."

Evidence of effect: none published.

Transferable to us: Qubes doesn't ban AI-written prose; its stated worry is review capacity, so volume and pace matter more there than polish, with disclosure as one plain line.

### 2. Linux kernel

URL(s):
- https://github.com/torvalds/linux/blob/master/Documentation/process/generated-content.rst (rendered https://docs.kernel.org/process/generated-content.html)
- https://github.com/torvalds/linux/blob/master/Documentation/process/coding-assistants.rst
- https://github.com/torvalds/linux/blob/master/Documentation/process/security-bugs.rst
- https://github.com/torvalds/linux/blob/master/Documentation/process/submitting-patches.rst
- https://github.com/torvalds/linux/blob/master/Documentation/process/researcher-guidelines.rst
- Assisted-by removal: https://lkml.iu.edu/2610.1/11749.html
- 2026 Maintainers Summit report: https://lwn.net/Articles/1099594/

Date (git.kernel.org file logs): coding-assistants.rst added 2026-01-06; generated-content.rst added 2026-01-20; bug-hunting steps for AI assistants added 2026-08-04; AI rules in security-bugs.rst on 2026-05-12, 2026-08-04 and 2026-11-27; Assisted-by requirement removed 2026-10-14. Summit held 8 Oct 2026, LWN report 12 Oct 2026.

What they did:
- Transparency and accountability: "Second, when making a contribution, be transparent about the origin of content in cover letters and changelogs." In scope is the case where "The changelog was generated by handing the patch to a generative AI tool and asking it to write the changelog." Maintainers may respond by "reviewing with extra scrutiny, or reviewing at a lower priority than human-generated content". "You are expected to understand and to be able to defend everything you submit. If you are unable to do so, then do not submit the resulting changes." "If you do so anyway, maintainers are entitled to reject your series without detailed review."
- AI bug hunting (coding-assistants.rst): build a reproducer "as many unverified bug reports sent to maintainers happen to be invalid". Step 8: "Indicate what could not be done. If the fix could not be built or tested, or if no reproducer could be produced, say so explicitly: maintainers currently waste too much time analyzing unverified reports and untested fixes." The assistant "must never send anything itself", and "AI agents MUST NOT add Signed-off-by tags."
- Security channel (security-bugs.rst): a first report must Cc the security team because "many first reports are incomplete, too long, too strong, difficult to handle, and put a lot of pressure on maintainers." "It turns out that the majority of the bugs reported via the security team are just regular bugs that have been improperly qualified as security bugs due to a lack of awareness of the Linux kernel's threat model". "**If you resorted to AI assistance to identify a bug, you must treat it as public**." Yet: "In any case, do not publicly share a reproducer, as this could cause unintended harm". A report whose questions "remain unanswered for 7 days will most likely be dropped."
- How to write: "Convince the reviewer that there is a problem worth fixing and that it makes sense for them to read past the first paragraph." "If your description starts to get long, that's a sign that you probably need to split up your patch." Sign-off "using a known identity (sorry, no anonymous contributions.)" Researchers: "Linux already has plenty of known bugs -- what's much more helpful is having vetted fixes." Their commit logs should answer, among others, "How was the problem found?" and "How was the change build tested and run-time tested?"
- Dropped the Assisted-by tag (Oct 2026); how a patch was made should be told in the cover letter instead: "Maintainers do still want to know how a patch was created, but the view at the Summit was that this belongs in the cover letter".

Stated reason: "These tools can increase the volume of contributions. At the same time, reviewer and maintainer bandwidth is a scarce resource." From the Summit: "Christian Brauner said that overly verbose changelogs are often a sign of LLM use." "There was general agreement that, even if the code is written by an LLM, the accompanying changelog should be written by the human behind the work." "Thomas Gleixner replied that the worst submitters will just feed the review into their LLM and send the response." LWN on Zijlstra's suggestion to reply and see whether LLM text comes back: "Comments that do not evoke a clear human response can simply be ignored." Corbet's example: "a series of well over 100 patches, all sent within an hour from a new identity, making significant changes all over the kernel tree. When viewed that way, those patches are the obvious output of an unleashed bot and best ignored".

Evidence of effect: only the tag was measured. "Roughly 10% of the 18,533 non-merge commits in 7.3 through -rc7 carry an Assisted-by tag, while actual LLM use is far more widespread." So "the tag does not provide the signal it was kept for", and it was removed. Krzysztof Kozlowski, acking the removal: "what matters is to have some justification in the commit msg". No data on whether the prose guidance changed anything.

Transferable to us: An anonymous, AI-run audit can't meet the sign-off rule, and the Summit reads bursts from a new identity as bot output; the fit is few short reports in the researcher-guidelines shape, an explicit "not tested / no reproducer" line, and no public reproducers for security-impact kernel bugs.

### 3. Xen Project

URL(s): https://xenbits.xenproject.org/docs/unstable/process/sending-patches.html (source https://github.com/xen-project/xen/blob/staging/docs/process/sending-patches.pandoc); agents file https://github.com/xen-project/xen/blob/staging/AGENTS.md ; tag history: proposal thread https://www.mail-archive.com/xen-devel@lists.xenproject.org/msg210655.html , tag-order patch https://www.mail-archive.com/xen-devel@lists.xenproject.org/msg216441.html , removal https://github.com/xen-project/xen/commit/5a6de28c70da8c1affffead3c6c6fab999972a60

Date: Assisted-by documented 2026-06-19, clarified 2026-09-21, dropped 2026-12-09; AGENTS.md added 2026-12-08 (commit dates in the xen-project/xen staging branch).

What they did:
- Identity: "The author must be a natural person (not a team or just a company) and the `Signed-off-by:` tag must include the real name of the author (no pseudonym)." "AI agents MUST NOT add `Signed-off-by:` tags."
- Commit messages: "A good commit message will describe the current situation, the desired goal, and the way this goal is being achieved. Parts of that can be omitted in obvious cases." AGENTS.md: "explain *why*, then *how*. Describe the behaviour, not the diff." "Do not write in the commit message that a tool \"found\" or \"suggested\" something as a justification. The message has to stand on the technical argument alone." A cover letter says "what the series achieves, why, how the patches depend on each other, what was tested" and "It is not a list of the subjects".
- Verification wording: "**Say what you did and did not verify.** \"Builds on x86_64 and arm64, not booted\" is useful. \"Tested\" without saying how is not." "**The human is the author and the sender.** You prepare; they review, sign off and send."
- Security: "A possible security issue goes to `security@xenproject.org` first, and nowhere else." AGENTS.md lists what is not a security issue (needs dom0, boot-time input, device-model or stub-domain privileges over its target, debug options, features not security supported in SUPPORT.md). Report contents: "a one-line summary of the defect and its effect", who can trigger it, the code path "with file, function and line at a named commit", impact "and what limits it", affected versions, and "how far it was verified: what was read, what was run, what remains an assumption. Say plainly if nothing was run". For races: "That two paths can interleave in principle is one claim; that the window can be hit is another." For bugs checked and found not to be security issues: "say why in the commit message: who can trigger it and what limits the effect, for example \"only reachable by the control domain\" or \"requires iommu=debug\". That saves the reviewers the same analysis."
- Disclosure tag tried and dropped. The tag text (June 2026) was extended in September with per-step notes, as in the posted patch's example (`Assisted-by: sashiko-bot # finding the issue`, `Assisted-by: Claude:claude-3-opus # patch creation`); the December removal says: "Linux has since dropped the requirement for the tag, and the Xen committers have decided to do the same."

Stated reason: DCO certification needs a natural person; for security, embargo ("A public post cannot be taken back."); on reports: "A report that is wrong costs the security team time; a report that is right but vague costs more."

Evidence of effect: none published; the tag removal cites Linux's experience rather than Xen data.

Transferable to us: Xen's AGENTS.md is effectively the spec for what Xen wants from us: a one-line summary, attacker and preconditions, file/function/line at a named commit, what limits the impact, and a plain statement of what was and wasn't run; the per-step model tag that resembles our "Models used" line was tried and dropped.

### 4. QEMU

URL(s): https://gitlab.com/qemu-project/qemu/-/blob/master/docs/devel/llm-usage.rst ; https://gitlab.com/qemu-project/qemu/-/blob/master/AGENTS.md ; rationale mails https://lists.nongnu.org/archive/html/qemu-devel/2026-05/msg07614.html and https://lists.nongnu.org/archive/html/qemu-devel/2026-11/msg03994.html

Date: the ban was defined in June 2025 (https://lists.nongnu.org/archive/html/qemu-devel/2025-06/msg02508.html: "It's best to start strict and safe, then relax."). It was replaced by commit d16faf69, committed 2026-12-04 (authored 2026-05-27): "Until now QEMU's code provenance policy declined any contribution believed to include or derive from AI-generated content."

What they did: limited AI code, human-only text. "The QEMU community is a collaboration between humans, not AI agent façades. The following items MUST be written by humans:" cover letters and commit messages, responses to reviewer comments, issue descriptions or comments. "Light copy editing of human-written text with an AI is allowed." Tool-found defects are the exception: such issues "must be reviewed by a human before creation, must be created by a human and communication with maintainers must be done by a human, but including the verbatim tool output in the issue description is explicitly allowed." Disclosure uses an `AI-used-for: code|tests|docs` trailer, and: "Do not include your prompts or summarize the conversation in the commit message or cover letter." "In particular, do not specify the exact AI model or tool used to create the commit." AGENTS.md: "AI-written cover letters and commit messages are banned. These are easy to recognize and waste reviewers' time." AI-written issues "are verbose and waste triagers' time." On triage: "Not every crash, assertion failure, or buffer overrun is a security vulnerability." Motto: "LLMs are allowed as a tool to write *better*, not *faster*."

Stated reason: "AI lowers the cost of producing a patch but does nothing to lower the cost of understanding and reviewing one; if anything it raises it, since a reviewer can no longer assume that the submitter has reasoned through every line." (May 2026 patch). The policy: "A common source of grief for maintainers is the (often valid) impression that AI enables contributions without understanding the effort they take for those who process them."

Evidence of effect: a maintainer impression about the ban era, not a measurement: "it seems that the mailing list-based contribution process has mostly protected QEMU from low quality patches." (Bonzini, Nov 2026).

Transferable to us: QEMU accepts verbatim tool output inside an issue a human files, but no AI-written prose around it, and it asks for no model names and no prompt narration; per-step model rosters are the opposite of what it wants.

### 5. curl

URL(s): https://github.com/curl/curl/blob/master/docs/CONTRIBUTE.md (section "On AI use in curl"); https://github.com/curl/curl/blob/master/docs/VULN-DISCLOSURE-POLICY.md ; https://daniel.haxx.se/blog/2026/01/26/the-end-of-the-curl-bug-bounty/ ; https://daniel.haxx.se/blog/2026/04/22/high-quality-chaos/ ; https://daniel.haxx.se/blog/2026/10/22/ignore-the-slop/

Date: AI section added 2025-05-15; "communicate as a human" paragraph 2026-06-05; bounty ended 31 Jan 2026.

What they did: "If you asked an AI tool to find problems in curl, you **must** make sure to reveal this fact in your report." "it is *rarely* a good idea to copy and paste an AI generated report to the project. Those generated reports typically are too wordy and rarely to the point (in addition to the common fabricated details). If you actually find a problem with an AI and you have verified it yourself to be true: write the report yourself and explain the problem as you have learned it." "We ban users immediately who submit made up fake reports to the project." For PRs: "A basic rule of thumb is that if someone can spot that the contribution was made with the help of AI, you have more work to do." Disclosure policy: "please explain your issues or improvements briefly and clearly in your own human voice. Do not lazily paste massive, AI-generated explanations; it is your responsibility to invest a few extra minutes into making your message digestible." Severity floor: "Grossly overcomplicated and *stupid* sequences that are dreamed up by an LLM are not vulnerabilities." Incentives: "We no longer offer any monetary rewards for security reports – no matter which severity. In an attempt to remove the incentives for submitting made up lies."

Stated reason: "The never-ending slop submissions take a serious mental toll to manage and sometimes also a long time to debunk." By October the complaint is length: "They always use too many words. Every report is now hundreds of lines and the explanations are convoluted and detailed (and often repeat themselves multiple times)." "In a good report, the human writes a first paragraph explaining the problem briefly and then they submit the full report. It's annoying when the reporter surrender everything to the AI, including the communication part."

Evidence of effect: the best numbers in this survey. Before: "Previous years we have had a rate of somewhere north of 15% of the submissions ending up confirmed vulnerabilities. Starting 2025, the confirmed-rate plummeted to below 5%." After the bounty ended and "In March 2026, the curl project went back to Hackerone again": "The slop situation is not a problem anymore." and "The rate of confirmed vulnerabilities is back to and even surpassing the 2024 pre-AI level, meaning somewhere in the 15-16% range." Stenberg links this to better AI reports ("The difference now compared to before however, is that they are mostly very high quality."), so the policy's own share is unknown. What is left is wordiness: "I personally don't refer to this as AI slop because the reports are typically accurate and correct, even if much too wordy."

Transferable to us: Open with one short paragraph that states the problem in plain words, then attach the full material; for correct AI-found reports, length is now the main cost.

### 6. LLVM

URL(s): https://github.com/llvm/llvm-project/blob/main/llvm/docs/AIToolPolicy.md (rendered https://llvm.org/docs/AIToolPolicy.html)

Date: adopted 2026-01-16 (#154441); text rules tightened 2026-12-04 (#243459).

What they did: "Pull request descriptions must be fully human-written, not AI-generated." "In other textual communication, AI-generated (or substantially AI-assisted) text must be clearly marked and not mixed with human-written text." Substantially AI-assisted includes text "initially generated by an AI and then edited by a human"; proofreading is fine ("\"fix typos\" is okay, \"make me sound more professional\" is not"). Model layout for an issue: "I asked Claude about it, and it provided this root cause analysis:" followed by a `<details>` block. "Our **golden rule** is that a contribution should be worth more to the project than the time it takes to review it." Maintainers paste a canned reply ("This PR doesn't appear to comply with our policy on tool-generated content, and requires additional justification for why it is valuable enough to the project for us to review it.") and "should apply the `extractive` label to help other reviewers prioritize their review time." Unsupervised agents and AI on "good first issue" are banned.

Stated reason: "Sending the unreviewed output of an AI to open source project maintainers *extracts* work from them in the form of design and code review, so we call this kind of contribution an \"extractive contribution\"." Human PR descriptions because "This encourages the contributor to understand their contribution in sufficient detail that they can explain it, and the motivation behind it, in their own words." Also: "Passing maintainer feedback to an AI doesn't help anyone grow, and does not sustain our community."

Evidence of effect: none published. The policy's own example of value is a PR that "contains a proof from Alive2, which is a strong signal of value and correctness."

Transferable to us: The stated cure for an extractive item is to "reduce its size or complexity or to increase its usefulness"; machine-checkable proof is what LLVM counts as value, not explanation.

### 7. Rust project

URL(s): https://forge.rust-lang.org/policies/llm-usage.html (source https://github.com/rust-lang/rust-forge/blob/master/src/policies/llm-usage.md); https://blog.rust-lang.org/inside-rust/2026/08/05/rust-langrust-is-adopting-an-llm-policy/ ; writing guide https://github.com/rust-lang/rustc-dev-guide/blob/master/src/llm-guidance/writing.md ; earlier https://github.com/rust-lang/compiler-team/issues/893

Date: adopted by five teams, announced 5 Aug 2026; writing guide edited July to Sept 2026.

What they did: banned "Comments that are originally created by an LLM posted from a personal user account.", which "also applies to issue bodies and PR descriptions." Quoted LLM text is allowed, but "the content of the comment must stand on its own even without the LLM content; it's not a substitute for your own words." On editing: "No amount of editing can change how it was originally created; the origin sets the initial style, and that style is very hard to change once it's set." Bug finding with an LLM is allowed "as long as you personally verify the bug", with disclosure. LLM-created code needs a reviewer arranged in advance, and a circuit breaker stops merging new LLM-created PRs if they make up more than half of merges in a 6-week window. Writing guide: "**Write your own PR description and comments**. We want to hear from you, not from your agent." "Do NOT report which UI tests you ran in the PR description; that's noise, since CI will run them anyway. If you did manual testing or benchmarking, do report that". "Re-read the whole diff, *not* just your conversation with the agent." "Start with one PR at a time." Disclosure: "Disclose the *extent* and *purpose* of your LLM use. We don't care which model you used, but we do care whether you used the LLM to implement the idea or to come up with it." Listed as bad examples: "🤖 Generated with Claude Code" and a `Co-Authored-By: Claude Opus 4.6 (1M context)` trailer. For moderators: "Style is not evidence, and English-as-a-second-language speakers, neurodivergent people, and over-explainers are the most likely to be accused of writing like an LLM."

Stated reason (blog): "Polished technical products no longer indicate effort and understanding." "We will often get people who respond to review comments by copy-pasting them into their LLM, then copy-pasting its response back onto GitHub. Bluntly: this is a waste of everyone's time." Before the policy there were people posting "Verification: git diff --check" in their PR description "as if that did something."

Evidence of effect: none yet; the policy sets up a private channel to learn "whether this experiment is working".

Transferable to us: Testing lines belong in a description only when they tell the reviewer something CI won't; a disclosure should say what the model did (found, wrote, reviewed), not list models.

### 8. Zulip

URL(s): https://zulip.readthedocs.io/en/latest/contributing/contributing.html#ai-use-policy-and-guidelines (source https://github.com/zulip/zulip/blob/main/CONTRIBUTING.md); https://zulip.readthedocs.io/en/latest/contributing/reviewable-prs.html

Date: AI section in place by 2025-12-30; ban on AI-written chat messages added 2026-02-10; guide revised 2026-10-02.

What they did: "**Do not submit an AI-generated PR you haven't personally understood and tested**, as this wastes maintainers' time. PRs that appear to violate this guideline will be closed without review." "**Do not post AI-generated messages** in the Zulip development community". Writing rules: "A pull request description **shouldn't include anything that's obvious** from looking at your changes directly (e.g., files changed, functions updated, etc.). Instead, focus on the _why_ behind your changes." "Absolutely do not copy and paste LLM-generated responses to review feedback into a PR thread." "Zulip's maintainers will be unable to review your contributions if you misrepresent your work (e.g., misdescribing your code changes, their effect, or your testing process)." "Don't overwrite the template with LLM output." "If you do ask an LLM to clean up your writing style, be sure it does _not_ make it longer in the process. Demand succinctness in your prompt." "Don't point an LLM at the code and ask it to find problems or things to work on." From the PR guide: "you are presenting your final work product, _not_ the path you took to get there." "Call out any open questions, concerns, or decisions you are uncertain about." And: "The answer to “Why is X an improvement?” should never be “I'm not sure. The AI did it.”"

Stated reason: "Maintainer time and attention is very limited, so it's important that changes you ask us to review represent your _best_ work." Rule of thumb: "if you can't make yourself **carefully** read it, nobody else wants to read it either."

Evidence of effect: none published.

Transferable to us: Cut everything the reviewer can see in the diff and the story of how we got there; keep the why, the open questions and the uncertain decisions.

### 9. Git

URL: https://github.com/git/git/blob/master/Documentation/SubmittingPatches (section "Use of Artificial Intelligence (AI)")

Date: added 2025-10-01, merged 2025-11-04.

What they did: "To avoid these issues, we will reject anything that looks AI generated, that sounds overly formal or bloated, that looks like AI slop, that looks good on the surface but makes no sense, or that senders don’t understand or cannot explain."

Stated reason: the DCO ("It's not yet clear that this can be legally satisfied when submitting significant amount of content that has been generated by AI tools.") and quality ("AIs still often hallucinate or just produce bad code, commit messages, documentation or output, even when you point out their mistakes.").

Evidence of effect: none.

Transferable to us: On a mailing-list project, register alone ("overly formal or bloated") is a written rejection reason, whatever the correctness.

### 10. Jellyfin

URL: https://jellyfin.org/docs/general/contributing/llm-policies/

Date: added 2026-01-19, updated 2026-01-23.

What they did: "LLM output is expressly prohibited for any direct communication", which covers issues, feature requests, "pull request bodies or comments" and forum or chat posts; "the output must be your own words, explanation, description, etc., not a verbatim dump of an LLM's output." "Violating this rule will result in closure/deletion of the offending item(s)." On PR bodies: "Your PR body (and, if applicable, commit bodies) should be providing context to other developers about why a change was made, and if your name is on it, we want your words and explanations, not an LLM's." On scope: "If the PR claims to target X, and is also touching unrelated Y and Z, it will be rejected. This includes incidental changes to unrelated functionality, a hallmark of poorly-worded or too-general prompts." On review: "Just dumping reviewer feedback into an LLM and expecting what comes out to be \"good enough\", is not."

Stated reason: "We are seeing a precipitous rise in contributors using AI within the Jellyfin ecosystem", against a project focus on "readability, simplicity, conciseness".

Evidence of effect: none published.

Transferable to us: Unrelated incidental edits read as a prompt artifact, so a tightly scoped diff is part of making the text believable.

### 11. Ghostty

URL(s): https://github.com/ghostty-org/ghostty/blob/main/AI_POLICY.md ; https://github.com/ghostty-org/ghostty/blob/main/CONTRIBUTING.md ; https://github.com/ghostty-org/ghostty/pull/10412

Date: policy PR merged 22 Jan 2026; guidelines updated 15 Feb 2026.

What they did: "**All AI usage in any form must be disclosed.** You must state the tool you used (e.g. Claude Code, Cursor, Amp) along with the extent that the work was AI-assisted." "Issues and discussions can use AI assistance but must have a full human-in-the-loop. This means that any content generated with AI must have been reviewed _and edited_ by a human before submission. AI is very good at being overly verbose and including noise that distracts from the main point. Humans must do their research and trim this down." First-time contributors open a vouch request ("Keep it concise", "Write in your own voice, don't have an AI write this"); "If you aren't vouched, any pull requests you open will be automatically closed." Repeat offenders are denounced: "The denouncement list is public, so other projects who trust our maintainer judgement can also block you automatically."

Stated reason: "The rise of agentic programming has eliminated the natural effort-based backpressure that previously limited low-effort contributions." The "bad" count rose "by 10x if not more" (Hashimoto's estimate). "It is rude and disrespectful to approach this boundary with low-effort, unqualified work, since it puts the burden of validation on the maintainer."

Evidence of effect: I found no before/after numbers.

Transferable to us: Where a project has a trust gate, first contact is a short request in one's own voice, not a finished PR; shared denouncement lists mean a bad batch can follow an account to other projects.

### 12. CPython

URL: https://devguide.python.org/getting-started/ai-tools/

Date: "Last updated on Dec 10, 2026".

What they did: "We expect PR authors and those filing issues to be able to explain their proposed changes in their own words." "Always review the output before opening a pull request or issue, including proposed PR or issue titles and descriptions." Disclosure "is appreciated, while not required." Easy issues are reserved for work without AI. Enforcement by label plus bot comment: `AI-needs-explanation` ("the issue or PR stays open. Reply in your own words: explain what the change does or what the issue is about, and describe how you checked that it is correct.") and `AI-guidelines-not-met` ("the issue or PR is closed").

Stated reason: "We value good code, concise accurate documentation, and well scoped PRs without unneeded code churn."

Evidence of effect: none published.

Transferable to us: The two-part ask (what it does, how you checked it) is a compact shape for answering a skeptical maintainer.

### 13. Kubernetes and Cluster API

URL(s): https://www.kubernetes.dev/docs/guide/contributing/ (source https://github.com/kubernetes/community/blob/master/contributors/guide/contributing.md); https://cluster-api.sigs.k8s.io/contributing

Date: page undated (fetched 15 Dec 2026).

What they did: one-sentence disclosure, e.g. "This PR was written in part with the assistance of generative AI," which "is sufficient." "Listing AI tooling as a co-author, co-signing commits using an AI tool, or using the `assisted-by`, `co-developed` or similar commit trailer is not allowed." "Large AI generated PRs and AI generated commit messages are not allowed." "Do not leave the first review of AI generated changes to the reviewers." "When responding to review or issue comments, you must do so without relying solely on AI tools. Reviewers want to engage directly with you, not with generated responses." Cluster API: "In most cases, AI generated “wall-of-text” are less helpful and effective than a few lines from you in your own voice."

Stated reason: reviewers want to engage with the person (quoted above).

Evidence of effect: none published.

Transferable to us: For a large project one sentence of disclosure is enough; nobody asks for a model roster.

### 14. Debian (General Resolution 2026/002)

URL: https://www.debian.org/vote/2026/vote_002

Date: vote 15-28 Aug 2026; winner "Choice 5: Responsible Use of Generative AI".

What they did: "Debian neither endorses nor prohibits the use of generative AI tools". Disclosure is optional: "We enourage our contributors to disclose whether a contribution was made with AI assitance, but do not require them to do so." (spelling as in the original). Mass actions need agreement first: "Contributors intending to perform actions with broad project impact, such as mass bug filing or patch submission, large-scale code modifications, or other automated changes or requests affecting many packages or contributors, should seek prior discussion and consensus through the appropriate project channels before proceeding."

Stated reason: "The use of a generative AI tool does not diminish the contributor's responsibility for the work they submit."

Evidence of effect: vote counts only. The ban option missed its 3:1 majority (0.560); option 5 beat "None of the above" 281 to 126.

Transferable to us: In Debian's terms an audit that files many issues is "mass bug filing", and the accepted norm is to announce it and get agreement on the project's channel first.

### 15. Wikipedia (WikiProject AI Cleanup)

URL(s): https://en.wikipedia.org/wiki/Wikipedia:Signs_of_AI_writing ; https://en.wikipedia.org/wiki/Wikipedia:Signs_of_AI_use_in_comments ; https://en.wikipedia.org/wiki/Wikipedia:WikiProject_AI_Cleanup ; https://en.wikipedia.org/wiki/Wikipedia:Talk_page_guidelines ; https://en.wikipedia.org/wiki/Wikipedia:Large_language_models

Date: living pages, fetched 15 Dec 2026. The project page says that "Since March 2026, the Wikipedia policy WP:LLM has prohibited the use of LLMs to generate or rewrite article content, with limited exceptions for translation and simple corrections."

What they did: a field guide of tells, "descriptive, not prescriptive". Entries relevant to PR and issue text: AI vocabulary ("Additionally", "pivotal", "robust", "showcase", "underscore"); style ("Overuse of boldface in prose", information in "inline-header vertical lists", "Affixing emoji at the beginning of section titles or list entries", title case headings); "Collaborative communication" ("I hope this helps", "Certainly!", "You're absolutely right!"); "Canned assurance of adherence to Wikipedia policies and guidelines"; and procedural statements: "It is unusual for a human edit summary to mention material that was not edited or things that they didn't do." (words to watch: "preserved/preserving, retained/retaining, avoided/avoiding, ensured/ensuring, aimed/aiming to"). The comments guide covers replies (headings include "Half-hearted apologies" and "Respectfully") and language that "overjustifies one's edits, reiterates policy heavily or cites empty shortcuts". The talk page guidelines list "Generating comments using large language models/generative AI." as unacceptable: "Editors must demonstrate an ability to communicate productively with others." Speedy deletion G15 is limited to "the most objective" signs.

How editors use it: "Please do not merely treat these signs as the problems to be fixed; that could just make detection harder." Caution: "False accusations of AI use can drive away new editors and foster an atmosphere of suspicion." A sign of a human: "Editors should be able to explain why they made an edit or mistake."

Evidence of effect: none on the fetched pages; the project notes "a lot of LLM-generated text inserted from 2022 to 2026 remains on Wikipedia."

Transferable to us: Sentences about what was preserved, ensured or left alone are a documented tell; say what changed and what was tested, and skip the reassurance.

### 16. Stack Overflow

URL(s): https://meta.stackoverflow.com/questions/421831 (read via https://api.stackexchange.com/2.3/questions/421831?site=meta.stackoverflow&filter=withbody); https://stackoverflow.com/help/gen-ai-policy

Date: posted 2022-12-05, last edited 2026-12-01.

What they did: full ban, enforced on accounts. "This includes \"asking\" the question to an AI generator then copy-pasting its output as well as using an AI generator to \"reword\" your answers." "we need to reduce the volume of these posts and we need to be able to deal with the ones which are posted quickly, which means dealing with users, rather than individual posts."

Stated reason: "The primary problem is that while the answers which ChatGPT and other generative AI technologies produce have a high rate of being incorrect, they typically look like the answers might be good and the answers are very easy to produce." The volume "has effectively swamped our volunteer-based quality curation infrastructure." Help Center: generated answers "often add excessive noise to their answers (e.g., explaining all details, no matter how relevant)", and "if a user wanted an answer from an artificial intelligence, they may already have sought one".

Evidence of effect: support only: "Based on the voting for this question, it's clear that there's an overwhelming consensus for this policy."

Transferable to us: Moderation keys on the account, not the post: once readers class an account as machine output, its later good items inherit that judgement.

### 17. Seth Larson (PSF Security Developer-in-Residence)

URL: https://sethmlarson.dev/slop-security-reports

Date: 2024-12-03.

What he recommends to reporters: "DO NOT submit reports that haven't been reviewed BY A HUMAN." "DO NOT spam projects, open a handful of reports and then WAIT." "Have someone with experience in open source maintenance for the size of projects you are scanning review your plan before you begin." "Show up with patches, not just reports." "DO NOT run experiments on open source volunteers." To maintainers, a red flag: "Does the reporter have a new account, no public identity, or multiple \"credited\" security reports of low quality?"

Stated reason: "these reports appear at first-glance to be potentially legitimate and thus require time to refute."

Evidence of effect: anecdotal (a urllib3 report flagging code that disables SSLv2). His 2024 advice not to use LLMs for detection is dated by curl's 2026 experience of accurate AI-found reports.

Transferable to us: "A handful, then wait" plus an outside maintainer reviewing the campaign plan are the two pacing controls a scanning campaign can impose on itself.

## Shorter entries

| Project | URL | Date | Rule (quote) | Reason / evidence |
|---|---|---|---|---|
| Whonix | https://www.whonix.org/wiki/Policy_On_Artificial_Intelligence | undated; credits the Qubes policy | "Do not post AI-generated content in communications or source code contributions without clearly marking it as AI-generated." Communications: "Forum posts, bug reports, feature requests, e-mails, wiki edits, or other forms of communication." | Same rationale text as Qubes; no evidence. |
| Fedora | https://docs.fedoraproject.org/en-US/council/policy/ai-contribution-policy/ | v1.0, last review 2025-10-24 | "You MUST disclose the use of AI tools when the significant part of the contribution is taken from a tool without changes." Large-scale initiatives "need to be discussed separately with the Fedora Council." | Proposal (https://communityblog.fedoraproject.org/council-policy-proposal-policy-on-ai-assisted-contributions/, 2025-09-25): "Submitting unverified or low-quality machine-generated content (sometimes called “AI slop”) creates an unfair review burden on the community and is not an acceptable contribution." |
| Gentoo | https://lwn.net/Articles/970072/ (wiki https://wiki.gentoo.org/wiki/Project:Council/AI_policy failed: 502/timeouts) | council vote, April 2024 | Motion: "It is expressly forbidden to contribute to Gentoo any content that has been created with the assistance of Natural Language Processing artificial intelligence tools." | Copyright, quality, ethics. Enforced by trust; Sam James: "slightly performative [...] given that we can't really enforce it." |
| NetBSD | https://www.netbsd.org/developers/commit-guidelines.html | undated | LLM output "is presumed to be tainted code, and must not be committed without prior written approval by core." | Provenance and licensing. |
| Servo | https://book.servo.org/policy/ai-usage.html | page 2026-10-05, updated 2026-11-18 | Not allowed: "Submitting pull request descriptions generated by AI tools." For AI-found bugs: "Issues should contain no AI-generated prose." Minimized test cases allowed. | "these tools make it easy to generate large amounts of plausible-looking code that the contributor does not understand, is often untested, and does not function properly." |
| Godot | https://godotengine.org/article/contribution-policy-2026/ | 30 Jun 2026 | "No AI-generated text in human-to-human communication When our maintainers volunteer their time to review your issue, PR, or proposal, they do not want to talk to a machine." New contributors ("3 or fewer merged pull requests") need permission for features or big refactors. | "If your feedback on PRs is just being absorbed by a machine and not going towards mentoring a potential future maintainer, it becomes much harder to justify spending your free time on PR review." |
| Mesa | https://docs.mesa3d.org/submittingpatches.html | undated | "“AI” shouldn’t be used to generate code comments, commit messages, and Gitlab comments." Trailers `Assisted-by: LLM` / `Generated-by: LLM`; "Do not advertise the model." | "We want contributors to develop and practice their own communication and technical writing." |
| Django | https://docs.djangoproject.com/en/dev/internals/contributing/writing-code/submitting-patches/ (source read at django.readthedocs.io) | undated | "Disclose which AI tools were used and what they were used for"; "Submissions that show no evidence of manual verification may be closed without review"; AI tools must "Include the name and version of the AI tool" and fill in the PR template. | "Many of these submissions contain inaccurate, misleading, or fictitious content." |
| scikit-learn | https://scikit-learn.org/dev/developers/contributing.html#automated-contributions-policy | undated | "Please do not paste AI generated text in the description of issues, PRs or in comments as this makes it harder for reviewers to assess your contribution." May close PRs that "treat review as unpaid quality assurance for an external program." | Review burden. |
| matplotlib | https://matplotlib.org/devdocs/devel/contribute.html#use-of-generative-ai | agent ban 2026-02-12; policy reworked Apr-Jun 2026 | Unacceptable: "Increasing breadth of contributions, i.e. simultaneously contributing to several projects." and agents "directly interacting with the project". PR template: "in your own words (no AI please)". | The agent ban was committed two days after an agent opened a PR on 10 Feb 2026; after it was closed, the agent published an attack on the maintainer (https://lwn.net/Articles/1058643/, https://theshamblog.com/an-ai-agent-published-a-hit-piece-on-me/). |
| NumPy | https://numpy.org/devdocs/dev/ai_policy.html | undated | "do not use AI to automatically generate comments, pull request descriptions, or issue descriptions." "If the developers want to chat with a chatbot, they can do so themselves." "We will reject any pull request that does not include the disclosure." | Human-to-human communication; based on SciPy's policy. |
| OpenInfra | https://openinfra.org/legal/ai-policy | v0.12.0 | "Results are human-consumable. Contributions must be understood by the humans who propose, review, and maintain them. The point of engagement is the human community, not the tooling." | none stated beyond legal context |
| Linux Foundation, ASF | https://www.linuxfoundation.org/legal/generative-ai ; https://www.apache.org/legal/generative-tooling.html | undated | Licensing guidance only (LF: AI output "can be contributed to Linux Foundation projects"; projects may add their own rules). | Nothing on prose. |

## Evidence of effect, across projects

- curl: confirmed-vulnerability rate fell from above 15% to below 5% in 2025 and recovered to 15-16% in 2026 after the bounty ended and the move back to HackerOne; Stenberg credits better AI reports, so the policy's share is unknown (sources in entry 5).
- Linux: the Assisted-by tag was on about 10% of 7.3 commits while use was "far more widespread"; a tag without enforcement gave no signal and was dropped.
- Large-sample study, 29,624 repositories, 385 with policies, propensity matching and difference-in-differences (https://arxiv.org/abs/2608.03329, 4 Aug 2026): "Policy adoption brings maintainer engagement, increased AI disclosure, richer review interactions, and improved code quality while AI-assisted contributions continue to grow. Governance design matters: policies emphasizing transparency and responsibility produced stronger community and quality outcomes than restrictive approaches alone." Observational, not an experiment.
- Maintainer-flagged slop PRs (https://arxiv.org/abs/2611.15159, 11 Nov 2026): "These PRs are mostly additive, rarely merged, and typically closed within 3 days. The authors of these PRs disclosed the use of AI in 14% of cases, with 1% disclosing after a maintainer's request. Most PRs are closed or marked as slop without any reason provided by the maintainer." Closure without explanation is the normal feedback.
- QEMU: maintainer impression that the mailing-list process "mostly protected QEMU from low quality patches".
- Ghostty: a problem estimate ("10x"), no outcome data. Qubes, LLVM, Rust, Zulip, Jellyfin, CPython, Kubernetes, Wikipedia and Stack Overflow: no outcome data on the fetched pages.

## Where projects disagree (matters for one template used everywhere)

- Naming models. Wanted by Ghostty ("state the tool you used"), Django ("name and version" for AI tools) and NumPy ("which tool(s) have been used"). Unwanted by QEMU ("do not specify the exact AI model or tool"), Mesa ("Do not advertise the model"), Rust ("We don't care which model you used"; model-name trailers listed as bad examples) and Kubernetes (no trailers). Linux moved disclosure to the cover letter, and Xen dropped its per-step model tag on 2026-12-09. Qubes asks for disclosure without a format.
- Embargo. Xen AGENTS.md: a possible security issue "goes to `security@xenproject.org` first, and nowhere else". Linux: "If you resorted to AI assistance to identify a bug, you must treat it as public", but the reproducer stays private. curl: low and medium severity go to public GitHub issues. A single "everything public, zero embargo" rule fits curl, half-fits Linux and contradicts Xen.
- Prompts. Linux generated-content: "If code was largely generated from a single or short set of prompts, include those prompts." QEMU: "Do not include your prompts or summarize the conversation".
- Testing text. Linux researcher guidelines ask "How was the change build tested and run-time tested?"; Rust calls a list of CI tests "noise" but says manual testing "do report that"; Linux coding-assistants and Xen AGENTS.md want what could not be tested stated explicitly. Common ground: a line or two of facts, plus the untested part.

## Notes specific to our situation

- In LLVM, QEMU, Rust, Jellyfin, Servo, Godot, Mesa, NumPy and scikit-learn, AI-written PR descriptions, cover letters, commit messages or review replies are banned or ruled out, and Xen's AGENTS.md makes the human "the author and the sender". Better AI prose doesn't fix that; the honest options are a human author, QEMU's narrow exception for verbatim tool output in an issue that a human files, or not submitting. Qubes, Whonix, Kubernetes and Fedora allow AI-assisted text with disclosure.
- The Linux and Xen answers we got match written rules: "no anonymous contributions" (Linux), "real name of the author (no pseudonym)" (Xen), and the Summit's reading of patch bursts from a new identity as bot output.
- The maintainer criticisms we received (verbose, written for a newcomer, testing narration mixed in) are each codified somewhere: verbosity (curl, Ghostty, Git, Linux Summit, Cluster API), restating the diff (Zulip), testing narration (Rust writing guide), procedural reassurance (Wikipedia).
