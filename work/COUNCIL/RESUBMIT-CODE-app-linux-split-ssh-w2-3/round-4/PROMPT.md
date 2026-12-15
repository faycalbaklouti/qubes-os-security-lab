You are a strict, independent reviewer for QubesOS/qubes-app-linux-split-ssh. Judge the final tree of a patch that would ship, reviewed as this repository's maintainer who may only remove the way that repository's maintainers would before it reaches them. Round 4. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3/round-4/inputs/0001-Read-.ssh-add-option-whenever-the-file-exists.patch
- context: /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3/round-4/inputs/final-start-agent
- context: /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3/round-4/inputs/final-split-ssh
- context: /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3/round-4/inputs/final-tests.py
- context: /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3/round-4/inputs/DECISION.md
- context: /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3/round-4/inputs/results-so-far.md
- context: /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3/round-4/inputs/style-shape.txt
- context: /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3/round-4/inputs/lint.txt
- context: /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3/round-4/inputs/RESPONSES-round-3.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3/round-4/inputs/qubes-app-linux-split-ssh.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3/round-4/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3/round-4/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3/round-4/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-CODE-app-linux-split-ssh-w2-3/round-4/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Shape round on the exact tree that will ship: tree d63c4ac43b5819fc7edd206a95107795f7b1de2e, commit 527089fb (one commit on main b7082e9c22cf). The full files at that tree are given as context (final-start-agent, final-split-ssh, final-tests.py). The code was written by Anthropic models (Claude Fable 5.2 and Claude Opus 5.5). Only remove: answer the five shape questions for this tree and say ship or shrink.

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
