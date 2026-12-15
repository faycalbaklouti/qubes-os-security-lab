You are a strict, independent reviewer for QubesOS/qubes-core-admin. Judge the final tree of a patch that would ship, reviewed as this repository's maintainer who may only remove the way that repository's maintainers would before it reaches them. Round 4. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/RESUBMIT-w2d-1025/round-4/inputs/0001-Tolerate-created-by-tags-naming-removed-qubes.patch
- context: /srv/lanes/council/RESUBMIT-w2d-1025/round-4/inputs/PLAN.md
- context: /srv/lanes/council/RESUBMIT-w2d-1025/round-4/inputs/DECISION.md
- context: /srv/lanes/council/RESUBMIT-w2d-1025/round-4/inputs/RESPONSES.md
- context: /srv/lanes/council/RESUBMIT-w2d-1025/round-4/inputs/evidence-inline-guards.txt
- context: /srv/lanes/council/RESUBMIT-w2d-1025/round-4/inputs/unit-three-arms.log
- context: /srv/lanes/council/RESUBMIT-w2d-1025/round-4/inputs/checks-main-a9419362.log
- context: /srv/lanes/council/RESUBMIT-w2d-1025/round-4/inputs/checks-pr1025-0d9fbc20.log
- context: /srv/lanes/council/RESUBMIT-w2d-1025/round-4/inputs/style-check.txt
- context: /srv/lanes/council/RESUBMIT-w2d-1025/round-4/inputs/live-stock.log
- context: /srv/lanes/council/RESUBMIT-w2d-1025/round-4/inputs/live-patched.log
- context: /srv/lanes/council/RESUBMIT-w2d-1025/round-4/inputs/cherry-pick-4.3.log
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-w2d-1025/round-4/inputs/qubes-core-admin.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-w2d-1025/round-4/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-w2d-1025/round-4/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-w2d-1025/round-4/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-w2d-1025/round-4/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Shape round on the exact tree that would ship: commit 0d9fbc20c210b57359aa05e9193cc815bc16ff1b, tree 5faa45102323a06f4dcb519afae1453f47b8c6f8, branch rev-1025 in the read-only checkout /srv/lanes/RESUBMIT-CODE-core-admin-w2d/ref-repo (main a9419362 is checked out there, the PR as it is today is branch pr-1025). Read the touched functions in full there, not only the diff. Since round 3 the only change is one more assertion in test_644 (two critics asked for it); RESPONSES.md has the reason. If you would delete a hunk, a guard or a test, say which and what remains.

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
