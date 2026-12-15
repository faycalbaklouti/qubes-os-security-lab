# EXP-U39 Xen MSI, MSI-X and IOMMU bugs under Xen's own security policy

Three of the seven bugs are security issues under Xen's own rules. The effect of each one occurred on the shipped Qubes OS 4.3.2 hypervisor and on my rebuild of the same source, and didn't occur in the runs of a build with test changes:

- 08: an HVM guest with an assigned MSI-X device can crash the host.
- 02: a guest can leave its device's MSI-X bookkeeping in Xen broken, so the device's next owner gets no MSI-X interrupts.
- 09: after a forced detach, the old owner can mask the new owner's interrupts.

The other four (01, 03, 04, 05) need the privileges of a device model over its own guest, which Xen's `AGENTS.md` names as an ordinary bug. They stay in our tracker.

Texts read on 2026-12-15: xen.git `staging` at `217b999d4264` (12:16 UTC; `AGENTS.md` and `SUPPORT.md` unchanged since `3ddf525d3708`), and the security policy page https://xenproject.org/developers/security-policy/ (v3.30, 12 Nov 2026). Line numbers below are at `217b999d4264`.

## Result

| Bug | Least privileged party that triggers it | Effect shown | Under Xen's policy | Goes to |
|---|---|---|---|---|
| 08 `msi_free_irq()` frees an MSI-X descriptor that `msixtbl_addr_to_desc()` may be walking | the kernel of an HVM guest with an assigned MSI-X device and two vCPUs | host crash on release builds: shipped package, 3 of 3 runs (2 by EXP-U55-ver, 1 here) | security, sec:mid | report to xen-devel, Cc security@ |
| 02 `__pci_enable_msi()` takes MSI-X away from an entry that stays set up | the kernel of an HVM guest with an assigned device that has both MSI and MSI-X, through the stock device model | after the guest shuts down, the next guest that gets the device has no MSI-X interrupts; every MSI-X map of its device model returns `-ENODATA` | security, sec:low | report to xen-devel, Cc security@ |
| 09 `deassign_device()` leaves the old owner's MSI-X state; `msixtbl_find_entry()` matches by address only | the kernel of the old owner, after an administrator ran `xl pci-detach -f` while one of its vectors was bound | the old owner masks and unmasks the new owner's MSI-X vectors and reads their mask bits (dom0 as new owner) | security, sec:low | report to xen-devel, Cc security@ |
| 01 VT-d `alloc_remap_entry()` returns the end of the free block for a multi-vector MSI | the privileges of a device model over its target (`PHYSDEVOP_map_pirq`, `MAP_PIRQ_TYPE_MULTI_MSI`) | dom0's AHCI remapping entry overwritten | ordinary bug (step 1) | tracker |
| 03 `MAP_PIRQ_TYPE_MULTI_MSI` with an explicit pirq skips the count check | same | host crash, `GENERAL PROTECTION FAULT` in `pci_enable_msi()` | ordinary bug (step 1) | tracker |
| 04 `PT_IRQ_TYPE_MSI` bind on a GSI pirq | same (`XEN_DOMCTL_bind_pt_irq`) | not reproduced here: the bind stops at `-EBUSY` because dom0's pciback still has the GSI bound | ordinary bug (step 1) | tracker |
| 05 `msixtbl_pt_register()` on an MSI-only device | same | host crash, `FATAL PAGE FAULT` in `msixtbl_pt_register()` | ordinary bug (step 1) | tracker |

02 changed since EXP-U39-ver rated it "no effect beyond the guest's own device": the cross-domain effect above was found and run in this lane on 15 Dec. 09 was in the brief's tracker list for lack of an effect; EXP-U55-ver (15 Dec) showed one, and the orchestrator asked to fold that evidence in.

## The policy texts

`AGENTS.md`, rules for AI assistants, section 5.1:

- Step 1, security when the party is "an unprivileged guest: the kernel of a PV, HVM or PVH guest on x86 ... through hypercalls, emulated instructions and devices, MMIO and port I/O ... or several vCPUs racing each other" (297-300), "a guest attacking another guest" (302), or "a driver domain or a passed-through device, within the limits `SUPPORT.md` states for PCI passthrough" (303-304).
- Step 1, not security when triggering it needs "the control domain (dom0), the hardware domain or the host administrator: they are trusted" (309-310), or "the privileges of a device-model or stub domain over its target domain. A stub domain is considered secure until it has been compromised, so the attacker would first have to gain control of it. Fixing such a defect is defence in depth: worth doing, in public, as a bug" (313-317).
- Step 3, security when the effect is "denial of service of the host or of another domain: a crash, a reachable `BUG()`, `panic()` or fatal fault ..." (342-344). "An effect that stays inside the domain that caused it ... is a bug, not a security issue" (347-348). "If steps 1 to 3 all say yes, or you cannot rule one of them out, treat it as a security issue" (350-351).
- Line 22: where `AGENTS.md` and `SUPPORT.md` disagree, `SUPPORT.md` wins.

