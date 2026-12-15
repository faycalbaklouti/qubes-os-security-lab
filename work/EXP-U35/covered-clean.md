# EXP-U35 covered-clean: candidates checked and why they are not findings

Each line names the candidate, where it is, and what blocks it (or why it is not filed). Heads as in trust-map.md. "Self-only" means the guest can only break its own device server process: qubes-virtgpu-host serves one vhost-user connection, so one process per device and guest.

## Already covered by ledger e4 (re-found by fuzzing, the e4 patch stops each one)

| Candidate | Where (b81683f) | Evidence |
|---|---|---|
| 64 GiB / 32 GiB allocations from guest counts in `ATTACH_BACKING`, `SUBMIT_3D` (size, `num_in_fences`), `CREATE_BLOB` | protocol.rs:829, 874-876, 903 | target 1 stage A: 1,277 of 1,640 artifacts (A1) and 769 of 1,080 (A2) were these ASan out-of-memory reports (protocol.rs:903, :876, :829); reproducer `fuzzing/reproducers/t1-create-blob-64g-alloc.bin` aborts stock, runs clean on e4 |
| `todo!("GUEST_HANDLE unimplemented")` | renderer.rs:342 | 325 (A1) and 225 (A2) artifacts; `t1-guest-handle-todo.bin` panics stock, clean on e4 |
| `unwrap()` on a missing shmem offset in `RESOURCE_UNMAP_BLOB` | renderer.rs:434 | 8 (A1) and 2 (A2) artifacts; `t1-unmap-unwrap-none.bin` stalls stock, clean on e4 |
| `OkResourcePlaneInfo` reply without its body, `OkEdid` slice panic, `OkCapset` short write, shmem mapping leak on double map / unref, `get_config` overflow | protocol.rs, renderer.rs | read; e4 patch hunks cover them; stage B ran 2+ h on the e4 tree without new artifacts |

## Guarded in the server (qubes-virtgpu-host b81683f)

| Candidate | Guard |
|---|---|
| unknown command type | `GpuCommand::decode` returns `InvalidType` (protocol.rs:932) |
| context debug name length | `min(64, nlen)` (protocol.rs:447) |
| display info longer than the scanout array | checked against `VIRTIO_GPU_MAX_SCANOUTS` (protocol.rs:1046) |
| fences that never complete (`CREATE_FENCE` on the channel ring before a channel exists) keep their descriptor | self-only and bounded: each held fence keeps one virtqueue descriptor head, so at most the queue size (1024) are held |
| reply encoding error ends the worker (`?` at device.rs:396) | self-only availability |
| `disable_notification().unwrap()` / `enable_notification().unwrap()` (device.rs:477-479) | fail only on a broken memory map, which the trusted frontend provides |
| `RESOURCE_MAP_BLOB` uses the guest's blob size, not the fd's size | not reachable on Xen: the frontend has no `SHMEM_MAP` handler; on KVM the VMM maps it (crosvm, out of scope) |
| legacy 2D/3D commands into virglrenderer's GL renderer (vrend) when only DRM is initialised: in 1.3.0, `virgl_renderer_resource_create_internal()` lets a resource through when `drm_initialized` is set even without vrend (virglrenderer.c:91) and then calls `vrend_renderer_resource_create()`, which can call GL without a GL context; main replaced this with a no-op context (cf377e8b, Nov 2026) | not reachable through this server: `RESOURCE_CREATE_2D`, `RESOURCE_CREATE_3D`, `TRANSFER_TO_HOST_2D/3D`, `TRANSFER_FROM_HOST_3D`, `SET_SCANOUT` and `RESOURCE_FLUSH` return `ErrUnspec` before rutabaga (device.rs:209-264); `force_ctx_0()`, which runs before every command, checks `vrend_initialized` (virglrenderer.c 1.3.0:459). A `CTX_CREATE` with `context_init` 0 goes to rutabaga's default component (virglrenderer when drm is enabled), becomes a VIRGL2 context and gets `EINVAL` without vrend (virglrenderer.c 1.3.0:237). Relevant to anyone who adds those commands later |
| legacy virgl (GL) and Venus contexts reachable through a capset fallback | the server only offers `CROSS_DOMAIN` and `DRM` (lib.rs:38-41), default `CROSS_DOMAIN` only (lib.rs:102); rutabaga enables virgl/venus in virglrenderer only for those capsets (rutabaga_core.rs:1480-1482); with the default, virglrenderer is not initialised at all. This matches QubesOS/qubes-issues#8969 |

## rutabaga_gfx 0.1.85 cross-domain: checked, guarded or self-only

