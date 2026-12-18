# Council DOCS-PATCHES-2-A2-5, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut patches__verified__post-saturation__p1-xen-419__README.md: openai/gpt-6.3-astra | 20 cuts applied, 0 not found | - | - | 45 s |
| reader patches__verified__post-saturation__p1-xen-419__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |
| cut patches__verified__post-saturation__p2-linux-618__README.md: openai/gpt-6.3-astra | 24 cuts applied, 1 not found | - | - | 50 s |
| reader patches__verified__post-saturation__p2-linux-618__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |
| cut patches__verified__post-saturation__p3-qemu-902__README.md: openai/gpt-6.3-astra | 30 cuts applied, 0 not found | - | - | 59 s |
| reader patches__verified__post-saturation__p3-qemu-902__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |
| cut patches__verified__post-saturation__README.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 36 s |
| reader patches__verified__post-saturation__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 39 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## patches__verified__post-saturation__p1-xen-419__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-5/round-1/cut-patches__verified__post-saturation__p1-xen-419__README.md` (20 cuts applied, 0 not found in the text).

### Cuts

- DELETE ", including a host crash from an HVM qube"
- REPLACE "The most important patch, `0012`, stops a compromised HVM qube from crashing the whole computer." WITH "Patch `0012` stops a compromised HVM qube from crashing the host."
- REPLACE "All 19 patches sit outside the Qubes security bulletin bar, in" WITH "None of the 19 patches qualifies for a Qubes security bulletin. See"
- REPLACE "It stays out of folder `01` strictly because it has not been triggered on a running hypervisor (no security impact demonstrated), not because of the DoS policy." WITH "Only the lack of a live hypervisor reproduction keeps it out of folder `01` (no security impact demonstrated), not the DoS policy."
- REPLACE "The same kind of console flood from the old `xenoprof` interface, reachable only from PV guests" WITH "The same console flood through the old `xenoprof` interface, reachable only from PV guests"
- REPLACE "The IO-APIC host crash described above" WITH "The IO-APIC host crash"
- REPLACE "Parallel `hypfs` readers in dom0 share one path buffer; dom0 only, no security impact demonstrated" WITH "Parallel `hypfs` readers share one path buffer; dom0 only, no security impact demonstrated"
- REPLACE "A live update of `xenstored` can stay pending forever and hold back every new transaction" WITH "A pending `xenstored` live update can block all new transactions indefinitely"
- REPLACE "`bunzip2` doesn't stop at the end of the input in its Huffman loop, and has an undefined 31/32-bit shift; hardening only" WITH "The `bunzip2` Huffman loop ignores EOF; a 31/32-bit shift is undefined. Hardening only"
- REPLACE "No Qubes package carried XSA-549 at the check of 16 December 2026" WITH "No Qubes package carried XSA-549 when checked on 16 December 2026"
- REPLACE "The RFC that went to xen-devel on 11 December was marked superseded on 12 December." WITH "The 11 December xen-devel RFC was marked superseded on 12 December."
- REPLACE "Recorded as pending, `0015` at low priority" WITH "Pending; `0015` is low priority"
- REPLACE "Held: their impact is not established" WITH "Held: impact unconfirmed"
- REPLACE "The 18 patches apply cleanly both on the `4.19.6-7` stack and on `6e3e1610`." WITH "All 18 apply cleanly to the `4.19.6-7` stack and `6e3e1610`."
- REPLACE "Where each patch came from, and the QA changes it carries" WITH "Patch sources and QA changes"
- REPLACE "The inline `lu_status` lines were removed, so that `0018` introduces `lu_abort_for_conn()` cleanly with zero duplication." WITH "Removing the inline `lu_status` lines lets `0018` add `lu_abort_for_conn()` without duplication."
- REPLACE "Both the default build (`rc=0`) and `-DNO_LIVE_UPDATE` (`rc=0`) succeeded, with zero warnings" WITH "Default (`rc=0`) and `-DNO_LIVE_UPDATE` (`rc=0`) builds passed without warnings"
- REPLACE "The second-pass packaging series is" WITH "The series is"
- REPLACE "None of these 13 packaging commits is in `verified/`." WITH "All 13 commits are outside `verified/`."
- REPLACE "the files that aren't `.patch` files pass `git diff --check` cleanly" WITH "all other files pass `git diff --check`"

