# Lane N3v: check of the new qubes-vhost-frontend bug reports

All three reported problems are real in the code, but none affects a Qubes user today and none goes beyond availability. Nothing was posted. Recommendation: hold the two prepared issues until the virtio-gpu preview and its kernel patches are public.

Checked `QubesOS/qubes-vhost-frontend` `xenbus` at `890f0694ddeff74a9ddf6790456b0d779dcddaee` (head did not move during the checks).

## Verdicts

| Claim | Verdict | Evidence | What a malicious qube gains |
|---|---|---|---|
| 1. Device event channel dropped at the end of `XenDevice::setup` | Daemon side real: `UNBIND` and `close` are issued before the device is Connected. Effect on interrupts unproven: the kernel side of `IOCTL_EVTCHN_EVENTFD` is not public. | harness + source | nothing (functional) |
| 2. Guest MMIO writes panic the frontend | Real. Five sequences panic in debug and release builds, one more only in debug. Only that guest's I/O thread dies. | harness | it stops its own device |
| 3. Cross-guest effects through `XenFrontend.guests` | Real, three ways: a guest-paced wait under the lock, an `xec`/`xfm` lock-order deadlock, and poisoning. Device add and remove stop for every guest. Connected devices keep working. | harness | other qubes can't get devices added or removed until the daemon restarts |

Corrections to the report: its `QUEUE_NUM` example (`0x00100400`) does not panic by itself, `0x01000400` does; the subtraction overflow does not panic in release builds; the lock-order and poisoning cases need two virtio devices in one qube; the stall case needs the qube to hold its xenbus frontend in `Initialising` while the device is set up.

## How it was tested

The unmodified crate runs under `cargo test` (debug and release, 12 tests each, all pass). An LD_PRELOAD library replaces `/dev/xen/*`; the test process contains a small xenstored and vhost-user backend and plays toolstack and guest. A control test shows a well-behaved guest activating a device without a panic. This is a harness, not a live test: the daemon needs dom0 and guest kernel patches that are not public, so it can't run in the lab.

## Who is affected

Nobody on Qubes OS 4.3. The daemon is for the coming virtio-gpu technical preview, runs in dom0, and serves all qubes from one process. The qube's kernel sends the MMIO writes, so root in a qube with such a device is the attacker.

## Upstream form

- The repository has issues disabled and no PRs. `QubesOS/qubes-issues` has no ticket for this daemon; #8552 is the GPU acceleration meta-issue. No duplicates found.
- Prepared: one issue for the guest MMIO panics (`kits/A-guest-mmio-panics/`), one for the cross-guest blocking (`kits/B-cross-guest-add-remove/`), both in the official template, under 2,200 bytes, tagged `[low priority]`. Claim 1 is an optional three-sentence note (`kits/C-device-evtchn-unbound/`).
- Recommendation: don't send now. The code is unreleased, can't run on a published kernel, and its developer removed three panics of this kind in the last two days. Send B first once the preview is out, after re-running the harness on the new head and reproducing on real Xen; A only if it is still there. No PRs. A separate priority review by a second model came to the same result.

## Files

- `verdicts.json`, `FACTS.md`, `tracker-proposal.md`, `priority-review-gemini.md`
- `kits/A-guest-mmio-panics/{title.txt,issue.md,VERDICT.md}`
- `kits/B-cross-guest-add-remove/{title.txt,issue.md,VERDICT.md}`
- `kits/C-device-evtchn-unbound/{optional-note.md,VERDICT.md}`
- `harness/{fakexen.c,n3v_tests.rs,test-only.diff,claim1-control-keep-xec.diff}`, `run-tests.sh`
- `logs/{cargo-test-debug.log,cargo-test-release.log,shim-ioctl-debug.log,free-run-1..6.log,claim1-control-keep-xec.log}`
- `repo/` (clone at `890f069` plus the test-only commit)

To re-run: `./run-tests.sh` (debug) or `./run-tests.sh --release` in the lane directory, about two minutes each.
