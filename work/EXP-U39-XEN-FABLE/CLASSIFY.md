# EXP-U39 Xen MSI, MSI-X and IOMMU bugs under Xen's own security policy

Two of the seven bugs are security issues under Xen's own rules, and both were shown live on the shipped Qubes OS 4.3.2 hypervisor: the MSI-X descriptor freed without RCU (08) and the stale MSI-X table entry after a forced detach (09). The other five need either the privileges of a device model or stub domain over its guest (01, 03, 04, 05), which Xen's rules explicitly class as ordinary bugs, or show no effect outside the guest's own device (02). They stay in our tracker.

Texts read on 2026-12-15:

- xen.git `staging` at `3ddf525d3708` (2026-12-15 09:06 +01:00): `AGENTS.md` (section 1 rule 1, section 5.1) and `SUPPORT.md`.
- The security policy page, https://xenproject.org/developers/security-policy/ (v3.30, 12 Nov 2026).

## Result

| Bug | Least privileged party that triggers it | Effect | Under Xen's policy | Goes to |
|---|---|---|---|---|
| 08 `msi_free_irq()` frees MSI-X descriptors while `msixtbl_addr_to_desc()` walks them | the kernel of an HVM guest with an assigned MSI-X device, two vCPUs racing (MMIO reads of its MSI-X table against MSI-X disable) | host crash, shown 2 of 2 runs from default `sys-usb` and `sys-net` on shipped `xen-hypervisor-4.19.6-7` (EXP-U55-ver) | security | report to xen-devel, Cc security@ |
| 09 `deassign_device()` leaves the old owner's MSI-X table entry; `msixtbl_find_entry()` matches by address only | the kernel of the old owner, after an administrator ran `xl pci-detach -f` while one of its vectors was still bound | masks and unmasks the next owner's interrupts for the device and reads its mask bits; shown with dom0 as next owner, negative control without a bound vector (EXP-U55-ver) | security, low priority | report to xen-devel, Cc security@ |
| 01 VT-d `alloc_remap_entry()` returns the end of the free block for multi-vector MSI | device model or stub domain privileges (raw `PHYSDEVOP_map_pirq` with `MAP_PIRQ_TYPE_MULTI_MSI`) | other devices' interrupts lost | not security (step 1) | tracker |
| 03 `MAP_PIRQ_TYPE_MULTI_MSI` with an explicit pirq skips the count check | same | host crash | not security (step 1) | tracker |
| 04 `PT_IRQ_TYPE_MSI` bind on a GSI pirq | device model privileges (raw `XEN_DOMCTL_bind_pt_irq`) | host crash | not security (step 1) | tracker |
| 05 `msixtbl_pt_register()` on an MSI-only device | same | host crash | not security (step 1) | tracker |
| 02 an MSI enable while MSI-X vectors are mapped drops the MSI-X table and PBA from `mmio_ro_ranges` | shown with device model rights plus I/O memory access; possibly an unprivileged guest through the stock device model (source reading only, see below) | the guest's own device loses Xen's write protection on its MSI-X table; no effect beyond that device shown | not security on current evidence (step 3) | tracker, open point recorded |

Where the brief said 09 stays in the tracker, that was for lack of a shown effect. The orchestrator's note of 15 Dec asks to fold EXP-U55's stale-entry evidence into the matching item. EXP-U55-ver's own table names it "EXP-U55-02 (EXP-U39-09)", so the matching item is 09, not 02.

## The policy texts

### Security policy page

The page defines the reporting and embargo process. For which bugs count, it points to `SUPPORT.md`: "Specific information about features with security support can be found in ... SUPPORT.md in the releases' tar ball and its xen.git tree".

### SUPPORT.md at 3ddf525d3708

- `IOMMU`, lines 90-93: "Status, Intel VT-d: Supported".
- `x86/PCI Device Passthrough`, lines 890-911: "Status, x86 HVM: Supported, with caveats". "Only systems using IOMMUs are supported." (895). "Passing through of devices sharing resources with another device is not security supported. Such sharing could e.g. be the same line interrupt being used by multiple devices, one of which is to be passed through, or two such devices having memory BARs within the same 4k page." (897-900). "Because of hardware limitations (affecting any operating system or hypervisor), it is generally not safe to use this feature to expose a physical device to completely untrusted guests. However, this feature can still confer significant security benefit when used to remove drivers and backends from domain 0 (i.e., Driver Domains)." (904-911).
- `Linux device model stubdomains`, lines 259-266: "Status: Supported, with caveats. Any issue in the stubdomain affecting only the guest it is servicing or itself will not be regarded a security issue."
- `Device Model Stub Domains`, lines 766-771: "Status: Supported, with caveats. Vulnerabilities of a device model stub domain to a hostile driver domain (either compromised or untrusted) are excluded from security support."
- `Security supported`, lines 1208-1248: "Supported, with caveats: This feature is security supported only under certain conditions, or support is given only for certain aspects of the feature".
- There is no x86 MSI or MSI-X entry (the only `MSI` match is the Arm GICv3 ITS, line 108), so MSI and MSI-X handling for assigned devices falls under PCI passthrough and the IOMMU.

