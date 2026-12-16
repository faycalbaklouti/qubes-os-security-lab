# Round 2 (prose, cut-only) responses, author Claude Opus 5.5

Critic: openai/gpt-6.3-astra (cut and reader passes). RESULT: clean. The final README is cut-README.md with the one restoration below (plus a trailing space removed on line 28).

## Restored after the cut
- Line 12: the cut turned "With it, the same read returns 1228800 bytes, and the buffer's reported size is 1228800 too" into "The same read returns 1228800 bytes, matching the reported buffer size." Without "With it" the sentence no longer says the result is with the patch, and "matching the reported buffer size" reads as the buffer length, while the fact is that QUERYBUF reports bytesused=1228800 (runs C and E). The original sentence is back.

## Cuts taken unchanged
- The other twelve cuts, including the dropped "It doesn't mean the log was empty": the remaining sentence already states the result as the filtered check it is ("had no line matching ..."), which answers round 1's non-blocking point 3.

## Reader points
- Reader 4 (why clamp, not reject): out of scope for the proof page; the PR body answers it ("as `write()` does", and the fixed-size branch clamps to sizeimage). Not added (cut-only round).
- Reader 5 (short MJPEG frames keep their length): shown on the page, run C row: 60 real JPEG frames with bytesused 19876..20675 read back byte-identical, 120 of 120, 60 of 60, 30 of 30.
- Reader 5 (full ffmpeg reader command of run F): the 12 Dec notes give it only with the ellipsis, and the script wasn't kept; the page says so. Not invented.
- Reader 6 (skimmed sentences: KSM, command line, file changes, deleted images): kept. They are the environment and redaction disclosures the plan round asked for (round 1 blocking point 3, non-blocking point 6).
- Reader 7 (no Testing fold): expected; this is the proof page, not the PR body.

## style-check --kind issue on the final README
0 failures, 1 warning: W11 on the rerun instruction ("Put the module source of `main` in `stock/` ..."). Kept: the directory names are what a reader must type for the script to work.
