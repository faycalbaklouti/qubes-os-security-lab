# Responses to issue council round 5, EXP-U33-F01-issue

Round 5 reviewed `inputs/issue-r5.md` (Claude Fable 5.2 text revised by Claude Opus 5.5). GPT 6.3 Astra returned a valid critique with 3 blocking points and the verdict "blocks submission". Gemini 4 Neon and Gemini 4 Carbon returned empty answers (486 s and 480 s), so SUMMARY.md says `RESULT: incomplete`. With the one-critic rule in council.py since 23:00 UTC, these critiques give `blocking`.

council.py refuses rounds above 3 since 23:19 UTC, and the council skill now says to hold an item whose blocking points are still open after round three (user, 15 Dec: "tone down the multi model verification abit, right now it's using too many models and back and forths"). So the issue is held for the orchestrator. I answered every point below and wrote `issue-r6.md` (sha256 `c579525d07410293ac0723d0425eab0eecc2782f6858af2d0c8d8d7f9af6e751`, Claude Opus 5.5). It has the three blocking fixes and three small non-blocking ones, in four paragraphs; the steps, Expected, Actual, the fold and the trailer are unchanged. No critic has seen it.

Mechanical check of `issue-r6.md` at 2026-12-15T23:26Z: `style-check --kind issue --repo QubesOS/qubes-issues --title "Windows qube can leak memory to its block device provider [sec:mid]"` gives 0 failures and 1 warning (S6 on the one-line `Models used:` disclosure, kept as in earlier rounds).

## GPT 6.3 Astra: blocking points

1. "for any request that Windows still sizes in the old block size" claims too much. An overrun that ends inside the last segment of a request doesn't go past the list, as change 3 of the upstream report says. Fixed with the critic's wording: "After an increase, the driver can read page addresses past the end of the scatter-gather list for a request that Windows still sizes in the old block size."
2. "A test build with all three parts didn't leak in the same test." The test build has a connection-time version of the first part, not the lifetime cache that the report proposes. Fixed: "A test build showed no leak in the same test. Its first part is a weaker version that reads the sector size again each time the disk connects." This also replaces the next sentence ("That build reads the sector size only when the disk connects."), which said the same less exactly.
3. The `trigger_bytes` definition. In 02, a 512-byte write (line 82) shows `trigger_bytes=4096` at 8 times its offset (line 129). I checked the scanner's source: it counts the bytes of the test's own marked 64-byte lines (`poc/backend_scan.py`, line 8), and `other_nonzero` is the non-zero count minus that (lines 19-20). Fixed: "`trigger_bytes` counts the bytes of the test's own marked data, and `other_nonzero` every other non-zero byte." The proof page now says the same, with the 512-byte example.

## GPT 6.3 Astra: non-blocking points

- Title, regular Bug report template, six headings and `[sec:mid]`: kept, as advised.
- The opening subject "A compromised qube that provides a block device to a Windows qube" is long (S2). Fixed with a short subject that keeps the attacker first and the attachment explicit: "A compromised qube can receive unrelated data from the memory of a Windows qube that uses one of its block devices." I didn't take "storage qube", because it isn't a Qubes term; only the test logs call the qube that.
- "so it only has to raise the sector size there": "only" is gone, because the disclosure also needs later Windows I/O. The sentence now reads "... controls its own XenStore backend entry for the disk and can raise the sector size there while the disk is attached."
- Reproduction and evidence: kept, as advised.
- Expected and Actual: kept, as advised.
- The read sentence (S6): split in two. It stays in the issue because it is the one read observation, and it keeps the claim limited to the monitored buffer.
- Workaround, source permalink, package pin, untested upstream revision and upstream ownership: kept, as advised.
- The two driver identification lines in the fold: not restored. The checker fails those log lines because it reads the version <version> as a public IP address (a false positive, noted in NOTES.md for the tool's owners). So the note above the excerpt gives their content and both hashes.
- S6 on the disclosure line: kept on one line, as advised.
- Publication links: PROOF_URL and UPSTREAM_ARCHIVE_URL are for the judge to fill. The issue item waits until the mail is in the win-pv-devel archive.
- CHOICE (a short security report with the workaround; the fix design stays upstream): this is what the ticket does.

## Gemini 4 Neon and Gemini 4 Carbon

There is no critique to answer: both answers were empty. Not run again, for the reason above.

## Changes after this file was written, 2026-12-16 (Claude Opus 5.5)

- The closing disclosure is now the one sentence that qubes-description-quality asks of issues (D2.1, D6 row 12), worded like our recent tickets QubesOS/qubes-issues#11416 and #11418: "Written with AI assistance: AI models found and verified the bug, ran the tests and wrote this text, with no step done by hand." The `Models used:` line moved to the proof page, which lists the model for each step.
- The proof-page change announced under blocking point 3 was made only now, because the run of 15 Dec stopped first. The legend says that `trigger_bytes` counts the bytes of the test's own marked data, with the 512-byte example from lines 82 and 129 of 02. The page also no longer says that Windows "goes on sending requests in 512-byte blocks" until it reads the capacity. Like the mail, it says only that Windows still sized the 4 KiB write in 512-byte blocks.
- `issue-r6.md` is now sha256 `8031c35869bea99a2f5342c9f56e8f9a22c8bb1c516324da8a8b3cb9366205c9`. `style-check --kind issue --repo QubesOS/qubes-issues --title "Windows qube can leak memory to its block device provider [sec:mid]" issue-r6.md` gives 0 failures and 0 warnings.
- council.py refuses rounds above 3 unless the orchestrator has written `GRANT-ROUND-6` in `/srv/lanes/council/EXP-U33-F01-issue/`, so round 6 waits for that grant.
