# EXP-U35 trust map: VirtIO-GPU device server and what stands behind it

Sources: the code at the heads below, the Qubes OS Summit 2026 talk "VirtIO-GPU is coming to Qubes OS" (transcript in `talk/talk-transcript.txt`, made with whisper.cpp from the public media.ccc.de recording; lane copy only, not for publishing), and the README of each repository. Nothing here is shipped in Qubes OS R4.3. On 14 Dec 2026 no package named `qubes-virtgpu-host`, `qubes-vhost-frontend`, `virglrenderer` or `rutabaga` was in the Qubes R4.3 `current`, `current-testing` or `rdevel` repositories (dom0 or VM), and dom0 of the nested lab (`qubes-core-dom0 4.3.53`) has none of them installed.

| Repository | Branch | Head reviewed |
|---|---|---|
| QubesOS/qubes-virtgpu-host | main | b81683f9b12d2e6aa3713da060af6aea92660d7b |
| QubesOS/qubes-vhost-frontend | xenbus | 890f0694ddeff74a9ddf6790456b0d779dcddaee |
| QubesOS/vhost | xen-frontend | 479090d4e28572a6b3c365c2838dc27edd793807 |
| QubesOS/rust-vmm-xen | virtio-pvh | 96695ad21678039c0e39757989076f27675ededd |
| QubesOS/rust-vmm | os-handle | f811a5d05cef9c483b822960f82fd4dee334ad01 |
| crates.io rutabaga_gfx (pinned by the server's Cargo.lock) | 0.1.85 | upstream magma-gpu/rutabaga_gfx main 5b1daf8 also checked |
| virglrenderer (the server's build needs >= 1.3.0) | tag 1.3.0 | ca50e008; upstream main 9dd17211 also checked |

Heads were recorded with `git ls-remote` at 06:38 and 09:49 UTC on 14 Dec 2026 (`evidence/heads-ls-remote*.txt`); they did not move.

## Processes

```
 untrusted qube (PVH)                     dom0 or GUI domain
 +---------------------------+            +------------------------------------------------+
 | app -> Mesa (native ctx)  |            | qubes-vhost-frontend  (one process, all guests) |
 | app -> wl-cross-domain-   |  MMIO trap | privcmd, evtchn, gntdev, xenstore; ioreq server |
 |        proxy (Wayland)    | ---------> | maps queues + guest RAM through gntdev         |
 | virtio-gpu.ko (+patches)  |  grants    |        | vhost-user over /tmp/owo/gpu.sock      |
 +---------------------------+            |        v                                        |
                                          | qubes-virtgpu-host  (one process per device)    |
                                          | gntdev (via the memory table), Wayland socket,  |
                                          | DRM render node (only with --capset drm)        |
                                          |   rutabaga_gfx 0.1.85 (cross-domain, in Rust)   |
                                          |   virglrenderer >= 1.3.0 (C, DRM native ctx)    |
                                          |        |                    |                   |
                                          |        v                    v                   |
                                          | host Wayland compositor   host GPU kernel driver|
                                          +------------------------------------------------+
```

- **qubes-vhost-frontend** is the only component with privileged Xen access (talk: "the only component that has the ability to issue somewhat privileged Xen commands"). It needs `/dev/xen/privcmd`, so in practice it runs as root in dom0 or in a GUI domain with those rights. It creates an ioreq server per guest, answers the guest's virtio-mmio register accesses, maps the virtqueues in advance and the rest of guest RAM lazily through gntdev (`src/mmio.rs` `map_grant_queue_regions`, `map_grant_remaining_regions`), and sends the memory table and vring fds to the device server over a Unix socket named after the device type (`/tmp/owo/<name>.sock`, `src/device.rs:94`). One process serves every guest; guests share its `XenFrontend.guests` mutex (N3 covered the cross-guest stalls this allows).
- **qubes-virtgpu-host** handles every guest-controlled byte of the GPU protocol. The talk says it will only hold the grant device, the Wayland socket and the GPU render node. The code has no privilege drop, no seccomp filter and no namespace setup; the README says "Sandboxing will also be added before it is used in Qubes". It serves one vhost-user connection, keeps its `Renderer` in a thread-local, and runs one vring worker thread plus one rutabaga worker thread per cross-domain context with a channel.
- **Host Wayland compositor**: receives the guest's Wayland byte stream and file descriptors unchanged. Neither the server nor rutabaga filters Wayland messages or interfaces. Which protocols guests may use is still open upstream (QubesOS/qubes-issues#8990).
- **Host GPU kernel driver**: reachable only with `--capset drm` and a supported GPU (amdgpu, i915, msm, asahi, panfrost, panthor in virglrenderer). The default capset is cross-domain only (`lib.rs` `GpuConfigBuilder::build`), in which case virglrenderer is not initialised at all (`rutabaga_core.rs` `RutabagaBuilder::build`: default component becomes `CrossDomain`).

## The published heads do not run together yet

The server needs the vhost-user backend-request channel: `device.rs` `extract_backend_and_vring` returns "backend comm channel missing" when no backend fd was set, and the first queue event then fails. The frontend at 890f069 never offers `VhostUserProtocolFeatures::BACKEND_REQ` (`src/mmio.rs:263-266` passes `XEN_MMAP`, `vhost_user_frontend.rs:236-239` adds `MQ`, `CONFIG`, `REPLY_ACK`), so `SET_BACKEND_REQ_FD` is never sent. The frontend also has no handler for `SHMEM_MAP`/`SHMEM_UNMAP`, so host-visible blobs cannot be mapped into a Xen guest. The demo in the talk therefore ran code that is not on these branches. Findings below are stated against the published code, with the harness supplying the missing pieces.

## Memory shared across the boundary

| Memory | Who maps it | Lifetime |
|---|---|---|
| Virtqueues (desc, avail, used) | frontend maps through gntdev in advance when the guest sets `QUEUE_READY` | until queue reset |
| Rest of guest RAM | frontend registers one `GRANT \| NO_ADVANCE_MAP` region; the server's vm-memory maps a page range on each access through `PtrGuard` and unmaps it when the guard drops | per access |
| Cross-domain ring blobs (guest blobs) | the server converts the guest's scatter list to raw pointers (`renderer.rs` `sglist_to_rutabaga_iovecs`) and rutabaga keeps them for the life of the context | until context destroy; on Xen the page is already unmapped (finding-01) |
| Image buffers (`GET_IMAGE_REQUIREMENTS` + `CREATE_BLOB`) | rutabaga's system gralloc creates a memfd sized from guest width, height and format (u32-checked) | until unref |
| Compositor fds (keymaps, dmabufs, pipes) | forwarded to the guest as cross-domain items; size taken from the guest's `CREATE_BLOB` request | until unref |
| Host-visible shm region 1 (8 GiB) | `RESOURCE_MAP_BLOB` asks the frontend through `SHMEM_MAP`; not implemented by the Xen frontend | n/a on Xen |
| DRM native-context shmem (`blob_id` 0) | virglrenderer memfd mapped by the server and by the guest (`MAP_SHARED`); response buffers are written into it | until context destroy |
| Guest-handle blobs (`VIRTIO_GPU_BLOB_FLAG_CREATE_GUEST_HANDLE`) | intended to use rust-vmm `get_os_handle` (gntdev dmabuf export with a release eventfd); the server's code path is `todo!()` | not wired in the published server |

## Host kernel calls a guest command can reach

| Guest command | Host calls in the device server |
|---|---|
| any queue access | `IOCTL_GNTDEV_MAP_GRANT_REF`, `mmap`, `munmap`, `IOCTL_GNTDEV_UNMAP_GRANT_REF` (per access, in vm-memory) |
| `CTX_CREATE` (cross-domain) + `SUBMIT_3D` `INIT` with a channel | `socket`/`connect` to `$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY`, `eventfd`, `epoll_*`, thread creation |
| `SUBMIT_3D` `SEND` | `sendmsg` with `SCM_RIGHTS` (up to 28 fds), `pipe2` for read pipes |
| `SUBMIT_3D` `WRITE` | `write` to a pipe or eventfd that came from the compositor |
| `SUBMIT_3D` `GET_IMAGE_REQUIREMENTS` + `RESOURCE_CREATE_BLOB` | `memfd_create`, `ftruncate` |
| `RESOURCE_MAP_BLOB` | vhost-user `SHMEM_MAP` request to the frontend (frontend has no handler) |
| DRM native context (`--capset drm`): `SUBMIT_3D` ccmds | libdrm_amdgpu / i915 ioctls: CS submit, GEM create, VA map, context create, INFO queries, pstate, VMID reserve, syncobj import/export |
| DRM native context: `RESOURCE_CREATE_BLOB` `blob_id` 0 | `memfd_create`, `fcntl(F_ADD_SEALS)`, `mmap(MAP_SHARED)` shared with the guest |

## Who is trusted by whom

- The device server trusts the frontend completely (memory table, vring addresses, backend fd). The frontend is the privileged broker; a compromised frontend is outside this lane.
- The device server does not trust the guest. Everything in the virtqueues, every cross-domain command and every DRM ccmd is guest data.
- rutabaga trusts the raw pointers the server gives it for guest blobs. On Xen those pointers are only valid while a `PtrGuard` lives; the server drops the guard at once (finding-01).
- The compositor trusts what the device server forwards as if it came from a local Wayland client. There is no per-qube identity on the socket in the published code.
