1. Smallest fix: in `amdgpu_renderer_get_blob()`, reject a GEM-backed blob whose size differs from the page-rounded GEM buffer size before the object gets a `res_id`. The diff does that, plus one line that frees the rejected object. I'd keep that line: the lookup has already removed the object from the blob table and nothing ever puts it back, so the new return would be the first reachable one in this function that leaks it. I checked the shipped commit itself: 7342aab37bec, tree ba2d71cae912, on 9dd172116e79, 11 added lines, identical to the artifact.

2. Owner: `amdgpu_renderer_get_blob()`, the only place that sees both the guest's `blob_size` and `obj->base.size`. The common code stores `res->map_size = args->size` (`src/virglrenderer.c:1437`) and uses it at `:1490` and `:1586`, while `amdgpu_renderer_resource_map()` maps `obj->base.size` (`amdgpu_renderer.c:351`). The diff computes the comparison once, at `src/drm/amdgpu/amdgpu_renderer.c:434`. The same idea already exists outside the diff:
   - `src/drm/msm/msm_renderer.c:474` and `src/drm/asahi/asahi_renderer.c:306` have the identical expression and comment (2 places on base, 3 on head).
   - `src/drm/i915/i915_resource.c:132`, `src/drm/panfrost/panfrost_resource.c:158` and `src/drm/panthor/panthor_resource.c:155` compare exactly.
   - `src/drm/drm_context.c:396` checks the shmem blob only.

3. Reused: `ALIGN_POT` (`src/mesa/util/macros.h:377`), `getpagesize()` (`<unistd.h>` is already included at `:40`), the file's `print(0, ...)` macro, and `amdgpu_renderer_free_object()` (`:271`). `drm_context_free_object()` (`drm_context.c:237`) is static, so the backend can't call it. Searched: `git grep` for `blob_size|ALIGN_POT|getpagesize` and `free_object` under `src/drm`, `drm_context.[ch]` for a shared GEM size helper (none), and `tests/` plus `vtest/` for an amdgpu or DRM fixture. The only DRM fixture is `tests/fuzzer/virgl_drm_fuzzer.c`, which creates one blob (`:102`) and nothing that stands in for an amdgpu device.

4. Delete: nothing. The diff adds no tests, so none exercises a guard. The five-line comment is a third verbatim copy, but that is how this repository ported the check (asahi in f6052597 copied msm's block; 3f8af0ac, [!1383](https://gitlab.freedesktop.org/virgl/virglrenderer/-/merge_requests/1383), "This is the same check that was previously added for the MSM renderer"). A shared helper would be new code across backends.

5. Beyond the bug:
   - Shareable blobs with a mismatched size are now rejected too, although the effect described is for non-shareable ones. All five sibling backends reject both.
   - The rejected object is freed, unlike msm and asahi; the commit message says so. The object has no `res_id` yet and sits in neither table, so the free reaches nothing else.
   - No operator, default or existing test changes. The widest added line is 89 columns against a limit of 90. `style_check.py --kind commit-msg --repo virgl/virglrenderer` gives 0 failures and 0 warnings.
   - Message claims that hold against the source: the map, report and unmap sizes; 471447c8b35d is first in 1.3.0; the "Found by ..." line and the `Assisted-by:` trailer both have merged precedent (375e6cb9, [!1639](https://gitlab.freedesktop.org/virgl/virglrenderer/-/merge_requests/1639)).

BLOCKING: none

NON-BLOCKING:
- The free at `amdgpu_renderer.c:436` is the only line beyond the msm/asahi block | Keep it. Without it a guest can leak one buffer object and its struct per rejected blob. If a maintainer asks for parity with msm, delete that line and the three sentences from "Unlike them" in the message; nothing else depends on it.
- The comment at `amdgpu_renderer.c:429-433` is a third verbatim copy | Keep it, since the repository copies this block per backend; a maintainer who wants it shorter can drop it without touching the check.
- The supplied norms files (PRS, ISSUES, DOCS, SECURITY-WRITING) describe Qubes OS, not virglrenderer | No change to the patch; every preference above rests on virglrenderer's own commits.

CHOICE: n/a
VERDICT: ship