`SUPPORT.md`:

- "Status, Intel VT-d: Supported" (93).
- x86/PCI Device Passthrough: "Status, x86 HVM: Supported, with caveats" (893); "Only systems using IOMMUs are supported" (895); devices sharing an interrupt line or a 4k BAR page with another device are "not security supported" (897-900); "Because of hardware limitations ... it is generally not safe to use this feature to expose a physical device to completely untrusted guests" (905-908).
- Linux device model stubdomains: "Supported, with caveats. Any issue in the stubdomain affecting only the guest it is servicing or itself will not be regarded a security issue" (259-266).
- Device Model Stub Domains: "Supported, with caveats. Vulnerabilities of a device model stub domain to a hostile driver domain (either compromised or untrusted) are excluded from security support" (766-771).
- There is no x86 MSI or MSI-X entry, so MSI and MSI-X handling for assigned devices falls under PCI passthrough and the IOMMU.

The policy page defines the reporting and embargo process and points to `SUPPORT.md` for which features have security support.

## Question 1: is the attacker position inside Xen's security support?

01, 03, 04, 05: no. Each needs a raw `PHYSDEVOP_map_pirq` or `XEN_DOMCTL_bind_pt_irq` call that the stock device model never makes. EXP-U39-ver read libxc and QEMU: neither uses `MAP_PIRQ_TYPE_MULTI_MSI` (01, 03), QEMU binds INTx first (04), and QEMU passes a table address only for MSI-X (05). So the least privileged party is a compromised device model in its stub domain, acting on its own target. `AGENTS.md` 313-317 names exactly this position as an ordinary bug. `SUPPORT.md` doesn't say otherwise: its two stub domain entries are about vulnerabilities of the stub domain itself (an issue in the stub domain that reaches only its guest; attacks by a hostile driver domain), not about hypervisor bugs that a compromised stub domain can reach. So line 22 doesn't come into play.

Two older advisories went the other way: XSA-238 (2017) and XSA-276 (2018) treated a stub domain crashing the host as a security issue. `AGENTS.md` (December 2026) is the maintainers' current written rule, and Xen's security team hasn't answered our private report of 10 Dec, a similar stub domain bug in `pt_irq_create_bind()`, so there is no newer answer either way. Our lane XEN-KITS-PUBLIC reads the same texts as "security, step 1 disputed" for its ioreq kit (a page freed while still mapped). That disagreement is recorded for the orchestrator in SUMMARY.md. If Xen answers the ioreq report that this attacker is in scope, these four become security reports.

08: yes. It is "the kernel of a ... HVM guest ... through ... MMIO ... or several vCPUs racing each other": one vCPU reads the guest's own MSI-X table while the other enables and disables MSI-X.

02: yes. The guest kernel writes its device's MSI control register. The stock device model passes the enable on as `PHYSDEVOP_map_pirq` with `MAP_PIRQ_TYPE_MSI`, which it does for every guest (QEMU `xen_pt_msgctrl_reg_write()`, no check for active MSI-X). That is "emulated ... devices", and the effect reaches the device's next owner, "a guest attacking another guest".

09: yes, with one condition. The old owner's kernel writes through its old MSI-X table address; that is "a guest attacking another guest". It needs an administrator to have run `xl pci-detach -f` while one of the guest's vectors was still bound. The administrator performs a documented operation and isn't the attacker; the guest uses state that the operation leaves behind. XSA-302 (2019) is a precedent for deassignment as the setting of a security issue. If this reads as "needs the host administrator", line 350 still applies, since that can't be ruled in with confidence. The forced detach is opt-in and the Qubes OS workflows checked here don't use it, hence low priority.

Passthrough caveats, for 08, 02 and 09: the IOMMU was on with interrupt remapping, and no test device shared an interrupt line or a 4k BAR page with another device. The hardware-limitation caveat is about what a device can do on its own. Here the broken state is Xen's own (its MSI-X emulation and its per-device MSI-X bookkeeping). No debug option was involved: all runs used release builds with the Qubes OS default Xen options plus a serial console.

## Question 2: is the effect a security issue there?

