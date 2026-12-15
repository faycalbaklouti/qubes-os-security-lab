# Verified facts: QubesOS/qubes-vhost-frontend, branch `xenbus`, commit 890f0694ddeff74a9ddf6790456b0d779dcddaee

All line numbers are for that commit. Checked 12 Dec 2026; the branch head was still 890f069 at the end of the checks.

## What the component is

- `qubes-vhost-frontend` is a Rust daemon that gives Xen PVH guests `virtio-mmio` devices served by vhost-user backends. README: "This is NOT used in Qubes YET. But will be in the upcoming TECHNICAL PREVIEW of virtio-gpu support." Not in Qubes OS 4.3.
- It runs in dom0 (the README provisioning script puts the backend under `/local/domain/0/backend/virtio-mmio`). It is the only component with `/dev/xen/privcmd` and xenstored access. The developer wrote on qubes-issues#8552 that a GPU domain is planned later and that the frontend will get a seccomp policy.
- One process serves all guests: `main()` starts a thread per xenstore event that calls `XenFrontend::add_device` or `remove_device`; each guest has one I/O thread named `guest <domid>`.
- The guest's kernel drives the MMIO writes. Root in a qube can load a kernel module, so any qube that has such a device can send any register write at run time.
- The repository has GitHub issues disabled and no PRs. `QubesOS/qubes-issues` has no issue about this daemon; #8552 is the GPU acceleration meta-issue (label `meta-issue`) where the developer (valpackett) discusses the design.
- Recent commits by the developer fix the same class of bug: a589dfb "Validate offsets and lengths coming from the guest", 03c1f62 "Reduce unwraps/panics", 9420384 "Don't panic when virtqueue init state is unexpected". The branch is rebased and force-pushed often.

## How it was tested

- Harness, not a live system. The unmodified crate runs under `cargo test`; an LD_PRELOAD library stands in for `/dev/xen/{privcmd,hypercall,evtchn,gntdev}`, the test process contains a small xenstored and a small vhost-user backend. The tests act as toolstack and guest: they write the same xenstore nodes as the README script, put `ioreq`s into the shared ioreq page and raise the guest's event channel. The real `XenFrontend::add_device`/`remove_device`, `XenGuest` I/O thread, `XenDevice` and `XenMmio` code runs.
- gntdev is modelled on Linux v6.12: `IOCTL_GNTDEV_MAP_GRANT_REF` returns EINVAL above 65536 pages (`limit` in drivers/xen/gntdev.c), and `mmap()` fails with EINVAL when a grant reference is not granted.
- 12 tests pass in the debug and in the release profile (rustc 1.100.1). A control test shows that a well-behaved guest negotiates features, sets up both queues and activates the device without any panic.
- Not tested on real Xen: the Linux patches this daemon needs (`IOCTL_EVTCHN_EVENTFD` in dom0, virtio-mmio xenbus probing in the guest) are not public, so the daemon cannot run on a stock Qubes 4.3 dom0.
- The only source change for the tests is test-only: a new `src/n3v_tests.rs`, `mod n3v_tests;` under `#[cfg(test)]`, and three `#[cfg(test)]` accessors in `src/frontend.rs`.

## Problem A: guest register writes that panic the guest's I/O thread

Each sequence is a handful of 32-bit writes to the device's virtio-mmio registers. Device used: gpu (2 queues, size 1024).

