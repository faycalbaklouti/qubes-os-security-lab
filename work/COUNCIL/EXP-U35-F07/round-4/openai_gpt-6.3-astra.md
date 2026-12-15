BLOCKING: none

NON-BLOCKING:
- The smallest fix is to reject a blob whose size differs from the page-rounded GEM buffer size and free the retrieved object before registration. | The diff does only that.
- `amdgpu_renderer_get_blob()` owns the comparison. `src/drm/amdgpu/amdgpu_renderer.c:434` rounds and compares once; lines 435-437 log, free and reject. | Keep the check before resource registration at line 440. No duplicate computation or scheduling.
- I searched both supplied C files for `blob_size`, `base.size`, `ALIGN_POT`, `getpagesize`, object retrieval, registration and cleanup. | Keep the existing alignment macro and `amdgpu_renderer_free_object()` at lines 271-280. `src/drm/drm_context.c:396` checks shared memory only.
- No hunk, branch or test warrants deletion. `src/drm/drm_context.c:466` removes the object from the blob table. Teardown at lines 335-338 cannot recover it. | Keep the free at line 436. The supplied LeakSanitizer results report a 40-byte leak per rejection without it.
- No in-tree tests changed. The external harness checks mapping boundaries, cleanup and valid allocations. The shareable mismatch case checks rejection alone. | Keep the evidence scoped to mocked DRM. Real AMD hardware remains untested.
- The new `!=` comparison rejects mismatched shareable blobs as well as opaque ones. Both use the same GEM size contract. | Keep the common check. No defaults, existing operators, public interfaces or unrelated behavior change.

CHOICE: n/a

VERDICT: ship
