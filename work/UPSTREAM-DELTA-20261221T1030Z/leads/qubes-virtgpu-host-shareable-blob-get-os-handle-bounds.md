# Lead: shareable guest blob path exposes unvalidated get_os_handle bounds, allocation expansion, and fork panics

## Status and classification

- Source commits: `6c57249695262b920f2167705f59b14fa56bdb81` ("Update rust-vmm and rutabaga to current forks") and `658e9b673a7f7b56d149aa2d8519da4ccf764181` ("Create handles for shareable guest resources"), interacting with `0f904497fdce4b2e72bbee123b5ece2e85afc56d` ("Guard dynamic allocation sizes from untrusted data") on `QubesOS/qubes-virtgpu-host` `origin/main` head `5b5ebc7c07408900e8b3adea81eb03d148dcbf6e`.
- Classification: possible issue (host-process OOM/allocation blowup bypassing `0f904497fdce`, `u64` arithmetic overflow panic in debug / wrap in release, `EMFILE` unwrap panic in `rutabaga_gfx`, and `resource.size` vs dmabuf size mismatch on KVM; unreleased technical-preview code).
- Evidence tier: source reading of `qubes-virtgpu-host` (`5b5ebc7c0740`), `QubesOS/rust-vmm@os-handle` (`119e328d1d`), and `valpackett/rutabaga_gfx@val/xwzmyyozpytx` (`ec9b7409aa`), plus `cargo test --features xen` and `cargo check --all-targets`. Live/harness reproduction is left for the verification lane.

## Threat-model placement

