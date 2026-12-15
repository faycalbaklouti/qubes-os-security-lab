# Responses to council round 3 (mail), EXP-U33-F01

Round 3 reviewed `inputs/mail-r3.txt`, written by Claude Fable 5.2 and revised by Claude Opus 5.5. Critics: GPT 6.3 Astra (3 blocking), Gemini 4 Neon (2) and Gemini 4 Carbon (1), with the pool narrowed to other families (see round 2). Claude Opus 5.5 wrote these answers and the round-4 artifact `mail-r4.txt` (sha256 `c264ad28a4ef7d89a6d7ce5b432122a1d844c15a7c14e815e1290fe9489bdb9d`).

Size: 819 prose words in round 3, 813 in round 4 (same counting as round 2). Mechanical check on `mail-r4.txt`: `style-check --kind mail --repo xen-project/win-pv-drivers`: 0 failures, 0 warnings. Lines over 72 columns: the Subject header, the two verbatim REGION lines, the URL of [1] and the review line of the trailer (89 columns).

## GPT 6.3 Astra

Blocking

1. "I built db1af4dede92 with these three changes" contradicts change 1, which asks for a lifetime latch. Fixed: change 1 now states only the rule, and the test paragraph says "I built db1af4dede92 with changes 2 and 3 and a connection-time version of change 1", followed by what that version does. The untested sentence names "the lifetime version of change 1".
2. "the backend got no bytes that the test hadn't written" and "Neither build sent the backend bytes ..." claim more than a scan of chosen ranges shows. Fixed: the mail now says what the scan saw at the offsets of step 5 ("The write landed complete at 1 MiB, with nothing at 8 MiB"), and the partial-build sentence no longer makes a claim about the backend. The README says which ranges the scan checks, and its sentence on the reference change now reads "the scan found no bytes that the test hadn't written in the ranges it checks, and no line of the marked buffer anywhere in the image".
3. The proof folder published raw samples of unrelated guest memory. Fixed in the proof folders: each `hex=`/`ascii=` sample whose text isn't one of the test's own markers is replaced by `[left out: sample of unrelated guest memory]` in logs 02, 03 and 06 and in the two earlier-run logs (54 samples; `redact_samples.py` in the lane's work folder). The counts, the marked test data and the line count of every log are unchanged. The README says so, and the Qubes issue's fold is cut from the redacted log. The unredacted copies stay in the lane's work folder and aren't published.

Non-blocking

- Recipients, subject and classification. Kept.
- Two objects in the lead. Fixed: "xenvbd can send pages of unrelated guest memory to the block backend."
- The package and the environment in one sentence. Fixed: two sentences.
- "as a 32 KiB request". Fixed: "put 32 KiB into the backend's image at 8 times the offset", which is what the scan shows.
- "so that one of the pages can be recognised". Fixed: "so that I can recognize its data".
- "Windows isn't told about the new size". Fixed, naming the component: "xenvbd doesn't notify StorPort of the change, so Windows learns the new size only when it next reads the capacity." At master, `FrontendReadDiskInfo()` (frontend.c:856-925) sends no notification, the only `StorPortNotification(BusChangeDetected)` in the driver is in `AdapterTargetListChanged()` (adapter.c:1639) for target-list and eject changes, and `TargetReadCapacity()` (target.c:542-590) reports the current sector size and count.
- "I didn't see that happen". Fixed: "The second process found no change to its buffer in any run."
- Move the Linux comparison to the proof page. Rejected. Linux blkfront is the reference frontend of the blkif protocol, and its connect-time read of "sector-size" is the behaviour that change 1 asks for. One sentence with a permalink is cheaper for a maintainer than a detour through our page, and the in-repo precedent now comes first.
- Two passives in "the request is queued and the shift is read again". Fixed: "TargetReadWrite() checks the request when it queues it, and BlkifRingPrepareReadWrite() reads the shift again when it prepares the request."
- "This bound also covers that window". Fixed: deleted, see Gemini 4 Neon's blocking point 1. Change 2 ends with "Change 1 closes that window."
- "An online resize from 64 to 96 MiB worked as well". Fixed and made exact: "After a rescan, Windows saw the disk grow from 64 to 96 MiB, and data written beyond the old end read back correctly." The resize check runs `Update-HostStorageCache` before it reads the size (reg_resize.sh:56).
- The partial-build chronology. Fixed: the mail keeps only the immediate failure against the failure after about 25 seconds of retries, and the conclusion for change 1. The operation sizes, error codes and the later switch of Windows are in the README table.
- Driver Verifier. Kept: "With Driver Verifier on xenvbd.sys, the changed build gave the same result in two runs."
- "The description above doesn't depend on it". Fixed: deleted. The paragraph now reads "The folder also has reference-change.diff, which documents the test build only."
- PROOF_URL, disclosure, formatting. The judge fills PROOF_URL with the permalink of the published proof folder before sending. Kept.
- Attribution of editorial preferences. Agreed: the prose guides serve as linguistic guidance; the support and sign-off decisions rest on SUPPORT.md and msg00075.

## Gemini 4 Neon

Blocking

1. "This bound also covers that window" is false. Fixed. I checked the case on master: in `BlkifRingPrepareSegment()` the grant path takes `*SectorsNow` from `SectorsLeft` and the free sectors of the page and compares it with the entry length only in `ASSERT3U` (ring.c:748-752); the bounce path does the same for the MDL byte count (ring.c:794-797). A request whose overrun stays inside its last page therefore never calls `AdapterGetNextSGEntry()` past the end. The sentence is gone. Change 2 says that change 1 closes the window, and change 3 says: "A request whose overrun stays inside its last page never reaches that check. BlkifRingPrepareSegment() compares the segment with its entries only in ASSERT3U, on the grant path and on the bounce path. This bound therefore backs up change 1 and doesn't replace it."
2. The partial-build paragraph named writes and reads that the reproduction never introduced. Fixed: "In two test builds without change 1, the requests that Windows still sized in 512-byte blocks failed. They failed at once with changes 2 and 3, and after about 25 seconds of retries each with change 3 alone. So change 1 is what keeps the disk usable." It refers to no test operation beyond the reproduction.

Non-blocking

- Name the diff and use the active voice. Fixed: "The folder also has reference-change.diff, which documents the test build only." I didn't add an instruction to skip the file: the sentence says what the file is for, and the maintainer decides what to read.
- "with these three changes". Fixed, see GPT point 1. The unmodified rebuild stays: it shows that the result of the changed build doesn't come from rebuilding the driver.
- The seven "Models used:" lines and "review of the plan". Fixed in part: six lines, the test and text steps grouped by model, "of the plan" gone and Claude Opus 5.5 folded into the review line. Fewer lines don't fit in 72 columns, and the checker fails model names on wrapped continuation lines. The review line is 89 columns, which I kept rather than split one step over two lines.
- Sentence polish. Fixed: the actors are named in change 2, the resize sentence has a short subject, the environment and Qubes OS sentences are split, ff333379afaa is introduced as "commit" and the pages as "VPD pages", and "so that I can recognize its data" is active.

## Gemini 4 Carbon

Blocking

1. The false guarantee in change 3. Fixed, see Gemini 4 Neon's blocking point 1. Carbon's bounce case is covered as well: the bounce path copies only `Mdl->ByteCount` bytes into a reused bounce page (ring.c:812-816, and `AdapterPutBounce()` doesn't clear it) while the segment covers `*SectorsNow` sectors, so stale bytes of that page would go out; that is why change 3 now names both paths. The mail states that change 1 is what closes the window, that change 3 only stops the walk past the list, and that the segment comparisons are debug-only.

Non-blocking

- The decisions to keep (format, channel, framing, reproduction, fix locations, a separate reference-change.diff). Kept.
- Cut the partial-build paragraph or reduce it to one clause. Reduced to three short sentences that carry the one design fact, that change 1 keeps the disk usable, without error codes or unintroduced operations (see Neon point 2). GPT asked to keep the immediate against the delayed failure, so that distinction stays.
- Move the test-build narration out of change 1. Fixed: change 1 states the rule and its precedents, and the caveat about the `XENVBD_PREPARED` gate is in the test paragraph.
- The read-path pronoun and the fact that reads ran. Fixed: "With the shipped driver, reads in my runs returned data from 8 times the requested offset. The second process found no change to its buffer in any run." (02-shipped-driver.log: R1PAGE at lba512=6144 returned data from 24 MiB.)
- "has the same code" for master. Fixed: "Master df4cd2c55715 has the same logic in the functions named below." The annotations changed between the pin and master, as Carbon notes.
- Dense constructions. Fixed, see GPT and Neon.
- The trailer. Fixed in part, see Neon: "review of the plan" is gone and Claude Opus 5.5 is in the review line. GPT 6.3 Astra and Gemini 4 Neon reviewed both the plan and the text and are already on that line. Two or three lines can't hold the steps and models within 72 columns, so there are six.
- Carbon's choice of the lifetime latch with a warning on mismatch. Adopted: change 1 now says "Read the two sector sizes once, when the disk first connects, and warn if the backend changes them later."
