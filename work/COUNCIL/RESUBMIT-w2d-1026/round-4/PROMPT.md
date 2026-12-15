You are a strict, independent reviewer for QubesOS/qubes-core-admin. Judge the final tree of a patch that would ship, reviewed as this repository's maintainer who may only remove the way that repository's maintainers would before it reaches them. Round 4. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/RESUBMIT-w2d-1026/round-4/inputs/0001-Allow-reading-default-templates-in-paranoid-mode-res.patch
- artifact: /srv/lanes/council/RESUBMIT-w2d-1026/round-4/inputs/0002-tests-paranoid-mode-restore-with-a-missing-template.patch
- context: /srv/lanes/council/RESUBMIT-w2d-1026/round-4/inputs/PLAN.md
- context: /srv/lanes/council/RESUBMIT-w2d-1026/round-4/inputs/DECISION.md
- context: /srv/lanes/council/RESUBMIT-w2d-1026/round-4/inputs/RESPONSES.md
- context: /srv/lanes/council/RESUBMIT-w2d-1026/round-4/inputs/live-summary.md
- context: /srv/lanes/council/RESUBMIT-w2d-1026/round-4/inputs/policy-eval.txt
- context: /srv/lanes/council/RESUBMIT-w2d-1026/round-4/inputs/checks-main-a9419362.log
- context: /srv/lanes/council/RESUBMIT-w2d-1026/round-4/inputs/checks-pr1026-e0c455bb.log
- context: /srv/lanes/council/RESUBMIT-w2d-1026/round-4/inputs/checks-pr1026-40d5aff1.log
- context: /srv/lanes/council/RESUBMIT-w2d-1026/round-4/inputs/style-check.txt
- context: /srv/lanes/council/RESUBMIT-w2d-1026/round-4/inputs/cherry-pick-4.3.log
- context: /srv/lanes/council/RESUBMIT-w2d-1026/round-4/inputs/26-integ-r2-stock.log
- context: /srv/lanes/council/RESUBMIT-w2d-1026/round-4/inputs/26-integ-r2-rebuilt.log
- context: /srv/lanes/council/RESUBMIT-w2d-1026/round-4/inputs/26-integ-r2-stock-again.log
- context: /srv/lanes/council/RESUBMIT-w2d-1026/round-4/inputs/26d-stock.log
- context: /srv/lanes/council/RESUBMIT-w2d-1026/round-4/inputs/26d-rebuilt.log
- context: /srv/lanes/council/RESUBMIT-w2d-1026/round-4/inputs/26-r2-policy-journal.log
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-w2d-1026/round-4/inputs/qubes-core-admin.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-w2d-1026/round-4/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-w2d-1026/round-4/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-w2d-1026/round-4/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-w2d-1026/round-4/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Shape round on the exact tree that would ship: commits e0c455bb398be2dcefce10898c96d858370e5d21 (policy) and 40d5aff1c14356ac15a8e92f1452461f0cebbae9 (test), tree 5adf741151a9fb1be858a96f92f698c48936e01a, branch rev-1026 in the read-only checkout /srv/lanes/RESUBMIT-CODE-core-admin-w2d/ref-repo (main a9419362 is checked out there, the PR as it is today is branch pr-1026; the client is in ../ref-client). Read the touched policy block and TC_00_RestoreInDispVM in full there, not only the diff. This is the tree patch round 3 judged: that round was clean with two valid critiques (Gemini 4 Neon and Gemini 4 Carbon); GPT 6.3 Astra and Claude Opus 5.5 ended without an answer in it. Nothing changed after it; its RESPONSES.md answers every point. If you would delete a rule, a hunk or the test, say which and what remains.

You may only remove: add no code and propose no new branch. A maintainer's preference counts only with a link to their comment or merged code. Answer in writing:
1. In one sentence, the smallest change that fixes the reported symptom. Does the diff do only that?
2. Which function owns the state? List every place in the diff that computes, filters or schedules the same thing, with file and line.
3. Which existing helper, constant or test fixture in the repository already does part of this? Name what you searched.
4. Which hunks, branches and tests would you delete? Which tests exercise a guard instead of a behaviour?
5. What changes beyond the bug: operators, defaults, public behaviour, existing tests?

Then answer with exactly these sections:
BLOCKING:
- <hunk, branch or test to delete or shrink, with file and line> | <why, with the evidence> | <what remains>
(write "BLOCKING: none" if nothing should go)
NON-BLOCKING:
- <point> | <change>
CHOICE: n/a
VERDICT: <ship | shrink>

Be concrete. Don't praise, don't restate the artifact, and don't rewrite it beyond short replacement lines.
