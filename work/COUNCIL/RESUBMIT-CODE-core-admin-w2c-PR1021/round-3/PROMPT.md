You are a strict, independent reviewer for QubesOS/qubes-core-admin. Judge a patch (diff and commit message) meant for the repository the way that repository's maintainers would before it reaches them. Round 3. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/RESUBMIT-CODE-core-admin-w2c-PR1021/round-3/inputs/revised-pr-1021.patch
- context: /srv/lanes/council/RESUBMIT-CODE-core-admin-w2c-PR1021/round-3/inputs/PLAN.md
- context: /srv/lanes/council/RESUBMIT-CODE-core-admin-w2c-PR1021/round-3/inputs/round-1-RESPONSES.md
- context: /srv/lanes/council/RESUBMIT-CODE-core-admin-w2c-PR1021/round-3/inputs/round-2-RESPONSES.md
- context: /srv/lanes/council/RESUBMIT-CODE-core-admin-w2c-PR1021/round-3/inputs/pr-1021-current.patch
- context: /srv/lanes/council/RESUBMIT-CODE-core-admin-w2c-PR1021/round-3/inputs/unit-arms.txt
- context: /srv/lanes/council/RESUBMIT-CODE-core-admin-w2c-PR1021/round-3/inputs/detach_probe.out
- context: /srv/lanes/council/RESUBMIT-CODE-core-admin-w2c-PR1021/round-3/inputs/alias_probe.out
- context: /srv/lanes/council/RESUBMIT-CODE-core-admin-w2c-PR1021/round-3/inputs/real_probe.out
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-CODE-core-admin-w2c-PR1021/round-3/inputs/qubes-core-admin.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-CODE-core-admin-w2c-PR1021/round-3/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-CODE-core-admin-w2c-PR1021/round-3/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-CODE-core-admin-w2c-PR1021/round-3/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-CODE-core-admin-w2c-PR1021/round-3/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: This is the revised patch for our open pull request https://github.com/QubesOS/qubes-core-admin/pull/1021 (diff and commit message), to replace its current head with one force-push. It is the result of round 2: the context files give the plan with the outcomes of the earlier rounds, the author's answers to rounds 1 and 2, the patch as it is on the PR today, and evidence the answers cite. Checkouts you can read: /srv/lanes/RESUBMIT-CODE-core-admin-w2c/src/wt/base (the PR's base, d6f47cb4), /srv/lanes/RESUBMIT-CODE-core-admin-w2c/src/wt/pr-1021 (the PR's current head), /srv/lanes/RESUBMIT-CODE-core-admin-w2c/src/wt/new-1021 (the revised branch), /srv/lanes/RESUBMIT-CODE-core-admin-w2c/src/wt/main (upstream main today). Judge the revised patch: the code, the tests and each commit message. Check that every blocking point of round 2 is resolved or answered with evidence. The PR description is written later by another step and is not part of this round.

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
