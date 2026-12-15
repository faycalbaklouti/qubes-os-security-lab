# Files read (EXP-U35)

"Full" means every line was read against a hostile guest. "Delta" means the commits that Qubes added over the upstream base were read line by line and the rest was read where the guest path enters it. Line counts are `wc -l` at the listed commit.

## QubesOS/qubes-virtgpu-host main b81683f9b12d2e6aa3713da060af6aea92660d7b (full)

| File | Lines |
|---|---|
| vhost-device-gpu/src/protocol.rs | 1445 |
| vhost-device-gpu/src/device.rs | 668 |
| vhost-device-gpu/src/renderer.rs | 446 |
| vhost-device-gpu/src/lib.rs | 170 |
| vhost-device-gpu/src/main.rs | 96 |
| vhost-device-gpu/src/gpu_types.rs | 31 |
| vhost-device-gpu/Cargo.toml, Cargo.lock, README.md | 39, 902, 35 |

The brief's figure of 4,122 lines counted the whole repository; the six Rust sources total 2,856 lines.

## QubesOS/qubes-vhost-frontend xenbus 890f0694ddeff74a9ddf6790456b0d779dcddaee (full)

| File | Lines |
|---|---|
| src/mmio.rs | 475 |
| src/vhost_user_frontend.rs | 515 |
| src/guest.rs | 234 |
| src/device.rs | 210 |
| src/xs.rs | 142 |
| src/main.rs | 121 |
| src/xdm.rs | 113 |
| src/frontend.rs | 106 |
| src/xec.rs | 85 |
| src/xfm.rs | 78 |
| src/epoll.rs | 74 |
| src/interrupt.rs | 34 |
| Cargo.toml | 28 |

Same head that N3 and N3v reviewed; their findings (premature `XenEventChannel` drop, MMIO panics, shared-mutex stalls) were not repeated. This lane added the backend-request and shmem-map gap (trust-map.md) and the grant-mapping layout that finding-01 depends on.

## QubesOS/vhost xen-frontend 479090d4e28572a6b3c365c2838dc27edd793807 (delta 4c3ab320..479090d4, 9 files, +133 -1287)

vhost-user-frontend/src/{device.rs 157, generic.rs 231, lib.rs 197, epoll_helper.rs 111, thread_helper.rs 36, vhost_user/mod.rs 194, vhost_user/vu_common_ctrl.rs 262}. N3 found the same commits clean; this lane agrees. qubes-vhost-frontend no longer depends on this crate (it inlined the frontend in `src/vhost_user_frontend.rs` and uses crates.io `vhost 0.18`).

## QubesOS/rust-vmm-xen virtio-pvh 96695ad21678039c0e39757989076f27675ededd (delta over main 46cbbcdb)

`96695ad` (`IOCTL_EVTCHN_EVENTFD` wrapper, xen-ioctls/src/xec/{types.rs 96, xec.rs 125}), `b137317` (domctl interface version 0x18), `c5e352a` (xen-store nix removal, xen-store/src/xs.rs 369). Also read: xen-ioctls/src/xdm/xdm.rs (404) and xfm/xfm.rs (269) where the frontend calls them.

## QubesOS/rust-vmm os-handle f811a5d05cef9c483b822960f82fd4dee334ad01 (delta over merge base 9f7250b, 8 files, +417 -3)

