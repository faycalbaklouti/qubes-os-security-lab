1. This rewrites the Qubes audit’s patch archive so readers can find the current patches, see what was tested and check which fixes reached upstream. It also explains why 18 older bundles were withdrawn and preserves the evidence behind those decisions.

2. Someone looking for a fix could mistake an obsolete patch for a usable one or take a successful dry run as proof that it works. Some withdrawn patches would break builds, cause deadlocks or allow unauthorized `qrexec` calls. The old index also gives inconsistent patch counts and outdated information about which fixes have shipped.

3. It separates current patches from historical ones, adds an issue status table, updates patch counts and documents which versions and combinations of patches to use. It distinguishes live tests from builds, harnesses and checks that a patch applies. It also provides a command to verify the archived originals against their SHA-256 digests.

4. Keeping the old paths preserves existing links and lets reviewers investigate what went wrong. Directing readers to the replacements, with warnings on the old pages, helps prevent accidental use of withdrawn patches.

5. I’d check four things before merging:

   - The verified index says every patch passes `git am --whitespace=error`, then names three that need `--whitespace=nowarn`. Which claim is correct?
   - The fourth-pass page says all 12 remaining changes were only checked to apply, but separately describes a sanitizer test for patch 26. The opening breakdown says only ten were checked solely for applicability.
   - The index recommends deploying `11317c` with `11317d` and the `11327` XenStore patch with three companions. The status table says both reports were retracted. Which recommendations still stand, and why?
   - Do the 405 files all have the stated build or test evidence and independent reviews? I’d reconcile the counts against the manifests, check all 18 archive digests and verify the issue and release links.

6. I skimmed these sentences:

   - “The subfolders are `s1-xen-boot`, `s2-qemu-stubdom`, `s3-linux-kernel`, `s4-dom0-wm-gui`, `s5-admin-salt-ansible-aem`, `s6-ipc-unpacker-usb-auth`, `s7-windows-tools-pvdrivers` and `s8-whonix-kicksecure` (ledgers and reviews).”
   - “They include the 5 December 2026 rebases onto `origin/HEAD` and the `mypy`, `black` and dry-run fixups.”
   - “The series include the 5 December 2026 refreshes of `onion-grater` and `qubes-whonix`.”
   - “Earlier Xen releases had it in `p2m.c`, before it was factored out.”
   - “The third pass left `patches/*.patch`, advisories, traces and live Qubes VM state unchanged.”
   - “The non-blocking review notes on `verify_hdr()` in the `qubesdb` `s6` file and on the `%files` of `rpm_spec/core-dom0.spec.in` were resolved on 9 December 2026.”
   - “Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.”
   - “Review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There’s no “Testing and verification” fold in the supplied text. I’d open one for this documentation change to see whether the author checked the links, counts, archive digests and upstream status against their sources. I wouldn’t open the reviewer-rounds fold on a first read unless I needed to reconcile a particular verification claim.
