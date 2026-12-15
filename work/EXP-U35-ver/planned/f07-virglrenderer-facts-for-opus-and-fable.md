# INTERNAL VERIFIER FACT SHEET (NOT FOR DIRECT SUBMISSION — FOR FABLE 5.2 PATCH + OPUS 5.5 PROSE + ANTHROPIC XFAM)

**Standing-rule notice (14 Dec 2026):** Both `EXP-U35`'s F07 artifacts and this `EXP-U35-ver` verification ran on Gemini (`gemini-4-carbon` / `gemini-4-neon`). Under `AGENTS.md` and `JUDGE-QUEUE/README.md`, Gemini never writes submitted code, submitted prose, or user-facing proof `README.md` files, and every security item requires two distinct model families. Before posting upstream or publishing to the tracker:
1. Run an Anthropic cross-family verification pass (`EXP-U35-XFAM`).
2. Have `anthropic/claude-fable-5-2` write the final patch on `virgl/virglrenderer` `main` (`9dd172116e7939ebb570b2b2f32633c968ca35e3`), with author `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` and **no** `Co-authored-by: sisyphus-dev-ai` trailer.
3. Have `anthropic/claude-opus-5-5` write the final GitLab MR / `virglrenderer-devel@lists.freedesktop.org` patch description and the user-facing `proof-for-publish/virglrenderer-amdgpu-blob-size-unmap/README.md` from the verified facts and raw traces below.
4. Run `council.py` (prose + `--kind shape` on the exact shipping tree).

## Proposed Title and Tag
- Proposed upstream MR / issue / mail title: `drm/amdgpu: reject GEM blobs whose size disagrees with the BO [sec:mid]`
- Commit subject (no `[sec:mid]` tag in commit subject per C5.1): `drm/amdgpu: validate blob_size against the GEM object size`
- `Fixes: d27e04e8be6a ("drm: add amdgpu native-context implementation")` (and `resource_map` added in MR `!1569`)

## Security Grounds (D4.1 — state in plain words in the first lines right after the 1-2 sentence lead)
- **Attacker and what they control:** A guest VM with an `amdgpu` DRM native context controlling `AMDGPU_CCMD_GEM_NEW` (`alloc_size`) and `VIRTIO_GPU_CMD_RESOURCE_CREATE_BLOB` (`size` and `blob_flags` without `VIRGL_RENDERER_BLOB_FLAG_USE_SHAREABLE`), followed by `RESOURCE_MAP_BLOB` / `RESOURCE_UNMAP_BLOB`.
- **Boundary crossed:** Guest VM -> host VMM / renderer process virtual memory integrity and confidentiality (same boundary and bug class as `virglrenderer` commit `9368c896`, *"drm: Do not trust guest to select number of bytes to munmap()"*).
- **Precondition:** Host VMM uses `virglrenderer` (`1.3.0` `ca50e008` or `main` `9dd17211`) with the opt-in `amdgpu` DRM native context enabled on an AMD GPU and maps blobs via `virgl_renderer_resource_map()` / `virgl_renderer_resource_unmap()` or `virgl_renderer_resource_map_fixed()` (such as QEMU `hw/display/virtio-gpu-virgl.c:188,210,283`, `rutabaga_gfx` `VirglRenderer::map()` / `map_placed()`, crosvm without render-server dmabuf export, or libkrun). Not shipped in Qubes OS today (`qubes-virtgpu-host` is unreleased, `--capset drm` is opt-in, and `qubes-virtgpu-host` exports dmabufs for `SHMEM_MAP`).
- **What was demonstrated:** On unmodified `virglrenderer` `1.3.0` (`ca50e008`) and `main` (`9dd17211`) built with ASan+UBSan (`logs/01-virgl-independent-3arm.log`):
  1. `bo_size = 4096, blob_size = 65536` (`virgl_renderer_resource_map` + `virgl_renderer_resource_unmap`): `amdgpu_renderer_resource_map()` `mmap`s 4,096 bytes while `virgl_renderer_resource_map()` reports `*out_size = 65536` (which QEMU `memory_region_init_ram_ptr` maps into the guest hostmem BAR), and `virgl_renderer_resource_unmap()` calls `munmap(res->mapped, 65536)`, unmapping 61,440 bytes of adjacent host-process virtual memory (crashing `drm_timeline_fini` at `drm_fence.c:125` on a 157-byte fuzzer input and unmapping an adjacent host page).
  2. `bo_size = 65536, blob_size = 4096` (`virgl_renderer_resource_map_fixed`, used by QEMU when `VIRGL_HAS_MAP_FIXED` is enabled after checking only `mblob.offset + res->base.blob_size <= b->conf.hostmem` at `hw/display/virtio-gpu-virgl.c:951`): `amdgpu_renderer_resource_map()` calls `mmap(addr, 65536, PROT_READ|PROT_WRITE, MAP_SHARED|MAP_FIXED, ...)`, silently overwriting 61,440 bytes of adjacent host virtual memory immediately past `[addr, addr + 4096)` (`0xdeadbeefcafebabe` -> `0x4141414141414141`).

