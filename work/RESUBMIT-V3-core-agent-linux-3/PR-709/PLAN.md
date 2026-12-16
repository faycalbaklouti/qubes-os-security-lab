# PLAN: QubesOS/qubes-core-agent-linux#709 (mount-dirs: do not reload systemd configuration) [perf:low]

Author of this plan and of the code: Claude Opus 5.5 (lane RESUBMIT-V3-core-agent-linux-3, writer gate fallback).

## Problem

`vm-systemd/mount-dirs.sh` ends with `under_systemd && systemctl daemon-reload || exit 0`, so every qube boot makes
PID 1 re-run all generators and reload all units while `local-fs.target` waits for `qubes-mount-dirs.service`. The
reload was needed when custom-persist wrote runtime drop-ins (91d312a); since 0a8274b `disable_persistent_home()` and
`disable_persistent_usrlocal()` only create flag files that `ConditionPathExists=` in `home.mount` and
`usr-local.mount` checks when those units start, after this service.

## State of the PR

One commit 594b7e6f on main 573c5c05: the one-line fix, a new 85-line `qubesagent/test_mount_dirs.py` and its RPM
`%files` line, all in one commit, with a tool `Co-authored-by` trailer. No human comment or review. The attribution
record has no transcript for the session that wrote the commit (`patch: unknown`), so every changed line is written
again in this lane.

## Code options

A. Same fix, written again: line 50 becomes `exit 0`. Test written again in the module's style, smaller (two tests:
   custom-persist under systemd runs no `systemctl` and still creates both flag files; without systemd the script
   still exits 0, which `vm-init.d/qubes-core-early` checks). Two commits: fix, then test + spec line.
B. Fix only, no test. Smallest diff (1 line), but the guide says self-contained scripts get a unit test here
   (#646) and marmarek asks for tests on behaviour changes (#659); a removed reload is easy to re-add by accident.
C. Withdraw. The live proof shows the reload count go from 1 to 0 but no boot-time change that users would notice
   (C0.4, #364). Not this lane's call: the PR is out, the user asked to bring submitted PRs to standard; the judge can
   still withdraw. Recorded as a note.

Choice: A. Owner of the state is `mount-dirs.sh` itself (the reload is its last line); `init/functions` and the
`.mount` units need no change. Places changed: `vm-systemd/mount-dirs.sh` line 50 only. `exit 0` must stay: under
sysvinit the last command `under_systemd && disable_persistent_usrlocal` returns 1.

Tests: `qubesagent/test_*.py` is the repository's only test location (guide, Fixtures); no existing fixture runs a
shell script with stubs, so the test sets up its own temp dir like `test_tools.py` does. A new test file is listed
in `rpm_spec/core-agent.spec.in` next to the other test modules (#680). Target size: about 45 lines, down from 85.

Commit layout (15 Dec standard): 1) `mount-dirs: do not reload systemd configuration` (fix, 1 line). 2) the test
and its spec line; its systemd test fails on main and passes after commit 1. Each commit passes `./run-tests` and
CI's shellcheck line.

## Proof

The shipped file `mount-dirs.sh` will be byte-identical to the PR head's (same git blob), so the 12 Dec bare-metal
run (stock 4.3.48 vs the backport, normal and custom-persist boots, reload requests 1 -> 0, same units and mounts)
holds and is not repeated. New here: `./run-tests` + shellcheck per commit in a Fedora container, three arms of the
new test.

## Text options

1. Body of about 60-80 visible words: what the reload does at boot, why it is no longer needed (0a8274b), the one side
   effect (units a template links into /rw are no longer loaded at boot, as before 91d312a), then the bold testing
   fold with 3-5 sentences and the decisive journal lines, proof link, disclosure sentence.
2. Body = the commit message (ben-grande, #679: fine for a one-commit PR). The PR now has two commits, and the testing
   fold is required, so option 1.

Maintainers' preference: short what-and-why, testing in its own bold fold (marmarek, 15 Dec), repository median 30-60
visible words (guide section 6). No boot-time claim: none was measured.
