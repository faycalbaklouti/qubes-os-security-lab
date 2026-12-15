# Responses to council round 6 (mail), EXP-U33-F01

Round 6 reviewed `inputs/mail-r6.txt` (Claude Fable 5.2, revised by Claude Opus 5.5). Gemini 4 Neon and Gemini 4 Carbon returned reviews with no blocking points ("ready after the non-blocking changes"). GPT 6.3 Astra stopped after one routing sentence again (97 s, no sections), so the round has only one model family and is incomplete. Round 7 runs on the revised text with the same three critics. Claude Opus 5.5 wrote these answers and the round-7 artifact `mail-r7.txt` (sha256 `f6c636d364a9d1336ea718e93b22a99bdcecbb16fd9c1016631ef51ad81c6371`).

Size: 1,197 visible words in round 6, 1,196 in round 7. Mechanical check on `mail-r7.txt`: 0 failures, 1 warning (S6 on the one-line `Models used:` disclosure).

The proof page `README-main.md` got three small edits after the round-6 context was staged ("Devices Widget", "so that I can recognize a leaked page", and the examples of providing qubes in their own sentence); round 7 sees the current page.

## Gemini 4 Carbon

Non-blocking

- Ten-word subject and a run observation in the present-tense code walk. Fixed: "Windows still sized the write in 512-byte blocks, as its position and size in the image show." The sentence stays where it is, because the next sentences explain what the driver does with that request.
- The read-test setup sat in the legend of the write scan. Fixed: it moved to the read result: "My script also fills two regions of the image with marked data for a read test. With the shipped driver, reads returned that data from 8 times the requested offset."
- "What the extra pages held" and "checks the request when it queues it". Fixed: "The contents of the extra pages varied between runs." and "TargetReadWrite() checks the request at queue time, and BlkifRingPrepareReadWrite() reads the shift again at prepare time."
- Cut the unmodified-rebuild sentence (optional). Rejected, but moved (see Neon): it shows that an EWDK build of the same tree has the bug too, so the changed build's result comes from the change and not from the toolchain. GPT asked in round 5 to keep that distinction.

Choice: lifetime caching with a warning, the length check, the release-build bound, no diff. Kept.

## Gemini 4 Neon

Non-blocking

- Heavy subject in the code walk. Fixed, see Carbon.
- "checks the request when it queues it". Fixed, see Carbon.
- The legend's fields weren't parallel, the fused relative, and the counts in paragraph 2. Fixed in part: "trigger_bytes counts the bytes that the test wrote. victim_secret_hits counts 64-byte lines ..." and "The contents of the extra pages varied between runs." The counts in paragraph 2 stay: that paragraph states the result before the reproduction, and the REGION lines below are its evidence. A reader who stops after paragraph 2 still knows what was shown.
- The unmodified-rebuild sentence broke the run of sentences about the changed build. Fixed: the build sentence now introduces both builds ("I built db1af4dede92 with the EWDK, both unmodified and with changes 2 and 3 plus a connection-time version of change 1."), the unmodified result comes next, and the changed build's results follow in one run. The partial builds are "two more test builds".
- Change 3 should back up changes 1 and 2. Fixed: "So the bound in AdapterGetNextSGEntry() backs up changes 1 and 2 but can't replace change 1." Change 2 rejects an overrun inside the last segment too, except when the shift changes between queue time and prepare time, which only change 1 prevents.
- "this mail describes the fix". Fixed: "so I describe the fix here instead of sending a patch."
- Name the source files. Not done: the function names give their files by prefix, and the proof page lists file and line for each. More names would push sentences past two identifiers (W11).

Choice: as above. Kept.

## GPT 6.3 Astra

No review: one routing sentence, no sections (97 s). Round 7 asks again.
