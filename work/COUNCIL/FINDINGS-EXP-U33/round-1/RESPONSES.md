# Round 1 responses (FINDINGS-EXP-U33, prose, author anthropic/claude-opus-5-5)

`git diff --shortstat` before round 1: 28 files changed, 4160 insertions(+). After the revision: 28 files changed, 4156 insertions(+); the diff shrank. The pages were revised in place, and the evidence files did not change.

## openai/gpt-6.3-astra

### Blocking

1. Reproduction steps could harm an existing `storage-qube`. **Accepted, changed.** The runner reuses a qube named `storage-qube`, runs `losetup -D` in it and deletes `/home/user/u33v.img`. The F01 proof now says the runner assumes throwaway qubes, says what it does to an existing `storage-qube`, and tells the reader to make sure no such qube exists so the runner creates a new one. The commands stay, because the proof rules require a way to reproduce; the runner is also the exact record of what ran.
2. "Foreign bytes" overstates what the scanner counts; two 512-byte writes; "wrote each request". **Accepted, changed.** Columns and text now say "nonzero bytes outside the written pattern" (`other_nonzero`), with the 256 tagged lines as the separate evidence of another process's data. The table labels the mid-page 512-byte write (`W2SECT_E00`), and a sentence covers the page-start write (`W3SECT_000`: shifted, but only test-pattern bytes). The intro says "every write that succeeded landed at eight times its offset with eight times its length"; the logs show every write except the 16 KiB one returned `ok=True`.
3. "The prototype stopped the leak in both live runs". **Accepted, changed.** The audit page now says the prototype kept the disk usable in the first run and that only the independent run measured leaks. The proofs and the advisory call it the "prototype driver set", and the F01 proof says the install replaced six PV drivers plus `libxenvchan.dll` and `qrexec-wrapper.exe` (run 3 log).
4. Relay proof claims an opened channel and services that kept running. **Accepted, changed.** Now "passed the allowlist" and "tried to open an update-proxy channel; none connected". The display and service snapshot moved to Setup as a start-of-run observation, and it notes the disabled `xenbus_monitor`. The continuity claim is gone.
5. Harness results stated as Windows crashes and hangs. **Accepted, changed.** The table now says "which would crash Windows" and "could keep ... spinning, which would hang Windows", the evidence column names the tier, and the definition under the table says no Windows driver ran.

### Non-blocking

1. Workaround placement. **Accepted.** The advisory's second paragraph now ends with the workaround in one sentence; the full section stays below the checks.
2. "Below the strict QSB bar" blurs placement and threat model. **Accepted, changed.** Classification now says the leak crosses a Qubes security boundary and gives the tracker's reasons for folder `02`.
3. Bugcheck meaning. **Accepted.** Now "indicates that a driver mapped a page that wasn't locked" (as in the review's verdict file).
4. Fix section sounded tested. **Accepted.** Now "A fix that leaves the driver's retry behaviour alone would add three checks" and "It hasn't been built or tested."
5. Python relay model under "both sanitizers". **Accepted.** The harness README now separates the C runs from the Python relay model.
6. Unobserved outcomes stated as fact (SYSTEM escalation, second request). **Accepted.** Now "At worst, a local user would gain SYSTEM ... and the race was never run" and "the code suggests a second request could pass behind an allowed one".
7. "Read every path", "found clean", QWT-NG revision called the head. **Accepted.** Now "read the paths that take input ...", heading "Checked, no issue found", column "Upstream revision read", and the QWT-NG row says the relay and helper code was unchanged at later revisions; a line says only the QWT-NG revision wasn't the head that day.
8. Internal workflow terms and Qubes terms. **Accepted in part.** The audit page now defines the three passes once (first pass, independent check, final review by a different model family) and uses those names; "three arms" became "original, prototype, restored"; NetVM, TemplateVM and AppVM became net qube, template and app qube. The page still names who assigned which priority, because the brief requires it to say where a later pass corrected an earlier one.
9. Advisory repeats the proof's table and excerpt; bare issue numbers. **Accepted in part.** The advisory's run table is gone; it keeps one paragraph with the decisive numbers and the four decisive log lines, and links the proof for the full table. The earlier reports in the audit page are now links.

CHOICE: agreed (one `sec:mid` advisory, nine `bug:low`, one refuted; no prototype patches; proposed fix kept apart from the tested driver set).
