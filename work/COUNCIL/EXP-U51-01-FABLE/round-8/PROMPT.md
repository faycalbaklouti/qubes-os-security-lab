You are a strict, independent reviewer for QubesOS/qubes-issues. Judge a PR description or an issue meant for the repository the way that repository's maintainers would before it reaches them. Round 8. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/EXP-U51-01-FABLE/round-8/inputs/issue-title.txt
- artifact: /srv/lanes/council/EXP-U51-01-FABLE/round-8/inputs/issue-body.md
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-8/inputs/round-8-context.md
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-8/inputs/RESPONSES.md
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-8/inputs/README.md
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-8/inputs/ro-first.log
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-8/inputs/ticket-steps.log
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U51-01-FABLE/round-8/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U51-01-FABLE/round-8/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U51-01-FABLE/round-8/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U51-01-FABLE/round-8/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Judge the ticket exactly as it will be posted on QubesOS/qubes-issues: the title in issue-title.txt and the body in issue-body.md, created with the 'Bug report (Markdown template)', which the executors fix for a [sec:low] title. This is the second attempt of round 8; the first was stopped after one critic, and its points are answered in the RESPONSES.md given as context. The shape (ticket first, then the PR with a Fixes line) was decided in round 7, and the code, proof and PR text were cleared in rounds 2 to 6; they are not the subject here. Is this the short pointer D3.1 asks for? Check that the security grounds come first (D4.1), that every claim and number is visible or on the page it links (the published test record; local copies are listed in the context file), and that nothing is in it that a maintainer doesn't need.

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
