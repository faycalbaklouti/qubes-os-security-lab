# Xen TrenchBoot v4: partial review

The series doesn't apply unchanged to the supplied Xen 4.22 tree. It targets a 4.23 development commit. The read-only check found three conflicts, all in `xen/arch/x86/Makefile`.

The one low-ranked observation concerns AMD-only builds: patch 20 adds AMD support, but patch 07 requires Intel support to enable Secure Launch. Both vendor options default to on in the comparison tree. The three notes cover the backport, boot guide omissions and ambiguous Panther Lake wording.

I checked the cover letter, 23 patch descriptions and all nine replies, including two recovered from the mailbox. [FINDINGS.md](FINDINGS.md) separates the existing discussion from these observations. The line-by-line implementation and hardware review remains incomplete. No build or boot test ran.

The reports are in `work/REV-AEM-TRENCHBOOT-ASTRA/` on `build-host`. The runner checks `/srv/qubes-lab/runs/completion-20261212/REV-AEM-TRENCHBOOT-ASTRA/STATUS` on `aws` and accepts only `done` or `blocked`. I couldn't transfer the reports: the task prohibits SSH to `aws`, the relay is disconnected, and I found no shared mount.
