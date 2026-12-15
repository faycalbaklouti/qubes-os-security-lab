You are a strict, independent reviewer for QubesOS/qubes-manager. Judge a PR description or an issue meant for the repository the way that repository's maintainers would before it reaches them. Round 4. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/EXP-U38-FABLE-BODY/round-4/inputs/title.txt
- artifact: /srv/lanes/council/EXP-U38-FABLE-BODY/round-4/inputs/pr-body.md
- context: /srv/lanes/council/EXP-U38-FABLE-BODY/round-4/inputs/facts-for-pr-text.md
- context: /srv/lanes/council/EXP-U38-FABLE-BODY/round-4/inputs/0001-Show-text-from-other-qubes-as-plain-text.patch
- context: /srv/lanes/council/EXP-U38-FABLE-BODY/round-4/inputs/proof-README.md
- context: /srv/lanes/council/EXP-U38-FABLE-BODY/round-4/inputs/round-3-RESPONSES.md
- context: /srv/lanes/council/EXP-U38-FABLE-BODY/round-4/inputs/published-scripts.md
- context: /srv/lanes/council/EXP-U38-FABLE-BODY/round-4/inputs/published-files.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U38-FABLE-BODY/round-4/inputs/qubes-manager.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U38-FABLE-BODY/round-4/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U38-FABLE-BODY/round-4/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U38-FABLE-BODY/round-4/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U38-FABLE-BODY/round-4/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: This round judges the title (title.txt) and the description (pr-body.md) of a new security pull request exactly as they would be posted. The code is settled and was judged in its own council, so don't review the code. The text was revised after round 3: round-3-RESPONSES.md answers every round-3 point; for each round-3 blocking point, say whether this text resolves it. After round 3 the author also corrected one claim of the pixel-comparison fold against the published captures: in template-8-failed-refresh the box has the same height in both runs and is drawn 9 pixels lower with the patched package, and in template-marker-svg-in-description the official package left an empty desktop because the Template Manager had been killed. Judge the visible text first: the four security grounds in the first lines, whether every sentence is a fact a maintainer needs, D0 at word, sentence and text level, and whether this repository's maintainers would read it as written by a careful contributor. Then the folds: whether each note says correctly how its logs were produced (published-scripts.md has the scripts the notes name, verbatim from the published proof folder, and published-files.md lists every published file), whether anything in them is internal vocabulary, and whether every number and claim in the visible text and in the fold summaries appears on the proof page it links or in a fold. The body has 64,974 characters against GitHub's limit of 65,536.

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
