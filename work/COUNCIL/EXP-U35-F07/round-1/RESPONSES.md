# Round 1 responses (plan), EXP-U35-F07

Author of these responses and of everything after round 1: anthropic/claude-opus-5-5, running as the refusal
fallback of anthropic/claude-fable-5-2 (Fable declined at 14:59Z; transcript /srv/lanes/EXP-U35-F07-FABLE/out.jsonl).
Code facts below were checked at upstream main 9dd172116e79 in the lane checkout.

Outcomes: FIXED (changed in the plan, the code or the text), REJECTED (reason and evidence), OUT OF SCOPE
(own tracker item, not folded in).

## Decision on the option: B

Two critics chose B, one chose A. B wins on evidence:
- `amdgpu_retrieve_object_from_blob_id()` removes the object from the blob table (drm_context.c:466), and only
  GEM_NEW inserts into it (amdgpu_renderer.c:558). `exported` is set only at :455, after that removal, so the
  `exported` early return at :424 can't be reached. A would add the first reachable return that orphans an object.
- 7251c124 ("drm: context: Free objects when context destroyed", Suggested-by and Reviewed-by Pierre-Eric
  Pelloux-Prayer, MR !1409) makes the context free every object it still holds at destroy time. An object rejected
  here is in neither table, so that cleanup can't reach it: the `amdgpu_object` and the libdrm BO struct stay
  allocated in the VMM process after the context is gone.
- The fix is one line with the file's own `free_object` callback, `amdgpu_renderer_free_object()`, which is static
  and defined above `get_blob()`. msm and asahi keep their plain return; their orphaning is older than 7251c124
  and goes to a tracker note (below), not into this commit.

## openai/gpt-6.3-astra

B1 leak on rejection: FIXED. B chosen as above.
B2 "real guests keep working" beyond the evidence: FIXED. The claim is now scoped: GEM_NEW stores the guest's
  unrounded `alloc_size` (amdgpu_renderer.c:548), Mesa's amdgpu virtio driver passes the same `alloc_size` to the
  blob and the guest kernel page-aligns the blob size (from reading, not run), and the harness accepts exact and
  page-rounded sizes. A host page size larger than the guest's is treated as on msm and asahi and is not tested;
  that goes in the proof README's untested list, not in the MR.
B3 mocked device only: FIXED by decision. No lab host has an AMD GPU (lspci on all six lab hosts at 15:28Z:
  Amazon VGA or ASPEED only), so the real-hardware run isn't possible. Per AGENTS 6a the MR is opened as Draft
  and says plainly in one visible sentence what is untested. The queue item names what would unblock a ready MR
  (an AMD GPU host running Mesa's amdgpu driver against the patched library, then QEMU 11 with
  `drm_native_context=on`).
B4 "1.3.0 needs it and 1.2.x doesn't": FIXED. Dropped from every text. The `Fixes:` tag stays on 471447c8b35d,
  with one clause in the commit body on why: before it, every map path in virglrenderer.c (at 471447c8b35d^)
  mapped, reported and unmapped `res->map_size` through the exported dmabuf, which the kernel bounds; only the
  backend `resource_map()` maps the GEM buffer with its own size. 471447c8b35d is first in 1.3.0
  (`git tag --contains`). The fix is also tested on 1.3.0 (it applies with a 2-line offset).
N1 norms files are Qubes-only: FIXED. The MR text is sized by this repository's merged security MRs (!1637
  three sentences, !1639 the commit message, !1383 one sentence).
N2 placement and error handling: no change needed; same position as msm_renderer.c:474 and asahi_renderer.c:306,
  `print(0, ...)` with `PRIu64` like its neighbours, `-EINVAL`.
N3 overflow claim (W4, T7): FIXED with the real bound. `virgl_renderer_resource_create_blob()` rejects
  `args->size == 0` before `get_blob()`, so if `ALIGN_POT()` wrapped to 0 it can't match; no extra branch.
N4 problem sentence (W1, S6, S11): FIXED in the commit message and MR text (two sentences, named agents).
N5 QEMU "checked" (W1, S4, T7): FIXED: "from reading QEMU's source; not run".
N6 "three arms" internal term: FIXED: texts say "on main, with the fix, and with the fix reverted".
N7 proof link and visible comparison: FIXED: one result line visible, folds per run, proof folder link.
N8 commit vs MR: FIXED. One commit, `drm/amdgpu:` subject, no Signed-off-by or Co-authored-by. Provenance line
  in the commit body as the repository does it ("Found by Claude Opus 4.8." in 9368c896, 1b4259cc, 375e6cb9;
  `Assisted-by:` in ec7b7cd9), full Models line in the MR.
N9 Signed-off-by note and Qubes line: FIXED (dropped from the MR, see Gemini B3).
N10 one defect: FIXED. One MR; F05 (shmem NULL) and the sibling orphaning stay out.

## ai-gateway/gemini/gemini-4-neon

B1 leak: FIXED (B). LSan: the harness runs the rejection cases with leak detection on the fix tree and on the
  earlier no-free draft, to show the object is freed.
