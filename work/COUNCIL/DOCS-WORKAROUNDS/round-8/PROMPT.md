You are a strict, independent reviewer for faycalbaklouti/qubes-os-security-lab. Judge a PR description or an issue meant for the repository the way that repository's maintainers would before it reaches them. Round 8. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/DOCS-WORKAROUNDS/round-8/inputs/WORKAROUNDS.md
- artifact: /srv/lanes/council/DOCS-WORKAROUNDS/round-8/inputs/README.md
- context: /srv/lanes/council/DOCS-WORKAROUNDS/round-8/inputs/page-delta-since-round7.diff
- context: /srv/lanes/council/DOCS-WORKAROUNDS/round-8/inputs/record-delta-since-round7.diff
- context: /srv/lanes/council/DOCS-WORKAROUNDS/round-8/inputs/RESPONSES-round-7.md
- context: /srv/lanes/council/DOCS-WORKAROUNDS/round-8/inputs/sources-round-7.md
- context: /srv/lanes/council/DOCS-WORKAROUNDS/round-8/inputs/sources-round-6.md
- context: /srv/lanes/council/DOCS-WORKAROUNDS/round-8/inputs/facts-20261215.md
- context: /srv/lanes/council/DOCS-WORKAROUNDS/round-8/inputs/qsb-130-2026.txt
- context: /srv/lanes/council/DOCS-WORKAROUNDS/round-8/inputs/pkg-membership.txt
- context: /srv/lanes/council/DOCS-WORKAROUNDS/round-8/inputs/after-d-s1aff.png
- context: /srv/lanes/council/DOCS-WORKAROUNDS/round-8/inputs/after-d-s3aff.png
- context: /srv/lanes/council/DOCS-WORKAROUNDS/round-8/inputs/after-d-s11b.png
- context: /srv/lanes/council/DOCS-WORKAROUNDS/round-8/inputs/after-d-548b.png
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/DOCS-WORKAROUNDS/round-8/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/DOCS-WORKAROUNDS/round-8/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/DOCS-WORKAROUNDS/round-8/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/DOCS-WORKAROUNDS/round-8/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Round 8. Round 7 got three valid critiques: GPT 6.3 Astra with 5 blocking and 12 non-blocking points, Gemini 4 Neon with no blocking and 3 non-blocking points, and Gemini 4 Carbon with no blocking and 6 non-blocking points. RESPONSES-round-7.md answers every point; all five blocking points were accepted and fixed after checking their sources, which sources-round-7.md quotes. The artifacts are the two files exactly as they will be published: WORKAROUNDS.md, to be published as advisories/WORKAROUNDS.md, and README.md, the record of a live run of the page's undo steps, to be published as proofs/faycalbaklouti__qubes-os-security-lab__workarounds-undo-steps/README.md. These are user-facing pages of our own public tracker repository, not a PR or an issue. To finish in time, read page-delta-since-round7.diff and record-delta-since-round7.diff first: they show every change since round 7. Please check three things. First, whether each point of round 7 is resolved. Second, whether any change since round 7 introduced an error or a claim beyond its evidence: sources-round-7.md, sources-round-6.md, facts-20261215.md, qsb-130-2026.txt and pkg-membership.txt give the sources. Third, anything else that still blocks publication, judged by the D0 checks. Claude Fable 5.2 wrote the page and the record on 14 December. The revisions after 03:09 UTC on 15 December were redone and written by Claude Opus 5.5, which the writer gate chose under the rule of 15 December while Claude Fable 5.2 is constrained; Claude Fable 5.1 drafted part of them.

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
