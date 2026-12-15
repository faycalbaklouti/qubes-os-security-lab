# Lane IF8 Summary: User-Reported Audio/GuiVM/Windows/Kernel Issue Fixes

## Result

Two existing user-reported `C: audio` bugs (`QubesOS/qubes-issues#10960` and `QubesOS/qubes-issues#10313`) were reproduced end to end on stock Qubes OS 4.3.2, fixed with minimal patches against `QubesOS/qubes-core-admin-client` `main` (`9bd168a0688eb48ff711a45994b393adcb1d9945`), verified with rebuilt native RPMs + live 440 Hz PCM audio capture + regression checks + fail-before/pass-after unit tests + `pylint 10.00/10`, published to the public tracker, and queued in `JUDGE-QUEUE/items/`. Full triage of 31 open unassigned issues is in `triage.md`.

## Fix 1: QubesOS/qubes-issues#10960 (Audio broken when restarting lightdm)

- Target: `QubesOS/qubes-core-admin-client` (`main` `9bd168a0`), file `qubesadmin/tools/qvm_start_daemon.py` (+ tests in `qubesadmin/tests/tools/qvm_start_daemon.py`).
- Root cause: `pacat-simple-vchan` dies on `SIGTERM` during `systemctl restart lightdm.service` without removing `/var/run/qubes/pacat.<xid>`. After re-login, `qvm-start-daemon` checks `os.path.exists()` on that stale pidfile, logs `AUDIO process exists. Skipping.`, and never restarts `pacat-simple-vchan`.
- Fix: Probe the advisory `flock` lock that `pacat-simple-vchan` holds on `/var/run/qubes/pacat.<xid>` (`is_pacat_running()` in `start_audio()`, and the same lock guard in `cleanup_pacat_process()` before `os.kill()`).
- Live before/after (`logs/10960-before-stock.log`, `logs/10960-after-and-regression.log`, `logs/10960-regression-r3.log`; nested Qubes 4.3.2 lab `boot_id=b654d481-6991-4d8e-8946-953d54842474`, KSM on at L0):
  - Stock `python3-qubesadmin-4.3.36-1.fc41`: before `lightdm` restart `peak=15373 nonzero=171498`; after `lightdm` restart + re-login: `e2e-if8-aud: AUDIO process exists. Skipping.`, no `pacat-simple-vchan`, `peak=0 nonzero=0`.
  - Patched `python3-qubesadmin-4.3.36-1.if8fix1.fc41`: after `lightdm` restart + re-login: `e2e-if8-aud: Starting AUDIO`, `pacat-simple-vchan -l 15` (PID `17137`), `peak=15000 nonzero=175680`.
  - Regressions: R1 live daemon re-run skips (`pid_before=17137 pid_after=17137 pacat_count=1`); R3 `qvm-shutdown` stops live `pacat` (`20497`) and unlinks pidfile (`pidfile_exists=no running=0`).
- Unit tests & lint (`out/logs/fix1-tests-on-main.log`, `out/logs/fix1-tests-pylint.log`): both new tests (`test_090_start_audio_stale_pidfile`, `test_091_cleanup_pacat_process_lock`) fail on unmodified `main` (`9bd168a0`) and pass with the fix (`28 passed, 2 skipped`, `pylint 10.00/10`).
- Patch: `patches/fix1-10960-main.patch` (`7e98c7c5ebd3`).
- Proof permalink: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2603088cf99a0d1383c62a27f445f9664bba2c83/proofs/QubesOS__qubes-core-admin-client__10960-lightdm-audio/README.md
- Judge-queue manifest: `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/IF8-qubes-core-admin-client-10960.json`

## Fix 2: QubesOS/qubes-issues#10313 (qvm-start-daemon receiving xid -1 on_domain_start)

- Target: `QubesOS/qubes-core-admin-client` (`main` `9bd168a0`), files `qubesadmin/app.py` and `qubesadmin/events/__init__.py` (+ tests in `qubesadmin/tests/events.py`).
- Root cause: `EventsDispatcher.handle()` updates `_power_state_cache` and clears device caches on `POWER_EVENTS`, but leaves runtime Xen properties (`xid`, `stubdom_xid`, `stubdom_uuid`, `start_time`) in `_properties_cache` unless a `property-reset:*` event arrives. Least-privilege AudioVM policies restricting `admin.Events` to domain lifecycle events hit stale `xid=-1`, and `stubdom_uuid` stays stale even in dom0 because `qubesd` never emits `property-reset:stubdom_uuid`.
- Fix: Drop `xid`, `stubdom_xid`, `stubdom_uuid`, and `start_time` from `subject._properties_cache` in `_update_power_state_cache()` on start/stop lifecycle events (`domain-pre-start`, `domain-spawn`, `domain-start`, `domain-start-failed`, `domain-stopped`, `domain-shutdown`), and add `domain-spawn` and `domain-stopped` to `POWER_EVENTS`.
- Live before/after (`logs/10313-before-stock.log`, `logs/10313-after-and-regression.log`; nested Qubes 4.3.2 lab `boot_id=b654d481-6991-4d8e-8946-953d54842474`, KSM on at L0):
  - Stock `python3-qubesadmin-4.3.36-1.fc44` in AudioVM with `#10313` policy: client starts with `xid=14`, AudioVM logs `e2e-if8-client: Skipping AUDIO start: invalid XID (-1)`, no `pacat`, `SYSAUDIO_CAPTURE rc=0 peak=0 nonzero=0`.
  - Patched `python3-qubesadmin-4.3.36-1.if8fix2.fc44`: Run 1 (`xid=25`) logs `Starting AUDIO`, starts `pacat-simple-vchan -l 25`, `SYSAUDIO_CAPTURE rc=0 peak=14999 nonzero=173636`.
  - Regressions: R1 client shutdown + restart (`xid=26`, was `25`) cleans up old `pacat` (`count: 0`), starts `pacat-simple-vchan -l 26`, `SYSAUDIO_CAPTURE rc=0 peak=14999 nonzero=170076`; R2 dom0 patched fc41 RPM (`4.3.36-1.if8fix2.fc41`) keeps `xid` cached on `domain-paused`/`unpaused`, drops the 4 runtime properties on `domain-shutdown`/`domain-start` while keeping `audiovm` cached, and fetches live `xid=26`.
- Unit tests & lint (`out/logs/fix2-tests-on-main.log`, `out/logs/fix2-tests-pylint.log`): new test `test_power_events_invalidate_runtime_properties` fails on unmodified `main` (`9bd168a0`) and passes with the fix (`80 passed` in `tests/events.py` + `tests/app.py`, excluding `test_014_run_service_prefix_data` which fails identically on `main` without a PTY; `pylint 10.00/10`).
- Patch: `patches/fix2-10313-main.patch` (`dfa52512719c`).
- Proof permalink: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/90b68bd5c86dedac4dfcf33c63449cb1cb57d9d2/proofs/QubesOS__qubes-core-admin-client__10313-events-runtime-cache/README.md
- Judge-queue manifest: `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/IF8-qubes-core-admin-client-10313.json`

## Cleanup & Claims

- Claimed in `/srv/qubes-lab/runs/completion-20261212/ISSUE-FIX-CLAIMS.txt`: `QubesOS/qubes-issues#10960` and `QubesOS/qubes-issues#10313`.
- Private nested lab `if8` on `aws4` stopped and deleted (`/srv/e2e/if8` removed); build scratch and temporary container images removed on `aws2`; local `/tmp/opencode/if8` removed.
- Nothing posted on GitHub, mailing lists, or Matrix by this lane; both PRs are queued for independent judge review and signing.