B2 MR title missing: FIXED: `Draft: drm/amdgpu: Validate blob size of GEM buffers [sec:mid]`; commit subject
  without the tag. Draft per astra B3.
B3 Qubes line and Signed-off-by note in the MR: FIXED (dropped). README.rst has no DCO rule, 146 of the last 200
  merged commits carry no Signed-off-by, and the Qubes fact doesn't help a virglrenderer merge decision (D1.2).
  This deviates from the brief's step 4 on purpose; the Qubes fact goes into the proof README and the queue item,
  and the queue notes tell the judge what to answer if a maintainer asks for a sign-off.
B4 untested sentence, Draft call, proof link, 1.3.0: FIXED (astra B3, B4, N7). Pre-fix results on 1.3.0 and main;
  post-fix results on 1.3.0 and main.
B5 preconditions and how common: FIXED. The grounds name: an AMD GPU on the host; virglrenderer built with
  `-Ddrm-renderers=amdgpu-experimental` (empty by default, meson_options.txt); a VMM that maps blobs through
  `virgl_renderer_resource_map()` or `_map_fixed()`, with QEMU 11's `drm_native_context=on` plus hostmem and blob
  as the example read in source; all opt-in.
B6 CI coverage misstated: FIXED. `mesa check meson` builds without amdgpu and only shows the default build and
  unit tests still pass; `debian/x86_64_build_amdgpu` is the CI job that compiles this file. Added local builds of
  the amdgpu renderer with clang and `-Dwerror=true`, with and without `-Dvrend=false`. The proof run adds these
  harness cases: shareable GEM blob (exact accepted, mismatched rejected), non-page-aligned blob size, a GEM
  buffer over 4 GiB, and leak detection on the rejection path. The hunk is checked with clang-format against
  `src/drm/.clang-format` (present at 9dd172116e79).
N1 provenance in the commit body: FIXED (astra N8).
N2 Fixes tag: FIXED (astra B4); one tag, not both: d27e04e8be6a would send packagers of 1.1 and 1.2 to a change
  that has no effect there.
N3 PRIu64 and size 0: already `PRIu64`; size-0 argument adopted (astra N3).
N4 tests/ wording: FIXED: "the in-tree DRM fuzzer needs a real render node and only creates the shmem blob".
N5 exact disclosure lines and scrubbing: FIXED. Exact `Models used:` line from the lane records; no lab names,
  lane IDs, "F05", "three arms", KSM or boot IDs anywhere in the MR, folds included.
N6-N9 D0 points (W9 terms, S6/S11/S3, S6/W7, W1/T1/W10/T5): FIXED in the commit message and MR text: "GEM
  buffer" and "the VMM process" throughout, 12-character hashes, no first names, the effect first.

## anthropic/claude-fable-5-2

B1 no real-driver run, no Draft decision: FIXED by decision (astra B3). The vtest route still needs an AMD GPU;
  none is available. Draft MR with the visible sentence about what is untested.
N1 size by this repository: FIXED (astra N1).
N2 Qubes line: FIXED (dropped). N3 Signed-off-by note: FIXED (dropped; answer only if asked).
N4 tests/ wording: FIXED (Gemini N4).
N5 B's rejection rested on wrong statements: accepted; that is why B is chosen (see top). Correction taken: the
  kernel BO goes when the context's device fd closes (`amdgpu_device_initialize2(fd, false, ...)`, :1209, and
  `amdgpu_device_deinitialize()` in destroy); what outlives the context is the two userspace structs.
N6 author address: REJECTED for this lane. The brief sets the author to the GitHub noreply identity, and the
  posting account and channel are the judge's. Recorded in the queue notes: if the judge posts from a freedesktop
  GitLab account, re-author with that account's address (the tree hash, which the shape review records, doesn't
  change); if the channel falls back to mail, AGENTS section 7 sets the Proton identity.
N7 MR title: FIXED (Gemini B2), using "GEM buffers" per N15.
N8 AI policy gate: FIXED in PLAN.md: no AI policy in README.rst or docs/, AI-disclosed commits merged
  (9368c896, 1b4259cc, 375e6cb9, 54b362cd, ec7b7cd9).
N9 how it gets posted: FIXED in the queue item: needs a freedesktop GitLab account with fork rights, obtained
  without getting around any verification step; fallback is the patch by mail to
  virglrenderer-devel@lists.freedesktop.org (README.rst names the list); tracker publication either way.
N10 QEMU wording: FIXED (astra N5). N11 1.3.0 + fix arm: FIXED (astra B4).
N12 Fixes clause: FIXED (astra B4). N13 proof link: FIXED (astra N7).
N14 problem sentence: FIXED (astra N4). N15 W9 terms: FIXED (Gemini N6).
N16 "the buffer's real size": FIXED: the object size is the `alloc_size` the guest gave GEM_NEW.
N17 duplicate check at posting time: FIXED in the queue notes.
N18 decisions that stand: noted, no change.

## Out of scope, tracker notes (not in this MR)

- msm and asahi leave the looked-up object in neither table when their size check fails (and i915, panfrost,
  panthor on their checks); a general fix belongs to all backends at once.
- F05 (NULL shmem before the shmem blob) stays its own item.
