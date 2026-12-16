You are a strict, independent reviewer for QubesOS/qubes-vmm-xen. Judge the final tree of a patch that would ship, reviewed as this repository's maintainer who may only remove the way that repository's maintainers would before it reaches them. Round 3. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/RESUBMIT-V3-core-admin-1029-xen-v2/round-3/inputs/vmm-xen-full.diff
- artifact: /srv/lanes/council/RESUBMIT-V3-core-admin-1029-xen-v2/round-3/inputs/vmm-xen-commit-message.txt
- context: /srv/lanes/council/RESUBMIT-V3-core-admin-1029-xen-v2/round-3/inputs/council-context-xen-v2-r2.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-V3-core-admin-1029-xen-v2/round-3/inputs/qubes-vmm-xen.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-V3-core-admin-1029-xen-v2/round-3/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-V3-core-admin-1029-xen-v2/round-3/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-V3-core-admin-1029-xen-v2/round-3/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-V3-core-admin-1029-xen-v2/round-3/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Shape review on the exact tree that ships: qubes-vmm-xen commit 1edb9583, tree 4d1002d39fdd7324b734e7855229c22de9041752 (one commit on main 9b0525df: the patch file 0631 and its Patch0631 line). The patch's own tree in the xen checkout is c39ad2f9. You may only remove. Answer the five questions: the smallest change that fixes the symptom and whether the diff does only that; the owner of the state and every place in the diff that computes, filters or schedules the same thing (file and line); the existing helper, constant or fixture that already does part of it and what was searched; the hunks, branches and tests to delete; changes beyond the bug. Verdict ship or shrink.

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