`65b13f3` get_os_handle on Xen, `22ad377` udmabuf, `f811a5d` release eventfd: vm-memory/src/mmap/mod.rs (855), mmap/xen.rs (1347), udmabuf.rs (178), guest_memory.rs. Also vm-memory/src/volatile_memory.rs (2342) for `PtrGuard`. sub-a1 and sub-v10 already reviewed these commits (`get_os_handle` checks only the first iovec's region; non-Xen build fails on `RawFd`); this lane did not repeat those notes.

## Dependencies the server links (crates.io, versions from the server's Cargo.lock)

| File | Lines |
|---|---|
| rutabaga_gfx 0.1.85 src/rutabaga_core.rs | 1654 |
| rutabaga_gfx 0.1.85 src/cross_domain/context.rs | 810 |
| rutabaga_gfx 0.1.85 src/cross_domain/worker.rs | 348 |
| rutabaga_gfx 0.1.85 src/cross_domain/common.rs | 257 |
| rutabaga_gfx 0.1.85 src/cross_domain/atomic_memory_sentinel_manager.rs | 260 |
| rutabaga_gfx 0.1.85 src/cross_domain/cross_domain_protocol.rs | 241 |
| rutabaga_gfx 0.1.85 src/cross_domain/component.rs | 151 |
| rutabaga_gfx 0.1.85 src/rutabaga_gralloc/{gralloc, system_gralloc, formats}.rs | 507, 58, 358 |
| rutabaga_gfx 0.1.85 build.rs | 111 |
| rutabaga_gfx 0.1.85 src/virgl_renderer.rs (init, context create, submit, attach/detach backing, create_blob, map, transfers) | 987 (lines 160-260, 420-485, 700-987) |
| rutabaga_gfx 0.1.85 src/rutabaga_core.rs (component selection, `create_context`, `resource_create_3d`, builder capset logic) | lines 534-700, 765-782, 1165-1195, 1286-1580 |
| magma-gpu 0.1.85 util/sys/linux/{tube, descriptor, shm, memory_mapping}.rs | 193, 186, 62, 93 |
| vm-memory 0.18.0 src/mmap/xen.rs, src/volatile_memory.rs | 1199, 2285 |
| vhost-user-backend 0.23.0 src/{backend, handler, event_loop}.rs | 839, 871, 276 |

Upstream magma-gpu/rutabaga_gfx main 5b1daf8 and crates.io 0.1.90 were checked for the same lines as findings 02 to 04 (still present).

## virglrenderer (DRM native context only; GL/vrend and Venus are not enabled by the server)

| File | 1.3.0 (ca50e008) | main (9dd17211) |
|---|---|---|
| src/drm/drm_context.c | 472 | 504 |
| src/drm/drm_renderer.c | 194 | 206 |
| src/drm/drm_fence.c | 174 | 174 |
| src/drm/amdgpu/amdgpu_renderer.c | 1292 | 1306 |
| src/drm/amdgpu/amdgpu_virtio_proto.h | 275 | 275 |
| src/drm/i915/i915_ccmd.c | 673 | 748 |
| src/drm/i915/i915_renderer.c, i915_resource.c | read | 110, 161 |
| src/drm/drm_hw.h, drm_context.h, drm_util.h | read | read |
| src/virglrenderer.c (context create, resource create, transfers, force_ctx_0) | lines 78-125, 215-300, 300-350, 457-461 | lines 100-125, 154-200, 409-520 |
| src/vrend/vrend_renderer.c (`check_resource_valid`, `vrend_resource_alloc_buffer`, `vrend_renderer_resource_create`) | lines 8054-8240, 8340-8380, 8845-8900 | |
| tests/fuzzer/virgl_drm_fuzzer.c | 120 | |

The 35 commits on `src/drm/` between 1.3.0 and main were listed and the security-relevant ones read (`git log ca50e008..9dd17211 -- src/drm/`).

## Grant lifetime (source reading for the revoke and guest-death cases)

| File | Lines |
|---|---|
| Linux 6.18 (lab copy, 91a87215) drivers/xen/grant-table.c | 426-450, 495-615 |
| Xen 4.19.6 (Qubes tree) xen/common/grant_table.c | 743-945 (`_set_status`), 1001-1215 (`map_grant_ref`), 3880-3920 (`gnttab_release_mappings`) |
| vm-memory 0.18.0 src/mmap/xen.rs (`MmapXenSlice::new_with`, `Drop`, `MmapXen::mmap`) | 915-1015 |

## Other inputs

- Prior lane reports: sub-a1, sub-v10, N3 (SUMMARY, review), N3v (SUMMARY, FACTS), ledger e4 patch `qubes-virtgpu-host.patch` and its coverage rows 5 and 6.
- Summit talk transcript (whisper.cpp `ggml-small.en`, 3,460 words) from the media.ccc.de opus recording, sha256 56947f1f4d6e278c6e7497485f4741484eb6258ff092164618dc191d79463b52.
- The separate feature project's directories on the lab host were only listed and two README/RELEASE-NOTES files read; nothing there was changed or run, and its machine was not touched.
