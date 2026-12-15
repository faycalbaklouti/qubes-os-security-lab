You are a strict, independent reviewer for QubesOS/qubes-core-qrexec. Judge a plan for a change or a text, with its options and trade-offs, written before any code or prose the way that repository's maintainers would before it reaches them. Round 1. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/RESUBMIT-CODE-core-qrexec-w2-256/round-1/inputs/PLAN.md
- context: /srv/lanes/council/RESUBMIT-CODE-core-qrexec-w2-256/round-1/inputs/DECISION.md
- context: /srv/lanes/council/RESUBMIT-CODE-core-qrexec-w2-256/round-1/inputs/main-256-pending-full.log
- context: /srv/lanes/council/RESUBMIT-CODE-core-qrexec-w2-256/round-1/inputs/main-256-three.log
- context: /srv/lanes/council/RESUBMIT-CODE-core-qrexec-w2-256/round-1/inputs/pr-256-body-now.md
- context: /srv/lanes/council/RESUBMIT-CODE-core-qrexec-w2-256/round-1/inputs/pr-256-commit-message.txt
- context: /srv/lanes/council/RESUBMIT-CODE-core-qrexec-w2-256/round-1/inputs/pr-256-head.diff
- context: /srv/lanes/council/RESUBMIT-CODE-core-qrexec-w2-256/round-1/inputs/qubes-issues-11331.md
- context: /srv/lanes/council/RESUBMIT-CODE-core-qrexec-w2-256/round-1/inputs/qubes-issues-11399.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-CODE-core-qrexec-w2-256/round-1/inputs/qubes-core-qrexec.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-CODE-core-qrexec-w2-256/round-1/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-CODE-core-qrexec-w2-256/round-1/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-CODE-core-qrexec-w2-256/round-1/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-CODE-core-qrexec-w2-256/round-1/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: The repository as it is on main (af105736920a, 7 Dec 2026, unchanged since) is checked out read-only at /srv/lanes/RESUBMIT-CODE-core-qrexec-w2/wt-main on this host; read the code around the change there. The PR head is the context file pr-<N>-head.diff. Judge the plan as this repository's maintainers would: is the decision (keep, shrink or withdraw) the one they would prefer, is the owner of the state right, is anything kept that the bug doesn't need or dropped that it does, and is the verification plan enough. The user stopped new non-security submissions on 14 Dec; revising or closing our own open PRs is allowed.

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