### Reader

1. This documents 19 patches for Xen 4.19.6-7, including a fix for a compromised HVM qube crashing the entire host. It explains which fixes went upstream, how to apply the series, and what the tests established.

2. A compromised `sys-net`, `sys-usb` or Windows HVM can crash Xen and take down every qube on the host. Upstream fixed this in XSA-549, but no Qubes package carried the fix when checked on 16 December 2026. Other patches address separate problems, including stalled `xenstored` transactions, incorrect guest state after restore and console flooding.

3. Patch `0012` makes Xen terminate the offending guest while keeping the host running. The remaining patches address hypervisor races, memory handling, boot decompression, guest state and `xenstored` cleanup.

4. There’s no runtime workaround for the host crash on PCI and Windows HVMs. Three `xenstored` patches also need to accompany an earlier fix. Why these particular 19 patches form one series is not stated.

5. I’d ask whether `0019` was applied, built and tested on both bases. The page lists 19 patches and 19 matching checksums, but the application results cover only 18. I’d also check whether Qubes now ships XSA-549, whether its fix supersedes `0012`, and what evidence supports the MSI-X claims for `0013` without a live reproduction.

6. I would have skimmed these sentences:

   - “The 11 December xen-devel RFC was marked superseded on 12 December.”
   - “The base `6e3e1610fe51f6b4db54f6b6cd1254b349483891` of `p1b-xen-rest` is equivalent: a tree diff across the whole Xen source shows only a different local variable name in `xen/arch/x86/hvm/grant_table.c`, `exp_type` in `0510-xsa543.patch` against `expected_type` in `11327-01`.”
   - “The series is `../../../qubes-vmm-xen-r4.3.patch`, with `13` commits: `0308` subpage MMIO offset, `0602` libvchan client unmap, `0606` libxl device remove ×3, `1009` xenconsole `-e`, `1017` IGD OpRegion, `1200` `XENMEM_get_mfn_from_pfn` ×2, `0633` libvchan blocking notify, `0634` / `0635` synchronous QMP NUL and limit, and `0636` `array_index_nospec` in `get_ioreq_server`.”
   - “Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.”
   - “Review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There’s no collapsed “Testing and verification” section. I read the visible “How it was tested” table and would open Trace 40 to check the host crash before and after the fix. I’d also open “Patch sources and QA changes” to look for the missing verification of `0019`.

## patches__verified__post-saturation__p2-linux-618__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-5/round-1/cut-patches__verified__post-saturation__p2-linux-618__README.md` (24 cuts applied, 1 not found in the text).

### Cuts

