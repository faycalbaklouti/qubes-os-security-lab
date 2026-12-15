# B: one guest can block device add and remove for all guests

Verdict: REAL, three ways. Evidence tier: harness (the real crate under `cargo test`; `/dev/xen/*`, xenstored and the vhost-user backend are faked). Not run on Xen.
Upstream: `QubesOS/qubes-vhost-frontend` `xenbus` at `890f0694ddeff74a9ddf6790456b0d779dcddaee`.

## What was shown

| Case | Result | Needs | Test |
|---|---|---|---|
| 1. Guest-paced `wait_state` with `guests` held | add for a second guest and remove for a third blocked for 25 s while the guest rewrote `state` every 3 s; released 10 s after it stopped | one device; the guest keeps its frontend in `Initialising` during setup | `t3a_guest_stalls_add_and_remove_for_other_guests` |
| 2. `xec`/`xfm` lock order | deadlock every time with a forced interleaving (gdb: `guest.rs:140` vs `mmio.rs:115` under `frontend.rs:68`); 3 of 6 free-running runs of up to 40 adds | two devices in one guest; the second is added while the guest does MMIO | `t3b_lock_order_inversion_deadlocks_forced`, `t3b_lock_order_inversion_free_running`, `logs/free-run-*.log` |
| 3. Poisoned `guests` | second device's add panics at `mmio.rs:113` with `guests` held; later add panics at `frontend.rs:68`, remove at `frontend.rs:77` | two devices in one guest, plus a panic from kit A | `t3c_poison_reaches_global_guests_mutex` |

In every test, devices that were already connected kept answering MMIO, for the attacker and for bystanders.

## Limits

- Case 1 needs the guest to hold its xenbus frontend in `Initialising` while dom0 sets the device up. That is easy for a qube that boots its own kernel, or when the device is added after the qube's userspace is up. A qube on a dom0-supplied kernel whose device is created at domain start would normally reach `Initialised` before root can interfere. How the preview provisions devices is not public.
- Cases 2 and 3 need two virtio-mmio devices in one guest. The daemon supports that (seven device types), but a preview with one gpu device per qube would not reach them.
- The free-running deadlock rate is from a debug build on a loaded 16-vCPU host; treat it as "happens without help", not as a rate.
- The 60 s backend-connect retry under the same lock was not tested; it depends on the backend, not the guest.
- The report under review described case 3 through a device added after the panic; the tested path (add still pending during the panic) ends at the same line.

## Who is affected

Nobody on Qubes OS 4.3. In the planned preview the daemon runs in dom0 and serves all qubes from one process. A malicious qube gains availability only: dom0 can't add or remove virtio devices for other qubes until the daemon is restarted (case 1: until the qube stops writing). No confidentiality or integrity effect, no memory corruption. In Qubes terms this is a cross-qube denial of service on a feature, low while the code is unreleased.

## Recommendation

DO_NOT_SEND now; this is the kit to send first once the preview is public. It is the one design-level point (one process-wide mutex held across a wait the guest paces), and it survives small fixes to the individual panics. Before sending: re-run the harness on the then-current head and reproduce case 1 on real Xen with the published kernel patches. `[low priority]` tag: yes while the daemon is preview-only. No PR.

An independent priority review (direct Google Gemini, facts only, no code access) reached: low priority today, cross-guest DoS, report when the preview is announced.
