# qubes-core-admin-client: an audio qube with a narrow events policy keeps a stale qube ID, and the fix renews it (qubes-issues#10313)

An audio qube that may receive only a few event types gave no audio to a qube it serves. Its `qvm-start-daemon` kept the Xen ID cached while that qube was halted, saw `-1` when the qube started, and skipped the audio connection. With the fix, the daemon read the live ID, connected audio, and did the same again after the qube restarted with a new ID. The runs were on Qubes OS 4.3.2 running nested under KVM. The logs are [`10313-before-stock.log`](10313-before-stock.log) and [`10313-after-and-regression.log`](10313-after-and-regression.log).

The issue is [QubesOS/qubes-issues#10313](https://github.com/QubesOS/qubes-issues/issues/10313). No pull request was opened for this fix. Since 14 December 2026 the audit sends only security fixes upstream, so this one stays in this tracker.

## What breaks

With property caching in `EventsDispatcher` enabled, runtime Xen properties cached while a qube is halted go stale. These properties are:

- `xid`
- `stubdom_xid`
- `stubdom_uuid`
- `start_time`

They stay stale across a start and a shutdown of the qube if the `property-reset:*` events are not delivered. A least-privilege policy for the audio qube filters those events out. In dom0, `stubdom_uuid` also stays stale, because qubesd never emits `property-reset:stubdom_uuid`.

## Result

The client is a halted AppVM whose `audiovm` is the audio qube. In the audio qube, `qvm-start-daemon --all --watch` runs, and the client is started.

### Starting the client

| Build | Result |
|---|---|
| Stock `4.3.36-1.fc44` | `Skipping AUDIO start: invalid XID (-1)`, while the actual ID was `xid=14`. No `pacat-simple-vchan` ran. |
| Patched `4.3.36-1.if8fix2.fc44` | `Starting AUDIO`, and `pacat-simple-vchan -l 25 <client>` connected, with the actual `xid=25`. |

### A 440 Hz tone from the client, captured in the audio qube

The capture used the `auto_null.monitor` source.

| Build | Result |
|---|---|
| Stock | `peak=0 nonzero=0`, so no audio arrived |
| Patched | `peak=14999 nonzero=173636`, so audio arrived |

### Restarting the client, which gets the new Xen ID `26` instead of `25`

| Build | Result |
|---|---|
| Stock | still broken, with the stale ID |
| Patched | The old `pacat` was cleaned up (`count: 0`), and a new `pacat-simple-vchan -l 26` started, with `peak=14999 nonzero=170076`. |

## Regression checks

- A second start and stop with a new ID. Shutting down the client stops `pacat-simple-vchan` (`count: 0`). Starting it again with the new `xid=26` launches `pacat-simple-vchan -l 26`. That delivers `peak=14999 nonzero=170076`.
- Unit tests and lint on `main`. The new test `test_power_events_invalidate_runtime_properties` fails on unmodified main at `9bd168a0` and passes with the fix. The test files `tests/events.py` and `tests/app.py` pass. Together they give `80 passed`, and pylint gives `10.00/10`.
- One test was left out of that run, `test_014_run_service_prefix_data`. It fails in the same way on unmodified `main` when no terminal (PTY) is attached.

The cache in dom0 was checked with the patched Fedora 41 RPM:

| Event in dom0 | What happens to the cache |
|---|---|
| `domain-paused`, `domain-unpaused` | `xid=26` stays cached |
| `domain-shutdown`, `domain-start` | `xid`, `stubdom_xid`, `stubdom_uuid` and `start_time` are dropped, and `audiovm` stays cached |

After that, reading `vm.xid` fetches the live `26`.

## Environment

- Qubes OS 4.3.2 running nested under KVM, in a private test system. KSM was on in the KVM host (`mem-merge=on`). The audio checks count samples and measure no timing or memory.
- The dom0 boot_id was `b654d481-6991-4d8e-8946-953d54842474`.
- dom0 ran kernel `6.18.64-1.qubes.fc41.x86_64` and Xen `4.19.6`.
- The audio qube is a real AudioVM on `fedora-44-xfce`, with `service.audiovm=1`. It has `qubes-audio-daemon-4.3.20-1.fc44.x86_64`.
- The client is a halted, non-disposable AppVM.

The `admin.Events` policy of the audio qube is the least-privilege one from the second comment on the issue. It allows these events:

- `+domain-start`
- `+domain-stopped`
- `+domain-shutdown`
- `+connection-established`

It also allows `admin.vm.property.GetAll`.

The packages:

- Stock, in the audio qube: `python3-qubesadmin-4.3.36-1.fc44.noarch` and `qubes-core-admin-client-4.3.36-1.fc44.noarch`.
- Patched, in the audio qube (Fedora 44): `python3-qubesadmin-4.3.36-1.if8fix2.fc44.noarch` and `qubes-core-admin-client-4.3.36-1.if8fix2.fc44.noarch`.
- Patched, in dom0 (Fedora 41): `python3-qubesadmin-4.3.36-1.if8fix2.fc41.noarch` and `qubes-core-admin-client-4.3.36-1.if8fix2.fc41.noarch`.

The fix is meant for the `main` branch of QubesOS/qubes-core-admin-client, at `9bd168a0688eb48ff711a45994b393adcb1d9945`. The unit tests and pylint ran directly on main plus [`fix2-10313-main.patch`](fix2-10313-main.patch). That patch is commit `dfa52512719c`.

## Not covered

- An audio controller passed through to `sys-audio`. The test system has no PCI audio device, so the checks used the PipeWire `qubes-sink` and `auto_null.monitor`.
- A `main` (4.4 development) RPM on Qubes OS 4.3.2, which `Conflicts: qubes-core-dom0 < 4.4.1` blocks. The test used Fedora 44 and Fedora 41 RPMs built from `release4.3` with the same invalidation logic. The unit tests and `pylint` ran on `main`.
- A live boot of an HVM with a stubdomain, to show `stubdom_uuid` end to end. The unit tests and the live dom0 cache check above cover the `stubdom_uuid` invalidation.

## Files

- [`10313-before-stock.log`](10313-before-stock.log): the stock failure.
- [`10313-after-and-regression.log`](10313-after-and-regression.log): the two patched runs and the dom0 cache check.
- [`fix2-tests-on-main.log`](fix2-tests-on-main.log): the new test, failing on unmodified main.
- [`fix2-tests-pylint.log`](fix2-tests-pylint.log): the two test files and `pylint 10.00/10` on the fixed branch.
- [`fix2-10313-main.patch`](fix2-10313-main.patch): the unsigned commit against main at `9bd168a0`.

Models used: tests by a model that the test record doesn't name, text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