- REPLACE "These 13 patches fix the Linux `6.18.65` kernel of Qubes OS R4.3. The most visible bug: a qube that serves a disk can crash the kernel of the qube that uses it" WITH "On Qubes OS R4.3, a qube that serves a disk can crash the client qube's kernel"
- DELETE "The others fix the USB/IP flag handling and URB life cycle, a `gntdev` deadlock, the PCI error (AER) handling of `xen-pciback`, ring references of new rings and queues, and a page allocator bug in PV kernels."
- REPLACE "All 13 findings are source-bound only, with no run in a live dom0 or on physical USB hardware." WITH "All 13 findings are source-bound only: none was tested in a live dom0 or on physical USB hardware."
- REPLACE "More detail on the impact:" WITH "Impact:"
- DELETE "The stub accepts the flag."
- REPLACE "In a source-bound sanitizer model the controller is given bus address 0." WITH "In a source-bound sanitizer model the controller receives bus address 0."
- REPLACE "`0002` fixes a use-after-free read of `priv->num_urbs`. With the Qubes kernel configuration and xHCI, EHCI, OHCI or UHCI the stale value is 0 or 1, and no memory corruption was shown." WITH "`0002`: With the Qubes kernel configuration and xHCI, EHCI, OHCI or UHCI, the stale `priv->num_urbs` value is 0 or 1. No memory corruption was shown."
- REPLACE "`0006` moves the `copy_to_user()` of `xen-gntdev` outside `priv->lock`." WITH "`0006` moves `copy_to_user()` outside `priv->lock` in `xen-gntdev`."
- REPLACE "`0007`–`0008` fix the handling of the AER wait queue and `aer_lock` in the PV `xen-pciback`." WITH "`0007`–`0008`:"
- DELETE "- `0009`–`0010` fix backend → client `BUG_ON` crashes of `xen-blkfront` (availability only)."
- DELETE "- `0004`–`0005` and `0011`–`0013` harden `usbip` / `vhci`, the initialization with `INVALID_GRANT_REF`, and `mmu_pv`."
- REPLACE "On 12 December 2026, versions of `0002`, `0004` and `0005` rebased onto Linux mainline were tested before and after:" WITH "Before-and-after tests on Linux mainline on 12 December 2026 used rebased `0002`, `0004` and `0005`:"
- DELETE "These 13 patches target 6.18.65."
- REPLACE "On 6.18.66, `0006` no longer applies (`drivers/xen/gntdev.c`): 6.18.66 contains upstream's own fix for the same deadlock" WITH "`0006` no longer applies to `drivers/xen/gntdev.c` on 6.18.66, which already fixes the deadlock upstream"
- DELETE ", so `0006` isn't needed there"
- REPLACE "This was an apply-only check in the documented stack order, skipping the three files that don't apply:" WITH "The apply-only check followed the documented stack order, skipping three inapplicable files:"
- REPLACE "The Qubes `stable-6.18` packaging patches, `18` patches from `kernel.spec.in` of `qubes-linux-kernel`:" WITH "The `18` Qubes `stable-6.18` packaging patches from `qubes-linux-kernel`'s `kernel.spec.in`:"
- REPLACE "The earlier verified kernel patches in [`../../linux-kernel/`](../../linux-kernel/README.md), `14` patches, with `git am --whitespace=error`." WITH "The `14` earlier verified patches in [`../../linux-kernel/`](../../linux-kernel/README.md), with `git am --whitespace=error`."
- REPLACE "The in-tree kernel patches of the full saturation in [`../../saturation/s3-linux-kernel/`](../../saturation/s3-linux-kernel/), `10` patches, with `git am --whitespace=error`." WITH "The `10` in-tree patches in [`../../saturation/s3-linux-kernel/`](../../saturation/s3-linux-kernel/), with `git am --whitespace=error`."
- REPLACE "The other files in `s3-linux-kernel/` are for the out-of-tree `u2mfn`, `dummy_psu` and `v4l2loopback` and for the packaging of `qubes-linux-kernel`." WITH "The other files cover out-of-tree `u2mfn`, `dummy_psu` and `v4l2loopback`, plus `qubes-linux-kernel` packaging."
- REPLACE "bit for bit identical to" WITH "identical to"
- REPLACE "`s3-linux-kernel/0006` and this folder's `0006` don't conflict or overlap." WITH "The two `0006` patches don't overlap."
- REPLACE "The open saturation item for `xen/gntdev` holding `priv->lock` across `copy_to_user()`, fixed upstream in Linux 6.18.66 commit `7620a997e4`, had no patch file in `s3-linux-kernel/`." WITH "`s3-linux-kernel/` had no patch for the `xen/gntdev` deadlock fixed upstream in Linux 6.18.66 (`7620a997e4`)."
- REPLACE "It is delivered here as `0006-xen-gntdev-do-not-hold-priv-lock-across-copy_to_user.patch`, rebased onto `11331c` (`reapable_maps` + `gntdev_find_map_index()`), so no replacement patch is needed in `s3-linux-kernel/`." WITH "This series supplies `0006-xen-gntdev-do-not-hold-priv-lock-across-copy_to_user.patch`, rebased onto `11331c` (`reapable_maps` + `gntdev_find_map_index()`). No replacement is needed in `s3-linux-kernel/`."

### Reader

1. This is a guide to 13 Linux 6.18.65 patches for Qubes OS R4.3, covering USB/IP and several Xen drivers. It explains which fixes went upstream, how to apply the series with or without the Qubes kernel patches, and what was tested.

2. A qube serving a disk can crash the client qube's kernel. A USB/IP client can also hang when detaching a device after losing its connection to the server. Other findings concern memory handling, deadlocks and PCI error recovery. The page doesn't establish a user-visible consequence for every finding.

