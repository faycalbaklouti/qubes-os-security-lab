# Council DOCS-PATCHES-2-A2-5, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut patches__verified__post-saturation__p1-xen-419__README.md: openai/gpt-6.3-astra | 13 cuts applied, 0 not found | - | - | 43 s |
| reader patches__verified__post-saturation__p1-xen-419__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 43 s |
| cut patches__verified__post-saturation__p2-linux-618__README.md: openai/gpt-6.3-astra | 21 cuts applied, 0 not found | - | - | 46 s |
| reader patches__verified__post-saturation__p2-linux-618__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |
| cut patches__verified__post-saturation__p3-qemu-902__README.md: openai/gpt-6.3-astra | 13 cuts applied, 0 not found | - | - | 54 s |
| reader patches__verified__post-saturation__p3-qemu-902__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |
| cut patches__verified__post-saturation__README.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 37 s |
| reader patches__verified__post-saturation__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## patches__verified__post-saturation__p1-xen-419__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-5/round-2/cut-patches__verified__post-saturation__p1-xen-419__README.md` (13 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Patch `0012` stops a compromised HVM qube from crashing the host. A straddling MMIO access to the emulated IO-APIC makes Xen dereference NULL (`cr2=0x18`), and the host halts." WITH "Patch `0012` stops a compromised HVM qube from crashing the host through a straddling MMIO access to the emulated IO-APIC that makes Xen dereference NULL (`cr2=0x18`)."
- REPLACE "Qubes doesn't count denial of service as a security issue, and that policy covers `0012`, `0001`, `0002`, `0003` and `0014` only." WITH "Qubes excludes denial of service from security issues. This applies only to `0012`, `0001`, `0002`, `0003` and `0014`."
- REPLACE "A race between two vCPUs of an HVM qube on the emulated PIC can make Xen hit `BUG_ON`" WITH "Two HVM vCPUs racing on the emulated PIC can trigger Xen's `BUG_ON`"
- REPLACE "The kernel of any PVH or HVM qube can flood the Xen console, and with it dom0's `hypervisor.log`" WITH "Any PVH or HVM qube's kernel can flood the Xen console and dom0's `hypervisor.log`"
- REPLACE "The same console flood through the old `xenoprof` interface, reachable only from PV guests" WITH "The same console flood through the old PV-only `xenoprof` interface"
- REPLACE "State on 17 December 2026, from [advisory 45]" WITH "As of 17 December 2026, per [advisory 45]"
- REPLACE "Advisory 45 records no submission for them" WITH "No submission recorded in advisory 45"
- REPLACE "Start from upstream `xen-4.19.6` and apply in this order:" WITH "Apply in this order:"
- REPLACE "The earlier verified Xen 4.19 stack, `30` patches, all clean with `git am --whitespace=error`:" WITH "The `30` earlier verified Xen 4.19 patches, with `git am --whitespace=error`:"
- DELETE "All 18 apply cleanly to the `4.19.6-7` stack and `6e3e1610`."
- REPLACE "a tree diff across the whole Xen source shows only a different local variable name in" WITH "the entire Xen source tree differs only in one local variable name in"
- REPLACE "The series is [`../../../qubes-vmm-xen-r4.3.patch`](../../../qubes-vmm-xen-r4.3.patch), with `13` commits:" WITH "[`../../../qubes-vmm-xen-r4.3.patch`](../../../qubes-vmm-xen-r4.3.patch) contains `13` commits:"
- REPLACE "only because the inner `.patch` files contain empty context lines of unified diffs" WITH "only because the inner `.patch` files contain blank unified diff context lines"

### Reader

1. This is a guide to 19 Xen 4.19.6-7 patches, led by a fix for a host crash that a compromised HVM qube can trigger. It explains which fixes reached upstream, how to apply the series and what was tested.

2. A compromised `sys-net`, `sys-usb` or Windows HVM can crash the entire host. Xen fixed this upstream, but the README says no Qubes package included the fix when checked on 16 December 2026. The other patches address separate problems, including console floods, incorrect guest state on restore and stalled `xenstored` transactions.

3. Patch `0012` rejects an MMIO access that crosses an emulated IO-APIC boundary. In the reported test, only the offending guest terminated. The remaining patches fix other hypervisor and `xenstored` bugs or harden boot decompression.

