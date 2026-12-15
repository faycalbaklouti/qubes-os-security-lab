You are a strict, independent reviewer for virgl/virglrenderer. Judge the final tree of a patch that would ship, reviewed as this repository's maintainer who may only remove the way that repository's maintainers would before it reaches them. Round 10. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/EXP-U35-F07/round-10/inputs/0001-drm-amdgpu-Validate-blob-size-of-GEM-buffers.patch
- context: /srv/lanes/council/EXP-U35-F07/round-10/inputs/SHAPE-TREE.md
- context: /srv/lanes/council/EXP-U35-F07/round-10/inputs/RESPONSES-round-9.md
- context: /srv/lanes/council/EXP-U35-F07/round-10/inputs/PLAN.md
- context: /srv/lanes/council/EXP-U35-F07/round-10/inputs/RESULTS-r7.md
- context: /srv/lanes/council/EXP-U35-F07/round-10/inputs/amdgpu_renderer.c-with-patch.c
- context: /srv/lanes/council/EXP-U35-F07/round-10/inputs/drm_context.c
- context: /srv/lanes/council/EXP-U35-F07/round-10/inputs/msm_renderer.c
- context: /srv/lanes/council/EXP-U35-F07/round-10/inputs/virgl_context.h
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U35-F07/round-10/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U35-F07/round-10/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U35-F07/round-10/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U35-F07/round-10/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Round 10 is the shape round on the exact tree that would ship: tree 16a0432ce6a57363b9a2a393eabfedb1cbe25702, commit ff1e0496 on main 00f0626f (SHAPE-TREE.md). Judge only what could be removed or made smaller, in the code and in the commit message. A read-only checkout of this tree is at /srv/lanes/EXP-U35-F07-FABLE/tmp/ro-ff1e0496 for searching the repository; don't write anything there. The code was written by Claude Opus 5.5 and derived again unchanged by Claude Fable 5.2, so the outside families for this round are OpenAI and Google. Since patch round 9 only one sentence of the commit message changed (RESPONSES-round-9.md).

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
