# Prose round 10 responses, EXP-U35-F07-MR

RESULT: blocking (3 valid critiques, 2 blocking points: GPT 6.3 Astra 1, Gemini 4 Neon 1; Gemini 4 Carbon 0, "ready after the non-blocking changes"). Both blocking points are about the same sentence in paragraph 2, and both are fixed. This round was also the arbiter round the council skill asks for after four rounds. On the open points, all three critics side with the same outcome: narrow the QEMU sentence to the build range QEMU accepts, and keep the rest of the text, its order and the three fixed items as they are. The text for round 11 follows that.

Written 15 Dec 2026 15:55 UTC by Claude Opus 5.5, the writer the 15 Dec rule names while Fable 5.2 is unavailable (writer gate, family.note 14:36:17Z).

## GPT 6.3 Astra (blocks submission)

B1. The precondition left out the EGL display, and "an older virglrenderer" included builds that can't offer the native context. Accepted. QEMU v11.0.0 `hw/display/virtio-gpu-virgl.c` sets `VIRGL_RENDERER_ASYNC_FENCE_CB` only with an EGL display and virglrenderer headers of at least 1.1.2 (lines 1437-1445). Without it, `drm_native_context=on` fails with "drm requires egl display and virglrenderer >= 1.2.0" (lines 1457-1474). virglrenderer has no 1.1.2 release (tags 1.1.1, 1.2.0, 1.3.0), so 1.2.0 is the only release in that window. Paragraph 2 now reads "For QEMU, that means 11.0.0 or later with an EGL display and `-device virtio-gpu-gl,drm_native_context=on,hostmem=<size>,blob=on`." and "When built against virglrenderer 1.2.0 and run with 1.3.0 or later, it uses `virgl_renderer_resource_map()` and the matching unmap instead." The proof README says the same and quotes QEMU's error message.

NB1. "The filter reads only complete lines" described the whole filter. Accepted: "The filter records a shared mapping only when its address is on the same line as mmap()."
NB2. "signals and process exits": accepted, now "SIGSEGV and exit records", which is what `run-harness.sh` selects.
NB3. README line 3, "one of its GPU buffers": accepted, now "one of the guest's GPU buffers".
NB4. README line 3, "the fix sent upstream": accepted, now "the proposed fix". Nothing has been sent.
NB5. README line 42, "Like msm and asahi, the check": accepted, now "As in msm and asahi, the check".
NB6. README line 42, "real guests don't send one": accepted. The sentence now says only what the source shows: "From reading their source, the guest kernel and the vtest transport in Mesa round the blob size up to a page."
NB7. README line 92, "two rejected blobs and one accepted blob per tree" didn't fit the unpatched trees, where all three are accepted. Accepted: "The leak check runs two blobs that the patch rejects and one valid control blob per tree, with LeakSanitizer on."
NB8. README line 132, "the Mesa amdgpu virtio driver": accepted, now "the amdgpu virtio driver in Mesa".
NB9-NB12 (title and opening, cause and remedy, evidence, placement, folds and disclosure): keep as they are. No change.

## Gemini 4 Neon (blocks submission)

B1. The QEMU sentence named "an older virglrenderer" where QEMU accepts only a narrow build range, and the README used the same words for something else. Accepted and fixed as in Astra B1. The MR and the README now both name virglrenderer 1.2.0, the only release between the async-fence check (1.1.2 headers) and `VIRGL_HAS_MAP_FIXED` (1.3.0 headers). I use the release number instead of "1.1.2 to 1.2.x" because no 1.1.2 or 1.2.x release after 1.2.0 exists, and QEMU's own error message says ">= 1.2.0".

NB1. The EGL display was missing, and "QEMU also needs version 11.0.0" made QEMU need a version of itself. Accepted. The precondition sentence now ends with "and a VMM that exposes the native context to the guest", and the next sentence says "For QEMU, that means 11.0.0 or later with an EGL display and ...".
NB2. The fold 2 comment should say that a skipped `mmap()` also hides its `munmap()`. Accepted: "When strace -f splits a call between threads (\"<unfinished ...>\"), the address comes on a later line, so the filter skips that mmap() and its munmap()". "SIGSEGV" as in Astra NB2.
NB3-NB5 (README pronoun, comparison, noun stack): fixed, as in Astra NB3, NB5 and NB8.

## Gemini 4 Carbon (ready after the non-blocking changes)

NB1. Narrow the older-build reference: fixed as in Astra B1 and Neon B1.
NB2. "a default build has no DRM renderer" could be read as a QEMU build. Accepted: "a default build of virglrenderer has no DRM renderer".
NB3. The fold 2 comment should say the `munmap()` is dropped too: fixed as in Neon NB2.
NB4. The two text writers are listed in a different order in the MR and in the README. Rejected: each line lists first the model that wrote most of that document. The merge request text was written again from the final diff by Claude Opus 5.5 on 15 Dec, after Claude Fable 5.2's revision of 14 Dec. The proof README is Claude Fable 5.2's rewrite of 14 Dec, with facts updated by Claude Opus 5.5.

## Change of my own

The `Models used:` line said "tests ... using a GPU mock by Gemini 4 Carbon and Claude Opus 5.5". The transcripts show that `verify_virgl.c`, the program with the cases, has the same two authors as the mock (Gemini 4 Carbon first, then edits by Claude Opus 5.5). The line now says "using a harness by Gemini 4 Carbon and Claude Opus 5.5", in the MR and in the README. The set of models in the line is unchanged.

## Checks after the revision

`style-check --kind pr-body --repo virgl/virglrenderer` with the title: 0 failures, 1 warning (S6 on the `Models used:` line). The proof README with `--kind issue`: 0 failures, the same warning. No internal name in the title, the body or the proof folder. The regenerated logs are byte-identical to the run's (`diff -r`); traces.md differs only in the fold 2 comment.
