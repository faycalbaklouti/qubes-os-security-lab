You are a strict, independent reviewer for QubesOS/qvm-create-windows-qube. Judge the final tree of a patch that would ship, reviewed as this repository's maintainer who may only remove the way that repository's maintainers would before it reaches them. Round 3. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/RESUBMIT-V3-qvm-create-windows-qube-PR-102-code/round-3/inputs/0001-install.sh-Verify-signature-of-HEAD-instead-of-root-commit.patch
- context: /srv/lanes/council/RESUBMIT-V3-qvm-create-windows-qube-PR-102-code/round-3/inputs/install.sh.branch
- context: /srv/lanes/council/RESUBMIT-V3-qvm-create-windows-qube-PR-102-code/round-3/inputs/DECISION.md
- context: /srv/lanes/council/RESUBMIT-V3-qvm-create-windows-qube-PR-102-code/round-3/inputs/RESPONSES.md
- context: /srv/lanes/council/RESUBMIT-V3-qvm-create-windows-qube-PR-102-code/round-3/inputs/README.md
- context: /srv/lanes/council/RESUBMIT-V3-qvm-create-windows-qube-PR-102-code/round-3/inputs/install-fedora-stock-tampered.log
- context: /srv/lanes/council/RESUBMIT-V3-qvm-create-windows-qube-PR-102-code/round-3/inputs/install-fedora-fix-tampered.log
- context: /srv/lanes/council/RESUBMIT-V3-qvm-create-windows-qube-PR-102-code/round-3/inputs/install-fedora-revert-tampered.log
- context: /srv/lanes/council/RESUBMIT-V3-qvm-create-windows-qube-PR-102-code/round-3/inputs/install-fedora-fix-genuine.log
- context: /srv/lanes/council/RESUBMIT-V3-qvm-create-windows-qube-PR-102-code/round-3/inputs/install-debian-fix-genuine.log
- context: /srv/lanes/council/RESUBMIT-V3-qvm-create-windows-qube-PR-102-code/round-3/inputs/install-debian-fix-tampered.log
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-V3-qvm-create-windows-qube-PR-102-code/round-3/inputs/qvm-create-windows-qube.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-V3-qvm-create-windows-qube-PR-102-code/round-3/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-V3-qvm-create-windows-qube-PR-102-code/round-3/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-V3-qvm-create-windows-qube-PR-102-code/round-3/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-V3-qvm-create-windows-qube-PR-102-code/round-3/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Final tree f339f4f9c6df4af35fefbef0603ef7ad4ade1b9d (commit d6b9454, one commit on master 3da35c5); the judge signs and pushes only this tree. The repository has no unit tests; CI is shellcheck.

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
