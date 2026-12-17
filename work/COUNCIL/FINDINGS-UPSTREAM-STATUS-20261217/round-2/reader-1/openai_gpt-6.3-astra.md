1. This updates the audit's record of what upstream projects have done about 100 security findings as of 17 December 2026. It also records the QSB-132 fix and retracts a Xen report that the security team confirmed was intended behavior.

2. Readers of the audit see outdated information about which findings have been reported, which fixes are available and which still need attention. In particular, the README still describes the window-frame fix as unmerged even though Qubes has published a bulletin and a testing package.

3. It updates the counts, moves findings between status groups, links new reports and records maintainer responses. It also corrects the README and advisory index, marks the Xen retraction on the original proof page and repairs a broken row in the proof index.

4. Grouping unresolved findings by priority lets readers see what still needs attention first. Distinguishing merged fixes from installable fixes tells users whether they can update yet. Keeping the retracted report and its original evidence makes the correction easy to check.

5. I'd check that the individual entries match the totals, which add up to 100, and that the two new findings account for the increase from 98. I'd also check the QSB-132 package status, the change in priority for qubes-salt-config, and whether the Windows PV entries make clear what couldn't be checked directly.

6. I skimmed these sentences:

   - “Findings mailed as security reports on 10 to 12 December, before the tags existed, and the reports of 16 December that the Xen security team classifies itself are listed as not rated.”
   - “Both pull requests we sent that night await review.”
   - “We turned [QubesOS/qubes-core-admin#1029] into those tests that day and asked him what a Windows test should expect.”
   - “Every issue and pull request linked above was read through the GitHub API: its state, labels, comments, reviews and timeline, including commits that reference it.”
   - “Xen staging, Linux mainline and QEMU were searched for commits that touch the reported code, and the Xen advisory list for new advisories.”
   - “Claude Opus 5.5 wrote the note on the Xen security team's answer, and GPT 6.3 Astra reviewed it.”

7. There is no collapsed “Testing and verification” section. I would read “How this was checked” because the reliability of the status counts depends on which sources were checked and which were unavailable.
