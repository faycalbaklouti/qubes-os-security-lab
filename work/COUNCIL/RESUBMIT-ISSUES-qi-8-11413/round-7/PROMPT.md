You are a strict, independent reviewer for QubesOS/qubes-issues. Judge a PR description or an issue meant for the repository the way that repository's maintainers would before it reaches them. Round 7. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/RESUBMIT-ISSUES-qi-8-11413/round-7/inputs/body.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-8-11413/round-7/inputs/CONSTRAINTS.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-8-11413/round-7/inputs/FACTS.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-8-11413/round-7/inputs/PLAN.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-8-11413/round-7/inputs/current-title.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-8-11413/round-7/inputs/style-check.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-8-11413/round-7/inputs/RESPONSES-round-1.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-8-11413/round-7/inputs/RESPONSES-round-2.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-8-11413/round-7/inputs/RESPONSES-round-3.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-8-11413/round-7/inputs/RESPONSES-round-4.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-8-11413/round-7/inputs/RESPONSES-round-5.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-8-11413/round-7/inputs/RESPONSES-round-6.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-8-11413/round-7/inputs/body-round-6.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-8-11413/round-7/inputs/COUNCIL-SUMMARIES.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-8-11413/round-7/inputs/proof-README.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-8-11413/round-7/inputs/issue-9421.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-8-11413/round-7/inputs/qsb-078-2022.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-8-11413/round-7/inputs/u25vb-vb01.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-8-11413/round-7/inputs/u25vb-vb03b.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-8-11413/round-7/inputs/u25vb-vb07.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-8-11413/round-7/inputs/u25vb-vb08.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-8-11413/round-7/inputs/vb-03b-clean.sh
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-8-11413/round-7/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-8-11413/round-7/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-8-11413/round-7/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-8-11413/round-7/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Round 7 reviews the revision made from the non-blocking points of round 6, plus the Models line, which now names Gemini 4 Carbon after its first valid review of this text in round 6 (CONSTRAINTS.md 10). Round 6 was clean: three valid critiques and no blocking point; its Claude Fable 5.2 slot failed. RESPONSES-round-6.md lists each change with its evidence, and body-round-6.md is the text round 6 reviewed. Check every changed sentence against u25vb-vb03b.txt, u25vb-vb07.txt, u25vb-vb08.txt and vb-03b-clean.sh, and say whether a change introduced an error, a claim beyond the record, or a new problem for a maintainer reading the issue. Check the Models line against FACTS.md and the council records in COUNCIL-SUMMARIES.md. The title and kind tag are fixed by CONSTRAINTS.md 1, so put any kind objection under NON-BLOCKING as a note for the kind review. This is an editorial review of an existing issue body against the archived record: do not devise or extend any reproduction.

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
