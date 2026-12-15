You are a strict, independent reviewer for QubesOS/qubes-app-linux-split-ssh. Judge a comment or a review reply meant for a thread in the repository the way that repository's maintainers would before it reaches them. Round 1. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3-reply/round-1/inputs/reply.txt
- context: /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3-reply/round-1/inputs/REPLY-PLAN.md
- context: /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3-reply/round-1/inputs/PLAN.md
- context: /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3-reply/round-1/inputs/FACTS.md
- context: /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3-reply/round-1/inputs/COUNCIL-CONTEXT.md
- context: /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3-reply/round-1/inputs/0001-Read-.ssh-add-option-whenever-the-file-exists.patch
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3-reply/round-1/inputs/qubes-app-linux-split-ssh.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3-reply/round-1/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3-reply/round-1/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3-reply/round-1/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3-reply/round-1/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Reply to DemiMarie on QubesOS/qubes-app-linux-split-ssh#3, posted as one top-level comment together with the revision (commit 527089fb). Her comment: "Can you treat “file exists but cannot be read” as an error?  That’s extremely easy in Python." On the issue she wrote "I think this is both an SELinux labeling but and an error-handling bug." The plan (REPLY-PLAN.md) and the decision to leave the labelling out and ask (PLAN.md decision 4, council round 1 of the patch) are context. Judge the text as it would be posted: does it answer her request, is every sentence true for the commit, should anything be cut, and is the question one she can answer directly?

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