| Guest writes | Panic | Profile |
|---|---|---|
| `QUEUE_READY=1` twice for the same queue | `src/mmio.rs:439` `GuestRegionCollection::from_regions(..).unwrap()`: `MemoryRegionOverlap` | debug and release |
| `QUEUE_READY` 1, 0, 1 on queue 0, then `QUEUE_READY=1` on queue 1 | `src/mmio.rs:439`, same | debug and release |
| avail ring at the same address as the descriptor table | `src/mmio.rs:439`, same | debug and release |
| a ring address whose grant reference the guest did not grant | `src/mmio.rs:313` `MmapRegion::from_range(range).unwrap()`: `Mmap(EINVAL)` | debug and release |
| `QUEUE_NUM=0x01000400` with valid ring addresses | `src/mmio.rs:313`, same unwrap; here the map ioctl itself returns EINVAL (vm-memory reports ioctl and mmap failures both as `Mmap(..)`) | debug and release |
| ring addresses without bit 63 (`XEN_GRANT_ADDR_OFF`) | `src/mmio.rs:382` "attempt to subtract with overflow" | debug only; in release the value wraps and nothing panics |

Causes:
- `init_vq()` does not check `vq.ready`, and `destroy_vq()` (QUEUE_READY=0) empties `self.queues` but leaves `self.regions`. Readying a queue again adds the same three regions a second time.
- `map_region()` unwraps `MmapRegion::from_range()` and `GuestRegion::new()`; `mem()` unwraps `from_regions()`.
- `QUEUE_NUM` is stored as `u32` and never compared with `size_max`. `Queue::new(vq_size as u16)` sees `0x0400`; `map_grant_queue_regions(&queue, vq_size as usize, ..)` uses the full value. `0x01000400` descriptors need 65540 pages, above gntdev's limit of 65536 per request, so the map ioctl fails whatever the guest has granted (a guest's grant table is normally smaller still). A value like `0x00010400` is accepted as a 1024-entry queue but maps 260 pages for the descriptor table instead of 4 (seen in the test, no panic).
- `map_grant_remaining_regions()`: `saturating_sub` was added in a589dfb at lines 372 and 382, but the inner `offset - XEN_GRANT_ADDR_OFF` at line 382 is a plain subtraction.

Effect, observed in the harness:
- The panic unwinds thread `guest <domid>`; the process keeps running.
- The write that triggered it never gets a response, and no later MMIO access of that guest is answered. On Xen a vCPU waits for that response, so it would stay blocked (inferred, not run on Xen).
- A second guest served by the same process keeps working (its register reads are still answered).
- The guest's `xec`, `xfm` and the device's `mmio` mutexes are poisoned. In the `mmio.rs:439` cases the device's `gdev` mutex is poisoned too, because `dev.gdev.lock().unwrap().activate(self.mem(), ..)` takes the lock before `self.mem()` panics. `remove_device` for that device then panics at `src/device.rs:202` (`self.gdev.lock().unwrap().reset()`), and the guest entry stays in the frontend's list.
- No memory-safety problem was seen: these are ordinary Rust panics. By themselves they only hurt the guest that sends the writes.

## Problem B: one guest can block device add and remove for every guest

`XenFrontend.guests` is one `Mutex` for the whole process. `add_device` (src/frontend.rs:68) holds it for the whole of `FrontendGuests::add_device`, which includes `XenDevice::new`. `remove_device` (src/frontend.rs:77 and :86) needs it briefly.

1. Guest-paced wait under the lock. `XenDevice::setup` calls `xsh.wait_state(&fe, Initialised)` (src/device.rs:72). `wait_state` (src/xs.rs:80-100) waits up to `WAIT_STATE_TIMEOUT_MS = 10_000` per loop iteration, and every watch event on the guest's frontend directory starts a new iteration. The guest owns that directory (the README script does `xenstore-chmod -r ... w$D`). Test: a guest that leaves its frontend in `Initialising` and rewrites `state` every 3 s. After 25 s its `add_device` had not returned, `add_device` for a second guest had not started (its backend state was still 1), and `remove_device` for a third guest had not returned. 10 s after the guest stopped writing, its add failed with `XBStateTimeout` and the other two calls completed (34 s after the start). A device that was already connected kept answering MMIO throughout. This case needs only one device. The guest must control its kernel while the device is being set up.
   `VhostUserDevice::new` can also retry the backend socket for up to 60 s under the same lock (src/vhost_user_frontend.rs:184-199); that depends on the backend, not on the guest, and was not tested.