4. The invalid access makes Xen dereference a NULL pointer, and the README says PCI and Windows HVMs have no runtime workaround. Why use this particular patch instead of the published XSA-549 fix is not stated.

5. Does `0012` match the upstream fix, and should readers skip it once their package includes XSA-549? The application and build results stop at `0018`. Was `0019` applied, built and tested with the other 18? I'd also check whether the separate 13-commit packaging series is needed for this installation.

6. I would have skimmed these sentences:

   > The base `6e3e1610fe51f6b4db54f6b6cd1254b349483891` of `p1b-xen-rest` is equivalent: the entire Xen source tree differs only in one local variable name in `xen/arch/x86/hvm/grant_table.c`, `exp_type` in `0510-xsa543.patch` against `expected_type` in `11327-01`.

   > [`../../../qubes-vmm-xen-r4.3.patch`](../../../qubes-vmm-xen-r4.3.patch) contains `13` commits: `0308` subpage MMIO offset, `0602` libvchan client unmap, `0606` libxl device remove ×3, `1009` xenconsole `-e`, `1017` IGD OpRegion, `1200` `XENMEM_get_mfn_from_pfn` ×2, `0633` libvchan blocking notify, `0634` / `0635` synchronous QMP NUL and limit, and `0636` `array_index_nospec` in `get_ioreq_server`.

   > `qubes-vmm-xen-r4.3.patch` needs `git am --whitespace=nowarn` only because the inner `.patch` files contain blank unified diff context lines (`+<space>`); all other files pass `git diff --check`.

7. Yes. The rendered page already shows “How it was tested” rather than a collapsed “Testing and verification” section. I'd read it to distinguish the live Xen crash test from the sanitizer tests and check whether the results cover all 19 patches.

## patches__verified__post-saturation__p2-linux-618__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-5/round-2/cut-patches__verified__post-saturation__p2-linux-618__README.md` (21 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "All 13 findings are source-bound only: none was tested in a live dom0 or on physical USB hardware." WITH "All 13 findings are source-bound. None was tested in a live dom0 or on physical USB hardware."
- REPLACE "They sit outside the Qubes security bulletin bar, in" WITH "None qualifies for a Qubes security bulletin. See"
- REPLACE "A use-after-free read of one integer field, `priv->num_urbs`" WITH "A read of one integer field, `priv->num_urbs`, after free"
- REPLACE "`stub_rx` leaves dangling URB pointers after an allocation failure, and `vhci_hcd` doesn't give back unlinked URBs that were never sent" WITH "`stub_rx` leaves dangling URB pointers if allocation fails. `vhci_hcd` doesn't return unsent, unlinked URBs"
- REPLACE "Ring references of a new ring or queue start as `0` instead of `INVALID_GRANT_REF`" WITH "New rings and queues start with `0` references instead of `INVALID_GRANT_REF`"
- REPLACE "No security impact was demonstrated on hardware, and any DMA effect would stay inside `sys-usb` behind VT-d / AMD-Vi." WITH "No security impact was shown on hardware. VT-d / AMD-Vi would confine any DMA effect to `sys-usb`."
- REPLACE "If `copy_to_user()` faults while another thread of the same process is inside `mmap()` or `munmap()` on the same `gntdev` file, holding `mmap_lock` and waiting for `priv->lock`, the two threads deadlock." WITH "A fault deadlocks both threads if another thread in the same process calls `mmap()` or `munmap()` on the same `gntdev` file while holding `mmap_lock` and waiting for `priv->lock`."
- REPLACE "Reaching `0008` needs control of that stubdomain's kernel plus a real PCIe AER hardware event." WITH "`0008` requires control of that stubdomain's kernel and a real PCIe AER event."
- REPLACE "Before-and-after tests on Linux mainline on 12 December 2026 used rebased `0002`, `0004` and `0005`:" WITH "Before-and-after tests on Linux mainline (12 December 2026) used rebased `0002`, `0004` and `0005`:"
- REPLACE "State on 17 December 2026, from" WITH "As of 17 December 2026, per"
- REPLACE "Greg Kroah-Hartman declined the series because it has no sign-off from a known identity, so it won't be sent again." WITH "Greg Kroah-Hartman declined the series for lack of a known identity's sign-off. It won't be resent."
- REPLACE "Rebased onto Linux mainline, they were patches 2/4 to 4/4 of the anonymous `[RFC PATCH 0/4]` to linux-usb on 12 December 2026." WITH "Rebased on Linux mainline as patches 2/4 to 4/4 of the anonymous `[RFC PATCH 0/4]` sent to linux-usb on 12 December 2026."
- REPLACE "so it is not sent again." WITH "so it won't be resent."
- REPLACE "The [record of unsent patches](../../../../docs/not-sent-accounting-2026-12-12.md#3-a-linux-kernel-xen-drivers) gives the reason for each." WITH "See [why each patch was withheld](../../../../docs/not-sent-accounting-2026-12-12.md#3-a-linux-kernel-xen-drivers)."
- REPLACE "Qubes `stable-6.18` has been at kernel 6.18.66 since 5 December 2026; this was checked on 8 December." WITH "Qubes `stable-6.18` has used 6.18.66 since 5 December 2026 (checked 8 December)."
- REPLACE "The apply-only check followed the documented stack order, skipping three inapplicable files:" WITH "The apply-only check followed the documented order and skipped three inapplicable files:"
- REPLACE "### Stack A: the full Qubes OS R4.3 `6.18.65` kernel stack (`55` patches in all)" WITH "### Stack A: full Qubes OS R4.3 kernel `6.18.65` (`55` patches)"
- REPLACE "There is no `11331a` in `linux-kernel/`; `11331a` is `qubes-core-qrexec-daemon-safety` in [`../../userspace-c/`](../../userspace-c/README.md)." WITH "`11331a` (`qubes-core-qrexec-daemon-safety`) is in [`../../userspace-c/`](../../userspace-c/README.md), not `linux-kernel/`."
- REPLACE "This gives the tree `55840c6c94b512ae2376251e289fd82c82ca3831`, bit for bit identical to `p2-linux` `80b953ee4c9a^{tree}`." WITH "The resulting tree `55840c6c94b512ae2376251e289fd82c82ca3831` is identical to `p2-linux` `80b953ee4c9a^{tree}`."
- REPLACE "`s3-linux-kernel/` had no patch for the `xen/gntdev` deadlock fixed upstream in Linux 6.18.66 (`7620a997e4`)." WITH "`s3-linux-kernel/` lacked the `xen/gntdev` deadlock fix in Linux 6.18.66 (`7620a997e4`)."
- DELETE "Both hostile reviews are complete."

