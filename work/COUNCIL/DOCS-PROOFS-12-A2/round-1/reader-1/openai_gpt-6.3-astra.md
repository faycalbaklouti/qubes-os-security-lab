1. **What is this about?**

   This updates 15 test records for Qubes community tools, the Devuan template, v4l2loopback, Xen and the Windows PV network driver. Each record describes a failure, the proposed fix, what the tests showed and, where known, what happened upstream.

2. **What goes wrong today, and for whom?**

   The records describe different problems affecting Qubes users, guest operators and Xen administrators, from failed package installations and hanging Git operations to host crashes. The problem with the existing documentation itself is not stated.

3. **What does the change do?**

   It rewrites the proof READMEs around the observed failures and before-and-after results. It distinguishes live tests from source analysis and test harnesses, links related records, updates upstream status and corrects earlier claims about the Devuan patches. It changes documentation only.

4. **Why this approach?**

   Not stated explicitly. The result tables let me check what changed without reading every test command. The separate coverage sections help me judge how far the results apply to an actual Qubes installation.

5. **What would you check or ask before merging?**

   - The nine-patch Xen overview says every stock build failed and every patched build passed. The RMRR failure was demonstrated in a userspace ASan test. Does the opening accurately distinguish that from a failure on booted Xen?
   - The Xen PoD impact section attributes 51–59 ms to a release-build stubdomain, but the table gives individual release timings for dom0 and only aggregate wall time for the stubdomain. Which log supports that attribution?
   - The Devuan instructions say each scenario sends five blocked packets, but S4 reports three. Which count is correct?
   - The sys-git reverted loop reports one successful clone out of 30, although three calls were excluded because of an unrelated policy failure. Why not put the uncontaminated rerun in the table?
   - Do the dated upstream statuses, links to later records and claims about identical tested trees match their sources?
   - Can the model attribution be given once per page? Some pages have both a detailed table and a paragraph repeating it.

6. **Which sentences would I have skipped?**

   - “Table A has the live runs on Qubes OS 4.3.2.”
   - “The wrapper scripts show the scratch folder of the test host as `/work`.”
   - “The log keeps working.”
   - “The result was the same.”
   - “All temporary VM disk images were deleted after the tests.”
   - “The two xenstored RFC patches mailed on 12 Dec 2026 hold up on a real Xen host.”
   - “Nothing in the sent mail is contradicted.”
   - “The states come from this tracker's [upstream status page].”
   - “The exact output:” (repeated on several pages).
   - “Defensive verification only.”
   - “Review of the final tree on 16 Dec by GPT 6.3 Astra.”
   - “Text of the PR description by Claude Opus 5.5, with three rounds of cut and reader review by GPT 6.3 Astra.”
   - “Text of this page by Claude Opus 5.5, rewritten on 18 Dec by Claude Opus 5.5 with text review by GPT 6.3 Astra.”

7. **Would I open “Testing and verification”?**

   There is no collapsed section with that title in the supplied text. These pages are themselves the verification records. I would open the individual trace sections where a result needs checking, particularly the xenstored traces, and use the linked logs to resolve the discrepancies above.