3. The patches correct USB/IP buffer handling and request cleanup, avoid a Xen grant-device deadlock, and fix PCI error handling, disk reconnection, grant reference initialization and memory freeing. The deadlock fix is already in Linux 6.18.66.

4. Moving `copy_to_user()` outside the lock avoids a deadlock between two threads. The reason for the specific implementation of most other fixes is not stated.

5. I'd check which tests ran against the exact 6.18.65 series and which ran against rebased mainline patches. Does the claim that normal `qvm-usb` traffic works and nothing leaks refer to a model or an actual Qubes run? I'd also ask what goes wrong with the PCI error handling in `0007` and `0008`. The table names the affected objects without describing the failure.

6. I'd skim the long patch inventories and tree hashes unless I was applying the series. I'd skip these sentences:

   - “There is no `11331a` in `linux-kernel/`; `11331a` is `qubes-core-qrexec-daemon-safety` in [`../../userspace-c/`](../../userspace-c/README.md).”
   - “The two `0006` patches don't overlap.”
   - “`s3-linux-kernel/0006-xen-xenbus-reject-invalid-duplicate-XS_TRANSACTION_E.patch` fixes `drivers/xen/xenbus/xenbus_dev_frontend.c` and applies unchanged.”
   - “`s3-linux-kernel/` had no patch for the `xen/gntdev` deadlock fixed upstream in Linux 6.18.66 (`7620a997e4`).”
   - “This series supplies `0006-xen-gntdev-do-not-hold-priv-lock-across-copy_to_user.patch`, rebased onto `11331c` (`reapable_maps` + `gntdev_find_map_index()`).”
   - “No replacement is needed in `s3-linux-kernel/`.”

7. Yes. I'd want to reconcile the opening statement that all 13 findings are source-bound with the later KASAN results and the claim about normal USB traffic. There is no “Testing and verification” fold in this rendering. “How they were tested” is already visible, and the only collapsed section is “Review records.”

