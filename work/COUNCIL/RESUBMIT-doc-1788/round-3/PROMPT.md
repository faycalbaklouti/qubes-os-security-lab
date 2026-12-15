You are a strict, independent reviewer for QubesOS/qubes-doc. Judge the final tree of a patch that would ship, reviewed as this repository's maintainer who may only remove the way that repository's maintainers would before it reaches them. Round 3. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/RESUBMIT-doc-1788/round-3/inputs/0001-Emergency-restore-v4-extract-only-verified-parts.patch
- context: /srv/lanes/council/RESUBMIT-doc-1788/round-3/inputs/PLAN.md
- context: /srv/lanes/council/RESUBMIT-doc-1788/round-3/inputs/DECISION.md
- context: /srv/lanes/council/RESUBMIT-doc-1788/round-3/inputs/EVIDENCE.md
- context: /srv/lanes/council/RESUBMIT-doc-1788/round-3/inputs/round-2-RESPONSES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-doc-1788/round-3/inputs/qubes-doc.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-doc-1788/round-3/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-doc-1788/round-3/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-doc-1788/round-3/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-doc-1788/round-3/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Shape review of the final tree 3f3e1257c7e07ff2a71bfd1fc1ed93860aee9a83 (commit 8fd757e1, one commit on main 43dfee9c). The checkout is /srv/lanes/RESUBMIT-CODE-doc/sphinx/wt-doc-emergency-restore-verify and main is /srv/lanes/RESUBMIT-CODE-doc/sphinx/wt-origin-main; run git diff origin/main there. The artifact is the patch exactly as it would be pushed. Rounds 1 and 2 and the answers to them are in the context files (round 2 saw this tree under commit 3a711adc; only the commit message changed after it).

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