### Reader

1. This is a guide to 13 Linux 6.18.65 fixes for Qubes OS R4.3, covering USB/IP and Xen drivers. It explains their impact, upstream status, application order and test results.

2. A qube serving a disk can crash the client qube's kernel. A USB client can pass unsafe DMA flags to `sys-usb`, and disconnecting a USB device during a network outage can hang the client. The other findings include memory errors and a deadlock, though the consequences for users aren't stated for every patch.

3. The patches correct USB request handling, Xen disk reconnection, grant reference initialization, locking and memory cleanup. The README identifies which patches still apply to 6.18.66 and gives separate instructions for Qubes and upstream kernels.

4. Moving `copy_to_user()` outside the lock prevents a deadlock if the copy faults. The two application sequences account for a patch that depends on Qubes packaging. The rationale for several other fixes, particularly `0007` and `0008`, is not stated.

5. I'd ask what actually goes wrong with the PCI error handling in `0007` and `0008`. I'd also check which kernel and patch stack passed the tests, what “nothing leaks” covers, and whether the disk crash was reproduced in a running qube. The distinction between source-bound findings and the later mainline tests deserves clarification.

6. I would have skipped these sentences:

   - “This gives the tree `bb397411e8df63659b56d43b0ebcd410ada103aa`, identical to `p2-linux` `ba4fc73ae^{tree}`.”
   - “`11331a` (`qubes-core-qrexec-daemon-safety`) is in [`../../userspace-c/`](../../userspace-c/README.md), not `linux-kernel/`.”
   - “This gives the tree `d33b9664b8de7c614808afeac9db57029e1137e4`, identical to `p2-linux` `21155a585d04^{tree}`.”
   - “The resulting tree `55840c6c94b512ae2376251e289fd82c82ca3831` is identical to `p2-linux` `80b953ee4c9a^{tree}`.”
   - “`s3-linux-kernel/` lacked the `xen/gntdev` deadlock fix in Linux 6.18.66 (`7620a997e4`).”
   - “This series supplies `0006-xen-gntdev-do-not-hold-priv-lock-across-copy_to_user.patch`, rebased onto `11331c` (`reapable_maps` + `gntdev_find_map_index()`).”
   - “No replacement is needed in `s3-linux-kernel/`.”

