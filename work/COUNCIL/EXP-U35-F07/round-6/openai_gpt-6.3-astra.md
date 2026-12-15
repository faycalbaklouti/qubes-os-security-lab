BLOCKING: none

NON-BLOCKING:
- The smallest fix is to reject a blob whose size differs from the page-rounded GEM buffer size and release the object before assigning a resource ID. | The diff does only that.
- `amdgpu_renderer_get_blob()` owns the size check. `src/drm/amdgpu/amdgpu_renderer.c:434` is the only new comparison; lines 435–437 log the mismatch, release the object and return `-EINVAL`. | Keep the single check before resource registration at line 440.
- I searched both supplied C files for `blob_size`, `ALIGN_POT`, `getpagesize` and `free_object`. The existing `amdgpu_renderer_free_object()` at lines 271–280 releases both the buffer and its wrapper. `src/drm/drm_context.c:396` checks only shared memory. | Keep the existing helpers. No common GEM size validator appears in either file.
- Delete no hunk, branch or test. `src/drm/drm_context.c:466` removes the object from the blob table, and teardown at lines 335–338 visits only registered objects. The round-5 draft without the free leaked 40 bytes per rejection. | Keep line 436. The extreme-size, shareable mismatch and large-buffer mismatch cases test rejection alone. The mapping and leak checks test observable behaviour.
- The new `!=` comparison also rejects mismatched shareable blobs before export. No existing operator, default, interface or test changes. | Keep the same size rule for both export paths.
- `RESULTS-r5.md` covers tree `798e8e38`, not the reviewed tree `16a0432ce6a57363b9a2a393eabfedb1cbe25702`. The supplied evidence uses mocked device calls. | Record the round-6 results before submission and retain the hardware testing limitation.

CHOICE: n/a

VERDICT: ship
