# PLAN: virglrenderer amdgpu, check the blob size of GEM-backed blobs

Written 15 Dec 2026 09:53 UTC by Claude Fable 5.2 from virgl/virglrenderer main 00f0626ffb5f (still the upstream head
at 10:29 UTC). Revised by Claude Opus 5.5 after plan rounds 7 and 8 (answers in round-7/ and round-8/RESPONSES.md).
Fable 5.2 wasn't answering, and the 15 Dec rule allows Opus 5.5 to write while it is down.

## Problem

A guest picks the size of a GEM buffer and the size of the blob it makes from that buffer separately. The amdgpu
renderer never compares the two. The two mapping paths then use the sizes differently:
- Blob larger than its buffer: `virgl_renderer_resource_map()` maps the buffer but reports the blob size to the VMM.
  `virgl_renderer_resource_unmap()` then unmaps the blob size, which can remove VMM mappings past the buffer.
- Buffer larger than its blob: `virgl_renderer_resource_map_fixed()` maps the whole buffer with MAP_FIXED. That covers
  VMM memory past the slot the VMM reserved for the blob.

## Owner

`amdgpu_renderer_get_blob()` owns the check. It is the only function that sees both the guest's `blob_size` and
`obj->base.size`, and every sibling checks there. msm (`msm_renderer.c:474`) and asahi (`asahi_renderer.c:306`) use
`ALIGN_POT(obj->base.size, getpagesize()) != blob_size` with a comment on the rounding. i915, panfrost and panthor
compare the size exactly. amdgpu has only the shmem half: 3f8af0ac (!1383) ported the shmem check of bb8b2532 (!1124)
and left out the GEM one. `ALIGN_POT` and `getpagesize()` come from headers the file already includes (`util/u_math.h`,
`<unistd.h>`). The file logs with `print(0, ...)` and has `amdgpu_renderer_free_object()`. The change is one hunk
between the `exported` test and `amdgpu_object_set_res_id()`, where msm and asahi have theirs.

## Options