### AGENTS.md at 3ddf525d3708, section 5.1 (lines 290-351)

Line 22 says that where `AGENTS.md` and `SUPPORT.md` disagree, `SUPPORT.md` wins. They don't disagree on the points used here: the `SUPPORT.md` stub domain entries cover issues inside a stub domain and hostile driver domains, and neither says that a compromised stub domain's use of its own privileges over its guest is security supported.

Step 1, who can trigger it. Security when the party is "an unprivileged guest: the kernel of a PV, HVM or PVH guest on x86 ... through hypercalls, emulated instructions and devices, MMIO and port I/O ... or several vCPUs racing each other" (297-300), "a guest attacking another guest" (302), or "a driver domain or a passed-through device, within the limits `SUPPORT.md` states for PCI passthrough" (303-304). Not security when triggering it needs "the control domain (dom0), the hardware domain or the host administrator: they are trusted" (309-310), or "the privileges of a device-model or stub domain over its target domain. A stub domain is considered secure until it has been compromised, so the attacker would first have to gain control of it. Fixing such a defect is defence in depth: worth doing, in public, as a bug" (313-317). The same step excludes debug or verbose options (`iommu=verbose`, `iommu=debug`, `DEBUG` builds) and debug key handlers.

Step 2, is the feature security supported (327-335): "Supported" is covered; a defect that exists in no released version is fixed in public.

Step 3, the effect (336-351): security when it is "denial of service of the host or of another domain: a crash, a reachable `BUG()`, `panic()` or fatal fault ..." (342-344) or "disclosure of hypervisor or other-domain data". "An effect that stays inside the domain that caused it (a guest that can crash or confuse only itself) is a bug, not a security issue." (347-348). "If steps 1 to 3 all say yes, or you cannot rule one of them out, treat it as a security issue." (350-351).

## Question 1: is the attacker position inside Xen's security support?

A compromised stub domain or device model of an HVM guest with an assigned device (01, 03, 04, 05, and 02 as shown): no. Lines 313-317 name exactly this position as not a security issue, and `SUPPORT.md` line 265 adds that an issue in the stub domain affecting only its guest or itself is not one either. EXP-U39-ver established that each of these needs a raw `PHYSDEVOP_map_pirq` or `XEN_DOMCTL_bind_pt_irq` call that the shipped device model never makes: libxc and QEMU never use `MAP_PIRQ_TYPE_MULTI_MSI` (01, 03), QEMU binds INTx first (04), and QEMU passes a table address only for MSI-X (05). One older precedent points the other way: XSA-238 (2017) said "Malicious or buggy stub domain kernels or tool stacks otherwise living outside of Domain0 can mount a denial of service attack which, if successful, can affect the whole system." The 2026 `AGENTS.md` text is newer and names this case directly, so it decides here.

The kernel of an unprivileged HVM guest with an assigned device (08, 09): yes. 08 is "the kernel of a ... HVM guest ... through ... MMIO ... or several vCPUs racing each other", and 09 is "a guest attacking another guest". The PCI passthrough caveats were checked against EXP-U55-ver's runs. The VT-d IOMMU was on with interrupt remapping, and neither test device shared an interrupt line or a 4k BAR page with another device. The hardware-limitation caveat is about what a device can do on its own, not about Xen's own MSI-X emulation code; XSA-237 (2017) is a precedent for MSI bugs with assigned devices being treated as security issues. No debug option was involved: EXP-U55-ver ran the shipped release build with the Qubes default options plus a serial console.

09 needs an administrator to run `xl pci-detach -f` while the old owner still has a vector bound. The administrator performs a documented operation and is not the attacker; the old owner keeps using the state that the operation leaves behind. XSA-302 (2019) treated deassignment as a valid precondition for a security issue. If this is read as needing the host administrator, step 3's last sentence still applies: the administrator exclusion can't be ruled in with confidence, so it is treated as security, at low priority because the forced detach is opt-in and Qubes OS tools never reach it.

