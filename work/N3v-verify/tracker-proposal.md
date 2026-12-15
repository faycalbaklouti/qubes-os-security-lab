# Proposed tracker text (for the orchestrator; not committed)

For the "not sent upstream, and why" list and the `xen-vhost-frontend` row of the completion manifest:

| Item | Status | Evidence | Upstream |
|---|---|---|---|
| `qubes-vhost-frontend` (`xenbus` `890f069`): guest virtio-mmio register writes panic the guest's I/O thread | Confirmed, robustness bug. Only the guest that sends the writes loses its device. | Harness: real crate under `cargo test` with faked `/dev/xen/*` | Not sent. Unreleased preview code that needs unpublished kernel patches; its developer is fixing this class of panic. Re-check when the preview is announced. |
| `qubes-vhost-frontend`: one guest can block device add and remove for all guests (wait under the global lock, lock-order deadlock, poisoning) | Confirmed, availability only; connected devices keep working. Two of the three ways need two virtio devices in one qube. | Harness, same | Not sent, same reason. First candidate to report once it can be reproduced on real Xen. |
| `qubes-vhost-frontend`: device event channel unbound right after setup (`5fd299a`) | Daemon side confirmed; effect on interrupts not confirmed. | Harness ioctl trace + source | Not reported. |

This replaces the earlier source-only line "`xen-vhost-frontend` 'no cross-guest impact': refuted as stated (shared mutex)". The repository was renamed to `QubesOS/qubes-vhost-frontend` and now targets x86-64 PVH, not AArch64.