- 08, host crash: yes, "a crash ... fatal fault". `GENERAL PROTECTION FAULT` in `msixtbl_addr_to_desc()` on the list-poison address, release build, 3 of 3 runs.
- 02, the next guest loses MSI-X for the device: yes, "denial of service ... of another domain". The next guest (an HVM qube in the test) saw its device model fail every MSI-X mapping with `-ENODATA` and got no interrupts from the device. Limits: only the device the attacking guest had, and only a device with both MSI and MSI-X. dom0 wasn't affected when it took the device (it sets the table up again as the hardware domain), and after dom0 had handed the device back to pciback, an HVM guest had working MSI-X again.
- 09, the new owner's vectors masked: yes, "denial of service ... of another domain". dom0 didn't see a USB tablet until the old owner unmasked. The old owner also reads one mask bit per vector of the new owner, a small disclosure of other-domain state.
- 01, 03, 04, 05: the effects (host crash, another device's interrupts lost) would qualify, but step 1 already excludes the trigger.

## Reproduction in this lane: three arms

Private nested lab, Qubes OS 4.3.2 under KVM with emulated VT-d and interrupt remapping (KSM on at L0), Qubes OS default Xen options plus `console=vga,com1 com1=115200,8n1 noreboot`. A spare e1000e is attached to sys-net and an xHCI with MSI and MSI-X to sys-usb; for 01, 03, 04 and 05 an MSI-only AHCI is attached to sys-net, and a test program was added to the stub domain images (originals restored at the end). The arms:

1. shipped `xen-hypervisor-4.19.6-7.fc41` (`rpm -V` clean), sha256 `03dbf51f...`;
2. my release build of the same source (4.19.6 plus the 80 Qubes patches and config, gcc 13.3) with seven test changes, one per bug, sha256 `5cc46915...`;
3. the same build without the changes, sha256 `b026ff7d...`.

| Bug | Arm 1, shipped | Arm 2, with the test changes | Arm 3, changes reverted |
|---|---|---|---|
| 08 | crash after 675 s (sys-net) | no crash in 1,200 s, 19,437 toggles | crash after 38 s |
| 02 | attack: next guest's USB broken; control: works; both again with stock stub domain images (`rpm -V` clean) | attack and control: work | attack: broken |
| 09 | tablet not seen while masked, seen after unmask | the stale write doesn't reach dom0's vector | tablet not seen while masked |
| 01 | dom0's AHCI entry overwritten | kept | overwritten |
| 03 | crash, `GENERAL PROTECTION FAULT` | `-EDOM`, host up | crash |
| 05 | crash, `FATAL PAGE FAULT` | `-EINVAL`, host up | crash |
| 04 | `-EBUSY`, host up (not reproduced), twice | `-EINVAL` | `-EBUSY` |

After mail round 1 the single-change builds ran too, all with the original stub domain images (`rpm -V` clean):

| Bug | Build with only its change | Result |
|---|---|---|
| 02 | `c82f8722...`: `__pci_enable_msi()` returns `-EBUSY` while MSI-X entries are mapped | control and attack: the next guest works |
| 09 | `b78c3b54...`: `deassign_device()` unbinds and unmaps the old owner's MSI pirqs | the stale write doesn't reach dom0, tablet seen |
| 08 | `a4ab024a...`: RCU list helpers and RCU-deferred free | no crash in 1,200 s (18,937 rounds of setting and clearing MSI-X Enable); host and qube answer afterwards, driver binds again |

With the original stub domain images, 02 on the shipped build broke the next guest (control worked), and so did the reverted build. dom0 as the next owner wasn't affected; pciback logged "MSI-X release failed (-16)" when dom0 took the device, and the device worked for a guest again after it went back through pciback.

The test changes are internal, never sent: 08 unlinks with `list_del_rcu()` and frees after an RCU grace period; 02 makes `__pci_enable_msi()` return `-EBUSY` while MSI-X entries exist; 09 unbinds and unmaps the old owner's MSI pirqs in `deassign_device()`. Arm 2 is one build with all seven changes, so each arm-2 row is an observation of that combined build in these runs, not proof that one change fixes its bug. 02 was also run once more on the shipped build after the original stub domain images were restored (`rpm -V` clean): see the proof folder.

## Code and versions for the three security bugs

- 08: `xen/arch/x86/msi.c` `msi_free_irq()` 545-567 unlinks with `list_del()` and frees with `xfree()` (564-565). `xen/arch/x86/hvm/vmsi.c` `msixtbl_addr_to_desc()` 201-222 walks `entry->pdev->msi_list` (216). Its callers hold only `msixtbl_rcu_lock` (`msixtbl_read()` 341, `msixtbl_write()` 414, `msixtbl_range()` 519, `msix_write_completion()` 767), which covers the domain's table entries, not `pdev->msi_list`. The walk has its current form since `43147e03e8` ("x86/MSI-X: cleanup", June 2015, first in RELEASE-4.6.0).
- 02: `used_entries` in `xen/arch/x86/msi.c` counts the reference that dom0's pciback takes with `PHYSDEVOP_prepare_msix` when it binds the device (Linux `pcistub_init_device()`), plus one per mapped MSI-X entry. `__pci_enable_msi()` 1014-1019 calls `__pci_disable_msix()` on an MSI-X entry that stays mapped, which drops the count once (`_pci_cleanup_msix()`, 1082). Teardown of that entry drops it again (`unmap_domain_pirq()` calls `pci_disable_msi()`, `irq.c:2456`). So the count reaches 0 while pciback still holds its reference, and the cleanup zeroes `table.first` and removes the table and PBA from `mmio_ro_ranges` (1084-1105). From then on `msix_capability_init()` returns `-ENODATA` for every map that doesn't come from the hardware domain (800-803, 853-857), and pciback's `PHYSDEVOP_release_msix` fails with `-EBUSY` (1157-1158; dom0 logged "MSI-X release failed (-16)"). The disable call in `__pci_enable_msi()` came with `a66e3fc8aacb` and the count with `b5aadd4248d6` (both 2010, first in 4.1); pciback's reference (`PHYSDEVOP_prepare_msix`) came with `4245d331e0e7` (2013, first in 4.3), and the `-ENODATA` return with `beb54596cfda` (2020, first in 4.15, "part of XSA-337"; its message counts a `PHYSDEVOP_prepare_msix` call as a "pseudo" entry). `__pci_enable_msi()` and `msix_capability_init()` differ between `staging` and the stable branches only in unrelated changes (a dropped NULL check, VF BAR reading, a cached capability offset), so for 02 the logic, not the text, is the same.
- 09: `xen/drivers/passthrough/pci.c` `deassign_device()` 894-959 moves the device without undoing the old owner's MSI pirqs or its MSI-X table entry. `xen/arch/x86/hvm/vmsi.c` `msixtbl_find_entry()` 187-199 matches the guest address only, since `34097f0d3080` (March 2009, first in 3.4; `git tag --contains` starts at 3.4.0-rc1).
- The same code is on `stable-4.19` `43da705865dd`, `stable-4.20` `539665a2a21a`, `stable-4.21` `2e40b1f2c8e3`, `stable-4.22` `1d52afd7cac4` and `staging` `217b999d4264` (checked by reading). The code involved is x86-only. None of the 80 Qubes patches touches these files.

## Duplicate search (2026-12-15, 15:00 UTC, repeated at 21:15 UTC)

Repeated right before the reports were finished, at 21:15 UTC:

- xen.git: `staging` and `master` are at `63ff34b475b8` (19:24 UTC). No commit since `217b999d4264` touches `msi.c`, `hvm/vmsi.c`, `passthrough/pci.c`, `irq.c`, `passthrough/x86/hvm.c` or `asm/msi.h`, so the line numbers below still hold. The stable branches have no newer change to these files than the 11 Nov PIRQ gating.
- XSAs: the list now ends at XSA-552 (15 Dec 19:21 UTC, a race on a vCPU's time area), unrelated. No title up to XSA-552 matches.
- xen-devel: the December index ends at msg01167. The four new messages are XSA-552, two RISC-V patches and msg01164, our own answer to Stefano Stabellini (descriptions and reproducers from now on, no patches). The November index has Jan Beulich's locking series of 29 Oct: "x86/MSI: drop redundant checking" is in `staging` (`79a7206451`), and "use less heavy locking in physdev_unmap_pirq()" and "in free_domain_pirqs()" are under review. None of them changes 08, 02 or 09. In the review of patch 1 (msg01616), Roger Pau Monné noted that `pci_restore_msi_state()` walks `pdev->msi_list` without `d->event_lock`, which is a related question about what protects that list. It is a different reader from the one in 08, and the 08 report doesn't depend on it.
- Our own Xen mails: none of our 34 December posts to xen-devel is about MSI or MSI-X. lore.kernel.org answers scripted searches with its bot check (Anubis), so the list archive's own index was used instead.

The 15:00 UTC check:

- xen.git: no fix on the branches above or on `master` (`217b999d4264`). The eight `staging` commits after `3ddf525d3708` are today's XSA fixes and touch none of these files.
- XSAs: none of the titles up to XSA-551 matches, including XSA-533, 534 and 536-541 released today at 12:00 UTC. The nearest are XSA-537 (IOMMU flushing in `XENMEM_add_to_physmap`) and XSA-549 (IO-APIC MMIO crash).
- xen-devel, December index up to msg01163: no report of these bugs. Nearby but different: "x86/irq: Return -EEXIST from map_domain_pirq()" (msg00643, Jason Andryuk), our "x86/passthrough: validate PCI device and intx bounds in pt_irq" (msg00879) and the vPCI MSI-X refactoring.
- Ours: no Xen MSI item in `tracker/docs/submissions.md`. The judge queue holds EXP-U55-ver's two items for 08 and 09 (`items/` and `held/`, never sent); these reports replace them. Tracker patch 0013 (5 Dec) and the H3 kit `04-msix-desc-rcu` (held) cover 08 and were never sent to Xen.
