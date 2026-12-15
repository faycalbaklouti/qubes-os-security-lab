# virglrenderer amdgpu native context: NULL dereference when a GEM blob is created before shmem

A guest with an amdgpu DRM native context can crash the process running virglrenderer by creating a GEM buffer blob before creating the context's shared-memory blob (`blob_id 0`). Both virglrenderer main (9dd17211, 14 Dec 2026) and 1.3.0 are affected.

This is an availability bug (NULL-page write at offset 0x40), not a security claim. In QubesOS/qubes-virtgpu-host it needs the opt-in `--capset drm` on an AMD GPU and only stops the guest's own device server; in VMMs that run virglrenderer in-process it stops the whole VM. Found by harness testing; no AMD GPU was available, so libdrm is replaced by a mock (see "Not covered").

(A second NULL dereference in `amdgpu_ccmd_cs_submit()` on an unknown `ctx_id` is already covered by open upstream MR `!1651` and is omitted here.)

## Result

| Reproducer | 1.3.0 (ca50e008) | main (9dd17211) | main + fix (ccf09486) | main + fix reverted (159adca1) |
|---|---|---|---|---|
| `poc/t2-main-amdgpu-null-shmem.bin` (GEM blob before shmem) | UBSan + ASan SEGV at 0x40 | UBSan + ASan SEGV at 0x40 | runs clean (4 ms) | UBSan + ASan SEGV at 0x40 |

<details><summary>Replays, verbatim</summary>

```
=== finding-05 (ctx->shmem == NULL only; actx == NULL dropped as duplicate of MR !1651) ===
  1.3.0 (ca50e008)                 rc=124 | ../src/drm/amdgpu/amdgpu_renderer.c:362:37: runtime error: member access within null pointer of type 'struct amdvgpu_shmem' | ==305991==ERROR: AddressSanitizer: SEGV on unknown address 0x000000000040 (pc 0x74802ada1b63 bp 0x7ffed840f900 sp 0x7ffed840f0c8 T0)
  main (9dd17211)                  rc=1 | ../src/drm/amdgpu/amdgpu_renderer.c:360:37: runtime error: member access within null pointer of type 'struct amdvgpu_shmem' | ==580352==ERROR: AddressSanitizer: SEGV on unknown address 0x000000000040 (pc 0x7cbb855a1b63 bp 0x7ffe213eff40 sp 0x7ffe213ef708 T0)
  main + f05 patch (ccf09486)      rc=0 | Executed ./out/finding-05/poc/t2-main-amdgpu-null-shmem.bin in 10 ms
  main + f05 reverted (159adca1)   rc=1 | ../src/drm/amdgpu/amdgpu_renderer.c:360:37: runtime error: member access within null pointer of type 'struct amdvgpu_shmem' | ==837064==ERROR: AddressSanitizer: SEGV on unknown address 0x000000000040 (pc 0x7766a01a1b63 bp 0x7fff3a51d280 sp 0x7fff3a51ca48 T0)
```

</details>

## Why it happens

`AMDGPU_CCMD_GEM_NEW` has no response, so a guest can send it and then call `RESOURCE_CREATE_BLOB` for that GEM object before it creates `blob_id 0` (the shmem). `amdgpu_renderer_get_blob()` then calls `update_heap_info_in_shmem(ctx)` with `ctx->shmem == NULL`, passing `&ctx->shmem->vis_vram` (address `0x40`) to `amdgpu_query_heap_info()`. UBSan reports `amdgpu_renderer.c:360:37: member access within null pointer of type 'struct amdvgpu_shmem'`, and the write faults at `0x40`.

## The fix

`patch/0001-drm-amdgpu-don-t-touch-shmem-before-the-guest-create.patch` (+3): return early from `update_heap_info_in_shmem()` when `ctx->shmem == NULL`. It applies cleanly to main and to 1.3.0.

Must keep working, checked: the normal order (shmem first, context created, GEM blob, submit) runs clean on the fixed build; 2.94 h of target-2 fuzzing on main + finding-05 (amdgpu, 6,457,106 executions) uncovered finding-07 (`amdgpu_renderer_get_blob()` missing `blob_size` validation, 15 artifacts) plus 6 mock-memfd SIGBUS artifacts; all 21 execute cleanly in 3-4 ms once finding-07 and 512 MiB sparse mock memfds are applied (`../fuzzing.md`).

## How it was run

`poc/fuzz_drm.c` links virglrenderer's static library built with `-Db_sanitize=address,undefined -Ddrm-renderers=amdgpu-experimental,i915-experimental,msm,asahi,panfrost-experimental -Dbuildtype=debugoptimized -Ddefault_library=static` and replaces the 40 imported libdrm and libdrm_amdgpu functions with a stateful mock at the ioctl boundary.

```
clang -O1 -g -fsanitize=fuzzer,address,undefined -I<build>/src -I src -I src/drm -I src/drm/drm-uapi -I/usr/include/libdrm \
  fuzz_drm.c <build>/src/libvirglrenderer.a -lepoxy -lgbm -lX11 -lm -lpthread -o fuzz_drm
ASAN_OPTIONS=detect_leaks=0 FUZZ_DRM_DRIVER=amdgpu ./fuzz_drm t2-main-amdgpu-null-shmem.bin -runs=1
```

Environment: Ubuntu build host, no GPU, boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`, KSM on, clang with ASan and UBSan, 14 Dec 2026.

## Not covered

A real AMD GPU and real `libdrm_amdgpu` ioctls.
