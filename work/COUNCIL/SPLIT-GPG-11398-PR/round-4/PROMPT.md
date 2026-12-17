You are a strict, independent reviewer for QubesOS/qubes-app-linux-split-gpg. Judge the final tree of a patch that would ship, reviewed as this repository's maintainer who may only remove the way that repository's maintainers would before it reaches them. Round 4. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/SPLIT-GPG-11398-PR/round-4/inputs/0001-Disallow-trusted-key.patch
- artifact: /srv/lanes/council/SPLIT-GPG-11398-PR/round-4/inputs/0002-tests-add-tests-for-trusted-key.patch
- context: /srv/lanes/council/SPLIT-GPG-11398-PR/round-4/inputs/council-context-r4.md
- context: /srv/lanes/council/SPLIT-GPG-11398-PR/round-4/inputs/20-mixed.log
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/SPLIT-GPG-11398-PR/round-4/inputs/qubes-app-linux-split-gpg.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/SPLIT-GPG-11398-PR/round-4/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/SPLIT-GPG-11398-PR/round-4/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/SPLIT-GPG-11398-PR/round-4/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/SPLIT-GPG-11398-PR/round-4/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Round 3 asked to delete the wrapper mapping and test_091. The context file answers both points with the live sops failure that the shrink causes and with the maintainers' merged code and comments (links). Judge the same tree with that evidence: which hunk, branch or test still has to go, if any?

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