2. Lock order. `XenGuest::io_event` takes `xec` then `xfm` (src/guest.rs:139-140). `XenMmio::new` takes `xfm` then `xec` (src/mmio.rs:113-115) and runs inside `add_device`, so with `guests` held. When a second device is added to a guest that is doing MMIO on its first device, the two threads can deadlock. Test with a forced interleaving (the test holds `xfm` until both threads wait for it): deadlock every time; gdb shows `guest 51` in `XenGuest::io_event` at src/guest.rs:140 and the add thread in `XenMmio::new` at src/mmio.rs:115 under `XenFrontend::add_device` at src/frontend.rs:68. Free-running test (nothing held by the test, two vCPUs reading a register in a loop, a second device added and removed up to 40 times): deadlock in 3 of 6 runs, on add attempts 37, 5 and 1 (debug build, busy 16-vCPU host). After the deadlock, `remove_device` for another guest does not return; that guest's connected device still answers MMIO.
3. Poisoning. If a guest's I/O thread panics (problem A) while a second device for that guest is still being added, `XenMmio::new` panics at src/mmio.rs:113 (`guest.xfm.lock().unwrap()`) with `guests` held. From then on `add_device` for any guest panics at src/frontend.rs:68 and `remove_device` at src/frontend.rs:77 (`PoisonError`). Test: guest with gpu and input devices; it panics the I/O thread through the gpu device, then lets the input device's xenbus setup finish. Afterwards add for a new guest and remove for a bystander guest both panic; the bystander's connected device still answers MMIO.

Cases 2 and 3 need a guest with two virtio-mmio devices. Case 1 needs one. In all three, devices that are already connected keep working; what stops is adding and removing devices, for all guests, until the daemon is restarted (case 1: until the guest stops).

## Problem C: device interrupt event channel is unbound right after setup (functional, effect not confirmed)

- Commit 5fd299a "Remove dead code" removed the field `xec: XenEventChannel` from `XenDevice`. In `XenDevice::setup` (src/device.rs:79-80, 114) `xec` is now a local: it is bound to the guest's `event-channel`, an eventfd is attached with `IOCTL_EVTCHN_EVENTFD`, and then it is dropped when `setup` returns. `Drop for XenEventChannel` (src/xec.rs:81-85) calls `IOCTL_EVTCHN_UNBIND`, and dropping the handle closes `/dev/xen/evtchn`.
- Harness trace of the ioctls on that handle during `add_device`: open, `BIND_INTERDOMAIN`, `EVENTFD`, `UNBIND`, close, all before the device reaches `Connected`. With the field put back (two lines), the trace stops after `EVENTFD`.
- In mainline Linux, `IOCTL_EVTCHN_UNBIND` and closing the file both close the port (drivers/xen/evtchn.c). `IOCTL_EVTCHN_EVENTFD` is not in mainline and its kernel patch is not public, so whether the eventfd survives this was not checked. If it does not, the backend's used-buffer interrupts never reach the guest.

## What a malicious guest gains

Availability only. Problem A alone: it loses its own device. Problem B: it can stop the daemon from adding or removing devices for other qubes until the daemon is restarted (what a qube start then looks like is unknown: the toolstack integration is not public). Nothing that crosses into confidentiality or integrity was found, and nothing here corrupts memory.

## Evidence files (lane directory `/srv/qubes-lab/runs/completion-20261212/N3v-verify/`)

- `harness/fakexen.c`, `harness/n3v_tests.rs`, `harness/test-only.diff`, `run-tests.sh`
- `logs/cargo-test-debug.log`, `logs/cargo-test-release.log` (12 passed each), `logs/shim-ioctl-debug.log`
- `logs/free-run-1.log` .. `free-run-6.log` (free-running lock-order test)
- `logs/claim1-control-keep-xec.log`, `harness/claim1-control-keep-xec.diff`
