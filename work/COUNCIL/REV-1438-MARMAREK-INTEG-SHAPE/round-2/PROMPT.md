You are a strict, independent reviewer for QubesOS/qubes-core-admin. Judge the final tree of a patch that would ship, reviewed as this repository's maintainer who may only remove the way that repository's maintainers would before it reaches them. Round 2. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/REV-1438-MARMAREK-INTEG-SHAPE/round-2/inputs/patch-final.patch
- context: /srv/lanes/council/REV-1438-MARMAREK-INTEG-SHAPE/round-2/inputs/shape-context.md
- context: /srv/lanes/council/REV-1438-MARMAREK-INTEG-SHAPE/round-2/inputs/RESPONSES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/REV-1438-MARMAREK-INTEG-SHAPE/round-2/inputs/qubes-core-admin.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/REV-1438-MARMAREK-INTEG-SHAPE/round-2/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/REV-1438-MARMAREK-INTEG-SHAPE/round-2/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/REV-1438-MARMAREK-INTEG-SHAPE/round-2/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/REV-1438-MARMAREK-INTEG-SHAPE/round-2/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Shape round 2 on the final tree 7ad3a99c. Since round 1 (tree 2ff84113, ship) the third patch round changed the prerequisite loop (shell conditions, a skip when kptr_restrict is 2 or more), removed the helper zero-address exit, logs a failed uncap, and rewords one comment and the commit message (see the context file). Besides the five shape questions, check that these changes are correct and add nothing beyond what that round asked.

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
