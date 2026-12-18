1. This updates the audit's record of which security findings have been reported, which maintainers have responded, and which fixes are available. It adds three findings and brings the status of several existing reports up to 18 December 2026.

2. Readers of the previous page would miss a Xen crash affecting x86 PV guests and two cases where users following Qubes Forum networking guides can send DNS queries in cleartext. They would also miss recent work on the HVM networking and ZFS fixes.

3. The update raises the total from 101 to 104 findings, with four still unreported. It adds the Xen and forum findings, records the latest HVM and ZFS work, links the limited sys-gui advisory, corrects the Wyng issue link, and updates the description of how the reports were checked.

4. The page uses the priority assigned to each report so readers can find the most urgent outstanding findings first. Forum guides are unrated because their authors receive courtesy notes rather than tagged reports. Grouping those guides together also explains once why the notes haven't been posted.

5. I'd check that the 92 outstanding findings and 12 fixed findings account for all 104 entries. I'd also ask where the medium rating for the unsent Xen report comes from, since the page defines priority by the report's tag. For ZFS, I'd check that the linked proof distinguishes successful package installation from verification of the fix itself.

6. I would have skimmed these sentences:

   - “We sent two pull requests that night.”
   - “Neither has been reviewed yet.”
   - “We turned [QubesOS/qubes-core-admin#1029] into those tests that day and asked him what a Windows test should expect.”
   - “The guide is unchanged since September 2023.” (Appears twice.)
   - “The xenbits.xen.org web pages showed a bot check, so the Windows PV driver repositories were read over git.”

7. There's no “Testing and verification” fold in the supplied text. I'd read “How this was checked” and open the new proof links to check the evidence behind the added findings and the ZFS status.
