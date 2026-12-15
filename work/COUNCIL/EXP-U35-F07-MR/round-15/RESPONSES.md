# Prose round 15 responses, EXP-U35-F07-MR

Round 15 checked the new layout of the merge request text under the 15 Dec rule: testing and verification moved from the visible text into a bold `Testing and verification` spoiler above the three plain trace folds. The folds, the `Models used:` line and the disclosure line are byte-identical to round 14.

Written 15 Dec 2026 21:40 UTC by Claude Opus 5.5, the writer the 15 Dec rule names while Fable 5.2 is unavailable (writer gate, family.note 21:07:46Z).

RESULT: blocking (3 valid critiques, 2 blocking points). Both blocking points are the same factual error, which I introduced in this round, and the source shows it. So it is fixed, not arbitrated, as in rounds 9 and 10. All three critics chose option B of PLAN.md's last section. Round 16 confirms the fixes.

## GPT 6.3 Astra (ready after the non-blocking changes)

NB1, the security-grounds clause "in a harness that calls virglrenderer the way a VMM does, with GPU access mocked": rejected. The clause says on what the effects were shown, which D4.1 asks the grounds to carry ("what was shown, on what"), and D2.1 item 2 allows "one short factual clause of what was shown". It names no test step. It tells a maintainer that the effects came through the public entry points a VMM calls, not through internal functions, and the linked README says the same on line 32 ("through the calls a VMM makes, with GPU access mocked"). Rounds 8 to 14 passed the clause unchanged, and Neon and Carbon found nothing in it to move.

NB2, "No host with larger pages than the guest was tested either.": accepted. Carbon NB1 and Neon NB1 raised the same point. The sentence is now "Nothing ran on a real render node or with a QEMU guest, and I didn't test a host with larger pages than the guest." It is active, has no adverb that points outside the fold, and states the untested scope inside the spoiler, as Neon asked.

Title and scope, cause and fix, verification and Draft, fact preservation, fixed submission text: no change asked, none made.

Repository evidence: accepted as a note. The spoiler, the title suffix and the disclosure line follow our submission rules (AGENTS.md 6a and 7b, description skill D2.1 and D2.6), not a virglrenderer preference. PLAN.md's last section now says so. The implementation choices rest on the repository evidence in PLAN.md's earlier sections.

## Gemini 4 Carbon (blocks submission)

B1, "The harness mocks libdrm and libdrm_amdgpu at the ioctl boundary, so it needs no GPU.": accepted, a factual error. `harness/fuzz_drm.c` defines the libdrm and libdrm_amdgpu functions that virglrenderer calls (`drmOpenWithType` at line 129, `drmCommandWriteRead` at 290, `drmIoctl` at 306, `amdgpu_device_initialize2` at 406, `amdgpu_bo_alloc` at 516, `amdgpu_bo_free` at 537, `amdgpu_bo_export` at 550, and the rest up to line 761), and `run-harness.sh` links neither library (`LIBS_PKG` on line 28). The linked README says the mock "replaces libdrm and libdrm_amdgpu" (lines 60 and 131), and so does `run-harness.sh` (lines 4-5). The sentence is now "A mock replaces libdrm and libdrm_amdgpu, so the harness needs no GPU." The loose phrase came from this lane's SUMMARY.md, which is corrected too. PLAN.md's last section notes it for the older Tests section, which keeps its wording as plan rounds 7 and 8 judged it.

NB1: accepted, as Astra NB2 above.

NB2 to NB6 (the boundary between visible text and spoiler, fact preservation, the code decisions, title, folds and trailers, the D0 pass): no change asked, none made.

## Gemini 4 Neon (blocks submission)

B1, the same sentence as Carbon B1: accepted and fixed, as above. Neon's point that the old wording suggests real libdrm_amdgpu allocation and handle code ran under the harness and LeakSanitizer is right. The LeakSanitizer result covers virglrenderer's objects, with the mock's allocations in place of libdrm_amdgpu's.

NB1, the same sentence as Astra NB2, with both untested environments named together: accepted, as above.

NB2, move "I showed both effects on 1.3.0 and main in a harness ..." to the end of the grounds paragraph: accepted. The QEMU precondition sentences now stay together, and the paragraph ends with what was shown, in the slot order of D4.1. The sentence itself is unchanged.

NB3, the passive CI-image sentence and the repeated opener: accepted. The spoiler's first paragraph now ends "I built and ran everything in the project's CI image.", and the CI paragraph starts "The amdgpu build job passed on main and on main with the patch."

## Changes for round 16

`mr-r12/testing.md`: four sentences (the mock, the CI image, the CI paragraph opener, the untested scope). `mr-r12/mr-body.visible.md`: one sentence moved to the end of the grounds paragraph, unchanged. `mr-r12/mr-body.md` assembled again from the same parts; the title, the three folds and the trailer lines are unchanged (checked against round 14 and the round-15 input with diff). Checker: 0 failures, 1 warning (S6 on the one-line `Models used:` disclosure, kept by rule).
