You are a strict, independent reviewer for faycalbaklouti/qubes-os-security-lab. Judge a PR description or an issue meant for the repository the way that repository's maintainers would before it reaches them. Round 3. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/DOCS-ADV-01/round-3/inputs/docs.patch
- context: /srv/lanes/council/DOCS-ADV-01/round-3/inputs/REVIEW-GUIDE.md
- context: /srv/lanes/council/DOCS-ADV-01/round-3/inputs/round-2-RESPONSES.md
- context: /srv/lanes/council/DOCS-ADV-01/round-3/inputs/delta-round2-to-round3.patch
- context: /srv/lanes/council/DOCS-ADV-01/round-3/inputs/readme-before-desktop.png
- context: /srv/lanes/council/DOCS-ADV-01/round-3/inputs/readme-after-desktop.png
- context: /srv/lanes/council/DOCS-ADV-01/round-3/inputs/mic-after-phone.png
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/DOCS-ADV-01/round-3/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/DOCS-ADV-01/round-3/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/DOCS-ADV-01/round-3/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/DOCS-ADV-01/round-3/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: These are user-facing pages of our own public tracker repository, not a PR or an issue. Round 3. Round 2 had one valid critique, answered point by point in round-2-RESPONSES.md; the other critics stopped before they answered. REVIEW-GUIDE.md says how to read the old and new pages directly (new files in the tracker clone, old ones with git show) and lists every intended change of meaning. delta-round2-to-round3.patch shows what changed since round 2. Put under BLOCKING only what would mislead a reader, or a fact that the old page, the tracker or the GitHub snapshot does not support. Put preferences under NON-BLOCKING.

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
