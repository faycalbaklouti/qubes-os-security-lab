# rust-vmm#1, first head: lazy Xen grant mappings crash vm-memory, shown with real grants between two domains

A process that maps guest memory lazily from Xen grants crashes in ordinary vm-memory operations. On bare-metal Qubes OS 4.3.2 on 12 December 2026, a real guest shared 16 grant pages with dom0. With stock vm-memory, three of the operations below crashed the probe in dom0 with `SIGSEGV`, and one returned a bogus address. With the first head of the PR, all of them returned an error or the right data. See [Files](#files) for the live log.

The pull request is [QubesOS/rust-vmm#1](https://github.com/QubesOS/rust-vmm/pull/1), related to [rust-vmm/rust-vmm#221](https://github.com/rust-vmm/rust-vmm/issues/221). This record tested its head `14af3454e61b36c5cc2005a609ba8d685ebde7d6`, on `os-handle` at `f811a5d05cef9c483b822960f82fd4dee334ad01`. On 16 December the PR was reworked into six fix commits and one tests-only commit, with the tree `39d6c238`. [The record of the rework](../QubesOS__rust-vmm__1__rework/README.md) tests that tree. On 18 December the PR was still a draft.

The PR is a draft because Qubes OS 4.3.2 doesn't ship a QEMU `vhost-user` frontend with Xen grant-address translation (the `0x8000_0000_0000_0000` flag), nor a production `vhost-device-*` package of rust-vmm. So a QEMU `vhost-user` guest boot couldn't be run end to end on the shipped distribution.

## Results

Each case is one operation of the dom0 probe on the live `/dev/xen/gntdev` mapping, with `GRANT | NO_ADVANCE_MAP`:

- `get_host_address(0x100)`: stock returned a bogus `Ok(0x100)`, and the PR returned `Err(HostAddressNotAvailable)`.
- an unguarded `get_atomic_ref::<u64>`: stock crashed the process (`SIGSEGV`), and the PR returned `Err(UnsupportedLazyMapping)`.
- a cross-page `VolatileArrayRef::<u64>::copy_to` at `0xff0`, 4 elements: stock crashed the process (`SIGSEGV`), and the PR succeeded (`[0x1111222233334444, ...]`).
- a 16 KiB overlapping `copy_to_volatile_slice`, shifted by 16 bytes across grant pages: stock crashed the process (`SIGSEGV`), and the PR succeeded, with `mismatches=0/16384` verified in guest RAM.
- normal use, a zero-length `get_slice(0x100, 0)` and a virtio ring round trip: passed with both, and the guest saw `ACK:VIRTIO_PING_OVER_XEN_GRANTS` with the PR.

## Environment

- Host: bare-metal Qubes OS 4.3.2 (`xen_version: 4.19.6`, `6.18.64-1.qubes.fc41.x86_64`). KSM was off in dom0, and nothing here depends on timing or memory.
- Guest domain: a real Xen PVH guest (`fedora-44-xfce`, `domid=1009`), with `/dev/xen/gntalloc` exporting the 16 contiguous grant references `1289..1304`.
- Backend: a Rust probe in dom0 that links `vm-memory` from stock `f811a5d` or from PR #1 `14af345`, against the real `/dev/xen/gntdev`.

## Files

| File | What it holds |
|---|---|
| [e2e-live-xen-grants.log](e2e-live-xen-grants.log) | the live run |
| [trace-before-stock.log](trace-before-stock.log), [trace-after-pr1.log](trace-after-pr1.log) | the stock and PR traces |
| [traces.md](traces.md), [tested-paragraph.md](tested-paragraph.md) | the traces and the test summary written for the PR description |

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
