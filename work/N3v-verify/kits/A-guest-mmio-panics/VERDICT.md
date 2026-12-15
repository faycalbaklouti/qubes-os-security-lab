# A: guest virtio-mmio register writes panic the guest's I/O thread

Verdict: REAL. Evidence tier: harness (the real crate under `cargo test`; `/dev/xen/*`, xenstored and the vhost-user backend are faked). Not run on Xen.
Upstream: `QubesOS/qubes-vhost-frontend` `xenbus` at `890f0694ddeff74a9ddf6790456b0d779dcddaee` (head unchanged at the end of the checks).

## What was shown

Five register-write sequences panic thread `guest <domid>` in debug and release builds; a sixth panics only in debug builds.

| Sequence | Panic | Test |
|---|---|---|
| `QUEUE_READY=1` twice | `src/mmio.rs:439` | `t2a_queue_ready_twice_panics` |
| `QUEUE_READY` 1, 0, 1, then queue 1 | `src/mmio.rs:439` | `t2a_queue_ready_toggle_panics` |
| two rings at one address | `src/mmio.rs:439` | `t2c_overlapping_rings_panic` |
| ungranted ring address | `src/mmio.rs:313` | `t2c_ungranted_ring_panics` |
| `QUEUE_NUM=0x01000400` | `src/mmio.rs:313` | `t2d_queue_num_upper_bits` |
| ring addresses without bit 63 | `src/mmio.rs:382`, debug only | `t2b_ring_below_grant_offset` |

After the panic no MMIO access of that guest is answered; a second guest in the same process still is. In the `:439` cases `gdev` is poisoned and `remove_device` panics at `src/device.rs:202`.

## Corrections to the report under review

- Its `QUEUE_NUM` example (`0x00100400`) does not panic by itself: 4100 grant pages are below gntdev's limit, so the mapping only fails if the guest did not grant them. Its test only checked that `Queue::new(vq_size as u16)` accepts the value. `0x01000400` (65540 pages) fails for any guest.
- The subtraction overflow at `:382` wraps in release builds and nothing panics there (tested).
- An ungranted ring fails in `mmap()`, not in `IOCTL_GNTDEV_MAP_GRANT_REF`. The harness models that after Linux v6.12 `drivers/xen/gntdev.c`.
- Not shown anywhere: memory corruption, or any effect outside the daemon.

## Who is affected

Nobody on Qubes OS 4.3: the daemon is not shipped and needs unpublished kernel patches. In the planned preview it runs in dom0 and the qube's kernel sends the writes, so root in a qube with such a device can trigger this. What it gains: its own device stops, and dom0 can't cleanly remove it. Robustness bug, not a security issue by itself. It is the first step of case 3 in kit B.

## Recommendation

DO_NOT_SEND now; keep the kit. Reasons: unreleased code that can't run on a published kernel, the developer is removing this class of panic himself (9420384, 03c1f62, a589dfb in the last two days), line numbers change with every force-push, and it can't be reproduced end to end until the kernel side is public. Re-run the harness when the preview is announced and file only what is left, after a run on real Xen. `[low priority]` tag: yes. No PR.

An independent priority review (direct Google Gemini, facts only, no code access) reached the same result: low, robustness bug, report later.
