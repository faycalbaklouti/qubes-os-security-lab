1. This is a snapshot of the Qubes OS security audit as of 12 December 2026. It claims all 109 components in the R4.3 build configuration were audited and explains why some repositories remain outside that coverage.

2. Neither of the two partially audited repositories exposes R4.3 users to the bugs described. The Xen branch has a lock leak and a debug assertion that only dom0 can trigger. The unreleased virtio-gpu frontend has three availability bugs.

3. The page records the audit status of 369 projects, defines what counts as audited, explains the exclusions and reports follow-up checks on upstream changes.

4. The R4.3 build configuration gives the audit a way to distinguish gaps that affect the shipped release from repositories that Qubes no longer builds. Requiring a review document tied to a commit makes the coverage claims checkable.

5. Where can I find the full list of 369 records and the review document for each audited commit? I'd check all 109 components against the build configuration at the audited revision. I'd also ask whether the two entries marked “partial” are still partial after the follow-up checks, and what remains unchecked if so.

6. I would have skimmed these sentences:

   - “The sibling projects are Heads, TrenchBoot, Dasharo, TrouSerS, `xen.git`, QWT-NG, the Whonix installer, Mirage dependents, quBSD, the kernel and QEMU, and the forum guides.”
   - “Since R4.2, `qubes-builderv2` uploads packages in `Upload-component`.”
   - “The `release4.3` cherry-pick `a1bc31ab` dropped 9 docstring lines, and the open PR `qubes-core-admin#1018` restores them.”
   - “`e26d1027` logs 10 to 16 lines per failed qube call.”
   - “Minor; not sent.”

7. There is no “Testing and verification” section to open. I'd follow a link to the underlying coverage records first, since the main claim is that everything R4.3 ships was audited.
