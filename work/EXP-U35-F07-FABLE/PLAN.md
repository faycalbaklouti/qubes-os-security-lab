# PLAN: virglrenderer amdgpu, check the blob size of GEM-backed blobs

Base: virgl/virglrenderer main 9dd172116e79 (upstream head on 14 Dec 2026, 15:03 UTC).

## Problem

A guest with an amdgpu native context can register a GEM buffer as a blob of any size. The host then maps the
buffer's real size but reports and later unmaps the guest's size (`virgl_renderer_resource_map()` /
`_unmap()`), or maps the buffer's size over a slot the VMM sized for the blob (`_map_fixed()`), so the VMM's own
address space is unmapped or overwritten past the buffer.

## Who owns the size

`amdgpu_renderer_get_blob()` is the only place that sees both values: the guest's `blob_size` and the host BO's
`obj->base.size`. The common code stores `res->map_size = args->size` (`virglrenderer.c:1437`) and relies on the
backend having checked it. All five sibling backends check in their `get_blob()`: msm (`msm_renderer.c:474`) and
asahi (`asahi_renderer.c:306`) with `ALIGN_POT(obj->base.size, getpagesize()) != blob_size` and a comment on why
the BO size is rounded up; i915, panfrost and panthor with `dobj->size != blob_size`. amdgpu checks only the
shmem blob (`drm_context_get_shmem_blob()`), since 3f8af0ac (MR !1383) ported only the shmem half of msm's bb8b2532.

## Options

A. Copy the msm/asahi check into `amdgpu_renderer_get_blob()`, right after the `obj->exported` check and before
   `amdgpu_object_set_res_id()`: the same comment, `ALIGN_POT(obj->base.size, getpagesize()) != blob_size`,
   the file's own `print(0, ...)` logging with the blob_id like its neighbours, `return -EINVAL`. About 10 lines
   with the comment. `util/macros.h` and `<unistd.h>` are already included.
B. A, plus `amdgpu_renderer_free_object()` on mismatch (what the earlier prototype did). The object was already
   removed from the blob table, so A leaves it in neither table until the process exits. But all five siblings and
   the `exported` early return just above leave it the same way. Freeing it here alone makes amdgpu differ from
   every sibling and from its own neighbour, and the general fix (return the object to the blob table, or free it
   on every early return, in every backend) is a separate change.
C. Make the common code stop trusting `args->size`: have `resource_map` report the mapped length, or set
   `res->map_size` from the backend. This protects every backend at once, but changes the interface between
   `virglrenderer.c` and all backends (vrend and venus paths too) for a bug the project already handles per backend.

Choice: A. Evidence of the maintainers' preference: Demi's 3f8af0ac ported msm's check into amdgpu as is ("This is
the same check that was previously added for the MSM renderer."), reviewed and merged; Dmitry's bb8b2532
(MR !1124) added the GEM check to msm as a plain early return without freeing, and his 0a13497 rounded the BO
size up to a page and added the comment; the asahi backend (f605259, 2025) copied that msm block verbatim. Not using the overflow test of the prototype: no sibling has it, and the BO
size comes from GEM_NEW's alloc_size, which `amdgpu_bo_alloc()` must have satisfied.

Real guests keep working: Mesa's amdgpu virtio winsys passes the same `alloc_size` to GEM_NEW and to
RESOURCE_CREATE_BLOB (`amdgpu_virtio_bo.c`), and the guest kernel rounds the blob size up to a page, which is
exactly what the ALIGN_POT check accepts. Imported dmabufs don't go through `get_blob()`.

## Commit

One commit, author faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no Signed-off-by (we can't
certify the DCO under a pseudonym; 146 of the last 200 merged commits carry none, e.g. 9368c896, 375e6cb9,
3a57c89), no Co-authored-by. Subject in the file's style, e.g. `drm/amdgpu: Validate blob size of GEM objects`.
Body: what the guest controls, what map/unmap/map_fixed then do, "same check as msm and asahi", and
`Fixes: 471447c8b35d ("drm/amdgpu: implement resource_map")`. The check was missing since d27e04e8be6a, but
before resource_map an amdgpu blob was mapped through its dmabuf, whose mmap the kernel bounds by the buffer
size, so only 471447c (first in 1.3.0) made the mismatch reach host memory; this tag tells packagers that 1.3.0
needs it and 1.2.x doesn't. Open question for the council: add a "Found by ..." line as 9368c896/375e6cb9 do, or
keep the finding's provenance and AI disclosure in the MR text only (my preference: MR text only).

