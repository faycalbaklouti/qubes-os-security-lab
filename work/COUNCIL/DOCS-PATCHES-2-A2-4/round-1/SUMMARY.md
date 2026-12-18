# Council DOCS-PATCHES-2-A2-4, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut patches__verified__linux-kernel__README.md: openai/gpt-6.3-astra | 15 cuts applied, 0 not found | - | - | 49 s |
| reader patches__verified__linux-kernel__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |
| cut patches__verified__saturation__README.md: openai/gpt-6.3-astra | 22 cuts applied, 0 not found | - | - | 54 s |
| reader patches__verified__saturation__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |
| cut patches__verified__userspace-c__README.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 50 s |
| reader patches__verified__userspace-c__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 45 s |
| cut patches__verified__xen-qemu__README.md: openai/gpt-6.3-astra | 24 cuts applied, 0 not found | - | - | 42 s |
| reader patches__verified__xen-qemu__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## patches__verified__linux-kernel__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-4/round-1/cut-patches__verified__linux-kernel__README.md` (15 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "These 14 patches fix bugs in the Xen and USB/IP drivers of the Qubes OS 4.3 kernel: use-after-free and race bugs in the disk, network, event-channel and grant-table drivers that a qube can reach through a backend or a frontend." WITH "These 14 patches fix use-after-free bugs and races in disk, network, event-channel and grant-table drivers that a qube can reach through a backend or frontend."
- REPLACE "Every patch targets the `stable-6.18` kernel tree of Qubes OS 4.3 (`linux-6.18.65` with the Qubes `stable-6.18` patches applied)." WITH "All patches target `linux-6.18.65` with the Qubes OS 4.3 `stable-6.18` patches applied."
- REPLACE "was merged. The fixed kernels were in the R4.3 testing repositories, not yet in stable ([advisory 01]" WITH "was merged ([advisory 01]"
- REPLACE "XSA-547 is not part of QSB-129 and follows the normal Linux stable updates." WITH "XSA-547 follows regular Linux stable updates, outside QSB-129."
- REPLACE "No submission of the other three files is recorded." WITH "No submission is recorded for the other three."
- REPLACE "The file names keep the number of the issue they were first filed under." WITH "File names retain the original issue numbers."
- REPLACE "was a bundled issue; after a maintainer asked for separate issues, it was narrowed on 3 December 2026 to a `qrexec-daemon` bug, so it no longer tracks the kernel patches here." WITH "was a bundled issue. At a maintainer's request for separate issues, it was narrowed on 3 December 2026 to a `qrexec-daemon` bug and no longer tracks these kernel patches."
- REPLACE "the source defects that these patches fix still hold." WITH "the underlying source defects remain valid."
- REPLACE "Every patch compiles into real `.ko` and `.o` kernel objects under strict Kbuild flags," WITH "Every patch builds `.ko` and `.o` kernel objects with Kbuild flags"
- REPLACE "All of them passed a hostile kernel review:" WITH "All passed a hostile kernel review:"
- REPLACE "Booted kernels on live Qubes OS 4.3.2 and 10,000-round post-fix runs for this baseline of 14 patches are in" WITH "For these 14 patches, live Qubes OS 4.3.2 kernel boots and 10,000-round post-fix runs are in"
- REPLACE "The patches here target 6.18.65 and apply there." WITH "These patches apply to 6.18.65."
- REPLACE "The other 34 of the 37 published in-tree kernel patches still apply." WITH "The other 34 of 37 published in-tree kernel patches still apply."
- REPLACE "This was an apply-only check; nothing was rebased or built on 6.18.66." WITH "Only patch application was checked on 6.18.66; no rebase or build."
- REPLACE "Apply in exact `git am --whitespace=error` order, after this folder:" WITH "After this folder, apply in order with `git am --whitespace=error`:"

### Reader

1. This README catalogs 14 Linux 6.18.65 driver patches for Qubes OS 4.3, their upstream status and the evidence that they work. It also explains which patches still apply to 6.18.66 and how to combine them with later patch sets.

2. A qube can trigger a use-after-free in dom0's disk backend or a race that crashes its network qube. The fixed kernels were still in testing on 18 December 2026. The impact of several other defects is less clear, and the earlier security claim about four frontend patches was retracted.

3. The patches address driver races, memory lifetime, bounds checking and resource cleanup. The README identifies which fixes reached upstream, which were submitted and which stayed in the audit repository.

