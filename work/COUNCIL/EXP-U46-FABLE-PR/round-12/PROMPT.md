You are a strict, independent reviewer for QubesOS/openqa-tests-qubesos. Judge a PR description or an issue meant for the repository the way that repository's maintainers would before it reaches them. Round 12. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/EXP-U46-FABLE-PR/round-12/inputs/pr-body.md
- artifact: /srv/lanes/council/EXP-U46-FABLE-PR/round-12/inputs/pr-title.txt
- context: /srv/lanes/council/EXP-U46-FABLE-PR/round-12/inputs/CHANGE.md
- context: /srv/lanes/council/EXP-U46-FABLE-PR/round-12/inputs/round-11-RESPONSES.md
- context: /srv/lanes/council/EXP-U46-FABLE-PR/round-12/inputs/proof-README.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U46-FABLE-PR/round-12/inputs/openqa-tests-qubesos.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U46-FABLE-PR/round-12/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U46-FABLE-PR/round-12/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U46-FABLE-PR/round-12/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U46-FABLE-PR/round-12/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Confirmation of one trailer change. Round 11 was clean (0 blocking points from three critics). Its critic Claude Fable 5.2 asked, as required before posting, that the Models used line name this round's reviewer; CHANGE.md shows the only change in pr-body.md since round 11: 'review by' now lists Claude Fable 5.2 as well. round-11-RESPONSES.md answers every point of round 11. Check that the line matches the council record (critics: GPT 6.3 Astra and Gemini 4 Neon in every round, Claude Opus 5.5 in rounds 1 to 10, Gemini 4 Carbon in rounds 5 and 8, Claude Fable 5.2 in rounds 11 and 12; text by Claude Fable 5.2 up to round 8 and by Claude Opus 5.5 after it) and name any blocking point. The rest of the text was judged in round 11 and is unchanged.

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