## Tests

No in-tree test: the in-tree DRM fuzzer (`tests/fuzzer/virgl_drm_fuzzer.c`) needs a real render node and only
creates the shmem blob, and nothing mocks an amdgpu device; adding such a framework for one check is new machinery. Proof instead: the existing out-of-tree harness (real
`libvirglrenderer.a` with ASan/UBSan, libdrm_amdgpu mocked at the ioctl boundary) on three arms of the exact tree
(main, main + fix, fix reverted): blob larger than the BO (unmap removes the adjacent page), blob smaller than the
BO with `map_fixed` (canary past the slot overwritten), the 157-byte fuzzer input, and the must-keep-working
cases (exact page-sized BO, 256-byte BO with a 4096-byte blob, exact 64 KiB BO with map_fixed, shmem blob). Then
the CI jobs that cover this file, in their own image: `debian/x86_64_build_amdgpu` (build) and
`mesa check meson` (meson test), on main and on the branch.

## MR text

Lead: what a guest can do to the host process. Then the security grounds in virglrenderer's terms (attacker: a
guest given an amdgpu native context, controlling GEM_NEW's alloc_size and the blob size; boundary: guest to the
VMM process that hosts virglrenderer; precondition: amdgpu-experimental build, the VMM maps blobs through
virglrenderer, QEMU 11 with drm_native_context=on as the one checked example; shown: harness results on 1.3.0 and
main). Then the fix in one sentence, the verification with folded traces, one line that no Qubes OS release ships
this code, why no Signed-off-by, the Models used line and an AI-assistance line.

Out of scope (tracker only): orphaned objects on get_blob early returns in all backends; finding F05 (shmem NULL).

## Decision after council round 1 (anthropic/claude-opus-5-5, refusal fallback for anthropic/claude-fable-5-2)

Option B. The lookup removes the object from the blob table and only GEM_NEW inserts into it, so the `exported`
return above can't be reached and A would add the first reachable return that orphans an object. 7251c124
(Suggested-by and Reviewed-by the amdgpu maintainer, !1409) frees only what the context still holds, so the new
rejection frees the object with the file's own `amdgpu_renderer_free_object()`. msm and asahi keep their plain
return; that goes to the tracker. Every critic point is answered in round-1/RESPONSES.md.

- Commit: `drm/amdgpu: Validate blob size of GEM buffers`; what the guest controls, the effects, the same check
  as msm and asahi, the free; a provenance line as this repository writes it ("Found by ...");
  `Fixes: 471447c8b35d`, explained by one sentence on `resource_map()` mapping the GEM buffer's own size.
- AI policy (C0.5): none in README.rst or docs/; AI-disclosed commits merged (9368c896, 1b4259cc, 375e6cb9,
  54b362cd, ec7b7cd9). Channel: GitLab MR (needs a freedesktop account with fork rights); fallback mail to
  virglrenderer-devel@lists.freedesktop.org.
- Tests: the harness on main, main + fix, fix reverted, 1.3.0 and 1.3.0 + fix; over-size unmap, under-size
  map_fixed, the fuzzer input, non-page-aligned size, shareable exact and mismatched, GEM buffer over 4 GiB,
  controls (exact, page-rounded, map_fixed exact, shmem), leak detection on the rejection path (also on the
  no-free draft). CI jobs `debian/x86_64_build_amdgpu` and `mesa check meson`; local clang `-Dwerror=true`
  builds of the amdgpu renderer with and without `-Dvrend=false`; clang-format on the hunk.
- No lab host has an AMD GPU: the MR is a Draft with one sentence on what is untested.
- MR title `Draft: drm/amdgpu: Validate blob size of GEM buffers [sec:mid]`. Visible: what breaks, security
  grounds with preconditions (AMD GPU, the `amdgpu-experimental` build option, a VMM that maps blobs; QEMU 11
  with `drm_native_context=on` from reading), the fix, one verification sentence with the proof link, the
  untested sentence; folds per run; `Models used:` line; `Written with AI assistance.` No Qubes line and no
  Signed-off-by note in the MR (both stay in the proof README and the queue notes).

## Rebase onto 8b5ac358 (14 Dec, 17:31 UTC, anthropic/claude-opus-5-5)

Upstream main moved to 8b5ac358 (six vkr/Vulkan commits, nothing under src/drm). The commit was cherry-picked
unchanged: same patch-id and message, new commit 3e917e43, tree 798e8e38. The decision above stands; the shape
round (round 5) and the proof run are repeated on this tree.
