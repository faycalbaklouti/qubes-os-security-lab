# Responses to council round 5 (mail), EXP-U33-F01

Round 5 reviewed `inputs/mail-r5.txt` (Claude Fable 5.2, revised by Claude Opus 5.5). Critics: GPT 6.3 Astra (4 blocking), Gemini 4 Neon (0 blocking, "ready after the non-blocking changes") and Gemini 4 Carbon (0 blocking, same verdict). Claude Opus 5.5 wrote these answers and the round-6 artifact `mail-r6.txt` (sha256 `2660882cfa2af577aacc4a4abcb7c4537d49e93abb36fcb85c71d0d00618512d`).

Size: `style-check --kind mail` counts 1,153 visible words in round 5 and 1,197 in round 6 (the added words are the read-test regions, the warning rule of change 1 and the buffer in step 4, which the critics asked for). Mechanical check on `mail-r6.txt`: 0 failures, 1 warning (S6 on the one-line `Models used:` disclosure, which the rule keeps on one line).

The proof page `README-main.md` changed with this round too (it is the page PROOF_URL links): it now says that the image is zero apart from two marked 1 MiB regions at 20 and 24 MiB, that a run with `no` still creates and attaches the image, that every run needs throwaway qubes, and that a Windows qube is affected when it runs xenvbd from Qubes Windows Tools with a block device from another qube.

## GPT 6.3 Astra

Blocking

1. "So the disk stays usable only with change 1" contradicts log 08, where the 16 KiB write and the 4 KiB read succeeded after three failed writes. Fixed with the critic's line: "Only the build with all three changes completed every request without retries or errors." I checked every request line: log 04 has seven requests with `ok=True err=0`; log 07 fails all seven with `err=1`; log 08 fails the first three writes with `err=1117` about 25 seconds apart, then completes the 16 KiB write and the 4 KiB read and fails the 512-byte read with `err=87`. The sentence before it now claims only what both logs show: "Without change 1, two test builds failed the first writes after the sector-size change."
2. "In my runs Windows went on issuing requests in 512-byte blocks until then" claims timing the logs don't show. Fixed: "The position and size of the write in the image show that Windows still sized it in 512-byte blocks." The write at `lba512=2048` landed at 8 MiB, 2048 times 4096, as 32 KiB, which is 8 blocks of the new size: so Windows sent block address 2048 and 8 blocks in 512-byte units. The mail no longer says when Windows switched.
3. Change 1 said "read once" and "warn on change" without saying how a later value is seen. Fixed: "Keep "sector-size" and "physical-sector-size" from the first connect for the lifetime of the frontend. If the backend reports other values later, log a warning and keep the cached ones." This is exactly what the precedent does: ff333379afaa caches the 0x80/0x83 overrides "exactly once through the entire lifetime of the frontend" (its commit message) and logs "backend inquiry data has changed, using cached value" when a later read differs. So the mail now names one behaviour, checking later values without adopting them, and the precedent sentence says "does the same".
4. "a zero-filled image" while the run's image had two marked regions. Fixed in both places. The mail keeps a zero-filled image in step 1, which is all the write needs (the scan lines are at 1 MiB and 8 MiB), and now says "The script also fills two regions of the image with marked data for a read test." The read sentence names that data: "reads returned the marked data from 8 times the requested offset" (log 02: the read at `lba512=6144`, 3 MiB, returned `TEST-ATTACKER-CONTENT-000025165824`, the data at 24 MiB). The README says the image is zero apart from the two 1 MiB regions at 20 and 24 MiB (log line 8: `attacker_regions=20MiB+1MiB,24MiB+1MiB`).

Non-blocking

