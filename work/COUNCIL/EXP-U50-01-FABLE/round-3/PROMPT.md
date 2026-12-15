You are a strict, independent reviewer for QubesOS/qubes-gui-daemon. Judge a plan for a change or a text, with its options and trade-offs, written before any code or prose the way that repository's maintainers would before it reaches them. Round 3. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/EXP-U50-01-FABLE/round-3/inputs/PLAN.md
- context: /srv/lanes/council/EXP-U50-01-FABLE/round-3/inputs/source-excerpts.md
- context: /srv/lanes/council/EXP-U50-01-FABLE/round-3/inputs/maintainer-statements.md
- context: /srv/lanes/council/EXP-U50-01-FABLE/round-3/inputs/pr201.diff
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U50-01-FABLE/round-3/inputs/qubes-gui-daemon.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U50-01-FABLE/round-3/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U50-01-FABLE/round-3/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U50-01-FABLE/round-3/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U50-01-FABLE/round-3/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Design review of a window-stacking change for qubes-gui-daemon (C, X11), written before any code. Rounds 1 and 2 of this item judged an earlier plan by another model; this is a new plan, so treat it as a first round. Please judge: (1) where the change belongs: option G in qubes-gui-daemon, option P in the confirmation dialog of qubes-core-qrexec, or only a comment on the issue (C), given fact 1 of the plan (a qube can keep its own qubes-guid from handling X events) and the maintainers' statements in maintainer-statements.md; (2) whether a pull request for G is worth the maintainers' time when its text states that limit in one sentence; (3) the dependency on our open PR #201 (its diff is attached) and whether one commit on top of it is the right shape; (4) reading the state from the X server at each popup map instead of caching it; (5) handling root-window property events ahead of the qube's own events; (6) placing a popup directly below the window it must stay under also when it was lower; (7) the size, the must-keep list and the test plan. Check every fact against source-excerpts.md and say which ones you could not verify.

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
