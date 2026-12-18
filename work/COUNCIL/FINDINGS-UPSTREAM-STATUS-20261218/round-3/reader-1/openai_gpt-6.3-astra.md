1. This updates the audit's record of which security findings have reached upstream maintainers and what those maintainers have done about them. It adds three findings and brings the status of several existing reports up to date as of 18 December 2026.

2. Readers of the previous list would miss a Xen crash affecting x86 PV guests and two forum guides that leave users' DNS traffic exposed. They would also miss the latest work on the HVM network change and the ZFS fix.

3. It raises the total from 101 to 104 findings, including four not yet reported. It explains why the forum findings have no priority rating, updates the HVM and ZFS entries, links the limited sys-gui advisory and corrects the Wyng issue link.

4. The page separates findings by priority and upstream response so readers can see what still needs attention. Forum guides get courtesy notes rather than tagged reports, so the page lists them separately under “Not rated.”

5. I'd check that the 92 outstanding findings and 12 fixed findings account for all 104 entries. I'd also check that the shared advisory supports both new forum entries, that the Wyng link resolves, and that the ZFS proof distinguishes a successful package installation from a passing CI run.

6. I skimmed these sentences:

   - “We sent two pull requests that night.”
   - “We turned [QubesOS/qubes-core-admin#1029] into those tests that day and asked him what a Windows test should expect.”
   - “The guide is unchanged since September 2023.” (Both occurrences.)
   - “The xenbits.xen.org web pages showed a bot check, so the Windows PV driver repositories were read over git.”

7. There is no “Testing and verification” section. I'd read “How this was checked” because the accuracy of the upstream statuses is the main thing I need to assess before merging.
