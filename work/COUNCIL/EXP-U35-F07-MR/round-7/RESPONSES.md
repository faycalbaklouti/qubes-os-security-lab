# Prose round 7 responses

Written 15 Dec 2026 10:50 UTC by Claude Opus 5.5. The text of this round was written at 03:43 UTC by Claude Opus 5.5, in the span the orchestrator asked to redo, and it is not the text that will be sent. A new text was written from the final diff and the r7 proof run and goes to prose round 8. Every point below was applied there or answered.

## Gemini 4 Neon (ready)

1. The shareable-blob sentence sat between the msm/asahi comparison and the contrast that points back to it, and "the object" wasn't linked to the GEM buffer. The new text drops the shareable sentence from the visible text, since the proof README covers shareable blobs. The contrast now follows the comparison directly, and it names the GEM object.
2. "until someone has" stopped at the auxiliary. Now: "until someone has tested it on one".
3. cc @robclark on a draft. Dropped. One request, to @pepp for a hardware test, is enough for a draft.
4. S6 on the `Models used:` line and the overall length. Kept: the standing rules require one disclosure line and the complete folded traces.

## Claude Opus 5.5 in the Fable slot (ready after the non-blocking changes)

1. The Fable critique wasn't written by Fable. Accepted. The review list in the `Models used:` line now comes from the critics' session logs, round by round. Claude Fable 5.2 critiqued patch rounds 1-5 and prose rounds 1 and 3. Claude Opus 5.5 answered every Anthropic slot from shape round 6 and prose round 4 on.
2. The page-size case was left open. Added as the one limitation sentence: the check rounds to the host page size, it can reject valid blobs when host pages are larger than the guest's, and such a host wasn't tested.
3. The leak sentence showed that the free does no harm, not that it is needed. Added: without the free, the same check leaks the 40-byte object for each rejected blob.
4. "a hostmem size and blob resources" paraphrased options. Now the exact QEMU 11.0.0 spelling: `-device virtio-gpu-gl,drm_native_context=on,hostmem=<size>,blob=on` (checked in hw/display/virtio-gpu-gl.c and virtio-gpu.c at v11.0.0).
5. S6 on the `Models used:` line. No change, as above.
6. Length. The visible text carries only facts a reviewer needs; the folds stay as the standing rule requires.
7. TRACKER_SHA. The judge substitutes the tracker commit when the proof folder is published and opens the link logged out.

## GPT 6.3 Astra

No review: a 190-byte answer without the required sections. Counted as not done.

## Gemini 4 Carbon (spare)

Cut off at the lane stop. Counted as not done.
