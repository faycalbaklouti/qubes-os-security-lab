You are a strict, independent reviewer for QubesOS/qubes-issues. Judge a PR description or an issue meant for the repository the way that repository's maintainers would before it reaches them. Round 3. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/EXP-U63-F01-ISSUE/round-3/inputs/issue-title-r3.txt
- artifact: /srv/lanes/council/EXP-U63-F01-ISSUE/round-3/inputs/issue-body-r3.md
- context: /srv/lanes/council/EXP-U63-F01-ISSUE/round-3/inputs/86-f01-issue-steps-final-a.sh.log
- context: /srv/lanes/council/EXP-U63-F01-ISSUE/round-3/inputs/87-f01-issue-steps-final-b.sh.log
- context: /srv/lanes/council/EXP-U63-F01-ISSUE/round-3/inputs/88-qmp-cancel-click.log
- context: /srv/lanes/council/EXP-U63-F01-ISSUE/round-3/inputs/91-clockvm.sh.log
- context: /srv/lanes/council/EXP-U63-F01-ISSUE/round-3/inputs/qubes-rpc_qubes.GetDate
- context: /srv/lanes/council/EXP-U63-F01-ISSUE/round-3/inputs/10-f01-A-part1.py.log
- context: /srv/lanes/council/EXP-U63-F01-ISSUE/round-3/inputs/11-f01-A-part2.py.log
- context: /srv/lanes/council/EXP-U63-F01-ISSUE/round-3/inputs/12-f01-B.py.log
- context: /srv/lanes/council/EXP-U63-F01-ISSUE/round-3/inputs/13-f01-K.py.log
- context: /srv/lanes/council/EXP-U63-F01-ISSUE/round-3/inputs/policy-80-whonix-and-90-default.txt
- context: /srv/lanes/council/EXP-U63-F01-ISSUE/round-3/inputs/RESPONSES-round1.md
- context: /srv/lanes/council/EXP-U63-F01-ISSUE/round-3/inputs/RESPONSES-round2.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U63-F01-ISSUE/round-3/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U63-F01-ISSUE/round-3/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U63-F01-ISSUE/round-3/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U63-F01-ISSUE/round-3/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Round 3: the revised issue title (issue-title-r3.txt) and body (issue-body-r3.md) exactly as they would be posted on QubesOS/qubes-issues. PROOF_URL is replaced by the publisher with the proof-page permalink. Round-1 and round-2 answers are in RESPONSES-round1.md and RESPONSES-round2.md; the fold is logs 86 and 87 verbatim.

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