## Question 2: is the effect a security issue under Xen's policy?

- Host crash (08): yes, "denial of service of the host ... a crash ... fatal fault". The crash is a fatal page fault in `msixtbl_addr_to_desc()` on list poison, on the release build.
- Another domain's interrupts masked (09): yes, "denial of service ... of another domain". dom0 didn't see a USB tablet until the old owner unmasked the vector. The old owner also reads one mask bit per vector of the new owner, which is a small disclosure of other-domain state.
- Host crash caused through a stub domain (03, 04, 05) and another device's interrupts lost (01): these effects would qualify, but step 1 already excludes the trigger.
- Write protection dropped (02): no effect outside the guest's own device was shown. With interrupt remapping on, MSIs sent from rewritten table entries pass the same source-ID check as before. The assigned device can already send any MSI message by DMA, so a writable table gives the guest no new reach. Line 347 classes an effect that stays inside the causing domain as a bug.

Open point on 02, recorded for the tracker note and not claimed anywhere: in QEMU 9.0.2, `xen_pt_msgctrl_reg_write()` maps an MSI pirq when the guest sets MSI enable, without checking whether MSI-X is active, and the Qubes stub domain patches don't touch that path. Xen's `__pci_enable_msi()` (`msi.c` 1014-1019) then calls `__pci_disable_msix()`, and `_pci_cleanup_msix()` (1080-1107) drops the table and PBA from `mmio_ro_ranges` once `used_entries` reaches 0. So an unprivileged guest might reach 02 without device model rights. This was read, not run. If a later run shows an effect beyond the guest's own device, 02 must be judged again.

## Code and versions for the two security bugs

- 08: `xen/arch/x86/msi.c` `msi_free_irq()` lines 545-567, `list_del()` and `xfree()` at 564-565. `xen/arch/x86/hvm/vmsi.c` `msixtbl_addr_to_desc()` lines 201-222 walks `entry->pdev->msi_list` at 216, and its callers take only `msixtbl_rcu_lock` (`msixtbl_read()` 341, `msixtbl_write()` 414, `msixtbl_range()` 519). This RCU lock covers the per-domain list of table entries, not `pdev->msi_list`.
- 09: `xen/drivers/passthrough/pci.c` `deassign_device()` lines 894-959 reassigns the device without touching the old owner's MSI-X table entry or bound vectors. `xen/arch/x86/hvm/vmsi.c` `msixtbl_find_entry()` lines 187-199 matches the guest address only, with no check that the domain still owns `entry->pdev`.
- Affected versions: the same code is in every release from RELEASE-4.19.0 to RELEASE-4.22.1, on `stable-4.19` and `stable-4.22`, and on `staging` `3ddf525d3708`. The list walk has its current form since `43147e03e8` ("x86/MSI-X: cleanup", June 2015, first in RELEASE-4.6.0). Only x86 is affected.

## Duplicate search (2026-12-15, before 10:00 UTC)

- xen.git: no fix on `staging` `3ddf525d3708`, `master` `e1b61f9f54f7`, `stable-4.19` `43da705865`, `stable-4.20` `363053a414`, `stable-4.21` `ae2d744193` or `stable-4.22` `0de4c39a86`. Commits since 2026-09-01 touching `msi.c`, `vmsi.c`, `pci.c`, `intremap.c`, `irq.c`, `physdev.c` and `passthrough/x86/hvm.c` are in `in/dup/git.txt`; none addresses these bugs.
- XSAs: the published titles up to XSA-551 don't match (the closest are XSA-549, an IO-APIC MMIO crash; XSA-476, libxl leaving BAR permissions after unplug; and XSA-237, MSI mapping in 2017). XSA-533, 534 and 536-541 were embargoed until 2026-12-15 12:00 UTC. They must be read before anything is queued.
- xen-devel: lore.kernel.org refused scripted queries (403, then a bot check), and aws2 has no browser. The lists.xenproject.org thread indexes for 2026-09 to 2026-12 have no report of either bug. The only MSI-X series there is the vPCI refactoring (`xen/drivers/vpci/msix.c`), which is different code.
- Ours: no Xen MSI item in `tracker/docs/submissions.md`. The judge queue holds only EXP-U55-ver's two items (held, never sent), and the orchestrator asked this lane to send one report per bug in their place. Tracker patch 0013 (published 5 Dec) and the H3 and XK kit `04-msix-desc-rcu` (held) cover the race and were never sent to Xen. XEN-KITS-PUBLIC judges ten other kits, with no overlap.
