# QubesOS/qubes-mgmt-salt#50 revision: test results for the tree that would ship

Commit 17909d5f, tree 2875bb75, on main f3619c8a: `qubessalt/__init__.py`, 15 insertions and 12 deletions, two hunks. The packages under test were built from commit 9c7d05b0, which has the same tree; only the commit message changed after the build. The commit on the pull request now is 81774bc7 with 16 insertions and 12 deletions. This file replaces TESTS-SO-FAR.md (round 4), which said the lint comparison had run on tree 2875bb75 when it had run on the earlier tree c4bdb40c; it has run on 2875bb75 now, with the same result.

## Lint and build

| Check | Result |
|---|---|
| pylint 4.2.0, the repository's `.pylintrc` without its `init-hook` line, on `qubessalt qubesctl ssh-wrapper`, Fedora 41 container | 80 messages in the code on main and on tree 2875bb75, identical by file, code and text (line numbers ignored); 5 more on each side about options in the old `.pylintrc`; exit status 30 on both sides |
| Repository CI | builds packages only; no lint and no tests in CI |
| Packages built from `rpm_spec/qubes-mgmt-salt.spec.in` in the Fedora 41 container | main, tree 2875bb75, and tree 2875bb75 reverted (the revert's tree is main's tree 4e94edb8). The `qubessalt/__init__.py` in each `qubes-mgmt-salt-admin-tools` RPM has the SHA-256 of the file in git for that tree (fix: ce8691cf...). |

## Where it ran

Real hardware, Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, KSM off (`/sys/kernel/mm/ksm/run` 0). qubes-core-dom0 4.3.53 and qubes-core-admin-client 4.3.36, the versions in the 4.3 `current` repository; `security-testing` had nothing newer on 14 Dec; `current-testing` has qubes-core-dom0 4.3.54 and 4.3.55, not run. salt 3007.15. Each package was installed in dom0 with `rpm -Uvh` for one window of steps, under the host's swap lock; after each window the shipped 4.2.4-1 package was put back and `rpm -V` was clean. All qubes were throwaway qubes made for this run.

## The restored qube

A backup made on the same host with `qvm-backup` holds an AppVM named `disp-mgmt-<target>` whose private volume has its own `qubes.SaltLinuxVM` in `/usr/local`; the original qube was removed after the backup. The backup was restored from a storage qube with `qvm-backup-restore --paranoid-mode`, which ran the restore in the DispVM `disp-backup-restore` and tagged the restored qube `created-by-disp-backup-restore`. Then `qubesctl --skip-dom0 --targets=<target> --show-output test.ping`, with a pillar value set for the target:

| qubes-mgmt-salt-admin-tools | qubesctl started the restored qube | root file in the target | the target's pillar in the restored qube |
|---|---|---|---|
| 4.2.4-1 as shipped | yes | yes | yes |
| main (f3619c8a) | yes | yes | yes |
| tree 2875bb75 | no: "VM disp-mgmt-<target> already exists", exit status 1 | no | no |
| tree 2875bb75 reverted | yes | yes | yes |

With the restored qube already running: main used it and killed it at the end, and the root file was in the target; tree 2875bb75 refused and left it running, and no root file appeared. After the user removed the restored qube with `qvm-remove`, tree 2875bb75 created a new DispVM and ran the target normally.

## Normal use on tree 2875bb75

All with exit status 0, and the same results as main in the first pass. After each step no management DispVM and no qrexec rule was left.

- A halted AppVM target twice in a row; a running AppVM target, which stays running.
- `state.highstate` on an AppVM with a user top file and pillar.
- dom0-only: `state.sls` with and without `test=True`, `state.show_top`.
- Two AppVMs at once (`--max-concurrency 2`).
- A Fedora and a Debian template, alone and together.
- Three `salt_call()` calls for one running target with no delay, each with a new `qubesadmin.Qubes()`.
- A scratch template and an AppVM based on it whose names map to one 31-character DispVM name, in one call.
- `state.highstate test=True` and `state.highstate` on four targets at the default concurrency.

## Failures and interruptions

main from the first pass (these steps were not repeated on main), tree 2875bb75 from the final pass. "Next run" is a normal run for the same target right after.

| Step | main | tree 2875bb75 |
|---|---|---|
| Failure injected at the first feature write | a halted DispVM without `auto_cleanup` stays; the next run uses it, and it stays again | DispVM removed; next run works |
| Failure injected when the rules are added | a halted DispVM stays; the next run uses it | DispVM removed; next run works |
| Management DVM template with `template_for_dispvms` False | qubesd refuses to create the DispVM; nothing left | same |
| Start fails for lack of memory | "Not enough memory to start domain"; a halted DispVM stays; the next run uses it and fails the same way, because the DispVM keeps its memory setting | "Not enough memory to start domain"; DispVM removed (qubesd logs "Removing volume"); next run works |
| Start fails after the domain exists (`qrexec_timeout` 3) | qubesd removes the DispVM; qubesctl prints "No such domain" (QubesOS/qubes-issues#10243); next run works | same |
| DispVM killed while salt runs | "No such domain"; nothing left; next run works | same |
| Two targets that share their first 21 characters, at once | one fails with "already exists", the other completes; nothing left; one after the other both work | same |
| SIGKILL on qubesctl while salt runs | exit 137; DispVM and rules stay; the next run uses the DispVM | exit 137; the running DispVM and the rules stay; the next run fails with "already exists"; after `qvm-kill` it works (the rules of the killed run stay, as on main) |
| Ctrl-C while the DispVM is created | exit 130; a halted DispVM without `auto_cleanup` stays; the next run uses it | exit 130; a halted DispVM stays; the next run fails with "already exists"; after `qvm-remove` it works |
| Ctrl-C 0.3 s after qubesd logs the DispVM's start | exit 130; the DispVM stays running; the next run uses it | exit 130; no rule left; the DispVM stays running with `auto_cleanup`; the next run fails with "already exists"; after `qvm-kill` it works |
| `salt_call()` called directly with qubesctl's signal handlers and the timing of the row above | `SystemExit: 130` 1.0 s after the call | `SystemExit: 130` 8.3 s after the call, with no other exception |
| Ctrl-C while salt runs | did not exit within 279 s: four defunct workers, the parent in a futex wait; DispVM removed, no rule left | did not exit within 90 s, the same picture; DispVM removed, no rule left; next run works |

The last row is a race in main's worker pool, not in the code this patch changes: on this path `kill()` succeeds and the new branch isn't reached. It showed once on main (while salt ran) and once on each tree of the revision (c4bdb40c during creation, 2875bb75 while salt ran); the other runs of those steps exited with 130. One run per step, so no rate is claimed. It is a tracker note.

The earlier tree c4bdb40c, without the guard, did not exit after the Ctrl-C in the start row (one live worker): `LIVE-FINDING.md`. That is the case the guard is for.

## Not run

qubesd from core-admin main, which cancels a start on `kill()` (9bb1f6d8); with it the guard's case should not arise (read from the source). Qubes OS 4.2 (main's CI builds for r4.2 and r4.3; 9bb1f6d8 is only on core-admin main, so 4.2's qubesd can't cancel a start either). qubes-core-dom0 4.3.54 and 4.3.55. Whonix qubes as targets. More than one run of each interruption.

## Logs

`e2e-logs/` in the lane: one log per step (`<step>-<arm>.log`), the window logs with each package swap, `env.log`, and the first pass in `e2e-logs/pass1/`.
