# Council DOCS-PATCHES-1-A2-1, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut DOCS-PATCHES-1-A2-1.docs.patch: openai/gpt-6.3-astra | 27 cuts applied, 0 not found | - | - | 87 s |
| reader DOCS-PATCHES-1-A2-1.docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 56 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## DOCS-PATCHES-1-A2-1.docs.patch

Cut text: `/srv/lanes/council/DOCS-PATCHES-1-A2-1/round-1/cut-DOCS-PATCHES-1-A2-1.docs.patch` (27 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This folder holds the patches written during the audit and the notes on how each one was tested." WITH "This folder holds the audit patches and their test notes."
- REPLACE "The other folders and files here are older passes, kept so that links and history stay valid." WITH "Older passes remain here to preserve links and history."
- REPLACE "## Where the issues these patches address stand" WITH "## Issue status"
- DELETE "They are for review only."
- REPLACE "The fixes later sent upstream for these issues are the pull requests in the table above." WITH "The table above lists the later upstream pull requests for these fixes."
- DELETE "Their original bytes are kept for investigation, not for installation, and their former public patch links don't apply on purpose."
- REPLACE "CI checks the SHA-256 of each archive, and the archives are not reformatted just to silence a warning." WITH "CI checks each archive's SHA-256."
- REPLACE "Seven had new bugs that the reviewers found, an upstream fix made the same day overtook one, and one addressed a retracted claim." WITH "Seven introduced bugs, one was superseded by an upstream fix that day, and one addressed a retracted claim."
- REPLACE "The first version shared its new limits on entries, data size and watches between the writes of a qube and the writes of dom0 itself." WITH "The first version applied the same new limits on entries, data size and watches to a qube's and dom0's writes combined."
- REPLACE "The test of each commit fails on the code before it and passes after it" WITH "Each commit's test fails before it and passes after it"
- REPLACE "This page records how the first versions of two dom0 admin patches were tested. They are `qubes-core-admin.patch` and `qubes-core-admin-linux.patch`, and both were revised in the second review pass on 30 November 2026, so the test counts below are for versions that are no longer in this folder." WITH "The test counts cover the original dom0 patches `qubes-core-admin.patch` and `qubes-core-admin-linux.patch`. Both were revised in the second review pass on 30 November 2026. The originals are no longer in this folder."
- DELETE "This folder is a record of the fourth-pass patches as they stood on 2 December 2026."
- REPLACE "Upstream fixed some of the same bugs itself:" WITH "Upstream fixes:"
- DELETE "Later pull requests for the bugs of patches 01, 23 and 26 are listed with each patch below."
- DELETE "Two things stay open."
- REPLACE "This folder is a record of the third-pass patches for Linux 6.18, Xen 4.19 and Qubes OS components, as they stood on 2 December 2026. They are `git format-patch` series." WITH "These `git format-patch` series target Linux 6.18, Xen 4.19 and Qubes OS components."
- DELETE "The sections below keep the record of 2 December 2026."
- REPLACE "The old dry-run and model tests missed those regressions in group 0 DNS and container or hotspot forwarding." WITH "The old dry-run and model tests missed both regressions in group 0."
- REPLACE "This third pass changed no second-pass patch file in `patches/*.patch`, no advisory, no trace and no live Qubes VM state." WITH "The third pass left `patches/*.patch`, advisories, traces and live Qubes VM state unchanged."
- REPLACE "This folder holds the verified patches of the audit: 405 patch files across all 204 audited official Qubes OS, Whonix, Kicksecure, contrib and Mirage repositories and all 34 audited community repositories." WITH "The 405 verified patch files cover all 204 audited official Qubes OS, Whonix, Kicksecure, contrib and Mirage repositories and all 34 audited community repositories."
- REPLACE "Some were also run live on Qubes OS 4.3.2, and the traces named below record those runs." WITH "The traces below document live runs of some patches on Qubes OS 4.3.2."
- REPLACE "The post-saturation patches cover Xen `4.19.6-7` (19), Linux `6.18.65` (13), QEMU `9.0.2` stubdomains (20), `qubes-gui-daemon` `v4.3.18` and `v4.3.20` (6), userspace IPC, unpacker, U2F and proxies (15), `qubesd`, NetVM and Whonix (6), and the unified Pass-2 commits (15). They are explained in Advisories" WITH "The post-saturation patches are explained in Advisories"
- REPLACE "These folders keep their files as `.diff`, or in folders of their own, so that the `.patch` counts above don't count anything twice and stay pinned:" WITH "Separate folders and `.diff` files keep the `.patch` totals fixed and prevent double counting:"
- DELETE "These rules say what to apply where."
- REPLACE "The builds were real component, Rust, Python, kernel and hypervisor builds, with `-Werror` and no suppressed warnings." WITH "The component, Rust, Python, kernel and hypervisor builds used `-Werror` with no suppressed warnings."
- REPLACE "Six files were rebased and re-authored on 8 December 2026, and both review families passed them" WITH "Both review families passed all six files"
- REPLACE "Where a provider outage or an output filter blocked a review, the record counts it as incomplete, never as a completed sign-off." WITH "Reviews blocked by provider outages or output filters count as incomplete."

### Reader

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
