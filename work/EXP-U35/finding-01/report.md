# finding-01: qubes-virtgpu-host (Xen build) hands rutabaga pointers to guest memory that is already unmapped

**What breaks.** With the `xen` feature, every cross-domain reply the device server writes into a guest ring goes through a pointer whose grant mapping was removed before the write. The first reply crashes the server, or, if the process has mapped something else at that address in the meantime, lands in that unrelated host memory.

| | |
|---|---|
| Component | QubesOS/qubes-virtgpu-host `main` b81683f9b12d2e6aa3713da060af6aea92660d7b, `vhost-device-gpu/src/renderer.rs:104-124` |
| Who triggers it | any qube given the VirtIO-GPU device, through ordinary use (any Wayland client: `CTX_CREATE` cross-domain, `RESOURCE_CREATE_BLOB` guest blob, `CTX_ATTACH_RESOURCE`, `SUBMIT_3D` INIT then a query) |
| Affected setup | none shipped. The code is unreleased ("This is NOT used in Qubes YET"), no package exists, and the published frontend cannot drive the server yet (trust-map.md). It affects the Xen preview as soon as it runs |
| Kind (suggested, for the priority judge) | `bug`: memory-safety bug in unreleased code. No Qubes user is affected, so no security claim is made |
| Evidence tiers | nested Qubes OS 4.3.2 lab, two real Xen domains (live); harness with a gntdev shim on the build host |
| Status | tracker-only (unreleased code; found by review, confirmed by harness and live run). Worth giving to the developer when the Xen preview is published |

## Mechanism

`sglist_to_rutabaga_iovecs()` builds each `RutabagaIovec` with

```rust
base: slice.ptr_guard_mut().as_ptr().cast::<c_void>(),   // renderer.rs:119
```

The `PtrGuardMut` is a temporary and is dropped at the end of that statement. With the `xen` feature (vm-memory 0.18.0 `volatile_memory.rs:322-354`, `mmap/xen.rs:919-957`) the guard owns an `MmapXenSlice`; dropping it calls `munmap` and `IOCTL_GNTDEV_UNMAP_GRANT_REF`. qubes-vhost-frontend registers all guest RAM outside the virtqueues as `GRANT | NO_ADVANCE_MAP` (`src/mmio.rs` `map_grant_remaining_regions`), so every guest blob takes this path. rutabaga's cross-domain context copies the iovecs on `CTX_ATTACH_RESOURCE` and writes ring replies through them (`rutabaga_gfx 0.1.85 cross_domain/common.rs:155-158` `write_to_ring`) for `GET_IMAGE_REQUIREMENTS`, `RECEIVE` and `READ`.

The values written are the reply structs: for `GET_IMAGE_REQUIREMENTS` they are derived from the guest's width, height and format (`strides[0] = 4 * width`, offsets, size, blob id).

Without `xen` (KVM, crosvm) the same code is fine, because the memory map outlives the server.

## Live result (nested Qubes OS 4.3.2, real Xen grants between two domains)

Environment: dom0 `qubes-core-dom0 4.3.53`, `xen-hypervisor 4.19.6-7.fc41`, VM kernel `6.18.66-2.qubes.fc41`, Fedora 44 template; nested in KVM with KSM on at L0. dom0 boot_id `67a87fa9-1d40-4abe-a6a0-7488be1aa60a`, mapping qube boot_id `1f7c960b-c6dd-4c25-b05e-32f06228503a`, 14 Dec 2026 10:57 UTC. Two throwaway PVH qubes, both removed by the script's exit trap (`CLEAN: no e2e-exp-u35 qubes remain`).

Qube A stands in for the guest: it grants one page to qube B with `/dev/xen/gntalloc` and reads the page back afterwards. Qube B runs the server's real `Renderer` on a `GRANT | NO_ADVANCE_MAP` region over the real `/dev/xen/gntdev`, exactly as qubes-vhost-frontend sets it up, attaches the granted page as a cross-domain query ring and sends `INIT` plus `GET_IMAGE_REQUIREMENTS(64x64 ARGB8888)`.

