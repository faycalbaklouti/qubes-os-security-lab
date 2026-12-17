You are a strict, independent reviewer for QubesOS/openqa-tests-qubesos. Judge the final tree of a patch that would ship, reviewed as this repository's maintainer who may only remove the way that repository's maintainers would before it reaches them. Round 4. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/OPENQA-VERSION-CHECK-20261217-pr/round-4/inputs/final.diff
- artifact: /srv/lanes/council/OPENQA-VERSION-CHECK-20261217-pr/round-4/inputs/commit-message-final.txt
- artifact: /srv/lanes/council/OPENQA-VERSION-CHECK-20261217-pr/round-4/inputs/style-shape.txt
- context: /srv/lanes/council/OPENQA-VERSION-CHECK-20261217-pr/round-4/inputs/shape-tree.txt
- context: /srv/lanes/council/OPENQA-VERSION-CHECK-20261217-pr/round-4/inputs/RESPONSES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/OPENQA-VERSION-CHECK-20261217-pr/round-4/inputs/openqa-tests-qubesos.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/OPENQA-VERSION-CHECK-20261217-pr/round-4/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/OPENQA-VERSION-CHECK-20261217-pr/round-4/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/OPENQA-VERSION-CHECK-20261217-pr/round-4/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/OPENQA-VERSION-CHECK-20261217-pr/round-4/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Exact tree under review: 9cdb0035012e1b9f26af5af7583493e7f7fed0df (head 451a4474506a0f26f95cd8b3d62c48725bf54320). Verify the final diff and commit message after the two requested wording cuts. The previous tree is historical; only README changed in the tree and the executable files match the tested version. This is a removal-only check, not permission to publish.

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
