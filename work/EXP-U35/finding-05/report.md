# finding-05: virglrenderer amdgpu native context: NULL dereference when a GEM blob is created before shmem (unfixed on main)

**What breaks.** On upstream virglrenderer main (9dd17211, 14 Dec 2026) and in 1.3.0, a guest with an amdgpu DRM native context can crash the process running virglrenderer by creating a GEM buffer blob before creating the context's shared-memory blob (`blob_id 0`).

(An earlier draft of this finding also included a second NULL dereference in `amdgpu_ccmd_cs_submit()` on an unknown `ctx_id`. Full-diff inspection of all open GitLab merge requests on `virgl/virglrenderer` showed that `actx == NULL` is already fixed in open MR `!1651`, commit `a02efff3` by Demi Marie Obenour: `https://gitlab.freedesktop.org/virgl/virglrenderer/-/merge_requests/1651`. That second item was dropped as a duplicate and removed from this patch.)

| | |
|---|---|
| Component | virglrenderer `src/drm/amdgpu/amdgpu_renderer.c`: `update_heap_info_in_shmem()` (main :356, called from `amdgpu_renderer_get_blob()` :458) |
| Who triggers it | a guest given a DRM native context: in Qubes only with `qubes-virtgpu-host --capset drm` on an AMD GPU (opt-in; the default capset is cross-domain only) |
| Effect | SIGSEGV in the process running virglrenderer: in qubes-virtgpu-host the guest's own device server; in VMMs that run virglrenderer in-process (QEMU, crosvm without a render server) the whole VM. Availability only (NULL-page write at offset 0x40) |
| Affected setup | none shipped in Qubes. Upstream users of amdgpu native contexts (QEMU, crosvm, libkrun) are affected |
| Kind (suggested) | `bug:low` |
| Evidence tier | harness: virglrenderer built with ASan+UBSan and the real DRM code, libdrm/libdrm_amdgpu replaced by a mock at the ioctl boundary (no AMD GPU in this lane) |

## Mechanism

`AMDGPU_CCMD_GEM_NEW` does not require a shmem response buffer, so a guest may submit `GEM_NEW` and then call `RESOURCE_CREATE_BLOB` for that GEM object before creating `blob_id 0` (the shmem). `amdgpu_renderer_get_blob()` then calls `update_heap_info_in_shmem(ctx)` with `ctx->shmem == NULL`, passing `&ctx->shmem->vis_vram` (address `0x40`) to `amdgpu_query_heap_info()`. UBSan reports `amdgpu_renderer.c:360:37: member access within null pointer of type 'struct amdvgpu_shmem'`, and writing heap info faults at `0x40`.

## Result (build host, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636, KSM on)

Hit on unmodified main by the harness's first seed (which created the GEM blob before the shmem blob). Verified with three arms (`../evidence/f05-f07-three-arms.log`):

| Reproducer | 1.3.0 (ca50e008) | main (9dd17211) | main + fix (ccf09486) | main + fix reverted (159adca1) |
|---|---|---|---|---|
| `poc/t2-main-amdgpu-null-shmem.bin` (120 B) | UBSan + ASan SEGV at 0x40 | UBSan + ASan SEGV at 0x40 | runs clean (4 ms) | UBSan + ASan SEGV at 0x40 |

Harness: `poc/fuzz_drm.c` (libFuzzer + ASan + UBSan; links the static `libvirglrenderer.a` and a stateful mock of the 40 libdrm/libdrm_amdgpu functions it imports). Run: `ASAN_OPTIONS=detect_leaks=0 FUZZ_DRM_DRIVER=amdgpu ./fuzz_drm_main poc/t2-main-amdgpu-null-shmem.bin -runs=1`.

## Fix

`patch/0001-drm-amdgpu-don-t-touch-shmem-before-the-guest-create.patch` (+3 lines): return early from `update_heap_info_in_shmem()` when `ctx->shmem == NULL`. Applies cleanly (`git apply --check`) to `main` (`9dd17211`) and `1.3.0` (`ca50e008`). Must keep working: the valid seed (shmem first, context created, GEM blob, submit) runs clean on the fixed build, and 2.94 h of target-2 fuzzing on main + finding-05 (amdgpu, 6,457,106 executions) uncovered finding-07 (`amdgpu_renderer_get_blob()` missing `blob_size` validation, 15 artifacts) plus 6 mock-memfd SIGBUS artifacts; all 21 execute cleanly in 3-4 ms once finding-07 and 512 MiB sparse mock memfds are applied (`../fuzzing.md`).

Not covered: a real AMD GPU and real `libdrm_amdgpu` ioctls.

## Duplicate check (14 Dec 2026)

All 40 open merge requests on GitLab `virgl/virglrenderer` were inspected by diff: open MR `!1651` covers `actx == NULL` in `amdgpu_ccmd_cs_submit` (dropped from this finding as a duplicate) and does not touch `update_heap_info_in_shmem()`; open MR `!1645` does not guard `ctx->shmem == NULL` there either; merged MR `!1673` (`93ae4ef5`) fixed a different NULL use in `bo_va_op`'s log message. Not in tracker `docs/submissions.md`, `advisories/`, `proofs/` or the judge queue.

## Recommendation

Tracker-only (`bug:low`), or include as a small companion commit with finding-07 if the judge opens a GitLab merge request on `virgl/virglrenderer` (this lane holds no GitLab account).
