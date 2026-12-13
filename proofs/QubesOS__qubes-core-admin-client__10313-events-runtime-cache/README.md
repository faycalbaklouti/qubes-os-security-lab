# End-to-end proof: QubesOS/qubes-core-admin-client fix for QubesOS/qubes-issues#10313

When `EventsDispatcher` property caching is enabled, runtime Xen properties (`xid`, `stubdom_xid`, `stubdom_uuid`, `start_time`) cached while a qube is halted stay stale across `domain-start` and `domain-shutdown` if `property-reset:*` events are not delivered (as in a least-privilege AudioVM policy). `stubdom_uuid` also stays stale in dom0 because `qubesd` never emits `property-reset:stubdom_uuid`.

## Environment and versions

- Environment: private nested Qubes OS 4.3.2 lab (**KSM on at L0**, `mem-merge=on`), real AudioVM qube (`fedora-44-xfce`, `service.audiovm=1`, `qubes-audio-daemon-4.3.20-1.fc44.x86_64`) with the least-privilege `admin.Events` policy from `#10313` comment 2 (`+domain-start`, `+domain-stopped`, `+domain-shutdown`, `+connection-established`, plus `admin.vm.property.GetAll`) and a halted non-disposable AppVM client (`audiovm` set to the AudioVM).
- dom0 `boot_id`: `b654d481-6991-4d8e-8946-953d54842474`
- dom0 kernel: `6.18.64-1.qubes.fc41.x86_64`, Xen `4.19.6`
- Stock AudioVM packages: `python3-qubesadmin-4.3.36-1.fc44.noarch`, `qubes-core-admin-client-4.3.36-1.fc44.noarch`, `qubes-audio-daemon-4.3.20-1.fc44.x86_64`
- Patched packages tested:
  - AudioVM (Fedora 44): `python3-qubesadmin-4.3.36-1.if8fix2.fc44.noarch`, `qubes-core-admin-client-4.3.36-1.if8fix2.fc44.noarch`
  - dom0 (Fedora 41): `python3-qubesadmin-4.3.36-1.if8fix2.fc41.noarch`, `qubes-core-admin-client-4.3.36-1.if8fix2.fc41.noarch`
- PR target branch: `QubesOS/qubes-core-admin-client` `main` (`9bd168a0688eb48ff711a45994b393adcb1d9945`); unit tests and `pylint` ran directly on `main` + `fix2-10313-main.patch` (`dfa52512719c`).

## Before / After summary

| Check | Stock `4.3.36-1.fc44` | Patched `4.3.36-1.if8fix2.fc44` |
|---|---|---|
| Start halted AppVM after AudioVM `qvm-start-daemon --all --watch` | `Skipping AUDIO start: invalid XID (-1)` (actual `xid=14`), no `pacat-simple-vchan` | `Starting AUDIO`, `pacat-simple-vchan -l 25 <client>` connected (actual `xid=25`) |
| 440 Hz PCM audio captured in AudioVM (`auto_null.monitor`) | `peak=0 nonzero=0` (broken) | `peak=14999 nonzero=173636` (working) |
| Restart client AppVM (new Xen XID `26`, was `25`) | Broken (stale XID) | Old `pacat` cleaned up (`count: 0`), new `pacat-simple-vchan -l 26` started, `peak=14999 nonzero=170076` |

## Regression checks

- **R1 (second start/stop cycle with new XID):** Shutting down the client stops `pacat-simple-vchan` (`count: 0`); starting it again with new `xid=26` launches `pacat-simple-vchan -l 26` and delivers `peak=14999 nonzero=170076`.
- **R2 (dom0 fc41 RPM cache lifecycle):** `domain-paused` and `domain-unpaused` keep `xid=26` cached; `domain-shutdown` and `domain-start` drop `xid`, `stubdom_xid`, `stubdom_uuid`, and `start_time` while keeping `audiovm` cached, and reading `vm.xid` fetches live `26`.
- **Unit tests & lint (on `main`):** New test `test_power_events_invalidate_runtime_properties` fails on unmodified `main` (`9bd168a0`) and passes with the fix (`80 passed` across `tests/events.py` and `tests/app.py`, excluding `test_014_run_service_prefix_data` which fails identically on unmodified `main` without a PTY; `pylint 10.00/10`).

## What was not covered

- Physical PCI audio controller passthrough into `sys-audio` (nested lab has no PCI audio device; verified via PipeWire `qubes-sink` / `auto_null.monitor`).
- Installing a `main` (4.4 devel) RPM directly on Qubes 4.3.2 (blocked by `Conflicts: qubes-core-dom0 < 4.4.1`; tested via native fc44 and fc41 RPMs built from `release4.3` with the identical invalidation logic, plus unit/pylint verification on `main`).
- Live HVM `stubdom_uuid` end-to-end boot (nested HVM boot was skipped; `stubdom_uuid` invalidation was verified in unit tests and in live dom0 `EventsDispatcher` cache lifecycle R2).

## Files

- `10313-before-stock.log`: verbatim stock `4.3.36-1.fc44` AudioVM failure (`invalid XID (-1)`, `peak=0`)
- `10313-after-and-regression.log`: verbatim patched `4.3.36-1.if8fix2.fc44` Run 1 (`xid=25`, `peak=14999`), Run 2 restart (`xid=26`, `peak=14999`), and dom0 fc41 RPM R2 check
- `fix2-tests-on-main.log`: new test failing on unmodified `main` (`9bd168a0`)
- `fix2-tests-pylint.log`: `tests/events.py` + `tests/app.py` + `pylint 10.00/10` on the PR branch
- `fix2-10313-main.patch`: unsigned commit against `main` (`9bd168a0`)
