# EXP-U17-ver-04-qubes-mgmt-salt-dom0-qvm-9279: posted

Judge: JQ-EXP-U17-ver (independent maintainer-view, clarity and priority judge; did not write the lane's texts). Record written 2026-12-13T01:58:43Z.

PR: https://github.com/QubesOS/qubes-mgmt-salt-dom0-qvm/pull/43 (opened 2026-12-13 01:56 UTC)
Title: qvm: honor test mode in qvm.prefs and qvm.devices [bug:mid]
Head: faycalbaklouti:fix/prefs-devices-test-mode
Signed SHA: 35d4876ae5dff75d068c728179f7174fc5d16093 (GPG C639016166787AC6; tree ab09c9f98dee60641653a93af6ee3757b1e68881, identical to the tested lane commit 38f3e61; parent upstream main 763d186277bb74a7e5d1c6bcfbf1e7ca39400591)
Author and committer: faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>
Checks at record time: GitHub signature verification valid; policy/qubesos/code-signing success ("Signed with C639016166787AC6"); policy/qubesos/maintainer-tag pending (normal); continuous-integration/pullrequest running (GitLab pipeline 3191117017).
Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a7b4e1c94258748a40f034c43f1767decb107adb/proofs/QubesOS__qubes-mgmt-salt-dom0-qvm__issue-9279-test-mode/README.md

## Gates
1. User report: QubesOS/qubes-issues#9279 ("qvm.prefs Salt module makes changes while in test mode"), reported by user sn3dweog on qubes-users and filed by andrewdavidwong. Open, unassigned, labels C: Salt, P: default, needs diagnosis, affects-4.2, eol-4.2-candidate. Its only comment is the EOL bot's. Timeline: no PR or commit from anyone else, only our proof-commit reference. Nobody else is working on it. The only open PR in the repo (#42 by heinrich5991, features()) merges cleanly with ours (git merge-tree).
2. Maintainer view: the smallest idiomatic fix. It uses the same guard pattern as service(), features(), tags() and firewall() in the same file and covers every mutation in prefs() and devices() (setattr/delattr, pci assign/unassign, attach assign/unassign, detach unassign). The repo has no unit-test suite (tests/tests-salt-call is a manual script). Nit left alone: the patch uses __opts__.get('test') where the file uses __opts__['test']. They behave the same because Salt always sets test in opts, so changing tested code wasn't worth it. Our PRs in this repo: none before this one, so the 24-hour spacing is fine. No review-pacing request applies to this repo.
3. End to end: the RPM 4.3.8-3 test build (release4.3 6f4eae2 + clean cherry-pick) was installed in a nested Qubes OS 4.3.2 lab (KSM on at L0) with before, after and live-apply regression runs; the full traces are in two folds in the body. prefs() and devices() are identical on main and release4.3 (checked by diffing the file on both branches), so the 4.3 run covers the code this PR changes on main.
4. Maintainer answer: I read /tmp/opencode/completion-20261212/matrix/matrix-inbox.jsonl twice, right before forking and again right before opening the PR. It has 10 rows. 4 are from invisiblethingslab.com accounts (ben, 2026-12-12 15:29 and 17:58 UTC, each logged twice), all before 2026-12-13 00:25 UTC. None is after the cutoff, so there was no stop, pause or slow-down request.

## Priority call
[bug:mid]. The maintainers triaged #9279 as P: default, and the effect is real: a dry run that promises no changes applies property changes and PCI assignments to live qubes. It's not low, because it's user-reported, maintainer-triaged at default priority, and can assign PCI devices. It's not sec, because no trust boundary is crossed (a dom0 admin is running their own Salt states).

## Changes against the planned text
- "Fixes QubesOS/qubes-issues#9279" became "Related to QubesOS/qubes-issues#9279" in both the body and the commit message (amended before signing; tree unchanged). The issue's reproduction is a direct module call (qubesctl qvm.prefs ... test=true). Salt never runs that in test mode, and the repo's tests/tests-salt-call documents direct module mode as not supporting test mode. The patch fixes the documented state form only, so the issue's own steps would still change the value, and "Fixes" would auto-close it. The body explains this and leaves the direct-call question to the maintainer instead of guessing.
- New lead: what breaks, in the first two sentences, with the exact state command.
- The before/after summary code block became a 4-row table.
- The detach note now gives the reason anyone can check in the code (DeviceAssignment.__init__ has no devclass parameter on either core-admin-client branch) instead of an unpublished live observation.
- Lab jargon (KSM at L0, the u17 build tag) is gone from the prose; the traces stay verbatim and match the linked raw logs.
- The branch is fix/prefs-devices-test-mode instead of fix/u17-04-issue-9279-test-mode, so no internal lane ID appears in public refs.
- No release4.3 backport PR. The commit cherry-picks cleanly onto release4.3, which is what was tested, and the body says so; maintainers cherry-pick themselves (maintainer-review skill 0b.8).

## Public actions (all logged with log_action.sh)
- Forked QubesOS/qubes-mgmt-salt-dom0-qvm to faycalbaklouti/qubes-mgmt-salt-dom0-qvm (default branch only).
- Pushed 35d4876 to faycalbaklouti/qubes-mgmt-salt-dom0-qvm branch fix/prefs-devices-test-mode.
- Opened QubesOS/qubes-mgmt-salt-dom0-qvm#43.

## Follow-ups for the orchestrator
- #9279 carries eol-4.2-candidate. The PR shows 4.3.2 is affected, but the EOL bot asks for an "Affects 4.3" comment. Decide whether one short comment is worth posting; I didn't post it (out of my scope).
- The detach TypeError in qvm.devices (line 1178 on main) is a separate bug. It's tracker-only unless a user reports it.
- Check GitLab pipeline 3191117017 once it finishes.

## Orchestrator decision (received after posting)
At about 02:00 UTC the orchestrator decided to hold 01-03 and to judge 04 normally, with the spacing rule. #43 had already been opened at 01:56:27 UTC after passing every gate. I re-checked spacing at 02:01 UTC with the GitHub API search "repo:QubesOS/qubes-mgmt-salt-dom0-qvm author:faycalbaklouti is:pr": #43 is our only PR in that repo, so the rule of one new PR per repo per 24 hours holds. No change was needed.
