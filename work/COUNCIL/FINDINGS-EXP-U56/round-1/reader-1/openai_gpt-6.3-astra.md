1. This is a security audit of the Xen upgrade planned for Qubes OS R4.4. It documents one cross-domain address leak reproduced in an emulator, three non-security bugs, and missing upstream fixes in the development build. It also records what the audit tested and what remains unverified.

2. On systems using FRED, a malicious PV guest kernel can receive page-fault addresses belonging to dom0 or another PV domain. This reveals information about their memory layout, but not memory contents. The finding concerns R4.4 testers; no released Qubes OS version is affected. The audit did not demonstrate the leak on physical hardware.

3. The change adds an advisory, an audit overview and four supporting reports. It documents how to check exposure, a workaround, the test results and their limitations. It doesn't change Xen or the Qubes packages.

4. The advisory separates the demonstrated security impact from the other findings because they either don't cross an isolation boundary or aren't reachable in Qubes. The low priority reflects the unreleased Qubes version, limited hardware availability and emulator-only evidence.

5. I'd ask for clarification on four points before merging:

   - Does the advisory cover Xen 4.21.1 through 4.21.3? They're mentioned under “Am I affected?” but omitted from the opening preconditions.
   - Does “The second reading confirmed every verdict” refer to the five findings or all 194 file verdicts? The source review says only three individual file verdicts were rechecked.
   - Why does the audit say four of 39 PV64 tests didn't pass when the table also lists six skips? The distinction between failures and skips should be explicit.
   - Has the workaround been verified on an installed Qubes system since the report was written? The advisory currently says it hasn't.

6. I would have skimmed these sentences because they repeat nearby information or describe the audit process rather than its results:

   - “The boundary is Xen's isolation between domains.”
   - “It stays below the QSB bar of this repository.”
   - “The second reading confirmed every verdict.”
   - “Different model families made the finding and performed the second reading.”
   - “One turn of the first reading fell back to a model of the second family, which rechecked logs of the FRED runs.”
   - “The writing model checked the claims against raw logs and the cited line numbers against a xen.git clone.”
   - “This comparison adds the rest.”
   - “The audit sends no report for it.”
   - “It stays in this tracker.”
   - “This folder belongs to the audit of 15 December 2026.”
   - “The policy campaigns ran in two segments, the emulator campaigns in three.”
   - “The final `0` counts leftover test domains.”
   - “Lab paths are replaced as stated above.”
   - “Nothing else was changed.”
   - “Written with AI assistance.”

7. Yes. I'd want to check the evidence behind the cross-domain disclosure and distinguish the emulator results from the installed-system tests. There is no collapsed “Testing and verification” section in the supplied text, though. The advisory's “Evidence” section and the audit's “How each result was verified” section are already visible.