## patches__verified__post-saturation__p3-qemu-902__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-5/round-1/cut-patches__verified__post-saturation__p3-qemu-902__README.md` (30 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "These 20 patches fix that for QEMU `9.0.2` in the R4.3 stubdomains, mostly by backporting upstream QEMU fixes: the series carries 55 `Upstream:` trailers." WITH "The 20 patches for R4.3's QEMU `9.0.2` are mostly upstream backports, with 55 `Upstream:` trailers."
- REPLACE "They include memory-corruption fixes from the guest into the stubdomain's heap and grant surface:" WITH "They fix guest-triggered corruption of the stubdomain's heap and grant surface:"
- REPLACE "All of them sit outside the Qubes security bulletin bar, in" WITH "None meet the Qubes security bulletin criteria; see"
- REPLACE "The devices involved are created by default for HVMs:" WITH "Default HVM devices:"
- REPLACE "That was confirmed live in the `dm-argv` of `sys-net`." WITH "A live check of `sys-net`'s `dm-argv` confirmed this."
- REPLACE "They are unplugged at boot on Linux HVMs and stay live at runtime on HVMs that don't unplug them." WITH "Linux HVMs unplug them at boot. They stay active on HVMs that don't."
- REPLACE "VGA: text mode writes past the end of the Qubes GUI surface after a graphics-mode resize" WITH "VGA: text mode writes past the Qubes GUI surface after a graphics-mode resize"
- REPLACE "Qubes GUI: when a display surface can't be allocated, QEMU keeps the old one and skips drawing instead of aborting" WITH "Qubes GUI: if surface allocation fails, QEMU keeps the old surface and skips drawing instead of aborting"
- REPLACE "A stack leak in the verify mode of ISA DMA, plus RTC and PCI fixes" WITH "A stack leak in ISA DMA verify mode, plus RTC and PCI fixes"
- REPLACE "Test-only companion of `0015`, which keeps two of QEMU's network-filter tests passing" WITH "Test-only companion to `0015` that keeps two QEMU network-filter tests passing"
- DELETE "Not sent."
- REPLACE "A Qubes R4.3 backport pull request wasn't sent either, because nothing escapes the qube's own stubdomain and the Qubes maintainers asked for fewer minor pull requests." WITH "No R4.3 backport PR was sent because nothing escapes the qube's own stubdomain and Qubes maintainers asked for fewer minor PRs."
- REPLACE "The earlier verified QEMU 9.0.2 patches, `8` patches, clean with `git am --whitespace=error`:" WITH "The `8` earlier verified QEMU 9.0.2 patches, clean with `git am --whitespace=error`:"
- REPLACE "This series in order: the 18 sequential patches `0001..0018*.patch`, clean with `git am --whitespace=error`, then `0019` and `0020`." WITH "The 18 patches `0001..0018*.patch` in order, clean with `git am --whitespace=error`, then `0019` and `0020`."
- REPLACE "Where each patch came from, and the QA changes it carries" WITH "Patch sources and QA changes"
- REPLACE "They also carry the four round-2 changes that the `claude-fable-5-2` review asked for" WITH "They include the four round-2 changes requested by `claude-fable-5-2`"
- REPLACE "after the one-sentence correction of the `0017` commit message, which this series carries" WITH "after a one-sentence correction to the `0017` commit message"
- REPLACE "The commit message was rewritten honestly per `verify-opus-p3`: it says that" WITH "The revised commit message follows `verify-opus-p3`:"
- REPLACE "the same `assert(data != NULL)` is reached only when allocating a grant or surface fails." WITH "the same assertion requires a failed grant or surface allocation."
- REPLACE "After a failed descriptor read in any of the 4 intermediate states" WITH "If a descriptor read fails in any of the 4 intermediate states"
- REPLACE "it returns the schedule state machine to `EST_ACTIVE`, so the controller raises Host System Error and halts instead of QEMU aborting." WITH "it restores `EST_ACTIVE`, so the controller raises Host System Error and halts instead of QEMU aborting."
- REPLACE "The wrong `Original-author: Philippe Mathieu-Daude` trailer was removed: he is the committing maintainer, and `f2a3eb6bcf80` was authored by `Denis V. Lunev <email>`, who is already credited." WITH "Removed `Original-author: Philippe Mathieu-Daude`: he committed `f2a3eb6bcf80`, but the already credited `Denis V. Lunev <email>` wrote it."
- DELETE "and states correctly "
- REPLACE "So the repeat-count bound is hardening that a guest cannot reach through Xen 4.19." WITH "Guests cannot reach this hardening check through Xen 4.19."
- REPLACE "At the entry of `ide_dma_cb()` and `ide_atapi_cmd_read_dma_cb()` it checks" WITH "Both `ide_dma_cb()` and `ide_atapi_cmd_read_dma_cb()` first check"
- REPLACE "Still open and not claimed for `0018`: the multi-range TRIM hang of upstream `095c08a7ba68` (scenarios `s19` / `s21`), closed by `0019` below." WITH "`0019`, not `0018`, fixes the multi-range TRIM hang of upstream `095c08a7ba68` (scenarios `s19` / `s21`)."
- REPLACE "A known limit that stock and patched QEMU share:" WITH "In both stock and patched QEMU:"
- REPLACE "A faithful backport of 4 upstream commits by Kevin Wolf" WITH "A backport of 4 upstream commits by Kevin Wolf"
- REPLACE "The LSan A/B proof, the upstream qtests and the two suites were first measured on the first published series." WITH "The initial LSan A/B proof, upstream qtests and both suites ran on the first published series."
- REPLACE "Compared with the first published series, ten scenarios changed from FAIL to PASS and none from PASS to FAIL." WITH "Since the first published series, ten scenarios went from FAIL to PASS and none from PASS to FAIL."

### Reader

1. This is a collection of 20 patches for the QEMU device model shipped with Qubes OS R4.3. Most are upstream backports that fix memory corruption, crashes and hangs in emulated devices. The page explains how to apply them and what the tests established.

2. An HVM qube can crash or corrupt its own QEMU stubdomain through devices present by default. Linux HVMs unplug those devices at boot; other guests may retain access. No escape into dom0 or another qube was demonstrated.

3. The patches correct memory access, DMA cancellation, reset handling and error handling across graphics, storage, USB and other emulated devices. Some cover devices Qubes never creates.

4. The series backports fixes to the QEMU version R4.3 ships. The text explains why the patches weren't submitted upstream or to Qubes, but doesn't explain why fixes for devices Qubes never creates belong in this series.

