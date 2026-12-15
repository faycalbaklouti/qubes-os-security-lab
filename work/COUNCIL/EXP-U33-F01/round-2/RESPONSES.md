# Responses to council round 2 (mail), EXP-U33-F01

Round 2 reviewed `inputs/mail.txt`, written by Claude Fable 5.2. Valid critiques: GPT 6.3 Astra (4 blocking), Gemini 4 Neon (2) and Gemini 4 Carbon (4). Claude Opus 5.5 returned an empty answer, which counts as no review.

Claude Fable 5.2 started these answers and a revision (`mail.src.txt`, 15 Dec 10:01 UTC). Claude Opus 5.5 completed them and wrote the round-3 artifact `mail-r3.txt` (sha256 `e04c8a7bc5aaf8877c51d2dcc38a91f32dab3f8e5688f0fa3b1b9832286043c5`), because the writer gate moved this lane to Opus 5.5 while Fable 5.2 access is constrained. Every answer below says what the round-3 text does.

Size: 613 prose words in round 2, 819 in round 3, without the quoted REGION lines, the command line, the link and the trailer. The text grew because the critics asked for the read path, the window between queueing and preparing a request, the reconnect gap of change 1, the result of each partial build and the untested scope. Nothing else was added.

Mechanical check on `mail-r3.txt`: `style-check --kind mail --repo xen-project/win-pv-drivers`: 0 failures, 0 warnings. Lines over 72 columns: the Subject header, the two verbatim REGION lines and the URL of [1].

## GPT 6.3 Astra

Blocking

1. "Windows keeps the block size it got at connect" isn't a lifetime property. Fixed. The text says "Windows isn't told about the new size, and in my runs it went on issuing requests in 512-byte blocks for a while". The later switch appears with the partial builds ("which fits Windows having switched to 4096-byte blocks").
2. "This holds whatever the backend does" and "part 1 should catch every such request first". Fixed. Both sentences are gone. Change 2 now says "On its own this check leaves a window, because the request is queued and the shift is read again when the ring prepares it", and change 3 says "This bound also covers that window". Evidence at master df4cd2c55715: `TargetReadWrite()` checks before `RingQueueRequest()` (target.c:232-239) and `BlkifRingPrepareReadWrite()` reads `SectorShift` again (ring.c:847-849).
3. "Windows retried each such request for about 25 seconds". Fixed. The text gives the measured sequence: the first three writes retried for about 25 seconds each (25.5, 25.4 and 25.5 s after the GO line in 08-sg-bound-only.log) and failed with error 1117. A 16 KiB write then landed at the right offset, and a 512-byte read failed with error 87.
4. The reproduction presented one run's output as a repeatable result. Fixed. The excerpt is introduced as "In my run with the shipped driver", the marked buffer of the second process is explained as a test aid, and "What the extra pages held varied between runs".

Non-blocking

- Subject and lead. Fixed: "xenvbd: raising sector-size on a live disk can leak guest pages to the backend", and "can send" in the lead. No tag on a mail subject.
- "the commit Qubes OS ships". Fixed: "as shipped in Qubes Windows Tools 4.3.0-1 (built from db1af4dede92)". The extra page is "one page matched a buffer of another process", without a possessive on the process (W12). The earlier run's figures stay out of the mail and are on the proof page.
- SUPPORT.md paragraph. Fixed in substance: "SUPPORT.md says the Windows frontend trusts its backend, so I'm reporting this as a normal bug and not as a security issue. In Qubes OS, though, ..." The mail doesn't ask Xen to change its classification.
- Cause paragraph. Fixed: it opens with "While the disk is active", the history clause is gone, and older releases are in the untested sentence.
- "For this write the scatter-gather list describes one page" and "64 blkif sectors". Fixed.
- Three numbered points, the connection-time rule first, the other two as safeguards. Fixed: "A fix has to stop the sector size from changing under Windows, and it should fail a request that doesn't fit its buffer."
- The Linux comparison needs a source. Fixed: [1] is a permalink to `blkfront_connect()` at torvalds/linux 0c2bc7e77f8a, lines 2328-2364. I read those lines today: a connected device re-reads only "sectors", a resumed device recovers without reading, and only the first connect reads "sector-size".
- "nothing reached the backend" overstated the scan. Fixed: "every write and read after the new size failed at once with error 1", and "Neither build sent the backend bytes that the test hadn't written" (`other_nonzero=0` and no marked lines in 07 and 08).
- One example with two raw lines, plain text, no folds. Kept.
- Tests paragraph. The unmodified rebuild and the resize stay, with their logs published as 03, 09 and 10. The Driver Verifier result is now in the proof: logs 11 and 12 each list `Verified Drivers: xenvbd.sys`, so the mail says "With Driver Verifier on xenvbd.sys". "In no run did I see guest memory being overwritten" is replaced by what the check measured: "in every run the second process found its buffer unchanged".
- Proof link, diff and Signed-off-by. Fixed: "That folder also has the unsigned diff of my test build, so that the logs can be matched to it. The description above doesn't depend on it." The earlier exchange isn't mentioned. Tu Dinh wrote that he can rewrite a fix "using only your description" (win-pv-devel 2026-12/msg00075), so the mail says that the description stands on its own.
- The disclosure was hard to scan. Fixed: seven short "Models used:" lines of one step each, within 72 columns, then "Written with AI assistance." last. One wrapped sentence isn't possible: the style check fails model names on lines that don't start with "Models used:".
- The title rule of the checker fired for the mail subject. Resolved: the mail check runs without `--title`, because the tag rule covers issue and PR titles.

