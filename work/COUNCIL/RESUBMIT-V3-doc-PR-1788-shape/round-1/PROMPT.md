You are a strict, independent reviewer for QubesOS/qubes-doc. Judge the final tree of a patch that would ship, reviewed as this repository's maintainer who may only remove the way that repository's maintainers would before it reaches them. Round 1. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/RESUBMIT-V3-doc-PR-1788-shape/round-1/inputs/final.patch
- context: /srv/lanes/council/RESUBMIT-V3-doc-PR-1788-shape/round-1/inputs/DECISION.md
- context: /srv/lanes/council/RESUBMIT-V3-doc-PR-1788-shape/round-1/inputs/backup-emergency-restore-v4.rst
- context: /srv/lanes/council/RESUBMIT-V3-doc-PR-1788-shape/round-1/inputs/backup-emergency-restore-v4.rst.main
- context: /srv/lanes/council/RESUBMIT-V3-doc-PR-1788-shape/round-1/inputs/style-shape.txt
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-V3-doc-PR-1788-shape/round-1/inputs/qubes-doc.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-V3-doc-PR-1788-shape/round-1/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-V3-doc-PR-1788-shape/round-1/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-V3-doc-PR-1788-shape/round-1/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-V3-doc-PR-1788-shape/round-1/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: This is the one commit of QubesOS/qubes-doc#1788 as it ships: commit 714f8ec8387bfdac9841c13996f960ca8f1db35d, tree 3f3e1257c7e07ff2a71bfd1fc1ed93860aee9a83, parent main 43dfee9c. The code is kept unchanged; only the PR description will be rewritten. qubes-doc has no unit tests: its CI is the Read the Docs Sphinx build with warnings as errors. The context has the whole page at the head (backup-emergency-restore-v4.rst) and on main (backup-emergency-restore-v4.rst.main).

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
