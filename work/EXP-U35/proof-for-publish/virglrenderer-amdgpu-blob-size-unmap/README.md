# virglrenderer amdgpu native context: missing `blob_size` check lets a guest unmap adjacent host memory

On virglrenderer main (9dd17211, 14 Dec 2026) and in 1.3.0, `amdgpu_renderer_get_blob()` never checks the guest's `RESOURCE_CREATE_BLOB` size against the GEM object's size. A guest can allocate a 4 KiB GEM BO and register it as a 64 KiB (or larger) non-shareable blob. `virgl_renderer_resource_map()` then maps only 4 KiB while returning the larger size to the caller, and `virgl_renderer_resource_unmap()` calls `munmap()` with the larger guest-chosen length, unmapping adjacent virtual memory of the host process.

In Qubes OS no shipped configuration is affected (the device server is unreleased, `--capset drm` is opt-in, and `qubes-virtgpu-host` uses dmabuf export plus `SHMEM_MAP` instead of `virgl_renderer_resource_map()`). In upstream virglrenderer VMMs that map host blobs via `virgl_renderer_resource_map()` / `virgl_renderer_resource_unmap()` (QEMU, crosvm without render-server dmabuf export, libkrun), this is a guest-to-VMM memory-safety bug of the same class as commit `9368c896` ("drm: Do not trust guest to select number of bytes to munmap()").

## Result

| Test | 1.3.0 (ca50e008) | main (9dd17211) | main + fix (34984df1) | main + fix reverted (e107059c) |
|---|---|---|---|---|
| `poc/poc_blob_size_unmap.c` (`mismatch`: 4 KiB BO, 64 KiB blob) | `munmap(..., 65536)` -> ASan SEGV | `mmap(..., 4096)` then `munmap(..., 65536)` -> ASan SEGV | `create_blob=-22` (`-EINVAL`), exit 0 | over-unmaps adjacent memory, crashes |
| `poc/t2-main-amdgpu-blob-size-unmap.bin` (157 B fuzzer input) | | ASan SEGV in `drm_timeline_fini` (`drm_fence.c:125`) | runs clean (3 ms) | ASan SEGV in `drm_timeline_fini` |
| control: exact (`4096 -> 4096`) and non-page-aligned (`256 -> 4096`) | `create_blob=0 out_size=4096 adj_after=1` | same | same | same |

<details><summary>Three-arm replays and strace, verbatim</summary>

