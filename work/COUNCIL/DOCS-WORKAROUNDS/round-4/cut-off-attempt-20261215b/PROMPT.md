You are a strict, independent reviewer for faycalbaklouti/qubes-os-security-lab. Judge a PR description or an issue meant for the repository the way that repository's maintainers would before it reaches them. Round 4. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/DOCS-WORKAROUNDS/round-4/inputs/docs.patch
- artifact: /srv/lanes/council/DOCS-WORKAROUNDS/round-4/inputs/README.md
- context: /srv/lanes/council/DOCS-WORKAROUNDS/round-4/inputs/WORKAROUNDS.after.md
- context: /srv/lanes/council/DOCS-WORKAROUNDS/round-4/inputs/RESPONSES-round-3.md
- context: /srv/lanes/council/DOCS-WORKAROUNDS/round-4/inputs/RESPONSES-round-4-cut-off.md
- context: /srv/lanes/council/DOCS-WORKAROUNDS/round-4/inputs/PLAN.md
- context: /srv/lanes/council/DOCS-WORKAROUNDS/round-4/inputs/run.log
- context: /srv/lanes/council/DOCS-WORKAROUNDS/round-4/inputs/run-section4-netvm.log
- context: /srv/lanes/council/DOCS-WORKAROUNDS/round-4/inputs/policy-lint.log
- context: /srv/lanes/council/DOCS-WORKAROUNDS/round-4/inputs/facts-20261215.md
- context: /srv/lanes/council/DOCS-WORKAROUNDS/round-4/inputs/labcheck-e2e1-lab2.log
- context: /srv/lanes/council/DOCS-WORKAROUNDS/round-4/inputs/before-desktop-top.png
- context: /srv/lanes/council/DOCS-WORKAROUNDS/round-4/inputs/after-desktop-top.png
- context: /srv/lanes/council/DOCS-WORKAROUNDS/round-4/inputs/after-phone-top.png
- context: /srv/lanes/council/DOCS-WORKAROUNDS/round-4/inputs/after-phone-contents.png
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/DOCS-WORKAROUNDS/round-4/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/DOCS-WORKAROUNDS/round-4/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/DOCS-WORKAROUNDS/round-4/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/DOCS-WORKAROUNDS/round-4/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Round 4, run again: its first try (15 December, 03:58 UTC) stopped after one of three critics answered. These are user-facing pages of our own public tracker repository, not a PR or an issue. docs.patch rewrites advisories/WORKAROUNDS.md; the full new page is the context file WORKAROUNDS.after.md. The second artifact is the record of a live run of the page's undo steps, to be published as proofs/faycalbaklouti__qubes-os-security-lab__workarounds-undo-steps/README.md, with its three logs as context. Claude Fable 5.2 wrote the page and the record. The revisions Claude Opus 5.5 made between 03:09 and 04:02 UTC were redone from the earlier text: Claude Opus 5.5 wrote the current revisions, and Claude Fable 5.1 drafted part of them. RESPONSES-round-3.md answers every point of round 3, and RESPONSES-round-4-cut-off.md every point of the cut-off try. facts-20261215.md gives the sources of the changes that no critic asked for. Please check that each earlier point is really fixed on the page, that no new sentence says more than its source, and that the commands stay exact. The screenshots show the top of the page before and after the rewrite, at desktop and phone width, and the contents table on a phone.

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
