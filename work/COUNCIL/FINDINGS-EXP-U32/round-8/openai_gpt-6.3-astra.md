BLOCKING: none

NON-BLOCKING:
- Round 7, Astra blocking 1 (W4/T7) | Resolved. “These checks are for the stock boot setup of Qubes OS 4.3.2” excludes the draft hook that supplied the counterexample. Keep the explanation of what the missing devices file means under that scope. [SECURITY-WRITING.md §3](../inputs/prose/SECURITY-WRITING.md).
- Astra 1 | Resolved. The two boot demonstrations remain separate from the write-access test. The workaround warning and the rebuilt image’s provenance remain visible. [SECURITY-WRITING.md §§2–4](../inputs/prose/SECURITY-WRITING.md).
- Astra 2 | Resolved. The audit lead connects the findings, limits the controller exclusion to the test setup and retains the script provenance. [DOCS.md §7](../inputs/prose/DOCS.md).
- Astra 3 | Resolved. The table references exclude the additional boot. The empty-slot statement covers only this route. Both corrections retain their reasons. [SECURITY-WRITING.md §4](../inputs/prose/SECURITY-WRITING.md).
- Astra 4 | Resolved. Automatic mounting, deliberate mounting, recounting the first log and reproducing a delay remain distinct. The privileged rescan is a control. Keep excerpts and links rather than duplicating complete logs. [DOCS.md §§1–4](../inputs/prose/DOCS.md).
- Astra 5 | Resolved. The replacement table describes `#255 draft` without incorrectly restricting it to one file.
- Astra 6 | Resolved. The source-only checks are explicit. The advisory names the conditions and distinguishes predictions from observations. [DOCS.md §7](../inputs/prose/DOCS.md).
- Astra 7 | Resolved. The additional boot specifies that the card was present. The reader description separates identification from driver binding. Retain the PCI class and device ID. [ISSUES.md §4](../inputs/prose/ISSUES.md).
- Astra 8 | Resolved. The experimental rule remains distinct from the recommended workarounds, with its compatibility cost disclosed. [PRS.md §6](../inputs/prose/PRS.md).
- Astra 9 | Resolved. The replacement tables retain the corrected run and qube-name entries.
- Astra 10 | Resolved. The audit names the actors, the advisory clarifies the antecedents and the partition proof uses consistent terminology. [DOCS.md §6](../inputs/prose/DOCS.md).
- Astra 11 (W4/T7) | Resolved. The advisory states the demonstrated write capability first and explicitly excludes a boot of a card written by a qube. [SECURITY-WRITING.md §4](../inputs/prose/SECURITY-WRITING.md).
- Astra 12 (S1/S6) | Resolved. Keep “boot the root file system” rather than “boot from an SD card.” The distinction matters because the earlier boot components still come from dom0. [DOCS.md §§2,7](../inputs/prose/DOCS.md).
- Astra 13 (W4/T7) | Resolved. “Can boot” accommodates the emergency-shell outcome without weakening the demonstrated finding. [SECURITY-WRITING.md §4](../inputs/prose/SECURITY-WRITING.md).
- Astra 14 and Neon’s optional note (W1/S6) | Resolved. The draft option, the two table rows and the additional boot are unambiguous. Keep the journal reference and separate draft record so readers can distinguish tested behavior from the open PR. [DOCS.md §§1,7](../inputs/prose/DOCS.md).
- Astra 15 (T1/T6) | Resolved. The udev proof opens with the observed effect. Keep the comparison table, restoration check, screenshot, compatibility limitation and untested reader assignment. [DOCS.md §§5,7](../inputs/prose/DOCS.md).
- Astra 16 (W4/T7) | Resolved. The qualification about visible partitions accommodates the unsuccessful second run. Keep the recorded duration as an observation from that emulated run, with KSM disclosed, rather than a performance estimate for other systems. The worker count remains a lower bound and the growth claim comes from source reading. [ISSUES.md §§5,7](../inputs/prose/ISSUES.md).
- Astra 17 (W8/S8) | Resolved. The QMP record starts the device additions at 13:39:37 UTC and the subsequent dom0 record starts at 13:40:33 UTC. The revised sentence describes that snapshot. Keep the distinction between automatic enumeration and the privileged control. [SECURITY-WRITING.md §5](../inputs/prose/SECURITY-WRITING.md).
- Astra 18 | Resolved. Keep one advisory, one overview and separate proof records. Narrow tables, linked evidence and explicit corrections serve different readers without duplicating the raw records. Retain the dated upstream status, versions, KSM disclosure, exclusions, replacement tables and final model lines. Tracker documentation takes precedence over upstream PR formatting here. [DOCS.md §§1–4](../inputs/prose/DOCS.md), [PRS.md §7](../inputs/prose/PRS.md).
- Neon and Carbon | Both prior verdicts stand. Neon’s sole optional change is covered under Astra 14. Carbon requested no further changes.

CHOICE: Keep card removal first, the devices-file workaround second with its verification limits, and the incompatible experimental rule in the evidence record. Retain `sec:mid` for the boot finding and `bug:low` for the other two. The demonstrated effects, preconditions and explicit limits support those distinctions. [SECURITY-WRITING.md §§4–6](../inputs/prose/SECURITY-WRITING.md).

VERDICT: ready