```
=== finding-07 standalone C reproducer (poc_blob_size_unmap.c, public virglrenderer.h calls only) ===
  mismatch           1.3.0 (ca50e008)                 rc=1 | AddressSanitizer:DEADLYSIGNAL | ==1079220==ERROR: AddressSanitizer: SEGV on unknown address 0x7a339365c198 (pc 0x7a3393668612 bp 0x7fffd2e54410 sp 0x7fffd2e54360 T0) | AddressSanitizer:DEADLYSIGNAL
  mismatch           main (9dd17211)                  rc=1 | AddressSanitizer:DEADLYSIGNAL | ==1079516==ERROR: AddressSanitizer: SEGV on unknown address 0x7924e6809198 (pc 0x7924e6815612 bp 0x7ffce0a06590 sp 0x7ffce0a064e0 T0) | AddressSanitizer:DEADLYSIGNAL
  mismatch           main + f07 patch (34984df1)      rc=0 | RESULT mismatch: bo_size=4096 blob_size=65536 create_blob=-22
  mismatch           main + f07 reverted (e107059c)   rc=1 | AddressSanitizer:DEADLYSIGNAL | ==1080057==ERROR: AddressSanitizer: SEGV on unknown address 0x7a16024c9198 (pc 0x7a16024d5612 bp 0x7ffd198d4d50 sp 0x7ffd198d4ca0 T0) | AddressSanitizer:DEADLYSIGNAL
  control-exact      1.3.0 (ca50e008)                 rc=0 | RESULT control-exact: bo_size=4096 blob_size=4096 create_blob=0 map_rc=0 out_size=4096 unmap_rc=0 adj_before=1 adj_after=1
  control-exact      main (9dd17211)                  rc=0 | RESULT control-exact: bo_size=4096 blob_size=4096 create_blob=0 map_rc=0 out_size=4096 unmap_rc=0 adj_before=1 adj_after=1
  control-exact      main + f07 patch (34984df1)      rc=0 | RESULT control-exact: bo_size=4096 blob_size=4096 create_blob=0 map_rc=0 out_size=4096 unmap_rc=0 adj_before=1 adj_after=1
  control-exact      main + f07 reverted (e107059c)   rc=0 | RESULT control-exact: bo_size=4096 blob_size=4096 create_blob=0 map_rc=0 out_size=4096 unmap_rc=0 adj_before=1 adj_after=1
  control-unaligned  1.3.0 (ca50e008)                 rc=0 | RESULT control-unaligned: bo_size=256 blob_size=4096 create_blob=0 map_rc=0 out_size=4096 unmap_rc=0 adj_before=1 adj_after=1
  control-unaligned  main (9dd17211)                  rc=0 | RESULT control-unaligned: bo_size=256 blob_size=4096 create_blob=0 map_rc=0 out_size=4096 unmap_rc=0 adj_before=1 adj_after=1
  control-unaligned  main + f07 patch (34984df1)      rc=0 | RESULT control-unaligned: bo_size=256 blob_size=4096 create_blob=0 map_rc=0 out_size=4096 unmap_rc=0 adj_before=1 adj_after=1
  control-unaligned  main + f07 reverted (e107059c)   rc=0 | RESULT control-unaligned: bo_size=256 blob_size=4096 create_blob=0 map_rc=0 out_size=4096 unmap_rc=0 adj_before=1 adj_after=1

=== finding-07 strace of mmap/munmap on main (mismatch) vs main + f07 patch ===
  main:
    mmap(NULL, 65536, PROT_READ|PROT_WRITE, MAP_PRIVATE|MAP_ANONYMOUS, -1, 0) = 0x77108870e000
    mmap(NULL, 65536, PROT_READ|PROT_WRITE, MAP_PRIVATE|MAP_ANONYMOUS, -1, 0) = 0x7710886de000
    mmap(NULL, 65536, PROT_READ|PROT_WRITE, MAP_PRIVATE|MAP_ANONYMOUS, -1, 0) = 0x7710886ce000
    mmap(NULL, 4096, PROT_READ|PROT_WRITE, MAP_SHARED, 6, 0) = 0x771088b5f000
    mmap(NULL, 4096, PROT_READ|PROT_WRITE, MAP_SHARED, 7, 0) = 0x771088b5e000
    munmap(0x771088b5e000, 65536)           = 0
    --- SIGSEGV {si_signo=SIGSEGV, si_code=SEGV_MAPERR, si_addr=0x771088b69198} ---
    mmap(NULL, 65536, PROT_READ|PROT_WRITE, MAP_PRIVATE|MAP_ANONYMOUS, -1, 0) = 0x771088b5e000
    --- SIGSEGV {si_signo=SIGSEGV, si_code=SEGV_MAPERR, si_addr=NULL} ---
  main + f07:
    mmap(NULL, 65536, PROT_READ|PROT_WRITE, MAP_PRIVATE|MAP_ANONYMOUS, -1, 0) = 0x70bc9773c000
    mmap(NULL, 65536, PROT_READ|PROT_WRITE, MAP_PRIVATE|MAP_ANONYMOUS, -1, 0) = 0x70bc9770c000
    mmap(NULL, 65536, PROT_READ|PROT_WRITE, MAP_PRIVATE|MAP_ANONYMOUS, -1, 0) = 0x70bc976fc000
    mmap(NULL, 4096, PROT_READ|PROT_WRITE, MAP_SHARED, 6, 0) = 0x70bc97b8d000
    RESULT mismatch: bo_size=4096 blob_size=65536 create_blob=-22

=== finding-07 fuzzer reproducer (t2-main-amdgpu-blob-size-unmap.bin, 157 B) ===
  main (9dd17211)                  rc=139 | 
  main + f05 only (no f07)         rc=1 | ==1085261==ERROR: AddressSanitizer: SEGV on unknown address 0x7baa23924800 (pc 0x5d8a3f4e72f6 bp 0xdfffffffffffffff sp 0x7ffd125da7c0 T0) |     #3 0x5d8a3f804537 in drm_timeline_fini ./tmp/vmain-f05-only/build/../src/drm/drm_fence.c:125:4
  main + f07 (34984df1)            rc=0 | Executed ./out/finding-07/poc/t2-main-amdgpu-blob-size-unmap.bin in 5 ms
  main + f07 reverted (e107059c)   rc=1 | ==1256404==ERROR: AddressSanitizer: SEGV on unknown address 0x73f0196a0800 (pc 0x619ee30ad2f6 bp 0xdfffffffffffffff sp 0x7fff472d12e0 T0) |     #3 0x619ee33ca497 in drm_timeline_fini ./tmp/vmain-f07-rev/build/../src/drm/drm_fence.c:125:4
  main + f05 + MR!1651 + f07       rc=0 | Executed ./out/finding-07/poc/t2-main-amdgpu-blob-size-unmap.bin in 5 ms
```

