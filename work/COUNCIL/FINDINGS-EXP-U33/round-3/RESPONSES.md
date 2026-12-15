# Round 3 responses (FINDINGS-EXP-U33, prose, author anthropic/claude-opus-5-5)

`git diff --shortstat` before the revision: 28 files changed, 4182 insertions(+). After: 28 files changed, 4188 insertions(+). The growth is in the five pages only: the raw-write condition and its limit, the read phase of the test, an untested caller for the relay, and the links and placeholders the critics asked for. The logs and scripts did not change.

Checks for this revision: `poc/trigger.ps1` opens the physical disk with no buffering and write-through, `poc/task.ps1` runs it as SYSTEM, and `poc/make_image.py` makes a blank image with marker lines at 20 MiB and 24 MiB. Runs 1, 2, 4 and 7 print `PartitionStyle : RAW`. The reads go to blocks 6144 and 5120, which the program never wrote. In runs 2 and 7 they return the marker lines, in runs 1 and 4 zeros. Run 7 has `victim_secret_hits=0`, and the first-run log prints `HOST=dom0`. On QubesOS/qubes-issues#11361 the maintainer wrote "Batch hypercall series is in process of upstreaming, we'll update once it's fully there." (one anonymous API call). The H4 model fills its buffer with 1,365 entries and writes past it on the next one. The H3 controller model holds no lock and stops at 10,000 steps.

GPT 6.3 Astra again returned no critique (148 bytes, `failed or refused`). Its round-1 critique is complete and on file (five blocking points, answered in `round-1/RESPONSES.md`), so it stays in the `Models used:` lines.

## ai-gateway/gemini/gemini-4-neon (no blocking points)

1. The ID sentence overstates where the IDs appear. **Accepted.** Now: "The IDs `U33-F01` to `U33-F09` number the findings of this audit, and the proof pages use the same IDs."
2. The advisory doesn't mention the QWT-NG storage adapter. **Accepted.** Step 2 says the QWT-NG test log lists `Xen PV Storage Host Adapter`, with a link to the log.
3. "the refuted claims". **Accepted.** Singular now.
4. Drop GPT 6.3 Astra from the model lines. **Rejected, with the reason.** It failed in rounds 2 and 3, but its round-1 critique is complete and on file, so it did review this text.
5. The read-path sentences contradict each other. **Accepted.** Now: "No run traced the grants or put a marker into the pages that the reads went to. The other process kept checking its own lines and found no corruption."
6. The earlier prototype set also replaced two Qubes Windows Tools files; "with any driver set". **Accepted.** The earlier-run section says so, and the sentence reads "with the stock binaries or with the prototype set".
7. "10,000 spins while holding a lock". **Accepted.** Now "10,000 loop steps, the limit of the model".
8. "about 1,366 entries". **Accepted.** Now "fills its 4,096-byte buffer with 1,365 entries and writes past it with the next one".
9. `models.log` also holds model versions of the source-bound cases. **Accepted.** The Logs bullet names H1, the first three H3 cases and the two H5 cases.
10. The relay script without `-PatchedRelayCs`. **Accepted.** The page says the compile step fails, the fixed relay is skipped, and both stock passes and the staging check still run.
11. S2 subjects. **Accepted.** All three rewritten.
12. W7 pronouns. **Accepted.** The advisory names the storage qube and the driver; the relay paragraph names the option and the script.
13. W9 backticks and grouped rows. **Accepted.** Component names are in backticks in the titles and link texts, and the audit table has one repository per row.

## anthropic/claude-fable-5-2

### Blocking

1. The conditions of the demonstration are missing, and the read phase is misdescribed. **Accepted, changed.** The advisory lead says "The test wrote to a raw disk without a file system." "What the tests showed" says the disk was blank and had no file system, and that a test program running as SYSTEM wrote the patterns straight to the raw disk, unbuffered. The limits paragraph says no run showed the leak with file writes to a mounted volume, that the earlier test had one but didn't look at what reached the storage qube, and, marked as an inference, that Windows hands file writes to the driver as the same kind of disk request (the miniport sees read and write requests, not files). The proof has the same item under "Not tested". "How the test works" now says the program reads two other offsets, and that the image of the storage qube holds its own marker lines at eight times those offsets. Results add that both stock attacks read those marker lines back and runs 1 and 4 read zeros.

### Non-blocking

1. The round-2 points are resolved, except three partial ones. **Noted.**
2. QWT-NG storage adapter. **Accepted** (same change as Neon 2).
3. "because that process wrote it to disk all the time". **Accepted.** Now "probably because that process kept writing it to disk".
4. Two driver sets in the F01 fix row. **Accepted.** Now "A prototype set kept the disk usable in the first live run, and the second pass found no leaked bytes with its own set."
5. "How it was proven" overstates the count. **Accepted.** The advisory row and the audit evidence cell now say the leak was shown on one host, and the disk break and the crash on a second.
6. Run 7 had no lines of the other process. **Accepted.** The advisory says so.
7. "Where it belongs" generalizes one answer. **Accepted.** The sentence names the batch hypercall series and ends "So a fix for this bug will probably reach Qubes OS through upstream `xenvbd` too." The heading is now "Where the fix belongs"; no page links the old anchor.
8. Relay, unregistered caller. **Accepted.** "Not tested" adds it.
9. Harness, U33-F04 tier. **Accepted.** "For U33-F04 no stack frame names a driver function, so its tier rests on the log header." The model versions in `models.log` are listed (same change as Neon 9).
10. Workaround, what was run, and placeholders. **Accepted.** The command uses `<WINDOWS_QUBE> <BACKEND_QUBE>:<DEVICE>` with "without the angled brackets" and an example (DOCS.md, #1631). The page says the test runner detaches its disk the same way and that this audit didn't run the `qvm-copy` route.
11. Link the tracker's own QWT-NG advisory. **Accepted.** The QWT-NG bullet links `64-HIGH-COMMUNITY`.
12. Wording. **Accepted.** "installs that driver"; the control-run sentence was already rewritten in this round with a short subject; "A live test on ... showed the leak"; the table header says "Qubes Windows Tools 4.3.0-1"; Setup says "In runs 1 to 7 the host appears as ...".
13. The file name. **Out of scope, recorded.** The brief fixes the path, so SUMMARY.md asks the orchestrator whether `docs/audits/` should get a descriptive name.
14. `advisories/WORKAROUNDS.md`. **Out of scope, recorded.** The brief keeps this lane off the existing index pages, and the documentation lanes maintain that aggregate page. SUMMARY.md lists the workaround entry as a follow-up for the next docs run.
15. Decisions that need no change. **Noted.**

## ai-gateway/gemini/gemini-4-carbon

No critique: the round summary records `failed or refused` after 905 s, and the file holds one byte. Round 4 runs every critic again on the revised pages.

## Mechanical checks after the revision

`style-check --kind issue`: 0 FAIL on all five pages, one S6 WARN on each `Models used:` line, which stays one sentence in the format the description skill defines. `render_md.py --check`: 0 errors. `check_index.py`, `test_index.py` and `secret_scan.py` are rerun before delivery.

CHOICE: unchanged: one `sec:mid` advisory in folder `02`, nine `bug:low`, one refuted, and no prototype patches published. The raw-write condition now sits next to the claim it limits.
