You are a strict, independent reviewer for QubesOS/qubes-core-admin. Judge a plan for a change or a text, with its options and trade-offs, written before any code or prose the way that repository's maintainers would before it reaches them. Round 5. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/RESUBMIT-w2a-PR1010/round-5/inputs/PLAN.md
- context: /srv/lanes/council/RESUBMIT-w2a-PR1010/round-5/inputs/round-4-RESPONSES.md
- context: /srv/lanes/council/RESUBMIT-w2a-PR1010/round-5/inputs/sources-read-2026-12-14.txt
- context: /srv/lanes/council/RESUBMIT-w2a-PR1010/round-5/inputs/pr-1010-current-body.md
- context: /srv/lanes/council/RESUBMIT-w2a-PR1010/round-5/inputs/current-pr-1010.diff
- context: /srv/lanes/council/RESUBMIT-w2a-PR1010/round-5/inputs/issue-11317.md
- context: /srv/lanes/council/RESUBMIT-w2a-PR1010/round-5/inputs/85-admin-backup-restore.policy.txt
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-w2a-PR1010/round-5/inputs/qubes-core-admin.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-w2a-PR1010/round-5/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-w2a-PR1010/round-5/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-w2a-PR1010/round-5/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-w2a-PR1010/round-5/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Round 4 was incomplete (three of its four critics returned empty files), so this round repeats it on the revised plan. Every critic so far chose C, withdraw. The points still open were about the texts that follow the withdrawal: fixed waiting periods (now removed, after the user dropped them on 14 Dec) and the PR body (now written again from FACTS.md in D2.1 order instead of being patched). Check that those points are resolved (answers in round-4-RESPONSES.md) and that no fact stated in the plan goes beyond the sources file.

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
