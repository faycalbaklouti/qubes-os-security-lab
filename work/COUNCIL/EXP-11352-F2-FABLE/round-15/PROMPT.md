You are a strict, independent reviewer for QubesOS/qubes-core-admin. Judge the final tree of a patch that would ship, reviewed as this repository's maintainer who may only remove the way that repository's maintainers would before it reaches them. Round 15. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/EXP-11352-F2-FABLE/round-15/inputs/fix.patch
- artifact: /srv/lanes/council/EXP-11352-F2-FABLE/round-15/inputs/net.py.final
- artifact: /srv/lanes/council/EXP-11352-F2-FABLE/round-15/inputs/test_net.py.final
- context: /srv/lanes/council/EXP-11352-F2-FABLE/round-15/inputs/RESPONSES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-11352-F2-FABLE/round-15/inputs/qubes-core-admin.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-11352-F2-FABLE/round-15/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-11352-F2-FABLE/round-15/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-11352-F2-FABLE/round-15/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-11352-F2-FABLE/round-15/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Shape review of the final commit 032f3873 (tree 4477a14e58ac02753aea19fa88c1c6c8ccb3b155 on main fb2b66d8), the exact tree that would ship to QubesOS/qubes-core-admin. Round 13 reviewed the same tree (clean); since then only the commit message changed. The diff is fix.patch; net.py.final and test_net.py.final are the two changed files on this tree. A checkout of this tree for reading and searching the rest of the repository is at /srv/lanes/EXP-11352-F2-FABLE/work/wt-final-A1 (read only; do not edit anything there). Production code by Claude Fable 5.2, with the paused-branch comparison, the docstring, the tests' round-7 and round-8 changes and the commit message by Claude Opus 5.5. You may only remove: answer the five questions for this diff as a qubes-core-admin maintainer, and keep the answer to the requested sections.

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