## Gemini 4 Neon

Blocking

1. The standalone guarantee of part 1 and the window up to the preparation of the request. Fixed, see GPT point 2. The bare "This" subjects are now "On its own this check" and "This bound".
2. The read-path caveat came out of nowhere. Fixed: the cause paragraph ends with the read path as the code shows it ("For a read, the code grants them writable or copies the backend's data into them afterwards") and the observation ("I didn't see that happen: in every run the second process found its buffer unchanged").

Non-blocking

- Only raising the size overruns the list. Fixed: "raise" in the lead and the subject.
- Qubes Windows Tools 4.3.0-1 in place of "Qubes OS". Fixed.
- The pronouns in "It matters" and "It has done so". Fixed: both sentences are gone.
- More than two identifiers in a sentence. Fixed: the style check reports no W11 warning.
- Order of the two functions, unit of the 64 sectors, the absolute statement about Windows. Fixed (entry check first, "64 blkif sectors", "for a while").
- Suspend and resume. Fixed: change 1 now asks to read the sizes once, when the disk first connects, and says that the test build reads them whenever the state is `XENVBD_PREPARED`, so "a reconnect after suspend and resume or D3 would still take a new size". `FrontendSuspendCallback()` (frontend.c:1580-1600) sets `XENVBD_CLOSED` and then the old state again, which reconnects through `FrontendConnect()` and `FrontendReadDiskInfo()`. That is code reading only, and suspend and resume are in the untested sentence.
- The reason for the retry. Fixed: "because a failed prepare is reported as busy" (ring.c:1067-1068).
- Reproduction details. Fixed: zero-filled image, offset 51200 for the first write, the handle kept open, and the role of the second process.
- The local build number and the untested scope. Fixed: the number is gone from the mail, and one sentence lists what wasn't tested.
- Trailer order, wrapping and internal step names. Fixed: short step names, 72 columns, the closing line last, every model kept.

## Gemini 4 Carbon

Blocking

1. The resize logs weren't published, and the proof README had placeholders. Fixed: the proof folder has 09-resize-shipped-driver.log and 10-resize-reference-build.log. Both READMEs were rewritten without placeholders, and every number the mail cites is on the main README and in the logs it links (checked against logs 01 to 13 on 15 Dec).
2. The false standalone guarantee in parts 1 and 3. Fixed, see GPT point 2.
3. The reconnect and suspend gap in part 2. Fixed as Carbon proposed. Change 1 (the old part 2) asks for the sizes to be read once for the lifetime of the frontend, with ff333379afaa as the existing pattern. I checked that commit today: Tu Dinh's "frontend: Cache 0x80/0x83 inquiry overrides" caches the pages "exactly once through the entire lifetime of the frontend" and logs a warning when the backend changes them. The mail also says that the test build only gates on `XENVBD_PREPARED` and that the lifetime variant wasn't built.
4. Model disclosure, trailer order and the 365-character line. Fixed: the "Models used:" lines come before "Written with AI assistance.", name Gemini 4 Carbon, use plain step names and stay within 72 columns. The review lines name every model that reviewed the plan (GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5) or the text (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon).

Non-blocking

- The read-path caveat. Fixed, see Neon blocking point 2.
- "raise" and the length of the subject. "raise" fixed. The subject stays at 78 characters, inside Xen's 80-character limit for subjects (docs/process/sending-patches.pandoc), because the shorter versions drop "on a live disk", which is the condition. No tag on the subject.
- Identifier density. Fixed.
- Pronouns and the root-commit attribution. Fixed: the history sentence is gone.
- Call order, compound sentences and the persistence of the block size. Fixed.
- The reason for the 25-second retry. Fixed, and the proposal leaves `__BlkifRingPrepareSrb()` unchanged, as Carbon notes for real transient shortages.
- Reproduction steps and attribution of the quoted output. Fixed, see Neon.
- Build number, package, xencrsh and SAL annotations. The build number is gone and the package is named. xencrsh stays out of the mail: it reads "sector-size" once in its connect path (src/xencrsh/frontend.c:516) and sets no XenStore watch, so a change on a live disk doesn't reach it. The SAL point is rejected for the mail, which describes the fix in words. The diff in the proof folder documents the build of the older tree that Qubes ships, and its header already says that master annotates these prototypes with SAL and that the diff keeps the older style. A rewrite on master would follow master's annotations.
- Driver Verifier on the changed build. Done after round 2: two runs with Driver Verifier on xenvbd.sys (logs 11 and 12), named in the mail.

## Round 3 critics

Fable 5.2 critic calls are answered by Claude Opus 5.5 at the moment (other items' round summaries from 10:29 to 10:47 UTC on 15 Dec show "anthropic/claude-fable-5-2 (actual: claude-opus-5-5)"). Claude Opus 5.5 wrote the round-3 revision, so round 3 runs council.py with its critic pool narrowed to the models of other families: GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon (`council_nonself.py` in the lane's work folder, which only replaces the pool and calls council.py's own `main()`).