## Maintainer-View Note (C1.2)
1. **Owning layer:** `amdgpu_renderer_get_blob()` in `src/drm/amdgpu/amdgpu_renderer.c` (right after `if (obj->exported)` and before `amdgpu_object_set_res_id()`), where every other DRM backend validates `blob_size` before creating a `virgl_resource`.
2. **Existing helper and idiom:** `ALIGN_POT(obj->base.size, (uint64_t)getpagesize())` from `src/mesa/util/macros.h:377` (checking `aligned_size < obj->base.size || aligned_size != blob_size`), plus `amdgpu_renderer_free_object(dctx, &obj->base)` (`amdgpu_renderer.c:271`) because `amdgpu_retrieve_object_from_blob_id()` has already popped `obj` from `dctx->blob_table` and `amdgpu_object_set_res_id()` has not inserted it into `dctx->resource_table` yet.
3. **Sibling handling:** `msm_renderer.c:474` and `asahi_renderer.c:306` check `ALIGN_POT(obj->base.size, getpagesize()) != blob_size`; `i915_resource.c:132`, `panfrost_resource.c:158`, and `panthor_resource.c:155` check `dobj->size != blob_size`; commit `3f8af0ac` ported only the `blob_id == 0` shmem check to `amdgpu` and missed the GEM BO check.

## Must-Keep-Working List (C1.4 — all verified passing in `logs/01-virgl-independent-3arm.log`)
- Exact page-aligned GEM BO (`bo_size = 4096, blob_size = 4096` via `virgl_renderer_resource_map` / `unmap`): `create_blob = 0, out_size = 4096, unmap_rc = 0, adj_after = 1`.
- Non-page-aligned GEM BO rounded up to a page by the guest kernel (`bo_size = 256, blob_size = 4096`): `create_blob = 0, out_size = 4096, unmap_rc = 0, adj_after = 1`.
- Exact multi-page GEM BO via `virgl_renderer_resource_map_fixed` (`bo_size = 65536, blob_size = 65536`): `create_blob = 0, map_fixed_rc = 0, canary_after = 0xdeadbeefcafebabe, overwritten = 0`.
- `blob_id == 0` shmem creation and mapping (`4096` bytes): unchanged and passing in every test run.

## Limitations / Untested Scope (D2.3)
- Tested against the real static `libvirglrenderer.a` (`1.3.0` `ca50e008` and `main` `9dd17211`) with ASan+UBSan and `strace`, with `libdrm` / `libdrm_amdgpu` mocked at the ioctl boundary; not run on a physical AMD GPU or inside a full QEMU guest boot.

## Required Model Attribution Line (D2.1 #5 / U14M)
- Once XFAM, Fable 5.2 patch, council, and Opus 5.5 text complete:
  `Models used: finding by Gemini 4 Carbon, verification by Gemini 4 Neon and Gemini 4 Carbon (plus <XFAM model>), patch by Claude Fable 5.2, review by <council models>, text by Claude Opus 5.5.`
