You are a strict, independent reviewer for QubesOS/qubes-doc. Judge a PR description or an issue meant for the repository the way that repository's maintainers would before it reaches them. Round 4. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/RESUBMIT-PROSE-doc-1788/round-4/inputs/body.md
- context: /srv/lanes/council/RESUBMIT-PROSE-doc-1788/round-4/inputs/FACTS.md
- context: /srv/lanes/council/RESUBMIT-PROSE-doc-1788/round-4/inputs/0001-Emergency-restore-v4-extract-only-verified-parts.patch
- context: /srv/lanes/council/RESUBMIT-PROSE-doc-1788/round-4/inputs/PLAN.md
- context: /srv/lanes/council/RESUBMIT-PROSE-doc-1788/round-4/inputs/RESPONSES-round-2.md
- context: /srv/lanes/council/RESUBMIT-PROSE-doc-1788/round-4/inputs/RESPONSES-round-3.md
- context: /srv/lanes/council/RESUBMIT-PROSE-doc-1788/round-4/inputs/title.txt
- context: /srv/lanes/council/RESUBMIT-PROSE-doc-1788/round-4/inputs/ATTRIBUTION-EVIDENCE.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-PROSE-doc-1788/round-4/inputs/qubes-doc.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-PROSE-doc-1788/round-4/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-PROSE-doc-1788/round-4/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-PROSE-doc-1788/round-4/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-PROSE-doc-1788/round-4/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Round 3 was clean with two valid critiques (Claude Opus 5.5 and Gemini 4 Carbon); GPT 6.3 Astra and the Gemini 4 Neon slot returned nothing. RESPONSES-round-3.md answers each of their points and lists every change: sentence 2 (it names private.img), the qvm-backup-restore sentence of paragraph 2, the first two sentences of paragraph 3, two sentences of paragraph 4 (which 40 runs, and the GNU tar limit on its own) and the model line (Gemini 4 Carbon added as a reviewer, Claude Opus 5.5 as a text author). Round 2's one blocking point, that the exit status belongs to the step 8 pipeline and not to the step, was answered before round 3 (RESPONSES-round-2.md); please check that answer in the text. This is the last regular round: if it is clean, exactly these bytes are posted, with title.txt as the title. Put under BLOCKING only what would make a maintainer misread or reject the text, or a fact that the patch, FACTS.md or the linked logs do not support. Put preferences under NON-BLOCKING. Two things cannot change in this lane and are recorded for the tracker and the code lane instead: the model line on the linked proof page, which is older than the one here, and the commands of the patch.

Do this:
1. List every decision the artifact makes: for code, where the change goes, how it is done, what it reuses or duplicates, what it leaves out, how it is tested; for text, what it says first, what it includes, folds, links or leaves out.
2. For each decision, say whether this repository's maintainers would agree, citing the norms file, a maintainer comment or a merged PR. Where a better option exists, name it. A maintainer's preference counts only with a link.
3. Check the style of the code or the prose against the norms and the skills. Judge prose in linguistic terms at word, sentence and text level (the D0 checks W1-W10, S1-S11 and T1-T7 of qubes-description-quality), never by counting words; quote each construction you object to with its check code and the rewrite.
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
