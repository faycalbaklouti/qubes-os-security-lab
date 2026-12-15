### Qubes OS release
Not in a release. `QubesOS/qubes-vhost-frontend` `xenbus` at 890f069 (virtio-gpu preview, in development).

### Brief summary
A guest can panic its own I/O thread in the daemon with a few virtio-mmio register writes. After that, none of its MMIO accesses get answered, and in some of the cases removing the device panics too. Other guests keep working.

### Steps to reproduce
From the guest, write to the gpu device's registers (2 queues, size 1024). Each row panics in debug and release builds:

| Guest writes | Panic |
|---|---|
| `QUEUE_READY=1` twice for one queue | `src/mmio.rs:439` `from_regions(..).unwrap()`: `MemoryRegionOverlap` |
| `QUEUE_READY` 1, 0, 1 on queue 0, then 1 on queue 1 | `src/mmio.rs:439`, same |
| avail ring at the descriptor table's address | `src/mmio.rs:439`, same |
| ring address using an ungranted grant ref | `src/mmio.rs:313` `from_range(..).unwrap()`: `Mmap(EINVAL)` |
| `QUEUE_NUM=0x01000400`, valid ring addresses | `src/mmio.rs:313`, same |

### Expected behavior
The daemon rejects the write or fails the device, and the guest still gets answers.

### Actual behavior
Thread `guest <domid>` unwinds, and the process keeps running. That write and all later MMIO from the guest get no response, so on Xen its vCPU would stay blocked (inferred). In the `:439` cases the panic also poisons `gdev`, so `remove_device` panics at `src/device.rs:202` and the guest stays in the frontend's list.

### Additional information
Causes: `init_vq()` doesn't check `vq.ready`, `destroy_vq()` clears `queues` but not `regions`, and `QUEUE_NUM` is never checked against `size_max` (0x01000400 needs 65540 grant pages, gntdev allows 65536). A possible fix is to close those three gaps and return errors instead of unwrapping in `map_region()` and `mem()`. a589dfb and 9420384 already fixed similar cases. Ring addresses without bit 63 also overflow a subtraction at `src/mmio.rs:382`, in debug builds only.

Tested only in a harness (the real crate under `cargo test`, with `/dev/xen/*`, xenstored and the backend faked), not on Xen. The kernel patches the daemon needs aren't public. Tests, shim and logs: <EVIDENCE_URL>

Written with AI assistance.
