BLOCKING: none

NON-BLOCKING:
- The smallest fix is to reject a GEM blob whose size differs from the buffer size rounded up to a host page and release the retrieved object. The diff does only that. | Keep the single hunk.
- `amdgpu_renderer_get_blob()` owns the check. `src/drm/amdgpu/amdgpu_renderer.c:434` computes and compares the size once; lines 435–437 report the mismatch, free the object and return `-EINVAL`. | Keep the free. `src/drm/drm_context.c:466` removes the object before resource registration at `amdgpu_renderer.c:440`. The supplied LeakSanitizer run confirms a leak without it.
- Searched DRM renderers for `get_blob`, `blob_size` and `free_object`, utility headers for `ALIGN_POT`, and tests for AMDGPU and blob creation. `src/mesa/util/macros.h:377` provides the rounding macro. MSM at `msm_renderer.c:474` and Asahi at `asahi_renderer.c:306` use the same comparison. | No shared validator or applicable GEM fixture to reuse. The DRM fuzzer at `tests/fuzzer/virgl_drm_fuzzer.c:102` requests blob ID zero.
- No hunk, branch or test warrants deletion. No tests were added or changed. The external harness checks mapping effects and cleanup; the additional mismatch cases check rejection at creation. | Keep the rounding explanation and diagnostic.
- Commit message, patch lines 12–13: the preceding sentence already explains why the reported and mapped lengths differ. | Optionally cut “If the blob is larger than its buffer, virgl_renderer_resource_map() reports more memory than it mapped.” Retain the condition on the unmap consequence.
- The new `!=` comparison also rejects mismatched shareable blobs and guest-rounded sizes that differ from host rounding. No existing operator, default, public interface or test changes. | Retain the documented host-page-size limitation. The supplied results cover mocked GPU access, not physical AMD hardware.

CHOICE: n/a
VERDICT: ship
