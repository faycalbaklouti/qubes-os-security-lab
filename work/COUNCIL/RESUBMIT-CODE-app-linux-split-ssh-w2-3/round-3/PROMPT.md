You are a strict, independent reviewer for QubesOS/qubes-app-linux-split-ssh. Judge a patch (diff and commit message) meant for the repository the way that repository's maintainers would before it reaches them. Round 3. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3/round-3/inputs/0001-Read-.ssh-add-option-whenever-the-file-exists.patch
- context: /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3/round-3/inputs/COUNCIL-CONTEXT.md
- context: /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3/round-3/inputs/PLAN.md
- context: /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3/round-3/inputs/DECISION.md
- context: /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3/round-3/inputs/RESPONSES-round-1.md
- context: /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3/round-3/inputs/sem.txt
- context: /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3/round-3/inputs/sepol-f44.txt
- context: /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3/round-3/inputs/labels-f44.txt
- context: /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3/round-3/inputs/lint.txt
- context: /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3/round-3/inputs/results-stock.md
- context: /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3/round-3/inputs/RESPONSES-round-2.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3/round-3/inputs/qubes-app-linux-split-ssh.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3/round-3/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3/round-3/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3/round-3/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3/round-3/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Round 3, on commit f9f8bc95 (tree 419b1be7). Since round 2 (commit 6057992): test_090 runs its setup step alone and requires an empty, reachable agent (commit fd31f51, in answer to round 2's blocking point); the commit message now says why cat may read the file (commit f9f8bc95, same tree). Every round-2 point, Gemini's included, is answered in RESPONSES-round-2.md. Results on the shipped 1.1.0 packages are in results-stock.md; the built package and the reverted arm are still running in the lab. Judge whether each hunk, each test and each sentence of the commit message is needed and correct, and whether anything should be removed.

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
