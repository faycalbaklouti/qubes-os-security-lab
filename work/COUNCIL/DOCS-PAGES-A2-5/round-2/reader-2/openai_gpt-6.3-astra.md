1. This page accounts for patches from the 12 December Qubes OS audit that appeared to have no upstream submission. It records which fixes were sent, which were already covered, which still needed testing and why others were withheld.

2. Readers checking the audit for completeness could mistake a submission in one repository for coverage of every finding in that repository. Some findings also failed live testing despite having patches in the verified collection.

3. The page records decisions per patch, links the supporting evidence and identifies the tests that would justify reconsidering withheld patches. It includes corrections and later submission updates. No new patches were submitted for this page.

4. A patch needs its own accounting because its impact, test results and eligibility for submission can differ from those of other patches in the same repository. Some upstream projects also impose authorship requirements the audit cannot meet.

5. I would check whether the opening claim covers the entries still in testing and the entry for which no fix exists. I would also ask whether this is a 12 December snapshot or a current record, since some rows include 14 December updates while others retain pending decisions. In particular, sections 3-C and 3-E mix proposed test outcomes with completed results. The viewer-disconnect row initially reads as though stock crashed, although all 30 attempts succeeded.

6. I would have skimmed or skipped these sentences:

   - “This page closes section 3 of the 12 December completeness sweep.”
   - “The kits underwent review and hostile re-review on 12 Dec against `torvalds/linux` `c7e6e95444f8`.”
   - “QEMU policy above.” (Repeated in three rows.)
   - “The original test plan follows.”
   - “Only unit tests with fake GTK widgets existed; no real installer run yet.”
   - “Our second hunk (save widget state instead of `get_selected()`) overlaps #27.”
   - “Drop it or rebase it on #27.”
   - “Table 1 lists the 20 submissions.”
   - “Table 3 explains each omission.”
   - “Tested.”
   - “Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.”
   - “Review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There is no “Testing and verification” section to open. I would follow the individual proof links for the corrected viewer-disconnect result, the PCI configuration write-back finding and the USB keyboard installer fix. Those results directly determine whether the submission decisions were justified.