4. The page explains why some patches weren't submitted and why others no longer apply. Why the individual fixes take their particular approaches is not stated.

5. I'd check three things before merging:
   - How do the 14, 20 and 13 patches listed here add up to the claimed 55? I count 47.
   - Do the linked live traces cover all 14 patches, including the revised `11331c`?
   - Does the opening claim about defects reachable from a qube apply to all 14? The table says two triggers stay within one domain and Qubes users don't encounter the vSCSI case.

6. I skimmed these sentences:

   > At a maintainer's request for separate issues, it was narrowed on 3 December 2026 to a `qrexec-daemon` bug and no longer tracks these kernel patches.

   > All passed a hostile kernel review: round-1 report, resolved round-1 PoC verification, full summary.

   > `../saturation/s3-linux-kernel/`, 20 patches: 10 in-tree `6.18.65` patches for `usbip-host`, `xen-pciback`, the `xen-netback` control ring and Toeplitz bounce-buffering, `gntdev-dmabuf`, `gntalloc`, `xenbus`, `xen-blkback` and `privcmd`, plus 10 out-of-tree and packaging patches for `v4l2loopback v0.15.3`, `dummy-psu` and `u2mfn` (`39-MEDIUM`).

   > They cover the DMA flags and URB lifecycle of `usbip` / `vhci`, `0006` (`xen-gntdev` calls `copy_to_user()` outside `priv->lock`), the AER wait queue and `aer_lock` of `xen-pciback`, the reconnect `BUG_ON` and `INVALID_GRANT_REF` of `xen-blkfront` / `xen-netfront`, and `alloc_discontig_frames()` in `mmu_pv` (`48-MEDIUM`).

   > Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.

   > Review by GPT 6.3 Astra.

   > Written with AI assistance.

7. There is no collapsed “Testing and verification” section. The testing summary is already visible. I'd open the per-patch Kbuild and sanitizer logs to check the blanket claim that every patch fails before and passes after, then follow the live traces to check what actually ran on Qubes.

## patches__verified__saturation__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-4/round-1/cut-patches__verified__saturation__README.md` (22 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "These 133 patch files come from the full-saturation audit of Qubes OS R4.3:" WITH "The Qubes OS R4.3 audit covered"
- DELETE ", 124 in all"
- REPLACE "Every file was compiled with `-Werror` and verified with sanitizers, `qtest` or containers, and went through adversarial review." WITH "Every file was compiled with `-Werror`, tested with sanitizers, `qtest` or containers, and reviewed adversarially."
- REPLACE "None of them is a Qubes security bulletin issue." WITH "None is a Qubes security bulletin issue."
- REPLACE "PCI options set to `False` that turn the option on in dom0 (merged upstream)" WITH "PCI options that turn on in dom0 when set to `False` (merged upstream)"
- REPLACE "What the fixes are about" WITH "What the patches fix"
- REPLACE "Each folder has its own `SHA256SUMS.txt`." WITH "Each folder has a `SHA256SUMS.txt`."
- REPLACE "State on 17 December 2026, from the upstream sections of the advisories. Each advisory has the full table." WITH "Status on 17 December 2026. Each advisory's upstream section has the full table."
- REPLACE "The PCI fix is merged: marmarek merged" WITH "For PCI, marmarek merged"
- REPLACE "The AEM label check went upstream later as" WITH "The AEM label check later went upstream as"
- REPLACE "which holds the upstream versions: issues and pull requests are open, and the maintainer approved three of the pull requests" WITH "for the upstream versions. Issues and pull requests are open. The maintainer approved three pull requests."
- REPLACE "What each folder covers, in detail" WITH "Folder details"
- REPLACE "How this folder stacks with the others" WITH "Patch order"
- REPLACE "at the milestone of 4 December 2026" WITH "as of 4 December 2026"
- REPLACE "were refreshed in place, so that they apply with strict `git am --whitespace=error` on `origin/HEAD` and pass CI lint" WITH "were refreshed in place to apply with `git am --whitespace=error` on `origin/HEAD` and pass CI lint"
- REPLACE "It applies directly there in two commits, and the `11322-*-main` files in [`userspace-c/`](../userspace-c/README.md) must **not** be applied before it." WITH "It applies there in two commits. Do **not** apply the `11322-*-main` files in [`userspace-c/`](../userspace-c/README.md) first."
- REPLACE "one 82-character line in commit 3/7 was wrapped for upstream's `black -l80` job, with nothing else changed" WITH "only one 82-character line in commit 3/7 was wrapped for upstream's `black -l80` job"
- REPLACE "commit 1/3 now keeps only the user-name check, because upstream's code refuses bad limit values there." WITH "commit 1/3 keeps only the user-name check because upstream rejects invalid limits."
- REPLACE "The evidence is builds, unit tests and sanitizer probes in containers, not a live test." WITH "Container builds, unit tests and sanitizer probes only. No live test."
- REPLACE "Only the context and hunk line numbers of two `qubes/ext/pci.py` hunks changed, with no `+`/`-` line" WITH "Only context and line numbers changed in two `qubes/ext/pci.py` hunks, with no `+`/`-` line"
- REPLACE "its body is unchanged and only offsets moved." WITH "only offsets changed."
- REPLACE "The evidence is container builds and tests only." WITH "Container builds and tests only."

