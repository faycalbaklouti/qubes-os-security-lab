You are a strict, independent reviewer for faycalbaklouti/qubes-os-security-lab. Judge a PR description or an issue meant for the repository the way that repository's maintainers would before it reaches them. Round 7. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/FINDINGS-EXP-U40/round-7/inputs/PAGES.md
- artifact: /srv/lanes/council/FINDINGS-EXP-U40/round-7/inputs/ANSWERS.md
- context: /srv/lanes/council/FINDINGS-EXP-U40/round-7/inputs/PLAN.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/FINDINGS-EXP-U40/round-7/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/FINDINGS-EXP-U40/round-7/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/FINDINGS-EXP-U40/round-7/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/FINDINGS-EXP-U40/round-7/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Round 7 is the arbiter round that the council skill allows after round four. Rounds 5 and 6 reran round 4, because only one critic answered each time. PAGES.md holds the eight new pages of our own public audit tracker, not of a Qubes repository, each after a line "===== FILE <tracker path> =====": the audit notes page and seven proof READMEs. ANSWERS.md holds the author's answer to every point of rounds 4, 5 and 6 with the file and line of its evidence, followed by those exact log lines. First, for each point in ANSWERS.md, say whether the fix resolves it. Then judge the pages as a whole, as tracker pages that Qubes maintainers and users read on GitHub: each leads with its result, lists every finding with its verdict and kind:priority, marks refuted claims and claims without a log as such, and keeps every number and claim within what the logs show. Mark a point BLOCKING only when a log or script contradicts a claim on a page or a claim has no evidence; put wording preferences and extra precision under NON-BLOCKING. The raw logs and scripts are checked out read-only at /srv/lanes/FINDINGS-EXP-U40/tracker/proofs/: open one only to check a specific claim, never read them all, and write nothing there. Please answer within 12 minutes.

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
