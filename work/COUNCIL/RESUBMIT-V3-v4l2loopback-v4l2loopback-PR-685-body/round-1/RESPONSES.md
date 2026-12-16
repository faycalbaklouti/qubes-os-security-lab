# Body round 1 (prose, cut-only) responses, author Claude Opus 5.5

Critic: openai/gpt-6.3-astra (cut and reader passes). RESULT: clean. The final body is cut-body.md with the one restoration below; the final title is the input title.txt, not cut-title.txt.

## Restored after the cut
- Testing fold: the cut turned "I didn't test a kernel built without hardened usercopy" into "I didn't test without hardened usercopy." That is false: the proof page has runs with `hardened_usercopy=off` on the command line (boots D and E). The untested case is a kernel built without CONFIG_HARDENED_USERCOPY, so the sentence now reads "I didn't test a kernel built without hardened usercopy." (the original fact, split from the next sentence as the cut did).

## Cuts taken unchanged
- The five other body cuts (lead, reader sentence, formats sentence, vidioc_qbuf sentence, the fix sentence as an imperative) are taken as they are.

## Title cut rejected
- "Cap bytesused at buffer length when queuing output": rejected. On this repository a one-commit PR's title is the commit subject (qubes-description-quality D2.1), and the commit subject "Clamp bytesused of queued output buffers to buffer length" is the one in the shape-reviewed commit (code council round 2). Changing it would change the commit again for no reader gain; the reader of the title still understood it ("cap that size at the buffer's capacity").

## Reader points
- Reader 5 (why the buffer length and not sizeimage): for these formats there is no valid sizeimage to clamp to; the buffer length is what `write()` uses and what the frame buffer holds. The body says "as `write()` does"; no new sentence, since the round is cut-only.
- Reader 5 (default format after the fix): retested; the proof page has `poc-default` on the patched build with read() returning 1228800 and a clean dmesg. Not added to the visible text (cut-only round); the fold links the page.
- Reader 6 (skimmed the sizeimage sentence and the long ffmpeg command): both kept. The sizeimage sentence explains why only one branch needs the change; the ffmpeg command is the regression command a maintainer would rerun, and it sits in a fold summary.
- Title reader 5 (clamp vs reject): the sibling branch and `write()` clamp, so this one clamps too (PLAN.md option C).

## style-check on the final body
0 failures, 0 warnings (the cuts removed the W11 and T6 spans the draft had).

## After the round (16 Dec hold fix)
- The proof link only: the pipeline had pointed it at tracker 135db2a4; it is now PROOF_URL, for the new Claude-written proof folder proof-for-publish/v4l2loopback__v4l2loopback__685/ (council item RESUBMIT-V3-v4l2loopback-v4l2loopback-PR-685-proof). No other byte of the body changed.