5. I'd check whether the complete 20-patch stack applies, builds and passes the regression suites. The reported tree and most test results cover only 18 patches. Did the two TRIM failures pass after `0019`? Does `0020` address either remaining USB abort? I'd also want a live HVM boot and normal graphics and disk operations tested before merging into a shipped package.

6. I would have skimmed these sentences:

   - “The 20 patches for R4.3's QEMU `9.0.2` are mostly upstream backports, with 55 `Upstream:` trailers.”
   - “They fix guest-triggered corruption of the stubdomain's heap and grant surface: `std VGA` (`CVE-2026-17516` / `CVE-2026-77913`), `lsi53c895a` (`0009`) and `scsi-disk` (`0010`).”
   - “They also fix the stale BMDMA callback of `piix3-ide` (`0018`), `usb-uas` (`0008`), xHCI and SCSI.”
   - “The round-2 final tree is `1d6b7d59dcccc1ba4e454a0e3db8acfd3fe3fdf9`, assembled independently by two reviews; the first published series gave `3c9186156d7a9970d77e9ff5c9f635fe555c1f51` (`cross-signoff-rounds-1-2-3.md`, Target 3B).”
   - “Since the first published series, ten scenarios went from FAIL to PASS and none from PASS to FAIL.”

7. There is no “Testing and verification” fold. I would read the visible “How they were tested” section and open “Review records” to find out which results cover the final two patches.

## patches__verified__post-saturation__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-5/round-1/cut-patches__verified__post-saturation__README.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This folder holds the patch series from after the full-saturation audit, each reviewed by models from two families:" WITH "Models from two families reviewed each post-saturation patch series:"
- REPLACE "The most important fix found here is a Xen crash that a compromised HVM qube can cause" WITH "The most important fix stops a compromised HVM qube from crashing Xen"
- REPLACE "Second-pass series that don't overlap:" WITH "Non-overlapping second-pass series:"
- REPLACE "State on 18 December 2026, from the advisories' upstream sections. Each folder's page has the details." WITH "Status on 18 December 2026 from the advisories' upstream sections. Details in each folder."
- REPLACE "no Qubes package carried it at the check of 16 December." WITH "no Qubes package carried it when checked on 16 December."
- REPLACE "Most other patches of the series are pending or held." WITH "Most other patches are pending or held."
- REPLACE "The full review records of both model families, including the notes on blocked provider runs, are in" WITH "Full reviews from both model families, including notes on blocked provider runs, are in"
- REPLACE "Three folders need care when you stack them with other folders:" WITH "Three folders need care when stacking across folders:"
- REPLACE "apply **one** pair per branch, the one that matches your tree:" WITH "apply **one** matching pair per branch:"
- REPLACE "Apply them once, not twice, and keep" WITH "Apply them once and keep"

### Reader

1. This is an index of seven patch series from the December 2026 Qubes OS audit. It links each series to its advisories and evidence, records which fixes reached upstream, and explains how to apply overlapping patches without duplicating them.

2. A compromised HVM qube can crash Xen, affecting the whole machine. The text says Xen fixed this upstream, but no Qubes package included the fix when checked on 16 December. It doesn't explain the user impact of most other patches.

3. The README documents the patch sets, their upstream status, and which patches to apply together or only once. It distinguishes fixes available upstream from those available in Qubes packages.

4. Some patches are identical across folders, others supersede earlier fixes, and the GUI patches depend on the installed version. Applying every file in order would be wrong.

5. I'd check whether the Xen packaging status changed between 16 and 18 December. I'd also ask whether users running `qubes-gui-daemon` 4.3.21 still need commit 2/2 and, if so, which patch to apply. The stacking instructions stop at 4.3.20.

6. I skimmed these sentences:

   > Models from two families reviewed each post-saturation patch series: Xen `4.19.6-7`, Linux `6.18.65`, the QEMU `9.0.2` stubdomains, `qubes-gui-daemon`, the userspace IPC, unpacker, U2F and proxy tools, `qubesd` with Linux networking and Whonix, and the second-pass commits that don't overlap with them.

   > Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.

   > Review by GPT 6.3 Astra.

   > Written with AI assistance.

7. There's no “Testing and verification” section to open. I'd follow the Xen trace and the GUI proof links to check the two fixes highlighted in the introduction.
