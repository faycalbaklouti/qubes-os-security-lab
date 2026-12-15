You are a strict, independent reviewer for QubesOS/qubes-mgmt-salt-dom0-virtual-machines. Judge a PR description or an issue meant for the repository the way that repository's maintainers would before it reaches them. Round 4. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/EXP-U51-01-FABLE/round-4/inputs/pr-body.md
- artifact: /srv/lanes/council/EXP-U51-01-FABLE/round-4/inputs/issue-body.md
- artifact: /srv/lanes/council/EXP-U51-01-FABLE/round-4/inputs/commit-message.txt
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-4/inputs/titles.txt
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-4/inputs/0001-Remove-stale-global-permissions-of-interface-qubes.patch
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-4/inputs/proof-README.md
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-4/inputs/lab-results.md
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-4/inputs/PLAN.md
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-4/inputs/round-1-RESPONSES.md
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-4/inputs/round-2-patch-SUMMARY.md
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-4/inputs/round-2-patch-RESPONSES.md
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-4/inputs/round-3-shape-SUMMARY.md
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-4/inputs/round-3-shape-RESPONSES.md
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-4/inputs/first-start-critique-gpt.md
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-4/inputs/first-start-RESPONSES.md
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-4/inputs/style-check-pr-body.txt
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-4/inputs/style-check-issue.txt
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-4/inputs/style-check-commit-msg.txt
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-4/inputs/ticket-steps.log
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-4/inputs/ticket-steps.raw.log
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-4/inputs/ro-first.log
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U51-01-FABLE/round-4/inputs/qubes-mgmt-salt-dom0-virtual-machines.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U51-01-FABLE/round-4/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U51-01-FABLE/round-4/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U51-01-FABLE/round-4/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U51-01-FABLE/round-4/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Three texts that would be posted together. issue-body.md becomes a ticket on QubesOS/qubes-issues (Minor bug template; its title is in titles.txt). pr-body.md is the description of the pull request that fixes it (title in titles.txt). commit-message.txt is the message of the PR's one commit, exactly as it will be signed. The posting judge fills in <PROOF_URL> (permalink of the proof README), <ISSUE> (the ticket number) and <PR_URL>. The ticket is created first, because the commit needs its number, and its PR line is added by one in-place edit once the PR exists. Round 2 judged the patch clean; the commit message was then revised to answer its non-blocking points (round-2-patch-RESPONSES.md), and the tree did not change (round-3-shape-SUMMARY.md says ship for it). A first start of this round was stopped by the author after one critic had answered; that critique and the answer to each of its points are in first-start-critique-gpt.md and first-start-RESPONSES.md, and the texts were written again since. Check every claim against proof-README.md, lab-results.md and the patch. Say whether each visible sentence earns its place, whether the ticket is worth having next to the PR, and whether the folds are the ones a reviewer would open. Start every BLOCKING and NON-BLOCKING point with ISSUE, PR or COMMIT.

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