- Attacker: an untrusted guest qube assigned the VirtIO-GPU device.
- Attacker-controlled input: `VIRTIO_GPU_CMD_RESOURCE_CREATE_BLOB` (`blob_mem = VIRTIO_GPU_BLOB_MEM_GUEST`, `blob_flags` with `VIRTIO_GPU_BLOB_FLAG_USE_SHAREABLE`, `nr_entries`, per-entry `addr` and `length`, and blob `size`), `VIRTIO_GPU_CMD_SUBMIT_3D` (`size` with repeated virtio descriptors), and `VIRTIO_GPU_CMD_RESOURCE_CREATE_BLOB` with `blob_id = 0, blob_mem = HOST3D` on a cross-domain context.
- Boundary crossed: guest qube -> host `qubes-virtgpu-host` device server process (dom0 or GUI domain, currently unsandboxed).
- Precondition: Xen technical-preview build (`--features xen`) using `QubesOS/rust-vmm@119e328d` and `valpackett/rutabaga_gfx@ec9b7409`. Not shipped in Qubes OS 4.3 today.
- Impact under Qubes OS threat model:
  - Availability / resource exhaustion and host server panics (DoS is not a Qubes security vulnerability on its own unless it crosses into another qube's confidentiality or integrity, though multi-GiB allocations in an uncapped dom0 or GuiVM daemon can destabilize the host domain).
  - Note on Xen grant isolation: `MmapXenGrant::export_dma_buf()` (`vm-memory/src/mmap/xen.rs:1004-1018`) passes `self.domid` (trusted, from `qubes-vhost-frontend`) to `IOCTL_GNTDEV_DMABUF_EXP_FROM_REFS`, so wrapped or out-of-region `page_addrs` only reference grant numbers inside the attacking guest's own grant table and do not cross into another domain's grants.
  - On KVM (currently broken at compile time by `dmabuf.into_buf()` at `renderer.rs:413`), the guest-chosen `resource.size` mismatch would flow into `backend.shmem_map()` / `shmem_unmap()` (`renderer.rs:498, 539`).

## Code references

1. Unvalidated `iovecs` and unbounded `len / 4096` expansion in `get_os_handle`:
   - `qubes-virtgpu-host` `vhost-device-gpu/src/protocol.rs:910-935`: allows up to `entry_count = 262144` entries, each with arbitrary `u64` `addr` and `u32` `length` (up to `0xffff_ffff`).
   - `qubes-virtgpu-host` `vhost-device-gpu/src/renderer.rs:403-413`: for `blob_mem == VIRTIO_GPU_BLOB_MEM_GUEST && blob_flags & VIRTIO_GPU_BLOB_FLAG_USE_SHAREABLE != 0` (without checking `acked_features`), calls `mem.get_os_handle(&vecs)`.
   - `QubesOS/rust-vmm` (`119e328d1d`) `vm-memory/src/mmap/mod.rs:219-241`:
     - Calls `self.to_region_addr(addr)` only on `iovecs[0].0`. Entries `iovecs[1..]` and `base + len` are never checked against region bounds or page alignment (explicit `TODO` at line 232).
     - Loops `for i in 0..(len / 4096) { page_addrs.push(base.0 + i as u64 * 4096); }`.
     - If `base.0` is near `u64::MAX` (possible in `iovecs[1]` or via large `len` on `iovecs[0]`), `base.0 + i as u64 * 4096` panics on arithmetic overflow in debug builds and wraps in release builds.
     - Each single `virtio_gpu_mem_entry` with `len = 0xffff_f000` pushes `1,048,575` `u64`s (`8 MiB` in `page_addrs` plus `4 MiB` in `GntDevDmabufExpFromRefs::new` at `vm-memory/src/mmap/xen.rs:804`). With just 256 entries (4 KiB of virtqueue descriptors), `get_os_handle()` attempts to allocate over `3 GiB`; with the `262,144` entries allowed by `0f904497fdce`, it attempts to allocate ~`2.2 TB`, bypassing `0f904497fdce`'s dynamic-allocation guard.

2. Fork panics and size handling in `valpackett/rutabaga_gfx` (`ec9b7409aa`):
   - `src/virgl_renderer.rs:976`: `let dmabuf_fd = handle.os_handle.try_clone().unwrap();` panics the server process if `dup`/`fcntl(F_DUPFD_CLOEXEC)` fails (for example on `EMFILE`, reachable because `Renderer.resources` has no upper bound on live shareable blobs).
   - `src/virgl_renderer.rs:977-995` and `src/cross_domain/context.rs:665-685`: `import_dmabuf()` sizes the imported virglrenderer blob via `lseek64(fd, 0, SEEK_END)` (ignoring `resource_create_blob.size`), while `RutabagaResource.size` and `VirtioGpuResource.size` store the unvalidated guest `size`.
   - `src/cross_domain/context.rs:618-653, 757-760`: new `(0, RUTABAGA_BLOB_MEM_HOST3D, None) => Self::create_host_shm_blob(...)` branch does not check `self.use_shareable_ring_blob`, letting a cross-domain guest allocate and `mmap` an arbitrary guest-sized host `memfd` per resource.
   - `src/cross_domain/context.rs:139, 898` and `src/cross_domain/common.rs:159`: the three `EXP-U35` cross-domain bugs (`cmd_size == 0` infinite loop + ~700 MB/s growth, empty ring `iovecs[0]` panic, double `INIT` hang) remain unfixed in `ec9b7409aa`.

3. Companion gap in `0f904497fdce` (`protocol.rs:884`):
   - `VIRTIO_GPU_CMD_SUBMIT_3D` checks `if size > reader.available_bytes()` before `vec![0; size]`. Because a guest can chain up to `QUEUE_SIZE` (1024) descriptors referencing the same guest memory range, `reader.available_bytes()` can reach `u32::MAX` (~4 GiB) even in a small guest, allowing a multi-GiB single-command host allocation.

## Verification plan for the next lane

1. Unit/harness check on `QubesOS/rust-vmm` `119e328d` (`--features xen`): call `GuestMemoryMmap::get_os_handle` with (a) `[(valid_addr, 4096), (GuestAddress(u64::MAX - 4095), 8192)]` in debug mode to confirm overflow panic; (b) `256` entries of `(valid_addr, 0xffff_f000)` under a memory cap (`RLIMIT_AS`) to confirm multi-GiB `page_addrs` expansion bypassing `0f904497fdce`.
2. Unit check on `qubes-virtgpu-host` `protocol.rs`: construct a `MockSplitQueue` descriptor chain repeating one guest region to exceed `128 MiB` and decode `VIRTIO_GPU_CMD_SUBMIT_3D` with `size = 128 MiB` to confirm `0f904497fdce` does not cap total `cmd_data` allocation.
3. Unit/harness check on `valpackett/rutabaga_gfx` `ec9b7409aa`: exhaust `RLIMIT_NOFILE` with shareable guest blobs in `--capset drm,cross-domain` mode to confirm the `try_clone().unwrap()` panic at `virgl_renderer.rs:976`.
4. Confirm default non-Xen build failure: `cargo check --all-targets` fails with `E0599` at `vhost-device-gpu/src/renderer.rs:413` (`OwnedFd` has no `into_buf()`).

## What a fix has to do (in words)

- In `vm-memory` `get_os_handle()` for Xen: validate every `(base, len)` entry against its guest memory region (bounds, non-zero page-aligned `len`, page-aligned `base`, checked addition) and enforce a strict cap on total exported pages across all entries.
- In `qubes-virtgpu-host` `protocol.rs`: enforce an explicit absolute upper bound on `CMD_SUBMIT_3D` `size` (and check `fence_count * 8 + size <= reader.available_bytes()`), and bound total pages across `CREATE_BLOB` entries as well as active resources per server.
- In `qubes-virtgpu-host` `renderer.rs`: gate `.into_buf()` behind `#[cfg(feature = "xen")]` (or convert uniformly via `Into<OwnedFd>`) and check `blob_size` against the actual exported dmabuf length.
- In `rutabaga_gfx` `virgl_renderer.rs`: return an error instead of `.unwrap()` on `try_clone()`, and gate `create_host_shm_blob()` on `use_shareable_ring_blob` plus a size cap.