### Reader

1. This is an index of 133 patch files from the Qubes OS R4.3 audit, covering 109 official components and 15 Whonix and Kicksecure repositories. It groups the fixes by subsystem, links to their advisories and records which fixes went upstream.

2. Qubes users can encounter stalled qube shutdowns, login without the configured YubiKey, PCI options enabled despite being set to `False`, and qube windows appearing above the lock screen. Other problems affect particular configurations, including Windows qubes and Whonix workstations.

3. The patches address the defects listed in each folder. The README documents their application order, upstream status and compatibility with particular source revisions. It doesn't explain the individual fixes in detail.

4. The patches were tested on top of an earlier patch series, which explains why application order matters. The rationale for the individual fixes is not stated.

5. I'd check four things before merging:
   - Why does the text say 233 patches on 4 December when 102 earlier patches plus 133 here makes 235? Were two added later?
   - Does the evidence support the claim that every file was compiled with `-Werror`, including patches for interpreted languages?
   - Does the coverage manifest distinguish repositories audited from repositories that actually received patches?
   - Can someone applying the series find all exceptions to the stated patch order without reading the entire refresh history? The QubesDB warning is easy to miss.

6. I skimmed these sentences:

   > The `pvgrub2` command-line fix was mailed to the GRUB development list on 12 December as patch 2 of an RFC.

   > In `s2-qemu-stubdom/` the descriptions in `01b-qubes-gui-agent-xen-hvm-stubdom-main.patch` and `02-qubes-vmm-xen-stubdom-linux-s2.patch` were corrected (commit messages, and in `02` also one comment in `rootfs/init`; no code change).

   > In `s4-dom0-wm-gui/` the author line of `qubes-desktop-linux-manager-main.patch` was corrected.

   > In `qubes-core-admin-s5b-main.patch`, only one 82-character line in commit 3/7 was wrapped for upstream's `black -l80` job, as part of the lint-cleaned `qubes-core-admin` `main` stack on `da440b65e2`.

   > In both `qubes-core-admin-linux` files one paragraph of the commit 2/3 message (`zvol_is_qubes_volume`) was corrected: the old script printed 0 for partitions p1 to p9, while for p10 and above it failed and left udev's default in place.

   > Both `main` files and their `release4.3` twins (`qubes-manager-r43.patch` here and in `../frontiers/`) were re-authored to `faycalbaklouti <faycalbaklouti@users.noreply.github.com>`, with the trees `c60c200445db` and `5e43de682497` unchanged.

7. There is no visible “Testing and verification” section. I'd open the linked coverage ledgers and “Review records” to check the blanket testing claim and see which fixes were tested on a live system.

## patches__verified__userspace-c__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-4/round-1/cut-patches__verified__userspace-c__README.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "These patches fix C userspace components of Qubes OS 4.3:" WITH "The Qubes OS 4.3 fixes cover"
- REPLACE "Two of them are fixed upstream: the QubesDB header leak, and the missing border, which shipped with QSB-128." WITH "Upstream fixed the QubesDB header leak and the missing border (QSB-128)."
- REPLACE "Each fix failed a deterministic AddressSanitizer, UndefinedBehaviorSanitizer, LeakSanitizer or MemorySanitizer test against the real production source before the patch and passed it after." WITH "For each patch, the production source failed a deterministic ASan, UBSan, LSan or MSan test before the fix and passed it after."
- REPLACE "All of them went through a hostile adversarial review" WITH "All patches underwent adversarial review"
- REPLACE "The pull request has only the one-line allocation fix; `11330a` also fixes the empty item" WITH "The PR contains only the one-line allocation fix; `11330a` also fixes the empty item"
- REPLACE "The bundled issues of the first report changed after it." WITH "The original bundled issues were narrowed."
- REPLACE "How each patch was shown" WITH "How patches were tested"
- REPLACE "All three are kept for older `main` trees, and so that links keep working." WITH "All three remain for older `main` trees and existing links."
- REPLACE "files instead, which apply directly onto `ec67cc96a3`." WITH "files directly on `ec67cc96a3`."
- DELETE "For the full stack on top of this folder, see:"
- REPLACE "Check the files with `sha256sum -c SHA256SUMS.txt`." WITH "`sha256sum -c SHA256SUMS.txt`"