7. There is no collapsed “Testing and verification” section. I'd follow the linked test record to see the before-and-after results. I wouldn't open “Review records” expecting test evidence from that label alone.

## patches__verified__post-saturation__p3-qemu-902__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-5/round-2/cut-patches__verified__post-saturation__p3-qemu-902__README.md` (13 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "An HVM qube can crash or corrupt its own QEMU stubdomain through devices that Qubes creates by default." WITH "An HVM qube can crash or corrupt its own QEMU stubdomain through default Qubes devices."
- REPLACE "The 20 patches for R4.3's QEMU `9.0.2` are mostly upstream backports, with 55 `Upstream:` trailers." WITH "Most of the 20 QEMU `9.0.2` patches for R4.3 are upstream backports (55 `Upstream:` trailers)."
- REPLACE "Every HVM runs its QEMU `9.0.2` device model inside its own Linux stubdomain (`<vmname>-dm`), and no escape to dom0, the GUI daemon, a net qube or another qube was demonstrated." WITH "Each HVM runs QEMU `9.0.2` in its own Linux stubdomain (`<vmname>-dm`). No escape to dom0, the GUI daemon, a net qube or another qube was demonstrated."
- REPLACE "A live check of `sys-net`'s `dm-argv` confirmed this." WITH "A live `sys-net` check confirmed this in `dm-argv`."
- REPLACE "Linux HVMs unplug them at boot. They stay active on HVMs that don't." WITH "Linux HVMs unplug them at boot; otherwise they stay active."
- REPLACE "Test-only companion to `0015` that keeps two QEMU network-filter tests passing" WITH "Test-only fix for two QEMU network-filter tests affected by `0015`"
- REPLACE "On Qubes `main`, the R4.4 branch, the stubdomain has moved to QEMU 11.1.3 (`v4.4.0`)." WITH "Qubes `main` (R4.4) now uses QEMU 11.1.3 (`v4.4.0`) in the stubdomain."
- DELETE "Start from upstream `qemu-9.0.2`:"
- REPLACE "The changes were implemented and audited on `gemini-4-carbon` and cross-checked by a final `gemini-4-carbon` cross-signoff" WITH "`gemini-4-carbon` implemented, audited and cross-checked the changes at final sign-off"
- REPLACE "Round 2 adds upstream `337265dbf2c3` next to `596ccccdbfa1`, whose check could not trigger without it, and states correctly that Xen 4.19 clips repeat counts to 4096 in `hvmemul_virtual_to_linear()` and `hvmemul_linear_to_phys()` before the rep handlers send the request." WITH "Round 2 adds upstream `337265dbf2c3`, needed to trigger the check in `596ccccdbfa1`. It corrects the description: Xen 4.19 clips repeat counts to 4096 in `hvmemul_virtual_to_linear()` and `hvmemul_linear_to_phys()` before the rep handlers send the request."
- REPLACE "So the repeat-count bound is hardening that a guest cannot reach through Xen 4.19." WITH "Guests cannot reach this hardening check through Xen 4.19."
- REPLACE "The round-2 re-test above was done by the `claude-fable-5-2` review." WITH "`claude-fable-5-2` ran the round-2 re-test."
- REPLACE "Since the first published series, ten scenarios went from FAIL to PASS and none from PASS to FAIL." WITH "Compared with the first published series, ten scenarios went from FAIL to PASS and none regressed."

### Reader

1. This is a set of 20 patches for the QEMU 9.0.2 device emulator used by Qubes OS R4.3 HVMs. The README explains which bugs they fix, how to apply them, and which tests passed. No escape from the affected qube's own stubdomain was demonstrated.

2. An HVM guest can crash or corrupt its own QEMU stubdomain through devices that Qubes provides by default. Exposure depends on which devices remain active after boot. Some additional bugs affect devices Qubes never creates.

3. The patches fix memory corruption, crashes, leaks and hangs in graphics, disk, USB and other device emulation. Most are backports from upstream QEMU.

