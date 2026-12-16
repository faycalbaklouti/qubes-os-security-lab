# Facts: QubesOS/qubes-core-agent-linux#709 "mount-dirs: do not reload systemd configuration" [perf:low]

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-agent-linux-3), 16 Dec 2026, from the final diff, the commit
messages, the published proof page and this lane's CI logs.

## Symptom
- In qubes running systemd, `vm-systemd/mount-dirs.sh` (run by `qubes-mount-dirs.service`) ends with
  `systemctl daemon-reload`. At every boot, PID 1 then re-runs all generators and reloads all unit files while
  `local-fs.target` waits for `qubes-mount-dirs.service`.
- Seen in PID 1's journal on every boot of a Fedora 44 AppVM with stock qubes-core-agent 4.3.48:
  `Reload requested from client PID 419 ('systemctl') (unit qubes-mount-dirs.service)...`

## Who and when
- Every qube running systemd with qubes-core-agent 4.3 (R4.3.0 and later); R4.2 has no such reload.

## Cause
- The reload came with custom-persist (91d312a, first in R4.3.0). Then `disable_persistent_home()` and
  `disable_persistent_usrlocal()` wrote runtime drop-ins for `home.mount` and `usr-local.mount`, which systemd reads
  only on a reload.
- Since 0a8274b they only create flag files. `ConditionPathExists=` in `home.mount` and `usr-local.mount` checks
  them when those units start, which is after `qubes-mount-dirs.service`. So the reload is no longer needed.

## The change
- Commit 1: the last line `under_systemd && systemctl daemon-reload || exit 0` becomes `exit 0`.
  `exit 0` stays because without systemd the command before it returns 1, and `vm-init.d/qubes-core-early`
  checks the script's exit status.
- Commit 2: a new unit test `qubesagent/test_mount_dirs.py` (listed in the RPM spec like the other test modules). It
  runs the real `mount-dirs.sh` and `init/functions` with stub commands and custom-persist enabled: under systemd
  no `systemctl` command runs and both flag files are created; without systemd the script exits 0.

## Side effect (must be visible)
- The reload ran after `/rw` was mounted, so it also loaded unit files and drop-ins that a template links into
  `/rw`. Without it, such units are not loaded at boot, as on R4.2. Nothing in this repository creates such links.
  This case was not tested.

## Verification
- Where: bare-metal Qubes OS 4.3.2 (Xen 4.19.6), 12 Dec 2026. The change was cherry-picked onto `v4.3.48`, built as
  `qubes-core-agent` RPMs and installed in a clone of the Fedora 44 template. Each package booted an AppVM twice:
  normally, and with custom-persist enabled and only `/usr/local` persistent.
- Result (proof page table): reload requests by `qubes-mount-dirs.service` during boot: stock 1 and 1, with the
  change 0 and 0. `qubes-mount-dirs` succeeded in all boots; unit states (leaving out `dev-disk-by*`), mounts and
  writing to `/home` were the same as stock.
- The shipped file `mount-dirs.sh` in this branch is byte-identical to the one tested (same git blob); only the
  unit test was rewritten since.
- Unit tests: in the repository's CI setup (Fedora 44 container), `./run-tests` passes on main (35 tests) and on each
  commit (35, then 37), and CI's shellcheck line is clean. The new test's systemd case fails on main, passes with
  commit 1, and fails again with commit 1 reverted.
- Decisive lines, stock 4.3.48, normal boot (from logs/before-stock.txt):
  ```
  [    3.347331] fedora systemd[1]: Reload requested from client PID 419 ('systemctl') (unit qubes-mount-dirs.service)...
  reload requests during boot: 1
  ```
  With the change, same boot (logs/after-pr709.txt):
  ```
  reload requests during boot: 0
  ```
  Unit test arms (ci-logs/arms-709.txt):
  ```
  ### arm 709-test-on-main
  test_00_custom_persist_without_reload ... FAIL
  ### arm 709-fix-and-test
  Ran 2 tests ... OK
  ```
- Not tested: Debian templates, a unit linked into `/rw`, boot time (not measured; no speed-up is claimed).
- Proof page: write the placeholder PROOF_URL where the link goes (one link; the publisher replaces it). That page
  shows the table, the decisive lines, the unit-test runs and links the full logs of the 12 Dec run.

## Limits
- The PR removes work at boot; no boot-time saving was measured, so none is claimed.

## References
- 91d312a "custom-persist: disable /home and /usr/local mounts", 0a8274b "custom-persist: prevent mount units from
  starting instead of bind mounting". No qubes-issues ticket.
- The commit applies to release4.3 unchanged in effect (4.3's mount-dirs.sh has the same last line).
