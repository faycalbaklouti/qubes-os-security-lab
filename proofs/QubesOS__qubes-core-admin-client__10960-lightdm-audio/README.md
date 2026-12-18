# qubes-core-admin-client: audio stays broken in running qubes after lightdm restarts, and the fix restores it (qubes-issues#10960)

After the login manager restarts in dom0, audio stops working for the qubes that are already running. The test restarted `lightdm.service`. When lightdm stops, the audio process `pacat-simple-vchan` exits and leaves its pid file behind. After the next login, `qvm-start-daemon` sees that file and skips the audio start. With the fix, the daemon checks the lock that `pacat-simple-vchan` holds on the file, starts audio again, and the same running qube plays sound. The runs were on Qubes OS 4.3.2 running nested under KVM. The logs are [`10960-before-stock.log`](10960-before-stock.log) and [`10960-after-and-regression.log`](10960-after-and-regression.log).

The issue is [QubesOS/qubes-issues#10960](https://github.com/QubesOS/qubes-issues/issues/10960). No pull request was opened for this fix. Since 14 December 2026 the audit sends only security fixes upstream, so this one stays in this tracker.

## What breaks

`pacat-simple-vchan` exits on `SIGTERM` without removing its pid file. That file is `/var/run/qubes/pacat.<xid>`. `qvm-start-daemon` checks `os.path.exists()` on it. It doesn't check the `flock` lock that `pacat-simple-vchan` holds while it runs.

## Result

A running AppVM played a 440 Hz sine tone, and dom0 captured it from `auto_null.monitor`. Then `systemctl restart lightdm.service` ran, and the user logged in again.

### Audio before the lightdm restart

| Build | Result |
|---|---|
| Stock `4.3.36-1.fc41` | `peak=15373 nonzero=171498` |
| Patched `4.3.36-1.if8fix1.fc41` | `peak=15000 nonzero=107752` |

### The pid file after lightdm stops

| Build | Result |
|---|---|
| Stock | left behind, unlocked, with the stale PID `11716` |
| Patched | left behind, unlocked, with the stale PID `16398` |

### `qvm-start-daemon` after the new login

| Build | Result |
|---|---|
| Stock | `AUDIO process exists. Skipping.`, and no `pacat-simple-vchan` started |
| Patched | `Starting AUDIO`, with a new `pacat-simple-vchan`, PID `17137` |

### Audio in the same running AppVM after the restart and login

| Build | Result |
|---|---|
| Stock | `peak=0 nonzero=0`, so audio stayed broken |
| Patched | `peak=15000 nonzero=175680`, so audio came back |

## Regression checks

- The daemon doesn't start a second audio process. `pacat-simple-vchan` was running as PID `17137` and held its lock. Running `qvm-start-daemon <vm>` then logged `AUDIO process exists. Skipping.`. Afterwards the log shows `pid_before=17137 pid_after=17137 pacat_count=1`.
- A clean shutdown still cleans up. The audio process was alive as PID `20497`. `qvm-shutdown --wait <vm>` stopped it and removed `/var/run/qubes/pacat.20`. The log shows `pidfile_exists=no running=0`.
- Unit tests and lint on `main`. The new test `test_090_start_audio_stale_pidfile` fails on unmodified main, and so does `test_091_cleanup_pacat_process_lock`. That main is at `9bd168a0`. With the fix they pass, and the run gives `28 passed, 2 skipped` and `pylint 10.00/10`.

The clean-shutdown check is in [`10960-regression-r3.log`](10960-regression-r3.log). The other log has an intermediate probe that killed the audio process with `SIGKILL` through a one-shot `systemd-run`. That probe started `pacat-simple-vchan` again (PID `17468`) before the default cgroup clean-up of systemd ended the unit. So the clean shutdown was recorded separately.

## Environment

- Qubes OS 4.3.2 running nested under KVM, in a private test system. KSM was on in the KVM host (`mem-merge=on`). The audio checks count samples and measure no timing or memory.
- The test system has no real sound card.
- The dom0 boot_id was `b654d481-6991-4d8e-8946-953d54842474`.
- dom0 ran kernel `6.18.64-1.qubes.fc41.x86_64` and Xen `4.19.6`.

The dom0 packages:

- `qubes-core-dom0-4.3.53-1.fc41.noarch`
- `qubes-audio-daemon-4.3.20-1.fc41.x86_64`
- `qubes-gui-daemon-4.3.20-1.fc41.x86_64`
- `lightdm-1.32.0-11.fc41.x86_64`
- `pipewire-1.2.8-1.fc41.x86_64`

The tested packages:

- Stock: `python3-qubesadmin-4.3.36-1.fc41.noarch` and `qubes-core-admin-client-4.3.36-1.fc41.noarch`.
- Patched: `python3-qubesadmin-4.3.36-1.if8fix1.fc41.noarch` and `qubes-core-admin-client-4.3.36-1.if8fix1.fc41.noarch`.
- The patched RPMs are native Fedora 41 builds from `release4.3` at `57a4b6c6baff`. The exact patch of `qubesadmin/tools/qvm_start_daemon.py` applied cleanly.

The fix is meant for the `main` branch of QubesOS/qubes-core-admin-client, at `9bd168a0688eb48ff711a45994b393adcb1d9945`. The unit tests and pylint ran directly on main plus [`fix1-10960-main.patch`](fix1-10960-main.patch). That patch is commit `7e98c7c5ebd3`.

## Not covered

- Playback on physical audio hardware in dom0. The test system used the PipeWire `Dummy Output`, and the checks read the PCM data from `auto_null.monitor`.
- A `main` (4.4 development) RPM on Qubes OS 4.3.2, which `Conflicts: qubes-core-dom0 < 4.4.1` blocks. The test used a native Fedora 41 RPM built from `release4.3` with the same diff of `qvm_start_daemon.py`. The full unit tests and pylint ran on `main`.

## Files

- [`10960-before-stock.log`](10960-before-stock.log): the stock run, before and after the lightdm restart.
- [`10960-after-and-regression.log`](10960-after-and-regression.log): the patched run, before and after the lightdm restart, and the duplicate-start check.
- [`10960-regression-r3.log`](10960-regression-r3.log): the clean-shutdown check with `qvm-shutdown`.
- [`fix1-tests-on-main.log`](fix1-tests-on-main.log): the new tests, failing on unmodified main.
- [`fix1-tests-pylint.log`](fix1-tests-pylint.log): the full test suite of `qvm_start_daemon` on the fixed branch, with pylint.
- [`fix1-10960-main.patch`](fix1-10960-main.patch): the unsigned commit against main at `9bd168a0`.

Models used: tests by a model that the test record doesn't name, text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