4. R4.3 still uses QEMU 9.0.2, while R4.4 uses a newer version. The text explains why the patches stayed in the tracker, but doesn't say why these particular backports were chosen over upgrading QEMU.

5. I'd ask for results from the complete 20-patch series. The documented application check covers 18 patches, and the second test run still shows two IDE failures and two USB aborts. Were those cases rerun after applying `0019` and `0020`? I'd also want a live Xen stubdomain test before recommending deployment.

6. I'd have skimmed these sentences:

   > They also fix the stale BMDMA callback of `piix3-ide` (`0018`), `usb-uas` (`0008`), xHCI and SCSI.

   > Advisory 46 and the record of unsent patches give the reasons.

   > The round-2 final tree is `1d6b7d59dcccc1ba4e454a0e3db8acfd3fe3fdf9`, assembled independently by two reviews; the first published series gave `3c9186156d7a9970d77e9ff5c9f635fe555c1f51` (`cross-signoff-rounds-1-2-3.md`, Target 3B).

   > Written with AI assistance: Claude Opus 5.5 rewrote this page from its earlier version, GPT 6.3 Astra reviewed the text and suggested cuts, and no person checked it by hand.

7. There is no collapsed “Testing and verification” section. “How they were tested” is already visible. I'd open “Review records” to look for evidence that the final two patches were tested together with the other 18.

## patches__verified__post-saturation__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-5/round-2/cut-patches__verified__post-saturation__README.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Models from two families reviewed each post-saturation patch series: Xen `4.19.6-7`, Linux `6.18.65`, the QEMU `9.0.2` stubdomains, `qubes-gui-daemon`, the userspace IPC, unpacker, U2F and proxy tools, `qubesd` with Linux networking and Whonix, and the second-pass commits that don't overlap with them." WITH "Models from two families reviewed every series below, including the non-overlapping second-pass commits."
- REPLACE "The `p4` title-bar fix was moved into the threat-model folder and is fixed upstream by QSB-132." WITH "The `p4` title-bar fix moved to the threat-model folder. QSB-132 fixed it upstream."
- REPLACE "Status on 18 December 2026 from the advisories' upstream sections. Details in each folder." WITH "Status on 18 December 2026 from the advisories' upstream sections."
- REPLACE "The USB flag fixes were declined on linux-usb, and `0006` is fixed upstream in 6.18.66." WITH "linux-usb declined the USB flag fixes. Upstream fixed `0006` in 6.18.66."
- REPLACE "Full reviews from both model families, including notes on blocked provider runs, are in" WITH "Full reviews from both model families and notes on blocked provider runs:"
- REPLACE "Three folders need care when stacking across folders:" WITH "Three folders need care when stacking:"
- REPLACE "Apply them once and keep `-r43.patch` only for `<= v4.3.7`." WITH "Apply once. Use `-r43.patch` only for `<= v4.3.7`."

### Reader

1. This is an index of seven patch series from the Qubes OS security audit. It shows what each series covers, where to find the evidence, which fixes reached upstream and how to avoid applying overlapping patches.

2. A compromised HVM qube can crash Xen, affecting the whole host. The page says Xen fixed this upstream, but no Qubes package carried the fix when checked on 16 December. Most other entries name the affected components without explaining the user impact.

3. The page documents the patch sets, their upstream status and the exceptions to the usual patch application instructions. It identifies fixes that upstream has already shipped and patches that must be applied together or only once.

4. Some patches supersede older ones, some depend on others, and some appear under multiple filenames. The stacking instructions help maintainers choose the right patches for their branch.

5. I'd check whether a Qubes package now carries XSA-549. I'd also ask what someone running `qubes-gui-daemon` 4.3.21 should apply, since the stacking instructions stop at 4.3.20 and only the first of the two fixes has merged.

6. I would have skimmed these sentences:
   - “Models from two families reviewed every series below, including the non-overlapping second-pass commits.”
   - “Full reviews from both model families and notes on blocked provider runs: `verification/verified-patches/post-saturation/`.”
   - “Written with AI assistance: Claude Opus 5.5 rewrote this page from its earlier version, GPT 6.3 Astra reviewed the text and suggested cuts, and no person checked it by hand.”

7. There is no “Testing and verification” section to open. I'd follow Trace 40 for the Xen crash and the relevant folder's verification record before applying a series.
