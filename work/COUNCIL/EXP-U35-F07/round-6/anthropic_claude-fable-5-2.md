1. The smallest fix is one early `-EINVAL` in `amdgpu_renderer_get_blob()` when `ALIGN_POT(obj->base.size, getpagesize()) != blob_size`. The diff does that and one more thing: it also frees the object at `src/drm/amdgpu/amdgpu_renderer.c:436`. The free is within the bug's scope. `drm_context_retrieve_object_from_blob_id()` (`drm_context.c:466`) has already removed the object from `blob_table`, and `set_res_id()` has not run yet. So without the free, the new return would orphan the object, and LeakSanitizer confirms that leak on the no-free draft (RESULTS-r5.md).

2. `amdgpu_renderer_get_blob()` owns the state. It is the only place that sees both the guest's `blob_size` and `obj->base.size`; the common code just stores `res->map_size = args->size`. The diff computes or filters this in one place only: the check at `amdgpu_renderer.c:434`. The shmem path checks its own size in `drm_context_get_shmem_blob()` (`drm_context.c:396`), which is a different object, so nothing is duplicated.

3. Existing code that already does part of this:
   - **msm:** the check is in `msm_renderer.c:469-477` (upstream 00f0626f). The comment and the condition are word for word the same as in the patch.
   - **asahi:** the same block is in `asahi_renderer.c:301-308`.
   - **Free helper:** `amdgpu_renderer_free_object()` (`amdgpu_renderer.c:271`) is the file's own helper. The patch reuses it, and `drm_context_free_object()` is static to `drm_context.c`, so it isn't reachable.
   - **Includes:** `ALIGN_POT` comes from `util/macros.h:28` and `getpagesize` from `<unistd.h>:40`, both already included.
   - **Test fixtures:** there is no in-tree fixture that mocks an amdgpu device.
   - **What I searched:** I fetched `src/drm/{msm/msm_renderer.c,asahi/asahi_renderer.c,amdgpu/amdgpu_renderer.c}` at 00f0626f from GitLab. Upstream amdgpu has no such check. `diff -u` against `ctx-amdgpu_renderer.c-after.c` shows only this 11-line hunk.

4. I would delete nothing. There are no new branches beyond the one check and no in-tree tests. In the out-of-tree proof, these rows only exercise the guard and show no harm:
   - `4096, 2^64-16`
   - shareable mismatch
   - `4 GiB + 4096, 4096`

   The harm is shown only by the oversize unmap, the undersize `map_fixed` and the fuzzer input.

5. Changes beyond the bug:
   - **Shareable blobs:** a shareable blob with a mismatched size is now rejected as well. All the sibling backends do the same.
   - **The free:** a rejected object's BO is freed at once instead of leaking until the context is torn down. The guest sees no difference, because the blob id was already gone after the lookup either way (`-ENOENT` on a retry).
   - **Unchanged:** no operators, defaults, options or public API change, and no existing test is touched.

BLOCKING: none

NON-BLOCKING:
- The free at `amdgpu_renderer.c:436` is the only line that differs from the msm/asahi block. | Keep it. If a maintainer asks for the same code as msm, remove that line together with the "Unlike them, also free the object..." sentences in the commit message, and nothing else.
- SHAPE-TREE.md says the proof for tree 16a0432c is still to be run. RESULTS-r5.md covers tree 798e8e38 only. | Before queueing, record the harness and CI results for 16a0432c (main 00f0626f, main + commit, commit reverted).
- "Found by fuzzing." refers to an out-of-tree harness that mocks libdrm_amdgpu. | No change to the code. The MR text should say that no AMD GPU was used to test it.

CHOICE: n/a

VERDICT: ship
