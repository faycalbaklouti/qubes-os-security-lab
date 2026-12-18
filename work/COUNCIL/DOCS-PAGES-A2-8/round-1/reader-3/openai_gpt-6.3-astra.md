1. This documents a guest-triggered crash in the Xen network backend and the live tests of the fix. It also retracts an earlier claim that a withdrawn patch passed the test.

2. On an unpatched system, a qube can crash its NetVM kernel, interrupting networking for qubes that depend on it. The README says QSB-129 fixed the bug on 11 December 2026.

3. The README documents the reproducer, distinguishes the valid before-and-after traces from the withdrawn result, and explains what counts as a successful test. How the kernel fixes prevent the race is not stated.

4. The test requires evidence that both queues completed their work and that networking still worked because the absence of a crash alone proves little. The authors deliberately avoid an automatic runner to reduce the risk of taking down a production NetVM.

5. I'd check that Trace 27 supports the stated completion and networking results. I'd also ask whether the three fixes tested on 3 December are the same fixes shipped in QSB-129 on 11 December.

6. I skimmed these sentences:
   - “The 2 December 2026 lab run used these exact three files.”
   - “Trace 25 contains the first 88 lines of the 96-line console log, unedited.”
   - “The last eight reboot lines are omitted because they contain the test qube's machine ID.”
   - “The source files are GPL-2.0.”
   - “Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.”
   - “Review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There is no “Testing and verification” fold. The results are already visible. I'd open Trace 27 to verify the corrected claim, but I'd leave the checksum fold closed unless I needed to establish the log's provenance.
