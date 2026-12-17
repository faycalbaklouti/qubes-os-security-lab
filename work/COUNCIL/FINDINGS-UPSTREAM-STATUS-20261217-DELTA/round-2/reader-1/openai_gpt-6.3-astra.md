1. This updates the audit’s upstream status page after the fwupd firmware verification report was submitted. It also clarifies how the maintainer tracker checks issue links and which files it skips.

2. Maintainers reading the tracker would still see the fwupd finding as unreported, even though the pull request is open. The underlying flaw lets a compromised UpdateVM stage firmware in dom0, but the shipped Qubes OS 4.3.2 package already has a protective patch.

3. It links fwupd/fwupd#11617, moves the finding from “Not reported yet” to “No reaction yet,” and adjusts the counts while keeping the total at 101. It records that the Windows PV driver repositories were checked through Git and moves the link-check rules next to the instructions for running the check.

4. Git provided access when the Xen website presented a bot check. The text doesn’t say why the link-check documentation moved, though it’s easier to find beside the command.

5. I’d check that fwupd/fwupd#11617 still had no maintainer response at the stated time, that the counts match the individual entries, and that `check_index.py` implements the documented exceptions. Does the opening sentence mean to exclude merged but unreleased fixes, which the table still includes?

6. I would have skimmed these sentences:

   > The fixed findings follow at the end.

   > The default branches of the affected projects were checked for maintainer commits since 4 December, and the Qubes `updates-status` repository for whether a package is in a testing or a stable repository.

   > Xen staging, Linux mainline and QEMU were searched for commits that touch the reported code, and the Xen advisory list for new advisories.

   > Patch 26's real-source regression is a separate, runnable example of a limited but honest before/after test.

7. There’s no “Testing and verification” section in the supplied text. I’d read “How this was checked” and look for the link-check result, since those are the relevant checks for this documentation update.
