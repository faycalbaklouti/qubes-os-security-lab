# EXP-U55-ver: source reads, history and duplicate checks (verbatim results)

All reads by Claude Opus 5.5 on 2026-12-15 (04:40-05:40 UTC), in `/srv/lanes/EXP-U55-ver/work/src/` on aws2 (`qubes-lab-aws2`, boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`).

## Trees

```
xen (github.com/xen-project/xen, blobless clone)
  staging e1b61f9f54f747f54d9e22de7eb3b0dad59ed1c0 Mon Dec 14 13:49:02 2026 -0800 drivers/char: imx-lpuart: use interrupt-driven transmit
  stable-4.19 43da705865dda30f7edc7ed76710388f5d729e11 Fri Dec 11 20:47:57 2026 +0000
  tags RELEASE-4.19.6, RELEASE-4.22.0
qubes-vmm-xen release4.3 9a0e6ec386ae5e0960a63c665147bf8c67abe0b7 Fri Dec 4 05:38:32 2026 +0100 version 4.19.6-7 (80 patches)
qubes-vmm-xen-stubdom-linux release4.3 45b6b8687b080947b2643910c5897ad3d95ddc50 version 4.3.4
qemu v9.0.2 (5ebde3b5c00e15f560f73055fac4ab31c0cac6d2)
```

## EXP-U55-01: the race, read on staging

`xen/arch/x86/msi.c` (staging):
```
564:    list_del(&entry->list);
565:    xfree(entry);
```
inside `msi_free_irq()`; reached from `unmap_domain_pirq()` (`xen/arch/x86/irq.c:2400-2512`, which asserts the pdev list read lock and the domain event lock, then calls `msi_free_irq(msi_desc)` at line 2508).

`xen/arch/x86/hvm/vmsi.c` (staging):
```
171:static DEFINE_RCU_READ_LOCK(msixtbl_rcu_lock);
193:    list_for_each_entry( entry, &d->arch.hvm.msixtbl_list, list )      [msixtbl_find_entry]
216:    list_for_each_entry( desc, &entry->pdev->msi_list, list )          [msixtbl_addr_to_desc]
341:    rcu_read_lock(&msixtbl_rcu_lock);                                   [msixtbl_read]
382:        const struct msi_desc *msi_desc = msixtbl_addr_to_desc(entry, address);
414:    rcu_read_lock(&msixtbl_rcu_lock);                                   [msixtbl_write]
466:    msi_desc = msixtbl_addr_to_desc(entry, address);
470:    desc = irq_to_desc(msi_desc->irq);
479:    ASSERT(msi_desc == desc->msi_desc);
519:    rcu_read_lock(&msixtbl_rcu_lock);                                   [msixtbl_range]
598:    list_add_rcu(&entry->list, &d->arch.hvm.msixtbl_list);             [add_msixtbl_entry]
612:    list_del_rcu(&entry->list);                                         [del_msixtbl_entry]
613:    call_rcu(&entry->rcu, free_msixtbl_entry);
```
`msixtbl_rcu_lock` protects `d->arch.hvm.msixtbl_list` entries (RCU add/del + `call_rcu`), not `pdev->msi_list`. Descriptors are added with plain `list_add_tail()` (`msi.c:645`, `msi.c:900`) and freed with plain `list_del()` + `xfree()`.

`xen/include/xen/list.h:181-188` (`list_del()` writes `LIST_POISON1` into `entry->next`); `xen/arch/x86/include/asm/config.h:56` `#define LIST_POISON1  ((void *)0x0100100100100100UL)`.

RELEASE-4.19.6 has the same lines: `msi.c:564-565` and `vmsi.c:216` (`git show RELEASE-4.19.6:<file> | grep -n`). No Qubes release4.3 patch touches `vmsi.c`, `msi.c`, `passthrough/pci.c` or `passthrough/x86/hvm.c` (`grep -l` over the 80 patch files: no match).

Device model (QEMU v9.0.2, `hw/xen/xen_pt_msi.c`): `xen_pt_msix_disable()` loops over every entry and calls `msi_msix_disable()`, which does `xc_domain_unbind_msi_irq()` and then `xc_physdev_unmap_pirq()` (lines 194-230, 386-401), one vector at a time. `pci_msix_write()` sets `entry->updated = true` on any address/data write while the pirq is unassigned (line 460), so the next enable maps the vector again. The Qubes stub domain patches `0006-Do-not-access-dev-mem-in-MSI-X-PCI-passthrough-on-Xe.patch` and `0007-Conditionally-disable-MSI-X-cap.patch` touch `pci_msix_write`, `pci_msix_read`, `xen_pt_msix_init` and the capability hiding only; neither contains `msi_msix_disable`, `xen_pt_msix_disable`, `xc_physdev_unmap_pirq` or `xc_domain_unbind_msi_irq` (grep count 0).

Table entry lifetime: `msixtbl_pt_unregister()` deletes the entry when the refcount reaches 0. RELEASE-4.19.6 already has the fixed check (`if ( atomic_dec_and_test(&entry->refcnt) ) del_msixtbl_entry(entry);`), via the stable-4.19 backport `3d932ff970 x86/msix: fix incorrect refcount decrease in msixtlb` of staging `ea87662c77`. So the entry, and with it the lockless walk, stays live until the last vector is unbound.

History: blame of `vmsi.c:216` is `43147e03e8 (Jan Beulich 2015-06-19) x86/MSI-X: cleanup`; of `msi.c:564-565` `7901b28ea0 (Keir Fraser 2008-05-01) MSI 3/6: add msi support to xen`. The MSI-X table handlers came with `34097f0d30 2009-03-02 Keir Fraser hvm: passthrough MSI-X mask bit acceleration`, first in `RELEASE-4.0.0`. Commits since RELEASE-4.19.6 on staging that touch `vmsi.c`/`msi.c` (23, listed in the session) contain no change to the walk or to `msi_free_irq()`; stable-4.19 has none after RELEASE-4.19.6.

## EXP-U55-02: the stale entry, read on staging

`deassign_device()` (`xen/drivers/passthrough/pci.c:894-959`): quarantine or hardware-domain target, phantom functions, `vpci_deassign_device()`, `reassign_device`, `vpci_assign_device()`. Nothing touches `d->arch.hvm.msixtbl_list` or the domain's pirqs on the device. The `XEN_DOMCTL_deassign_device` handler (`pci.c:1849-1874`) only rejects self-deassignment and calls it under `pcidevs_lock()`.

`assign_device()` (`pci.c:1593`) calls `pdev_msix_assign()` (`xen/drivers/passthrough/msi.c:6-19`): `pci_reset_msix_state()` and `msixtbl_init(d)`, no check for leftover descriptors of a previous owner. `msix_capability_init()` (starts at `msi.c:750`) takes the `used_entries != 0` branch without an owner check and appends the new owner's descriptor to the same `pdev->msi_list` (`list_add_tail()` at line 900).

`msixtbl_find_entry()` (`vmsi.c:187-199`) matches `PFN_DOWN(addr)` against `entry->gtable`/`table_len` only. `msixtbl_pt_cleanup()` (`vmsi.c:737`) is called from the HVM domain teardown (`xen/arch/x86/hvm/hvm.c:750`, right after `ioreq_server_destroy_all()`).

libxl (staging `tools/libs/light/libxl_pci.c`): `pci_remove_qmp_device_del()` arms a `LIBXL_QMP_CMD_TIMEOUT` timer; `pci_remove_timeout()` passes the error on; `pci_remove_detached()` continues when `prs->force` is set (line 2021): it revokes BAR permissions, unmaps only the legacy INTx pirq, resets the device and calls `xc_deassign_device()` (line 2114). MSI-X pirqs bound by the device model are left alone. `do_pci_remove()` gives up early when `libxl_device_pci_list()` returns nothing for the domain, which is always the case for Qubes HVM qubes with a stub domain (EXP-U18), and with `-f` it then goes straight to `pci_remove_detached()`.

`docs/man/xl.1.pod.in` `pci-detach -f`: "If this parameter is specified, B<xl> is going to forcefully remove the device even without guest domain's collaboration."

## Xen's own classification rules

Staging `AGENTS.md` (added `16f1eff127` by Roger Pau Monne on 7 Dec 2026, amended `5a6de28c70` on 9 Dec): section 5.1 counts as security a defect that an unprivileged guest kernel can reach "through ... MMIO ... or several vCPUs racing each other", or "a guest attacking another guest", "a driver domain or a passed-through device, within the limits SUPPORT.md states", with the effect "denial of service of the host or of another domain: a crash ... or fatal fault". Rule 1 asks that a possible security issue prepared with an AI assistant go to security@xenproject.org first and nowhere else.

`SUPPORT.md` (staging), "x86/PCI Device Passthrough": "Status, x86 HVM: Supported, with caveats"; "Passing through of devices sharing resources with another device is not security supported"; "it is generally not safe to use this feature to expose a physical device to completely untrusted guests. However, this feature can still confer significant security benefit when used to remove drivers and backends from domain 0 (i.e., Driver Domains)." Neither test device shared an interrupt line or a BAR page with another device.

## Duplicate checks

- `tracker/docs/submissions.md` (aws, 15 Dec 03:24): no line matching msix, msi-x, msixtbl, msi_desc, msi_list, vmsi, deassign, pci-detach, EXP-U39, EXP-U55.
- `JUDGE-QUEUE/{items,claimed,done,held}`: no item for these bugs (one false match, `done/IF9-qubes-gui-daemon-10465.md`, is about notification windows).
- Tracker: `patches/verified/post-saturation/p1-xen-419/0013-x86-msi-RCU-protect-pdev-msi_list-walks-and-verify-d.patch` (added in `d43756b868` on 5 Dec, on `origin/main`) describes the EXP-U55-01 race and an RCU fix; it is a published file in our repository, never sent to Xen. Lane H3-xen-boundary (kit `04-msix-desc-rcu`, verdict SEND_RFC, "race not hit; patch not run") and EXP-U39 (findings 08 and 09) are earlier work on the same two bugs; EXP-U39-ver downgraded both for lack of a live pre-fix effect. This verification supplies that effect.
- qubes-issues (anonymous GitHub search, open and closed): "msixtbl" finds only #3609 (2018, Atheros passthrough not working; a comment points at vmsi.c while debugging); "msixtbl_addr_to_desc", "msi_free_irq", "pci-detach -f": 0; "GENERAL PROTECTION FAULT" with sys-usb: #9681 and #3790, both guest-kernel faults inside sys-usb, not Xen.
- Xen advisories (https://xenbits.xen.org/xsa/, fetched 05:2x UTC): published up to XSA-551; none covers these bugs. XSA-549 ("x86: HVM guest emulated MMIO access may crash Xen", public 2026-12-11) is about accesses crossing the end of the virtual IO-APIC MMIO window, a different bug. XSA-533, 534 and 536-541 are pre-released under embargo until 2026-12-15 12:00 UTC; their subjects are not public.
