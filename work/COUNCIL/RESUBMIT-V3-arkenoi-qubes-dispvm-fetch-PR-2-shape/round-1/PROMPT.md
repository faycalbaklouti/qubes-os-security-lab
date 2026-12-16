You are a strict, independent reviewer for arkenoi/qubes-dispvm-fetch. Judge the final tree of a patch that would ship, reviewed as this repository's maintainer who may only remove the way that repository's maintainers would before it reaches them. Round 1. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/RESUBMIT-V3-arkenoi-qubes-dispvm-fetch-PR-2-shape/round-1/inputs/series.patch
- artifact: /srv/lanes/council/RESUBMIT-V3-arkenoi-qubes-dispvm-fetch-PR-2-shape/round-1/inputs/qubes-dispvm-fetch.final.py
- artifact: /srv/lanes/council/RESUBMIT-V3-arkenoi-qubes-dispvm-fetch-PR-2-shape/round-1/inputs/evil.final.py
- artifact: /srv/lanes/council/RESUBMIT-V3-arkenoi-qubes-dispvm-fetch-PR-2-shape/round-1/inputs/hostile.final.sh
- artifact: /srv/lanes/council/RESUBMIT-V3-arkenoi-qubes-dispvm-fetch-PR-2-shape/round-1/inputs/README.final.md
- context: /srv/lanes/council/RESUBMIT-V3-arkenoi-qubes-dispvm-fetch-PR-2-shape/round-1/inputs/TREE_HASH
- context: /srv/lanes/council/RESUBMIT-V3-arkenoi-qubes-dispvm-fetch-PR-2-shape/round-1/inputs/style-shape.txt
- context: /srv/lanes/council/RESUBMIT-V3-arkenoi-qubes-dispvm-fetch-PR-2-shape/round-1/inputs/suite-arms.log
- context: /srv/lanes/council/RESUBMIT-V3-arkenoi-qubes-dispvm-fetch-PR-2-shape/round-1/inputs/qubes-dispvm-fetch.base.py
- context: /srv/lanes/council/RESUBMIT-V3-arkenoi-qubes-dispvm-fetch-PR-2-shape/round-1/inputs/evil.base.py
- context: /srv/lanes/council/RESUBMIT-V3-arkenoi-qubes-dispvm-fetch-PR-2-shape/round-1/inputs/hostile.base.sh
- context: /srv/lanes/council/RESUBMIT-V3-arkenoi-qubes-dispvm-fetch-PR-2-shape/round-1/inputs/README.base.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-V3-arkenoi-qubes-dispvm-fetch-PR-2-shape/round-1/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-V3-arkenoi-qubes-dispvm-fetch-PR-2-shape/round-1/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-V3-arkenoi-qubes-dispvm-fetch-PR-2-shape/round-1/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-V3-arkenoi-qubes-dispvm-fetch-PR-2-shape/round-1/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Final tree d2ac77f30d51b2c9611f2bc7cc6e4fbf95863fed (two commits: the fix, then the tests). Answer the five shape questions for exactly this tree.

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
