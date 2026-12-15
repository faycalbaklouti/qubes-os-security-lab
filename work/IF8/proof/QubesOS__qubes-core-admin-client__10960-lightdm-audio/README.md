# End-to-end proof: QubesOS/qubes-core-admin-client fix for QubesOS/qubes-issues#10960

Audio stops working for already-running qubes after restarting `lightdm.service` in dom0 because `pacat-simple-vchan` exits on `SIGTERM` without unlinking `/var/run/qubes/pacat.<xid>`, and `qvm-start-daemon` checks `os.path.exists()` instead of the `flock` lock held by `pacat-simple-vchan`.

## Environment and versions

- Environment: private nested Qubes OS 4.3.2 lab (**KSM on at L0**, `mem-merge=on`; no real sound card, verified through PipeWire `Dummy Output` / `auto_null.monitor`).
- dom0 `boot_id`: `b654d481-6991-4d8e-8946-953d54842474`
- dom0 kernel: `6.18.64-1.qubes.fc41.x86_64`, Xen `4.19.6`
- dom0 packages: `qubes-core-dom0-4.3.53-1.fc41.noarch`, `qubes-audio-daemon-4.3.20-1.fc41.x86_64`, `qubes-gui-daemon-4.3.20-1.fc41.x86_64`, `lightdm-1.32.0-11.fc41.x86_64`, `pipewire-1.2.8-1.fc41.x86_64`
- Stock package tested: `python3-qubesadmin-4.3.36-1.fc41.noarch`, `qubes-core-admin-client-4.3.36-1.fc41.noarch`
- Patched package tested: `python3-qubesadmin-4.3.36-1.if8fix1.fc41.noarch`, `qubes-core-admin-client-4.3.36-1.if8fix1.fc41.noarch` (built as native Fedora 41 RPMs from `release4.3` `57a4b6c6baff` with the exact `qubesadmin/tools/qvm_start_daemon.py` patch applied cleanly)
- PR target branch: `QubesOS/qubes-core-admin-client` `main` (`9bd168a0688eb48ff711a45994b393adcb1d9945`); unit tests and `pylint` ran directly on `main` + `fix1-10960-main.patch` (`7e98c7c5ebd3`).

## Before / After summary

| Check | Stock `4.3.36-1.fc41` | Patched `4.3.36-1.if8fix1.fc41` |
|---|---|---|
| Audio before `systemctl restart lightdm.service` (440 Hz sine from AppVM to dom0 `auto_null.monitor`) | `peak=15373 nonzero=171498` | `peak=15000 nonzero=107752` |
| `/var/run/qubes/pacat.<xid>` after `lightdm` stops | Left behind (unlocked, stale PID `11716`) | Left behind (unlocked, stale PID `16398`) |
| `qvm-start-daemon` after re-login | `AUDIO process exists. Skipping.` (no `pacat-simple-vchan` started) | `Starting AUDIO` (new `pacat-simple-vchan` PID `17137`) |
| Audio after `lightdm` restart + re-login (same running AppVM) | `peak=0 nonzero=0` (broken) | `peak=15000 nonzero=175680` (recovered) |

## Regression checks

- **R1 (live daemon non-duplication):** Running `qvm-start-daemon <vm>` while `pacat-simple-vchan` (`17137`) is alive and holding its `flock` logs `AUDIO process exists. Skipping.` and leaves `pid_before=17137 pid_after=17137 pacat_count=1`.
- **R3 (clean shutdown):** `qvm-shutdown --wait <vm>` with live `pacat-simple-vchan` (`20497`) stops `pacat-simple-vchan` and removes `/var/run/qubes/pacat.20` (`pidfile_exists=no running=0`).
- **Unit tests & lint (on `main`):** New tests `test_090_start_audio_stale_pidfile` and `test_091_cleanup_pacat_process_lock` fail on unmodified `main` (`9bd168a0`) and pass with the fix (`28 passed, 2 skipped`, `pylint 10.00/10`).

## What was not covered

- Physical audio hardware playback in dom0 (nested lab uses PipeWire `Dummy Output`; PCM delivery was verified via `auto_null.monitor`).
- Installing a `main` (4.4 devel) RPM directly on Qubes 4.3.2 (blocked by `Conflicts: qubes-core-dom0 < 4.4.1`; tested via native Fedora 41 RPM built from `release4.3` with the identical `qvm_start_daemon.py` diff, plus full unit/pylint checks on `main`).
- Note on `10960-after-and-regression.log`: the intermediate one-shot `systemd-run` SIGKILL probe (R2) restarted `pacat-simple-vchan` (PID `17468`) before systemd's default cgroup cleanup terminated the unit; clean R3 shutdown verification is recorded separately in `10960-regression-r3.log`.

## Files

- `10960-before-stock.log`: verbatim stock `4.3.36-1.fc41` before/after `lightdm` restart trace
- `10960-after-and-regression.log`: verbatim patched `4.3.36-1.if8fix1.fc41` before/after `lightdm` restart + R1 trace
- `10960-regression-r3.log`: verbatim R3 live `qvm-shutdown` cleanup trace
- `fix1-tests-on-main.log`: new tests failing on unmodified `main` (`9bd168a0`)
- `fix1-tests-pylint.log`: full `qvm_start_daemon` test suite + `pylint 10.00/10` on the PR branch
- `fix1-10960-main.patch`: unsigned commit against `main` (`9bd168a0`)