- Repetition between the subject and the opening; lead with the observed write result. Rejected. The plan (Decision 3, round 1, agreed by all three critics) puts what breaks first, in two short sentences, and the measured result in the next paragraph; AGENTS.md rule 1 and D3 ask for the symptom first. The subject names the trigger and the effect; the opening adds who can do it.
- Move the SUPPORT.md paragraph right after the result. Kept as it is: it already follows the result paragraph directly.
- "the same logic" for master. Fixed: "Master df4cd2c55715 handles the sector size and the data buffer the same way in the functions named below."
- Code behaviour against observations for reads. Fixed: the code walk stays in the present tense and ends with what the driver does on a read; the two observations ("reads returned the marked data from 8 times the requested offset" and "The second process found no change to its buffer in any run") are now their own short paragraph in the past tense, as Carbon also asked.
- "compares the segment with its entries only in ASSERT3U" is imprecise, because ring.c:783 compares lengths outside an assertion. Fixed: "BlkifRingPrepareSegment() checks that the entries fill the segment only in ASSERT3U, on the grant path and on the bounce path." Line 783 decides whether to fetch a second entry; the equality checks are the `ASSERT3U`s at lines 752 and 797.
- "This bound therefore backs up change 1 and doesn't replace it." Fixed, naming the check as Carbon asked: "So the bound in AdapterGetNextSGEntry() backs up change 1 but can't replace it."
- Cut the Linux comparison. Rejected, as in round 3: Linux blkfront is the reference frontend of the blkif protocol, its connect-only read of "sector-size" is the behaviour change 1 asks for, and one sentence with a permalink is cheaper for the maintainer than a detour. The in-tree precedent ff333379afaa comes first.
- Verification and limits. Kept as the critic asked: the shipped binary, the unmodified rebuild, the reference build and the untested lifetime design stay distinct, and the Driver Verifier sentence stays beside the test it covers.
- "The write landed complete". Fixed: "the full write landed at 1 MiB, with nothing at 8 MiB".
- "Logs, scripts and the build log are here". Fixed: "Test scripts and logs:" followed by PROOF_URL.
- The `Models used:` line. Kept on one line. The mail check runs without `--title`.

## Gemini 4 Neon

Non-blocking (no blocking points)

- "They" after a sentence with two plural noun phrases. Fixed: "The writes failed at once with changes 2 and 3, ..."
- Possessives on components (W12). Fixed: "into the disk image", "copies the data from the backend into them", "inside the last segment of a request".
- "the driver" and "the code" for the same component. Fixed: "the driver" in both sentences.
- Heavy subject "a reconnect after suspend and resume or D3". Fixed: "so the size could still change on a reconnect after suspend and resume or D3."
- Drop the unmodified-rebuild sentence. Rejected. It is one sentence, and it shows that the result of the changed build comes from the change and not from rebuilding the driver with the EWDK instead of the official build. GPT asked to keep that distinction in this round.
- Step 4 should say what buffer the write uses. Fixed: "write 4096 bytes of non-zero data from a page-aligned buffer at offset 1 MiB". The cause paragraph relies on a one-page list ("For this write the scatter-gather list describes one page"), and log 02 records `bufoff=0x0` for this write and `bufoff=0xE00` for the 512-byte write from the end of a page.
- Tell the maintainer he can skip reference-change.diff. Rejected. In round 3 GPT asked to remove "The description above doesn't depend on it", and the sentence now says what the file is for ("documents the test build only"); the maintainer decides what to open. The next sentence says why there is no patch.

Choice: lifetime caching with a warning, the length check and the release-build bound, as a plain-text report without a patch. Kept.

## Gemini 4 Carbon

Non-blocking (no blocking points)

- Condense the test paragraphs and move the unmodified rebuild and the two partial builds to the proof page. Partly accepted: the result sentence and its detail are now one sentence, and the partial-build paragraph claims only what the logs show (see GPT points 1 and 2). The partial builds stay, as three short sentences. They are the measured reason for change 1, the one part a maintainer might drop as unnecessary if the length check alone looks enough. GPT asked to keep the distinction between the builds. Where the critics disagree, the maintainer's need decides: Tu Dinh writes the fix from the description (msg00075), so the description has to say why each part is there.
- Present-tense code behaviour mixed with past-tense observations. Fixed: the observations are a separate paragraph (see GPT's non-blocking point on reads). I didn't add "Windows keeps issuing requests in the old block size until it next reads the capacity" in the present tense, because GPT showed that the logs don't establish when Windows switches; the mail keeps the code-based statement ("Windows learns the new size only when it next reads the capacity") and the observation from the image.
- Possessives. Fixed, see Neon.
- "This bound" refers back across a sentence. Fixed: "So the bound in AdapterGetNextSGEntry() backs up change 1 but can't replace it."

Choice: lifetime latch with a warning, report without a patch. Kept.