</details>

## Why it happens

Every other DRM native-context backend in virglrenderer checks `blob_size` against the GEM object size (`msm_renderer.c:473` and `asahi_renderer.c:305` compare against `ALIGN_POT(obj->base.size, getpagesize())`; `i915_resource.c:132`, `panfrost_resource.c:158` and `panthor_resource.c:155` compare against `dobj->size`). Commit `3f8af0ac` ported only the `blob_id == 0` shmem size check from `msm_renderer` to `amdgpu_renderer_get_blob()` and omitted the GEM BO check.

When `VIRGL_RENDERER_BLOB_FLAG_USE_SHAREABLE` is not set, `amdgpu_renderer_get_blob()` returns `VIRGL_RESOURCE_OPAQUE_HANDLE`, `virgl_renderer_resource_create_blob()` sets `res->map_size = args->size`, `amdgpu_renderer_resource_map()` maps `obj->base.size` bytes (`amdgpu_renderer.c:351`), and `virgl_renderer_resource_unmap()` calls `munmap(res->mapped, res->map_size)` (`virglrenderer.c:1586`).

## The fix

`patch/0001-drm-amdgpu-validate-blob_size-against-the-GEM-object.patch` (+8): in `amdgpu_renderer_get_blob()`, round `obj->base.size` up to `(uint64_t)getpagesize()` using `ALIGN_POT`, reject overflow or size mismatch with `-EINVAL`, and free the already-popped `amdgpu_object` via `amdgpu_renderer_free_object(dctx, &obj->base)` so invalid calls do not leak GPU BOs. Applies cleanly to main (`9dd17211`) and 1.3.0 (`ca50e008`).

Must keep working, checked: page-aligned BO (`4096 -> 4096`), non-page-aligned userspace BO rounded up to a page by the guest kernel (`256 -> 4096`), and 2.94 h of target-2 fuzzing on main + finding-05 (amdgpu, 6,457,106 executions) uncovered finding-07 (`amdgpu_renderer_get_blob()` missing `blob_size` validation, 15 artifacts) plus 6 mock-memfd SIGBUS artifacts; all 21 execute cleanly in 3-4 ms once finding-07 and 512 MiB sparse mock memfds are applied (`../fuzzing.md`).

## How it was run

Build virglrenderer as a static library with `-Db_sanitize=address,undefined -Dc_args='-fsanitize=fuzzer-no-link -fno-omit-frame-pointer -Wno-pedantic' -Ddrm-renderers=amdgpu-experimental,i915-experimental,msm,asahi,panfrost-experimental -Dbuildtype=debugoptimized -Ddefault_library=static`, then compile `poc/poc_blob_size_unmap.c` (links `libclang_rt.fuzzer_no_main-x86_64.a` for the sanitizer-coverage symbols):

```
clang -O1 -g -fsanitize=address,undefined -I poc -I<build>/src -I src -I src/mesa -I src/mesa/compat -I src/drm -I src/drm/amdgpu -I src/drm/drm-uapi -I/usr/include/libdrm \
  poc/poc_blob_size_unmap.c <build>/src/libvirglrenderer.a $(clang -print-file-name=libclang_rt.fuzzer_no_main-x86_64.a) -lepoxy -lgbm -lX11 -lm -lpthread -o poc_blob_size_unmap
ASAN_OPTIONS=detect_leaks=0 ./poc_blob_size_unmap mismatch
ASAN_OPTIONS=detect_leaks=0 ./poc_blob_size_unmap control-exact
ASAN_OPTIONS=detect_leaks=0 ./poc_blob_size_unmap control-unaligned
```

Environment: Ubuntu build host, no GPU, boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`, KSM on, clang with ASan and UBSan, 14 Dec 2026.

## Not covered

A real AMD GPU, real `libdrm_amdgpu` ioctls, and a live VMM BAR mapping (`KVM_SET_USER_MEMORY_REGION`).