| Candidate | Guard or reason |
|---|---|
| image size arithmetic from guest width/height/format | `checked_arithmetic!` on u32 (formats.rs:231-252); unknown formats rejected |
| `SEND` with more than 28 identifiers | rejected (`CROSS_DOMAIN_MAX_IDENTIFIERS`, context.rs:271) |
| `SEND` of a blob the context does not own | looked up in the context's own resources (context.rs:285-288) |
| `SEND` with a read pipe whose guessed id is wrong adds the pipe to the item table before returning an error (context.rs:320-332) | self-only: each failed `SEND` keeps one pipe fd in the guest's own server; noted for the upstream series, not filed |
| `WRITE` to a compositor pipe blocks while the compositor does not read | self-only stall of the guest's own vring worker |
| atomic memory sentinels | need a virtiofs lookup; the server never configures one, so `create_watcher` fails (atomic_memory_sentinel_manager.rs:144) |
| requirements table and `CREATE_BLOB` memfds have no count limit | memfds are sparse until mapped, and on Xen host blobs cannot be mapped (no `SHMEM_MAP`); the unbounded table is noted as remaining hardening in finding-02 |
| compositor fds forwarded to the guest (keymaps, dmabufs, pipes) | the compositor is trusted; which Wayland protocols to expose is an open design item (QubesOS/qubes-issues#8990), not a bug |

## qubes-vhost-frontend 890f069 (N3 and N3v already reported its three availability bugs)

| Candidate | Guard or reason |
|---|---|
| `QUEUE_SEL` out of range | rejected (mmio.rs:218) |
| feature select > 1 | rejected (mmio.rs:185, 229, 235) |
| config read/write length | capped at 8 (mmio.rs:151, 164) |
| `nr_pages - 4` underflow in `get_dom_size` (mmio.rs:53) | the guest would have to be below 4 pages when the device is added; not reachable in practice (release builds wrap, the following map fails) |
| a non-numeric xenstore path ends the main loop via `?` (xs.rs:130-131) | `backend/virtio-mmio` is written by the dom0 toolstack, not by guests |
| no `BACKEND_REQ` / `SHMEM_MAP` support | functional gap of unreleased code (trust-map.md), not a security issue |

## vhost xen-frontend, rust-vmm-xen virtio-pvh, rust-vmm os-handle

| Candidate | Reason |
|---|---|
| vhost `xen-frontend` delta (6 commits) | read; agrees with N3: no guest-reachable defect; no longer used by qubes-vhost-frontend |
| rust-vmm-xen `IOCTL_EVTCHN_EVENTFD` wrapper | used only by the frontend with ports it bound itself |
| rust-vmm `get_os_handle` checks only the first iovec's region; non-Xen build fails on `RawFd` | already reported by sub-a1 and sub-v10 (kernel gntdev validates every grant against the domain; no route to another domain). Not repeated |
| the guest revokes a grant, or dies, while the device server has the page mapped | source reading, not run: the guest's Linux refuses to end foreign access while Xen marks the grant as being read or written (`gnttab_end_foreign_access_ref_v1`, linux-6.18 drivers/xen/grant-table.c:428-439) and defers the free (`gnttab_end_foreign_access`, :603-610); Xen holds a reference on the granted page for each mapping (`map_grant_ref`, xen 4.19.6 common/grant_table.c:1001-1215), so a dying guest's pages stay valid until the server unmaps them. Between accesses the stock server holds no mapping, so a revoked grant makes the next lazy map fail, and vm-memory 0.18.0 then panics at `xen.rs:1012` (`mmap_slice(...).unwrap()`) in the guest's own server thread; a guest gets the same by putting any address it never granted into a descriptor. Self-only availability (one server process per device), and the panic on a failed lazy map was already noted by sub-v10 (REPORT.md section 2, item 3), so it is not repeated. The lifetime bug is the server unmapping too early (finding-01), not the guest revoking |
| rust-vmm udmabuf `map_offset + len` | `len` comes from the server, page-aligned, and the region bound check follows; not reached on Xen (udmabuf is the non-Xen path) |
| vm-memory lazy grant pointer, slice and array defects | already ours: QubesOS/rust-vmm#1 (draft), rust-vmm/rust-vmm#221, advisory 62 |

## virglrenderer main 9dd17211 DRM native context (target 2, ASan+UBSan)

| Candidate | Guard |
|---|---|
| response offset / size (`rsp_off`, shmem bounds) | `drm_check_shm_bounds` before allocation and again before the copy (drm_context.c:64, 142, 354) |
| shmem blob smaller than the backend's shmem struct; guest-written `munmap` length; stale response after a failed handler | fixed on main (8cb58e47, 9368c896, 1b4259cc); fuzzed clean |
| `QUERY_INFO` size | `MAX_SIZE` 1 MiB (amdgpu_renderer.c:463-476) |
| `CS_SUBMIT` chunk count, descriptor bounds, chunk sizes and alignment | `num_chunks <= 128` (:841), `validate_chunk_inputs` (:803, :903, :945) |
| `SET_METADATA` size | checked against the destination and the request length (:660-670) |
| `submit_fence` ring index | `ring_idx > timeline_count` rejected on main (375e6cb9) |
| `amdgpu_ccmd_cs_submit` with an unknown `ctx_id` passes NULL `actx` to `amdgpu_cs_submit_raw2` (reads `context+0x30`, `amdgpu_renderer.c:862`) | duplicate of open upstream MR `https://gitlab.freedesktop.org/virgl/virglrenderer/-/merge_requests/1651` (commit `a02efff3` by Demi Marie Obenour); found independently by Target 2 on main (`t2-main-amdgpu-null-actx.bin`), dropped from our patches and reports |
| i915 extension chains, parameter sizes, misaligned structs, `EXECBUFFER2_V3` ring id | checked on main (32a0a469, 5b983a6c, 0ff9f4c0, 81677448, ce936216, ac0af3ad `ring_idx <= 0 || >= ARRAY_SIZE`) |

Target-2 time on main with the finding-05 guards: see SUMMARY.md (amdgpu and i915, no artifacts).

## Not covered (needs hardware or code this lane does not have)

- A real AMD or Intel GPU: the ioctls reach the host kernel GPU driver, which is the deepest part of this surface. Not simulated.
- msm, asahi, panfrost and panthor backends: compiled into the fuzzed library but not selected by any run (ARM GPUs, not used by Qubes on x86).
- The published frontend and server together: they cannot run together yet (no backend-request channel). The live part ran the server's real `Renderer` against real Xen grants instead.
- A real Wayland compositor and wl-cross-domain-proxy in a guest.
- Guest-handle blobs and gntdev dmabuf export: the server path is `todo!()`; the kernel patches named in the talk are not public on a Qubes branch.
