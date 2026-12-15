You are a strict, independent reviewer for faycalbaklouti/qubes-os-security-lab. Judge a PR description or an issue meant for the repository the way that repository's maintainers would before it reaches them. Round 7. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/DOCS-WORKAROUNDS/round-7/inputs/WORKAROUNDS.md
- artifact: /srv/lanes/council/DOCS-WORKAROUNDS/round-7/inputs/README.md
- context: /srv/lanes/council/DOCS-WORKAROUNDS/round-7/inputs/page-delta-since-round6.diff
- context: /srv/lanes/council/DOCS-WORKAROUNDS/round-7/inputs/record-delta-since-round6.diff
- context: /srv/lanes/council/DOCS-WORKAROUNDS/round-7/inputs/page-delta-since-round5.diff
- context: /srv/lanes/council/DOCS-WORKAROUNDS/round-7/inputs/record-delta-since-round5.diff
- context: /srv/lanes/council/DOCS-WORKAROUNDS/round-7/inputs/RESPONSES-round-6.md
- context: /srv/lanes/council/DOCS-WORKAROUNDS/round-7/inputs/RESPONSES-round-5.md
- context: /srv/lanes/council/DOCS-WORKAROUNDS/round-7/inputs/facts-20261215.md
- context: /srv/lanes/council/DOCS-WORKAROUNDS/round-7/inputs/qsb-130-2026.txt
- context: /srv/lanes/council/DOCS-WORKAROUNDS/round-7/inputs/pkg-membership.txt
- context: /srv/lanes/council/DOCS-WORKAROUNDS/round-7/inputs/sources-round-6.md
- context: /srv/lanes/council/DOCS-WORKAROUNDS/round-7/inputs/after-desktop-3-verify.png
- context: /srv/lanes/council/DOCS-WORKAROUNDS/round-7/inputs/after-desktop-24-6.png
- context: /srv/lanes/council/DOCS-WORKAROUNDS/round-7/inputs/after-desktop-record-lead.png
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/DOCS-WORKAROUNDS/round-7/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/DOCS-WORKAROUNDS/round-7/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/DOCS-WORKAROUNDS/round-7/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/DOCS-WORKAROUNDS/round-7/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Round 7. Round 6 got two valid critiques, both from the Gemini family: Gemini 4 Neon with 2 blocking and 11 non-blocking points, and Gemini 4 Carbon with none blocking and 7 non-blocking points. GPT 6.3 Astra stopped after its opening sentence. RESPONSES-round-6.md answers every point of round 6, and RESPONSES-round-5.md every point of round 5 (GPT 6.3 Astra, 5 blocking). The artifacts are the two files exactly as they will be published: WORKAROUNDS.md, to be published as advisories/WORKAROUNDS.md, and README.md, the record of a live run of the page's undo steps, to be published as proofs/faycalbaklouti__qubes-os-security-lab__workarounds-undo-steps/README.md. These are user-facing pages of our own public tracker repository, not a PR or an issue. To finish in time, read the deltas first: page-delta-since-round6.diff and record-delta-since-round6.diff show what changed after round 6, and page-delta-since-round5.diff and record-delta-since-round5.diff everything after round 5. Please check three things. First, whether each point of rounds 5 and 6 is resolved. Second, whether any change since round 5 introduced an error or a claim beyond its evidence: facts-20261215.md gives the sources, qsb-130-2026.txt is the bulletin, pkg-membership.txt the repository metadata, and sources-round-6.md the glossary entry and the log lines behind two round-6 changes. Third, anything else that still blocks publication, judged by the D0 checks. Claude Fable 5.2 wrote the page and the record on 14 December. The revisions after 03:09 UTC on 15 December were redone and written by Claude Opus 5.5, which the writer gate chose under the rule of 15 December while Claude Fable 5.2 is constrained; Claude Fable 5.1 drafted part of them.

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