### Reader

1. This is a guide to the C userspace patches for Qubes OS 4.3. It lists what each patch fixes, whether upstream has taken it, how it was tested and which files to apply to each branch.

2. Older versions of QubesDB leak dom0 stack data, and some windows can appear without their two-pixel border. The README also lists parsing, audio, clipboard and failure-handling bugs. Who encounters each bug and what they experience is mostly not stated.

3. The README identifies patches that upstream fixes have superseded and explains how to apply the remaining patches without duplicating changes. It links each patch to its test results and, where available, its upstream submission.

4. The patch sets differ between branches because upstream has already fixed some of the bugs. Older files remain available for older source trees and existing links. The reasons for the individual implementation choices are not stated.

5. I'd check that the `main` versions of `s6` and `pass2` really apply to `release4.3` at `v4.3.4`. I'd also ask where to find `11326e`, what to apply on GUI daemon `v4.3.19`, and whether `4/4 FAIL` to `0/4` means all four tests passed. I'd check which patches the live traces cover, since the component tests and live tests establish different things.

6. I would have skimmed these sentences:

   > Every patch was built with its component's real build system on Fedora 41 (`gcc 14.3.1` / `clang 19.1.7`, matching the Qubes 4.3 dom0) and Fedora 44 (`gcc 16.2.1` / `clang 22.1.8`, matching the Qubes 4.3 templates), under `-Wall -Wextra -Werror` with zero suppressed warnings.

   > The original bundled issues were narrowed.

   > Upstream pull request `#86` of `QubesOS/qubes-core-qubesdb` ("Zero-initialize struct qdb_hdr across client and daemon", the fix for `#11322`) was merged on 5 December 2026.

   > On 5 December 2026 `QubesOS/qubes-gui-daemon` merged its own fixes for `#11316` (`Merge branch 'border-bypass'`, `4d8c2519ec` on `main`, `v4.3.20` `0542143e1b` on `release4.3`) and 9 clipboard metadata and buffer commits (the `w2-5-05` area).

   > At that time `qubes-gui-daemon-4.3.20-1.fc41` was published in R4.3 `current-testing` and `security-testing`, while R4.3 `current` still shipped `4.3.18-1.fc41`.

   > 4.3.20 reached the R4.3 stable repositories on 16 December 2026.

7. There is no collapsed “Testing and verification” section. The “How patches were tested” table is already visible. I'd open the linked test logs and live traces for the patches I intended to apply, particularly to check whether the tested versions match my source tree.