| Mode | Stock b81683f | With the fix |
|---|---|---|
| plain | `SIGSEGV writing through stale Xen gntdev iovec`, exit 139; granter reads `strides[0]=0 size=0` | exit 0; granter reads `strides[0]=256 size=16384` |
| reuse (an unrelated anonymous mmap is made after attach) | reply lands in the unrelated host page: `first_word=256`; granter reads `strides[0]=0 size=0` | unrelated page `first_word=0`; granter reads `strides[0]=256 size=16384` |
| unref while attached | `SIGSEGV`, exit 139 | `RESOURCE_UNREF` detaches first; the query fails cleanly (`submit_ok=false`), exit 0 |

Full log: `../evidence/live-xen-gntdev-two-domain-aws4-lab1.log`. Scripts and sources: `poc/dom0-run-two-domain.sh`, `poc/granter.c`, `poc/xen-iovec-live.rs` (+ `gntalloc_helper.c`, `build.rs`, `Cargo.toml.stock`/`.fixed`).

A first attempt with one qube granting a page to itself and mapping it back through gntdev crashed that qube's own kernel on the next `fork()` (`copy_pte_range` general protection fault, `../evidence/live-xen-gntdev-aws4-lab1.log`). The device server never maps its own grants, so this setup was dropped for the two-domain one and the cause was not investigated further.

## Harness result and third arm (build host, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636, KSM on)

`poc/xen-iovec-gntshim.rs` with `poc/gntshim.c` (an `LD_PRELOAD` stand-in for `/dev/xen/gntdev` that backs grant mappings with a file) runs the same sequence; `../evidence/third-arm-revert.log`:

| Mode | Stock | Fix | Fix reverted (`git revert`) |
|---|---|---|---|
| plain | SIGSEGV, exit 139 | `strides[0]=256 size=16384` | SIGSEGV, exit 139 |
| reuse | unrelated mapping gets `256` | unrelated mapping `0`, ring correct | unrelated mapping gets `256` |
| unref | SIGSEGV | query fails cleanly | SIGSEGV |

Stock runs from the earlier session: `../evidence/stock*.log`, `fixed-*.log`.

## Fix

`patch/0001-renderer-keep-guest-memory-mapped-while-rutabaga-use.patch` (renderer.rs only, +60 -17): return the guards together with the iovecs and keep them per resource; on `DETACH_BACKING` and `RESOURCE_UNREF`, first detach the resource from every context it was attached to (cross-domain contexts keep their own copy of the iovecs), then drop the guards. A second `ATTACH_BACKING` on the same resource is rejected. Clippy (`--all-targets`, default and `xen`) reports the same 15 pre-existing warnings before and after; the crate's 9 unit tests pass before and after.

Must keep working (checked): cross-domain query on a correctly attached ring (fixed `plain` writes the right reply); unref of a resource that is still attached does not leave rutabaga with a stale pointer (fixed `unref`); KVM builds (no `xen` feature) compile and pass the unit tests.

Not covered: the real frontend, because qubes-vhost-frontend at 890f069 does not negotiate the backend-request channel the server requires (trust-map.md); a real Wayland compositor; a real GPU.

## Duplicate check (14 Dec 2026)

Not in tracker `docs/submissions.md`, `advisories/`, `proofs/` or the judge queue (items, claimed, done, held). GitHub QubesOS/qubes-virtgpu-host has one issue (#1, README license). Ledger e4's patch does not touch `sglist_to_rutabaga_iovecs`. Our QubesOS/rust-vmm#1 fixes vm-memory's own lazy-grant pointer arithmetic, not a caller dropping the guard. The same helper exists in upstream rust-vmm/vhost-device (`vhost-device-gpu/src/backend/gfxstream.rs`, tag vhost-device-gpu-v0.2.0); it only matters there when built with the `xen` feature over lazily mapped grants, which was not checked.