A. The msm/asahi block as it is, with the `print(0, ...)` of this file and `return -EINVAL` (10 lines). But the lookup
   has already removed the object from the blob table, so the return drops it. LeakSanitizer reported one 40-byte
   allocation from `amdgpu_object_create()` for each rejected blob. The buffer is released by the same destructor, so
   it stays too (from the code; the mock doesn't measure GPU memory). The five siblings return the same way today.
B. A plus `amdgpu_renderer_free_object(dctx, &obj->base)` before the return (11 lines). No leak. The object is in
   neither table, so the destructor is all that `drm_context_free_object()` would run here. amdgpu then differs from
   msm and asahi by one line, and the commit message says why.
C. A plus putting the object back in the blob table. No leak and no direct destructor call. The object stays
   available for another lookup or for context teardown, which the header comment on get_blob doesn't promise
   (`virgl_context.h:104` calls it "a one-time thing").
D. Fix it in common code: make the map report what it mapped. That changes the contract for every renderer, and all
   five siblings reject at creation instead.

Choice: B. The maintainers placed this check per renderer three times (bb8b2532 !1124, 0a13497d !1130, f6052597
!1541), with no shared helper and no interface change. No get_blob frees on this path yet, but the code around it
points to freeing: 7251c124 (!1409, suggested by the amdgpu maintainer) frees objects a context still holds,
1b4259cc (!1637) frees on every return of the dispatcher, and `amdgpu_ccmd_gem_new()` releases its buffer when a later
step fails. The plain return of the siblings stays out of this patch as its own tracker note. No overflow test: no
sibling has one, and `blob_size == 0` is refused earlier (`virglrenderer.c:1379`), so a wrapped `ALIGN_POT` still
mismatches.

Must keep working: an exact page-sized buffer and blob; a 256-byte buffer with a 4096-byte blob (Mesa passes one
`alloc_size` to GEM_NEW and to the blob, and the guest kernel rounds it with `PAGE_ALIGN`); a 64 KiB buffer through
map_fixed; creating a shareable blob; creating a blob over 4 GiB; the shmem blob (every harness case creates it
first); the meson tests and the amdgpu CI build. Accepted limit, shared with msm and asahi: on a host whose pages are
larger than the guest's, small buffers are refused, because the check rounds to the host page. The MR says so.

## Commit

One commit, `drm/amdgpu: Validate blob size of GEM buffers`, author faycalbaklouti
<133955468+faycalbaklouti@users.noreply.github.com>. The body is the one Claude Fable 5.2 wrote: what the guest
controls, what map, unmap and map_fixed then do, the msm/asahi check, why it also frees.
`Fixes: 471447c8b35d ("drm/amdgpu: implement resource_map")`: the check was missing since d27e04e8be6a, but before
471447c8b35d (first in 1.3.0) these blobs were mapped through a dmabuf, whose mmap the kernel bounds. "Found by
fuzzing.": the finder's report shows a libFuzzer campaign found the 157-byte input first. Upstream credits AI findings
with a "Found by Claude Opus 4.8." line (9368c896, 375e6cb9, 1b4259cc) and AI help with the commit with one
`Assisted-by:` trailer (ec7b7cd9). Our commit checker refuses model names in the body. So the commit carries
"Found by fuzzing." and one `Assisted-by:` trailer for each model that wrote the code or the message:
`Claude:claude-opus-5-5` and `Claude:claude-fable-5-2`. The finding and review models are named in the MR's
`Models used:` line. No Signed-off-by (150 of the last 200 commits have none) and no Co-authored-by.

## Tests

No in-tree test: the in-tree fuzzer needs a real render node and creates only the shmem blob, and bb8b2532, 3f8af0ac
and 375e6cb9 each changed one `.c` file and nothing else. Proof uses the existing out-of-tree harness: the real
`libvirglrenderer.a` under ASan and UBSan, with libdrm_amdgpu mocked at the ioctl boundary. It runs on main, main with
the patch, the patch reverted, 1.3.0 and 1.3.0 with the patch, plus the LeakSanitizer comparison with option A. The
157-byte fuzzer input faults only on 1.3.0 in this harness, so it isn't used as a main reproducer. In the CI image I
run `debian/x86_64_build_amdgpu` and `mesa check meson` on main and on the branch, and `clang-format-diff` with
`src/drm/.clang-format`. The final run uses the commit that the shape round passes. I have no AMD GPU, so nothing runs
on a real render node or in a QEMU guest. The merge request is a Draft and says that plainly. A run on an AWS g4ad
instance is a follow-up for the orchestrator.

## Merge request text

Title `Draft: drm/amdgpu: Validate blob size of GEM buffers [sec:mid]`. Visible, in order:
1. what a guest can do to the VMM process, with no code names;
2. the security grounds, in three to five short sentences. The attacker is a malicious guest with an amdgpu native
   context, which controls both sizes. The boundary is the guest-to-QEMU boundary. The precondition is QEMU 11.0.0 or
   later with `drm_native_context=on`, `hostmem` and `blob=on`, all off by default, an AMD host GPU, and virglrenderer
   1.3.0 or later built with `amdgpu-experimental`. What was shown, on what: the harness with GPU access mocked,
   stated apart from what comes from reading the QEMU source. Only QEMU is named;
3. the cause, with 3f8af0ac in one clause; the fix and why it frees;
4. one table of three rows: the oversize blob, the undersize blob with map_fixed, the exact and page-rounded controls,
   with only what main shows;
5. what ran, with the proof link and "No Qubes OS release ships the amdgpu native context." next to it; the one
   limitation sentence (host page size); the one untested item (no AMD GPU, so no real render node or QEMU guest),
   with the request to @pepp and the Draft;
6. the Signed-off-by sentence: as a pseudonymous contributor I can't certify the DCO, so please take the patch over
   if the project needs one. The brief requires this and the Qubes OS sentence. The critics of round 7 call both
   noise for this project, which goes to the orchestrator.
Then three folds: the harness cases; LeakSanitizer and strace; the CI jobs and clang-format. Each fold opens with the
commands that produced it and holds the complete output of that run, minus host identity. Last come the
`Models used:` line and `Written with AI assistance.`

## Decision (after plan rounds 7 and 8)

Option B, unchanged since round 1. The code stays as it is, tree 16a0432c. In the commit message, only the trailers
change: the two Gemini `Assisted-by:` lines go (round 8, Neon B1). Everything else above is as decided in
round-7/ and round-8/RESPONSES.md. Next come a patch round on the amended commit, then the shape round on its tree,
then the final proof run on that commit, then the prose rounds on the MR text.

Patch round 9 (2c538391): clean, from GPT 6.3 Astra and Gemini 4 Neon. Both asked for a conditional `map_fixed`
sentence, as the `unmap` sentence and 9368c896 (!1637) have, so that one sentence changed (Claude Opus 5.5, 15 Dec
13:54 UTC). The result is commit ff1e0496 on main 00f0626f, with the tree still 16a0432c.

Prose rounds 8-11 (merge request text, Claude Opus 5.5 writing): the layout above stands. The rounds corrected
facts: QEMU 11.0.0 maps these blobs with `virgl_renderer_resource_map_fixed()` when built against virglrenderer 1.3.0,
and with map and unmap when built against 1.2.0 and run with 1.3.0 or later; its native context also needs an EGL
display. They also narrowed the leak-check scope to the two cases that ran, fixed the fold 2 comment on the strace
filter, and set the model line to "review by" and "harness". Round 10 was the arbiter round after four rounds, and
all three critics kept the layout.

## Merge request text: the testing spoiler (15 Dec rule; session 12, Claude Opus 5.5)

marmarek's steer of 15 Dec (16:58-17:13 UTC) and the user's rule (17:16 UTC) keep testing out of the visible text.
The visible part says what breaks, the security grounds, the cause and the fix, for the package maintainer. How it was
tested goes into a bold `Testing and verification` spoiler above the plain trace folds (description skill D1.2,
D2.1, D2.6). Prose round 14 (17:01 UTC) passed the text before the rule, and the checker of 17:25 UTC warns
`testing-visible` on it. Options:
A. Move only the testing paragraph into the spoiler. The result table stays visible, though D1.2 puts before/after
   results in the spoiler.
B. Visible: what breaks; the grounds, with their one clause on what was shown; the cause; the fix; the page-size
   limit, which is a property of the fix; one sentence on the missing AMD GPU run, the request to @pepp and the Draft;
   the DCO sentence. Spoiler: where and how the harness ran, the result table, LeakSanitizer, the CI jobs, what
   wasn't tested and the reading of Mesa's driver, then the proof link with the Qubes OS sentence. Folds, model line
   and disclosure line unchanged.
C. B, and also move the QEMU source-reading sentences into the spoiler. They say which effect a real VMM gets, so
   they are part of the precondition in the grounds, not testing.
Choice: B. It follows D1.2 and D2.6, keeps every fact that rounds 8-14 checked, and keeps the wording of the
sentences that stay visible. The Qubes OS sentence moves next to the proof link, where it says why a Qubes OS audit
holds the proof. The assembler gets the spoiler as its own part, between the visible text and the folds.
The spoiler, the title suffix and the disclosure line follow our submission rules, not a virglrenderer preference
(prose round 15, Astra). Prose round 15 also corrected a loose phrase: the harness doesn't mock at the ioctl
boundary, as the Tests section above says. `harness/fuzz_drm.c` defines the libdrm and libdrm_amdgpu functions
themselves (`drmIoctl`, `amdgpu_bo_alloc` and the rest), and neither library is linked.