## patches__verified__xen-qemu__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-4/round-1/cut-patches__verified__xen-qemu__README.md` (24 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "These 18 patches fix the Xen `4.19.6-6` / `4.19.6-7` hypervisor, the C `xenstored`, and QEMU `9.0.2` in the stubdomains of Qubes OS 4.3.2, plus the shared GUI buffer code." WITH "These 18 patches also cover the shared GUI buffer code in Qubes OS 4.3.2."
- REPLACE "Several others are now fixed upstream by XSAs of December 2026, and the table says which." WITH "December 2026 XSAs fixed several others upstream."
- REPLACE "Every patch targets the exact Qubes OS 4.3.2 `release4.3` sources of the trusted computing base:" WITH "All patches target the Qubes OS 4.3.2 `release4.3` trusted computing base:"
- REPLACE "## Where they stand upstream" WITH "## Upstream status"
- REPLACE "The P2M type of HVM grants, read-only against read-write" WITH "HVM grant P2M type: read-only vs. read-write"
- REPLACE "The refcount of `shared_info` on a soft reset" WITH "`shared_info` refcount on soft reset"
- REPLACE "`get_fpu` in the emulation of `vcvtps2ph`" WITH "`get_fpu` in `vcvtps2ph` emulation"
- REPLACE "Reconnect handling of `double-buffer.c`" WITH "Reconnects in `double-buffer.c`"
- REPLACE "An RFC of the fix went to xen-devel on 11 December." WITH "The RFC went to xen-devel on 11 December."
- REPLACE "Both fix the symptom; the root cause is fixed by the non-XSA `1c07278d90` in `staging` only." WITH "Both fix the symptom. Only `staging` has the root fix, non-XSA `1c07278d90`."
- REPLACE "Prefer upstream: this file also refuses to enable an ioreq server whose pages aren't mapped yet, which may break some device models." WITH "Prefer upstream: this patch also blocks enabling an ioreq server before its pages are mapped, which may break some device models."
- REPLACE "An RFC went to xen-devel with the Xen security team in Cc on 12 December 2026." WITH "An RFC went to xen-devel on 12 December 2026, copying Xen security."
- REPLACE "Not sent to QEMU, whose policy needs human-written patches and a real-name sign-off" WITH "Not sent: QEMU requires human-written patches and a real-name sign-off"
- REPLACE "The bundled issues of the first report are closed. This audit closed" WITH "This audit closed both original bundled issues:"
- REPLACE "All 18 patches were compiled cleanly into real production binaries, with zero warnings suppressed:" WITH "All 18 patches built cleanly into production binaries without suppressing warnings:"
- REPLACE "11 are Xen hypervisor patches, 1 is C `xenstored`, and 6 are QEMU 9.0.2 / `double-buffer.c`." WITH "The split is 11 Xen hypervisor, 1 C `xenstored` and 6 QEMU 9.0.2 / `double-buffer.c` patches."
- REPLACE "Each failed a deterministic ASan, UBSan and LSan test linked against the real source before the fix and passed it after, with zero `#ifdef FIXED` switches." WITH "Each deterministic ASan, UBSan and LSan test linked against the real source failed before the fix and passed after, without `#ifdef FIXED` switches."
- REPLACE "All passed a hostile adversarial review" WITH "All passed adversarial review"
- REPLACE "Production build log and sanitizer log of each patch" WITH "Build and sanitizer logs by patch"
- REPLACE "## Stacking with the later Xen and QEMU series" WITH "## Applying the later Xen and QEMU series"
- REPLACE "which is upstream as `0510-xsa543.patch`" WITH "already included as `0510-xsa543.patch`"
- REPLACE "the bounds of the Ring -1 heap out-of-bounds bit write in `bind_pt_irq`" WITH "the Ring -1 heap out-of-bounds bit write in `bind_pt_irq`"
- REPLACE "including the `0012` fix for the HVM crash through a straddling vIO-APIC MMIO access" WITH "including `0012` for the HVM crash on a straddling vIO-APIC MMIO access"
- REPLACE "Check the files with `sha256sum -c SHA256SUMS.txt`." WITH "Run `sha256sum -c SHA256SUMS.txt`."

### Reader

1. This is an index of 18 patches for Xen, `xenstored`, QEMU and shared GUI buffers in Qubes OS 4.3.2. It explains which fixes are already upstream, which still need local patches and how to combine them with later patch series.

2. The most serious bug leaves a freed host page mapped, allowing a guest to read and write memory across domain boundaries. The text doesn't say which guest configurations are affected. For several QEMU patches, it names the component without explaining what goes wrong.

3. The patches address memory safety, permission checks, resource accounting and device emulation bugs. The README identifies patches to skip on Xen 4.19.6-7 and mandatory companion fixes for `xenstored`.

4. Qubes hasn't incorporated all the upstream fixes yet. Some upstream fixes cover more cases than the local patches, so the README recommends preferring them where available. The reason for each individual implementation is generally not stated.

5. I'd check why the application instructions include `11327-07` despite the warning that it may break device models. I'd also check whether the complete recommended patch stack was tested together, which patches have live verification, and which guest configurations are exposed to `11325`.

6. I skimmed these sentences:

   - “No Xen fix or XSA exists yet.”
   - “Keep it until Qubes rebases past `4.19.6-7`.”
   - “Keep this file until Qubes rebases past `4.19.6-7`.”
   - “The split is 11 Xen hypervisor, 1 C `xenstored` and 6 QEMU 9.0.2 / `double-buffer.c` patches.”
   - “Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.”
   - “Review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There is no collapsed “Testing and verification” section. I would open “Build and sanitizer logs by patch” to see which tests support each fix, then follow the live traces to distinguish sanitizer results from tests on a running system.
