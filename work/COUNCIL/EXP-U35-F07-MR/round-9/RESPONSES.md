# Prose round 9 responses, EXP-U35-F07-MR

RESULT: blocking (3 valid critiques, 3 blocking points: Gemini 4 Neon 2, Gemini 4 Carbon 1; GPT 6.3 Astra 0, "ready after the non-blocking changes"). Every point is answered below and applied to the text that goes to round 10. The patch, the run and its logs are unchanged; only the MR text, the comment at the top of fold 2 (written by make_traces.py, not part of the run) and the proof README changed.

Written 15 Dec 2026 15:40 UTC by Claude Opus 5.5, the writer the 15 Dec rule names while Fable 5.2 is unavailable (writer gate, family.note 14:36:17Z).

Round count: this item is past the four rounds of the council skill. Rounds 4, 7 and 8 were incomplete (fewer than two outside families answered), and round 8 judged a text rewritten from the final diff. The blocking points of this round are factual errors shown by evidence (the strace output and QEMU's build checks), not questions of maintainers' preference that an arbiter could settle, so they are fixed. Round 10 also asks the critics which side the virglrenderer maintainers would take on any point still open, so it serves as the arbiter round the skill asks for.

## Gemini 4 Neon (blocks submission)

B1. The fold 2 comment ("A blob the patch rejects is never mapped, so its block shows only process exits.") contradicted the blocks below it. Accepted. In the raw strace output every case maps the 4 KiB shmem blob on fd 6 first, and the GEM buffer is fd 7. The filter in `run-harness.sh` matches only one-line `mmap` records. In two runs `strace -f` split the fd 6 call into `<unfinished ...>` and `<... mmap resumed>` (line 184 of `logs/harness/strace-patched-undersize-map-fixed.txt` and of `strace-reverted-oversize-unmap.txt`), so those two blocks have no fd 6 lines. The comment now says: fd 6 is the shmem blob every case maps first, fd 7 is the GEM buffer, the patched blocks have no fd 7 line, and why the two blocks miss their fd 6 lines. The run and its logs are unchanged (`diff -r` of the regenerated logs: identical).

B2. "A QEMU built against an older virglrenderer takes the map and unmap path" left out that the bug needs virglrenderer 1.3.0 or later at run time. Accepted, checked in QEMU v11.0.0 `hw/display/virtio-gpu-virgl.c`: `VIRGL_HAS_MAP_FIXED` is a build-time check on virglrenderer 1.3.0 (lines 44-45), DRM contexts need 1.1.2 headers for async fences (lines 1440-1468), and the mismatch reaches a mapping only from 471447c8b35d on (first in 1.3.0). The sentence is now "When built against an older virglrenderer and run with 1.3.0 or later, it uses `virgl_renderer_resource_map()` and the matching unmap instead." The proof README gives the header range (1.1.2 to 1.2.x) and says that older builds offer no DRM native context.

NB1. `map_fixed` is a QEMU field name, not the virglrenderer call. Accepted. Paragraph 2 names `virgl_renderer_resource_map_fixed()`, and table row 2 now says "map at a fixed address" in plain words, like row 1. The proof README's results table and must-keep-working list got the same change.

NB2. "Like msm and asahi, the check rounds ..." compared renderers with a check. Accepted: "As in msm and asahi, the check rounds to the host page size, ..."

NB3. "the Mesa amdgpu virtio driver" stacked four nouns. Accepted: "the amdgpu virtio driver in Mesa".

NB4. "one of its GPU buffers" put "its" right after "virglrenderer". Accepted: "one of the guest's GPU buffers", then "one of those buffers" in the next sentence.

## Gemini 4 Carbon (blocks submission)

B1. The same fold 2 comment. Fixed as in Neon B1, with the cause Carbon named (split `strace -f` records).

NB1. The older-build sentence seemed to contradict the 1.3.0 precondition. Fixed with Neon B2: the sentence now says "run with 1.3.0 or later".

NB2. "its" between the guest and virglrenderer. Fixed as in Neon NB4.

NB3. Table row 3 wasn't parallel with rows 1 and 2. Accepted: "4 KiB and 256-byte buffers as 4 KiB blobs: map, then unmap".

NB4. "For QEMU I only read the source." repeated the untested paragraph. Accepted. That sentence is gone. The QEMU sentence now opens with "From reading the QEMU source:", and the untested paragraph keeps the one statement that nothing ran with a QEMU guest.

## GPT 6.3 Astra (ready after the non-blocking changes)

1. Title: keep the prefix, the imperative subject, `Draft:` and `[sec:mid]`. No change.
2. "one of its GPU buffers": accepted, as Neon NB4.
3. The precondition sentence was too long (S6). Accepted, split in two: "The precondition is an AMD GPU on the host and virglrenderer 1.3.0 or later built with `-Ddrm-renderers=amdgpu-experimental`." and "QEMU also needs version 11.0.0 or later and `-device virtio-gpu-gl,drm_native_context=on,hostmem=<size>,blob=on`." The default-off sentence stays next to them.
4. Remove the ordinal references ("the path of the second effect"). Accepted. The QEMU sentences now name the two calls and say what the fixed mapping does ("which places the whole buffer at the slot of the blob"), with no "first" or "second". The build-time and run-time distinction and the source-only qualifier stay.
5. "The amdgpu renderer now does what msm and asahi do." (T6). Accepted: "Like msm and asahi, the amdgpu renderer now compares the blob size with the page-rounded size of the buffer and returns `-EINVAL` when they differ."
6. Name the build in the leak sentence (W8, T7). Accepted: "With the check but without the free, LeakSanitizer reported one 40-byte leak in each case."
7. Split the CI sentence. Accepted: "In the project's CI image, the amdgpu build job passed on main and on main with the patch. An extra amdgpu build with `-Dwerror=true` passed all nine Meson tests on both." Both `ci-*-amdgpu-werror-tests.log` files show "Ok: 9, Fail: 0".
8. Compare renderers with renderers in the limitation. Accepted in Neon's form, which keeps the check as the subject: "As in msm and asahi, the check rounds to the host page size, so on a host with larger pages than the guest it will reject some blobs that the guest considers valid." Astra's form ("amdgpu rounds") wouldn't say which part rounds.
9. Narrow the expectation (W4). Accepted: "I expect Mesa guests to pass the check when guest and host use the same page size."
10. Evidence placement (table, three folds, proof link, the Qubes OS sentence after the link, the sign-off sentence before the folds). No change, as Astra recommends.
11. Disclosure lines and the expected S6 warning. No change.
12. The prose studies describe Qubes OS and the virglrenderer precedents come from PLAN.md and the cross-family review. Noted; the wording changes above are editorial, as Astra says.

## Checks after the revision

`style-check --kind pr-body --repo virgl/virglrenderer` with the title: 0 failures, 1 warning (S6 on the `Models used:` line, which the disclosure rule keeps as one line). The proof README with `--kind issue`: 0 failures, the same warning. No host, lab, boot ID, lane or audit-ID string in the title, the body or the proof folder (the only hit is the variable names in the source of `run-all.sh`). The visible text has 783 words (750 before this revision): the split precondition sentence and the run-time qualifier account for the growth.
