# finding-07: virglrenderer amdgpu native context: `amdgpu_renderer_get_blob()` never checks `blob_size`, letting a guest unmap or over-map adjacent host memory (unfixed on main)

**What breaks.** On upstream virglrenderer main (9dd17211, 14 Dec 2026) and in 1.3.0, `amdgpu_renderer_get_blob()` ignores the guest's `RESOURCE_CREATE_BLOB` size for GEM buffers. A guest can allocate a 4 KiB GEM BO and register it as a 64 KiB (or larger) non-shareable blob. `virgl_renderer_resource_map()` then maps only 4 KiB while reporting the larger size back to the VMM, and `virgl_renderer_resource_unmap()` calls `munmap()` for the larger guest-chosen length, unmapping adjacent host-process memory.

| | |
|---|---|
| Component | virglrenderer `src/drm/amdgpu/amdgpu_renderer.c:370-461` (`amdgpu_renderer_get_blob`) and `src/virglrenderer.c:1484-1486, 1586` (`virgl_renderer_resource_map`, `virgl_renderer_resource_unmap`) |
| Who triggers it | a guest given an amdgpu DRM native context |
| Effect | host-process memory safety in VMMs that map blobs through `virgl_renderer_resource_map()` / `virgl_renderer_resource_unmap()` (QEMU `virtio-gpu-virgl`, crosvm without render-server dmabuf export, libkrun): `munmap()` unmaps arbitrary contiguous host virtual memory right after the 4 KiB mapping, causing use-after-unmap crashes (shown on `drm_timeline`'s worker thread) or use-after-free if another `mmap()` reuses the range (same bug class as Demi Marie Obenour's `9368c896`); and `*out_size` tells the VMM that `[out_map, out_map + blob_size)` belongs to the blob. In Qubes `qubes-virtgpu-host`, `resource_map_blob()` exports a dmabuf fd and passes `len: resource.size` over vhost-user `SHMEM_MAP` instead of calling `virgl_renderer_resource_map()`, and `qubes-vhost-frontend` has no `SHMEM_MAP` handler yet |
| Affected setup | none shipped in Qubes (unreleased code, opt-in `--capset drm` on AMD). Upstream virglrenderer amdgpu native-context users are affected on `main` (`9dd17211`) and `1.3.0` |
| Kind (suggested) | `bug` for Qubes (unreleased, opt-in); upstream virglrenderer security/memory-safety fix (`sec` under upstream virglrenderer's guest-to-VMM threat model, same class as `9368c896`) |
| Evidence tier | harness: real virglrenderer static library built with ASan+UBSan, libdrm/libdrm_amdgpu mocked at the ioctl boundary (no AMD GPU in this lane); strace of the real `mmap`/`munmap` syscalls |

## Mechanism

Every other DRM native-context backend in virglrenderer validates `blob_size` against the GEM object's size before exporting it: `msm_renderer.c:473` and `asahi_renderer.c:305` check `ALIGN_POT(obj->base.size, getpagesize()) != blob_size`; `i915_resource.c:132`, `panfrost_resource.c:158` and `panthor_resource.c:155` check `dobj->size != blob_size`. When commit `3f8af0ac` ("drm/amdgpu: check for invalid blob size", Jun 2024) ported `msm_renderer`'s commit `bb8b2532` to amdgpu, it ported only the `blob_id == 0` shmem check and missed the GEM BO check.

When the guest omits `VIRGL_RENDERER_BLOB_FLAG_USE_SHAREABLE`:

1. `AMDGPU_CCMD_GEM_NEW` creates an `amdgpu_object` with `obj->base.size = 4096`.
2. `VIRTIO_GPU_CMD_RESOURCE_CREATE_BLOB` passes `blob_id = 10` and `size = 65536`. `amdgpu_renderer_get_blob()` accepts it with `blob->type = VIRGL_RESOURCE_OPAQUE_HANDLE`, and `virgl_renderer_resource_create_blob()` stores `res->map_size = 65536` (`virglrenderer.c:1435`).
3. `virgl_renderer_resource_map()` calls `amdgpu_renderer_resource_map()`, which calls `mmap(NULL, obj->base.size /* 4096 */, ...)` (`amdgpu_renderer.c:351`), yet sets `*out_size = res->map_size` (`65536`, `virglrenderer.c:1485`).
4. `virgl_renderer_resource_unmap()` calls `munmap(res->mapped, res->map_size)` (`virglrenderer.c:1586`) — unmapping 65,536 bytes from a 4,096-byte mapping, removing 61,440 bytes of whatever host mappings sit immediately above it.

## Result (build host, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636, KSM on)

Found by Target 2 campaign `C1-mainfix-amdgpu` after ~100 min (3.8M executions): input `crash-fb598c7d` (157 B) created a `0x1000`-byte GEM BO, registered it as a `0x3d50`-byte blob, mapped and unmapped it, unmapping `drm_timeline`'s live worker thread descriptor so `drm_timeline_fini` (`drm_fence.c:125`) crashed in `pthread_join`. Also reproduced with `poc/poc_blob_size_unmap.c` using only public `virglrenderer.h` calls (`../evidence/f05-f07-three-arms.log`):

| Test | 1.3.0 (ca50e008) | main (9dd17211) | main + fix (34984df1) | main + fix reverted (e107059c) |
|---|---|---|---|---|
| `poc_blob_size_unmap mismatch` (`bo=4096, blob=65536`) | `munmap(..., 65536)` unmaps adjacent memory, ASan SEGV | `mmap(..., 4096)` then `munmap(..., 65536)`, ASan SEGV | `create_blob=-22` (`-EINVAL`), exit 0 | unmaps adjacent memory, crashes |
| `poc/t2-main-amdgpu-blob-size-unmap.bin` (157 B) | | ASan SEGV in `drm_timeline_fini` (`drm_fence.c:125`) | runs clean (3 ms) | ASan SEGV in `drm_timeline_fini` |
| control: `bo=4096, blob=4096` | `create_blob=0 out_size=4096 adj_after=1` | same | same | same |
| control: `bo=256, blob=4096` (non-page-aligned BO) | `create_blob=0 out_size=4096 adj_after=1` | same | same | same |

`strace` on unmodified `main` (`poc_main mismatch`):

```
mmap(NULL, 4096, PROT_READ|PROT_WRITE, MAP_SHARED, 6, 0) = 0x70499ef2b000
mmap(NULL, 4096, PROT_READ|PROT_WRITE, MAP_SHARED, 7, 0) = 0x70499ef2a000
munmap(0x70499ef2a000, 65536)           = 0
```

## Fix

`patch/0001-drm-amdgpu-validate-blob_size-against-the-GEM-object.patch` (+8 lines): in `amdgpu_renderer_get_blob()`, round `obj->base.size` up to `(uint64_t)getpagesize()` with `ALIGN_POT`, reject overflow (`aligned_size < obj->base.size`) or mismatch (`aligned_size != blob_size`) with `-EINVAL`, and free the already-popped `amdgpu_object` via `amdgpu_renderer_free_object(dctx, &obj->base)` so invalid requests do not leak GPU BOs. Applies cleanly (`git apply --check`) to `main` (`9dd17211`) and `1.3.0` (`ca50e008`).

Must keep working (checked): exact page-sized GEM BO (`4096 -> 4096`), non-page-aligned GEM BO rounded up to a page by the guest kernel (`256 -> 4096`), and all `C1` fuzzer artifacts replay clean in 3-4 ms on the fixed build with 512 MiB sparse mock memfds.

Not covered: a real AMD GPU and real `libdrm_amdgpu` ioctls, and a live VMM BAR mapping (`KVM_SET_USER_MEMORY_REGION`).

## Duplicate check (14 Dec 2026)

All 40 open merge requests on GitLab `virgl/virglrenderer` (including `!1651`, `!1645`, `!1656`, `!1744`, `!1708`, `!1711`) and GitLab issues/MRs mentioning `amdgpu`, `blob_size`, `ALIGN_POT`, `Invalid blob size`, `virgl_renderer_resource_unmap`, and `amdgpu_renderer_get_blob` were inspected by diff and title: no match. Not in tracker `docs/submissions.md`, `advisories/`, `proofs/` or the judge queue.

## Recommendation

Strong candidate for an upstream merge request at `gitlab.freedesktop.org/virgl/virglrenderer` (and worth mentioning to the Qubes developer alongside finding-06 since the Qubes preview targets AMD native contexts). The judge decides the submission channel (this lane holds no GitLab account).
