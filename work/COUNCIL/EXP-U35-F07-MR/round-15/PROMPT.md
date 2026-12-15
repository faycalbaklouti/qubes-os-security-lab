You are a strict, independent reviewer for virgl/virglrenderer. Judge a PR description or an issue meant for the repository the way that repository's maintainers would before it reaches them. Round 15. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/EXP-U35-F07-MR/round-15/inputs/mr-title.txt
- artifact: /srv/lanes/council/EXP-U35-F07-MR/round-15/inputs/mr-body.md
- context: /srv/lanes/council/EXP-U35-F07-MR/round-15/inputs/rule-testing-spoiler.md
- context: /srv/lanes/council/EXP-U35-F07-MR/round-15/inputs/previous-visible-round-14.md
- context: /srv/lanes/council/EXP-U35-F07-MR/round-15/inputs/RESPONSES-prose-round-14.md
- context: /srv/lanes/council/EXP-U35-F07-MR/round-15/inputs/0001-drm-amdgpu-Validate-blob-size-of-GEM-buffers.patch
- context: /srv/lanes/council/EXP-U35-F07-MR/round-15/inputs/README.md
- context: /srv/lanes/council/EXP-U35-F07-MR/round-15/inputs/RESULTS-r9.md
- context: /srv/lanes/council/EXP-U35-F07-MR/round-15/inputs/run-harness.sh
- context: /srv/lanes/council/EXP-U35-F07-MR/round-15/inputs/run-ci.sh
- context: /srv/lanes/council/EXP-U35-F07-MR/round-15/inputs/PLAN.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U35-F07-MR/round-15/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U35-F07-MR/round-15/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U35-F07-MR/round-15/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U35-F07-MR/round-15/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Round 15 checks a new layout of the merge request text, not new facts. Prose round 14 was clean (3 valid critiques, 0 blocking points), but it passed the text before a rule of 15 Dec: testing and verification go into a bold <details><summary><strong>Testing and verification</strong></summary> spoiler right below the description and above the plain trace folds, never as bare visible text. rule-testing-spoiler.md has the exact wording. The visible text now keeps what breaks, the security grounds with their one clause on what was shown, the cause, the fix, the page-size limit, one sentence on the missing AMD GPU run with the request to @pepp and the Draft, and the DCO sentence. The spoiler holds where and how the harness ran, the result table, LeakSanitizer, the CI jobs, what wasn't tested with the reading of Mesa's driver, and the proof link with the Qubes OS sentence. previous-visible-round-14.md is the visible text that round 14 passed. The three trace folds, the Models used line and the disclosure line are byte-identical to round 14. Please judge: (1) whether anything still in the visible text is testing narration under the rule, or anything in the spoiler belongs in the visible text; (2) whether a fact was lost or changed in the move; (3) any factual error, or anything a virglrenderer maintainer would ask about, and which side the maintainers would take, with evidence. These are fixed and not up for removal: the sentence that no Qubes OS release ships this code, the sentence on why the commit has no Signed-off-by, the Draft state, the TRACKER_SHA token in the proof link (the judge replaces it with the tracker commit after publishing), the complete folds, and the one-line Models used line.

Do this:
1. List every decision the artifact makes: for code, where the change goes, how it is done, what it reuses or duplicates, what it leaves out, how it is tested; for text, what it says first, what it includes, folds, links or leaves out.
2. For each decision, say whether this repository's maintainers would agree, citing the norms file, a maintainer comment or a merged PR. Where a better option exists, name it. A maintainer's preference counts only with a link.
3. Check the style of the code or the prose against the norms and the skills. Judge prose in linguistic terms at word, sentence and text level (the D0 checks W1-W12, S1-S11 and T1-T7 of qubes-description-quality), never by counting words; quote each construction you object to with its check code and the rewrite. For PR bodies, block if "how it was tested" / verification narration is mixed into bare visible text instead of placed in a bold `<details><summary><strong>Testing and verification</strong></summary>` spoiler above the lower-priority plain trace folds (D2.6, 15 Dec rule).
4. Name each trade-off and which side the maintainers would choose.
5. If the artifact offers options, choose the one the maintainers would prefer, and say why.

Answer with exactly these sections and nothing else:
BLOCKING:
- <point> | <why, with the evidence> | <the change that resolves it>
(write "BLOCKING: none" if nothing blocks submission)
NON-BLOCKING:
- <point> | <change>
CHOICE: <the option you choose and why, or n/a>
VERDICT: <blocks submission | ready after the non-blocking changes | ready>

Be concrete. Don't praise, don't restate the artifact, and don't rewrite it beyond short replacement lines.
