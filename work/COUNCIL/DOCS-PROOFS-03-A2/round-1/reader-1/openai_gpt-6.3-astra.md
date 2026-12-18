1. This rewrites 26 proof READMEs for Qubes OS administration tools and services. It explains what each test showed, which version it tested, and what happened to the proposed fix afterwards.

2. Maintainers and users following an older proof can mistake it for evidence about the current fix. For example, the backup restore tests cover limits that are no longer in #545, and the boot tests for #255 cover a design that never reached the PR.

3. The pages lead with the observed behavior, compare results in tables, link the logs and later tests, and identify withdrawn or superseded fixes. They also flag claims that the published logs don't support.

4. A reader can assess the result without reconstructing the test from raw logs. Keeping the earlier records separate preserves the evidence for each revision.

5. I'd check that the links to newer records resolve and that the tables match the cited logs. Three points need clarification:
   - For #253, which stock commit was actually built? The RPM name and the log disagree.
   - For #255, why do the result tables say “with this PR” when one of the two tested commits never went on the PR?
   - For #1006, how can the text say an update arrives within about 0.1 seconds of any change when the baseline traces show gaps of up to 4.153 seconds?

6. I would have skipped these sentences:

   - “The record of that version tests it.”
   - “The audit opened no duplicate pull request.”
   - “This list was written before the runs.”
   - “The logs show the test qubes under longer lab names.”
   - “The regression log shows the scratch file pool under a longer lab name.”
   - “KSM is not relevant to this test, which doesn't depend on timing or memory.”
   - “The impact is low.”
   - “So neither is submitted.”

7. No. There is no “Testing and verification” fold in the supplied text. These pages are themselves the verification records. I'd open the individual trace folds where a result needs checking.
