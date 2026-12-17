You are a strict, independent reviewer for QubesOS/qubes-app-linux-usb-proxy. Judge the final tree of a patch that would ship, reviewed as this repository's maintainer who may only remove the way that repository's maintainers would before it reaches them. Round 4. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/RESUBMIT-V3-app-linux-usb-proxy-2-PR-65/round-4/inputs/final.diff
- artifact: /srv/lanes/council/RESUBMIT-V3-app-linux-usb-proxy-2-PR-65/round-4/inputs/commit-messages.txt
- context: /srv/lanes/council/RESUBMIT-V3-app-linux-usb-proxy-2-PR-65/round-4/inputs/shape-context.md
- context: /srv/lanes/council/RESUBMIT-V3-app-linux-usb-proxy-2-PR-65/round-4/inputs/TREE.txt
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-V3-app-linux-usb-proxy-2-PR-65/round-4/inputs/qubes-app-linux-usb-proxy.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-V3-app-linux-usb-proxy-2-PR-65/round-4/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-V3-app-linux-usb-proxy-2-PR-65/round-4/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-V3-app-linux-usb-proxy-2-PR-65/round-4/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-V3-app-linux-usb-proxy-2-PR-65/round-4/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Exact tree under review: 642897d892276198766e2c2bbf492238a79b32f6 (head 1d44ef04c68f6f643c6289d1c8e6cea42bc7a741). The author applied the two deletions from round 3. Verify the attached final Git diff and commit messages, especially whether an uncached busy port can be mistaken for a free one. This is a removal-only check, not permission to publish.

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
