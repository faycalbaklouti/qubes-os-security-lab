1. Smallest change: in `amdgpu_renderer_get_blob()`, reject a GEM-backed blob whose `blob_size` differs from the page-rounded `obj->base.size`, before the object gets a res_id. The diff does that plus one line, the free at `src/drm/amdgpu/amdgpu_renderer.c:436`.
   - The free is not needed for the symptom. It is needed by the return this diff adds: `drm_context_retrieve_object_from_blob_id()` already removed the object from the blob table (`src/drm/drm_context.c:466`), and it is not yet in the resource table, so `drm_context_deinit()` would never reach it.
   - I checked the artifact against the tree: `git format-patch -1 3e917e43` equals the patch file, the tree is `798e8e38ebae66c3985c215412445c2cccc4ee20`, and both context files are byte-identical to that tree.

2. Owner: `amdgpu_renderer_get_blob()` is the only function that sees both the guest's `blob_size` and the host buffer's `obj->base.size`. The common code only stores `res->map_size = args->size` (`src/virglrenderer.c:1437`) and uses it at `:1490`, `:1508` and `:1586`.
   - In the diff, the size rule is computed once, at `amdgpu_renderer.c:434`.
   - The object release at `amdgpu_renderer.c:436` is the same release the common code does through the `free_object` callback (`drm_context.c:241`, called from `:259`, `:315`, `:327`; callback set at `amdgpu_renderer.c:1270`). Those callers can't reach this object, so it is not a second owner of a reachable release.
   - Outside the diff the same rule exists per backend: `src/drm/msm/msm_renderer.c:474`, `src/drm/asahi/asahi_renderer.c:306` (same expression and comment), `src/drm/i915/i915_resource.c:132`, `src/drm/panfrost/panfrost_resource.c:158`, `src/drm/panthor/panthor_resource.c:155` (`dobj->size != blob_size`), and the shmem blob at `drm_context.c:396`.

3. Existing pieces, all reused and none added:
   - `ALIGN_POT` (`src/mesa/util/macros.h:377`, included at `amdgpu_renderer.c:28`) and `getpagesize()` (`<unistd.h>`, line 40).
   - The file's `print()` macro (lines 65-72), with the message in the form of its neighbour at line 425.
   - `amdgpu_renderer_free_object()` (line 271). `drm_context_free_object()` is `static` in `drm_context.c:237`, so the backend function is the only one callable here.
   - `struct drm_object.size` is `uint64_t` (`drm_context.h:37`). A size that wraps to 0 in `ALIGN_POT` cannot match, because `virgl_renderer_resource_create_blob()` rejects `args->size == 0` before `get_blob()`.
   - Searched: `git grep` for `blob_size`, `ALIGN_POT`, `getpagesize`, `free_object` and `map_size` over `src/`; `drm_context.h`, `drm_util.h`, `drm_util.c` and `drm_renderer.c` for a shared size helper (none); `tests/` for a DRM fixture. `tests/fuzzer/virgl_drm_fuzzer.c` has one `virgl_renderer_resource_create_blob()` call (line 102) and no amdgpu mock, so no existing fixture can host a test.

4. Nothing to delete. The diff has one hunk, one branch and no tests.
   - The five comment lines (429-433) are the third verbatim copy, but that is how this repository carries the block (the msm and asahi copies are identical).
   - The free line stays: removing it leaves the leak that RESULTS-r3 records (40 bytes per rejected blob), and on amdgpu the object also holds a real buffer.
   - No in-tree test exercises a guard. In the out-of-tree proof, three rows show only the guard returning -22, with no harmful effect on main: `4096, 2^64-16`, `4096, 65536, shareable` and `4 GiB + 4096, 4096`.

5. Beyond the described effect:
   - Shareable blobs with a mismatched size are now rejected too. The commit message only describes harm for non-shareable blobs. All five sibling backends enforce the same rule on shareable blobs.
   - A rejected blob's object is freed, so its blob_id is gone and a later attempt with the same blob_id returns `-ENOENT`. The guest sees the same result on msm and asahi, which orphan the object instead.
   - One new `drm_err` line per rejection, which the guest can trigger, like the neighbouring messages.
   - No operator, default, public signature or existing test changes. Size 11 insertions, 0 deletions.

BLOCKING: none

NON-BLOCKING:
- The free at `amdgpu_renderer.c:436` is the one line beyond the msm/asahi block. No merged sibling frees on this return (msm [!1124](https://gitlab.freedesktop.org/virgl/virglrenderer/-/merge_requests/1124) and [!1130](https://gitlab.freedesktop.org/virgl/virglrenderer/-/merge_requests/1130), amdgpu shmem [!1383](https://gitlab.freedesktop.org/virgl/virglrenderer/-/merge_requests/1383)); the only merged evidence the other way is [!1409](https://gitlab.freedesktop.org/virgl/virglrenderer/-/merge_requests/1409), which frees leftover objects at context destroy. | Keep. If a maintainer asks for parity with msm, drop line 436 together with the three commit-message sentences from "Unlike them, also free the object." to "so nothing else would free it."
- The four `prose/*.md` files are measured on QubesOS repositories and qubes-issues, not on virglrenderer. | They give no evidence of this repository's preferences; I used only its merged code and MR trailers.
- RESULTS-r3.md covers tree `ba2d71ca` on `9dd17211`; no harness, CI or style-check output for tree `798e8e38` is in the inputs. | The judge needs the re-run that SHAPE-TREE.md promises recorded for `798e8e38` before queueing; the patch-id I computed (`0798699552283bbad62583635a618a772dd6307a`) matches the one recorded.
- The three guard-only proof rows named in answer 4. | In the MR text, present them as "now rejected", not as demonstrated harm.
- Nothing was run on a real AMD GPU. | Keep the Draft state and the one sentence on what is untested, as PLAN.md says.
- I am in the same model family as the author (anthropic/claude-opus-5-5). | This verdict doesn't count as the other-family shape review.

CHOICE: n/a

VERDICT: ship
