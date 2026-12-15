You are a strict, independent reviewer for QubesOS/qubes-mgmt-salt-dom0-virtual-machines. Judge the final tree of a patch that would ship, reviewed as this repository's maintainer who may only remove the way that repository's maintainers would before it reaches them. Round 3. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/EXP-U51-01-FABLE/round-3/inputs/0001-Remove-stale-global-permissions-of-interface-qubes.patch
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-3/inputs/TREE.txt
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-3/inputs/shape-check.txt
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-3/inputs/template-gui.patched-3a2e74eb.jinja
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-3/inputs/template-gui.main-e0836d5.jinja
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-3/inputs/PLAN.md
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-3/inputs/round-1-RESPONSES.md
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-3/inputs/lab-results.md
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-3/inputs/run-main-4.4.0.log
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-3/inputs/run-fix-4.4.0.log
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-3/inputs/run-reverted-4.4.0.log
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-3/inputs/run-fix-release4.3.log
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-3/inputs/run-stock-4.3.19.log
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-3/inputs/gui-permissions-test.sh
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-3/inputs/run-arms.sh
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-3/inputs/policy-decisions.py
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-3/inputs/build-rpms.sh
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-3/inputs/build-rpms.log
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-3/inputs/pillar-rename.log
- context: /srv/lanes/council/EXP-U51-01-FABLE/round-3/inputs/plan-evidence.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U51-01-FABLE/round-3/inputs/qubes-mgmt-salt-dom0-virtual-machines.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U51-01-FABLE/round-3/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U51-01-FABLE/round-3/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U51-01-FABLE/round-3/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U51-01-FABLE/round-3/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Shape review of the exact tree that would ship (TREE.txt: tree af8ca7f581a7fdd41994033969cd7b267706592d, one commit on main e0836d5). The patch round (round 2) on the same commit is still waiting for critics in the shared queue; this round runs next to it to save a queue cycle, and it is repeated on the new tree if round 2 leads to any change. shape-check.txt is the output of the mechanical shape check. lab-results.md has the results of the five RPM builds on Qubes OS 4.3.2 (unmodified main, this commit, the commit reverted, the commit on release4.3, the stock package); the five complete transcripts are next to it.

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
