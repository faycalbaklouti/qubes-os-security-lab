# EXP-U55-02 (EXP-U39-09): `deassign_device()` leaves stale `msixtbl_entry` enabling cross-domain MSI-X state read and hardware mask/unmask

## Classification & Security Grounds

- **Under Xen Project threat model (`SUPPORT.md` / `AGENTS.md` §5.1) AND Qubes audit rules:** Demonstrated cross-domain **integrity and state-isolation break** (`sec:low` — opt-in live force-detach workflow; low priority for Qubes OS R4.3.2 because normal qube shutdown destroys the domain and runs `msixtbl_pt_cleanup()`, and live HVM `qvm-pci detach` is currently a no-op on R4.3.2 per EXP-U18, while directly reachable on upstream Xen via standard `xl pci-detach -f`).
- **Four grounds (explicit):**
  1. **Attacker & control:** An unprivileged HVM guest (Guest A) from which a passed-through MSI-X PCI device is live force-detached (`xl pci-detach -f` / `libxl` `pci_remove_timeout` path, e.g., when Guest A ignores ACPI `_EJ0`) while Guest A remains running, and then assigned to a second HVM guest (Guest B). No stubdomain compromise and no raw hypercalls are required.
  2. **Boundary crossed:** Detached HVM Guest A (`d1`) -> new PCI device owner HVM Guest B (`d2`) across Xen domain isolation.
  3. **Precondition:** Live PCI deassignment (`XEN_DOMCTL_deassign_device` / `xl pci-detach -f`) from a running HVM domain whose device model did not first call `XEN_DOMCTL_unbind_pt_irq` for all MSI-X vectors, followed by reassignment of the same PCI device to another HVM domain.
  4. **What was shown:** Live end-to-end across all five nested VT-d arms (`stock-dbg`, `c10fixed-dbg`, `c10reverted-dbg`, `stock-rel`, `c10fixed-rel`) on Xen 4.19.6-7 (`9a0e6ec`) using standard `xl create` and `xl pci-detach -f`:
     - On stock and reverted builds (`debug=y` and `debug=n`), after `0000:00:04.0` (`e1000e`) was force-detached from running Guest A (`d1`) and assigned to Guest B (`d2`), detached Guest A read Guest B's live unmasked MSI-X vector-control bits (`[0x0,0x0,0x0]` instead of Guest A's `[0x1,0x1,0x1]`), wrote `mask=1` to its stale `gtable` (`0xf10c000c`, `0xf10c001c`, `0xf10c002c`), and immediately flipped Guest B's live hardware MSI-X vectors to `mask=1/ G/1` (confirmed both in Xen `xl debug-key M` and by Guest B's own MMIO read returning `[0x1,0x1,0x1,0x0,0x0]`), then wrote `unmask=0` flipping them back to `mask=1/  /0` / `[0x0,0x0,0x0,0x0,0x0]`.
     - On patched builds (`c10fixed-dbg` and `c10fixed-rel`), detached Guest A read only its own stale QEMU latch (`[0x1,0x1,0x1]`), and writing `mask=1` / `unmask=0` had zero effect on Guest B's `xl debug-key M` (`mask=1/  /0`) or MMIO readback (`[0x0,0x0,0x0,0x0,0x0]`).

## Affected Versions (Source-Verified 2026-12-15)

| Tree | Commit / Version | `deassign_device()` missing `msixtbl_list` cleanup | `msixtbl_find_entry()` missing `pdev->domain == d` & non-RCU walk | `pci_remove_device()` sibling `free_pdev()` dangling risk |
|---|---|---|---|---|
| Qubes R4.3.2 shipped (`xen-hypervisor-4.19.6-7`) | `QubesOS/qubes-vmm-xen` `release4.3` `9a0e6ec` (80 patches) | `xen/drivers/passthrough/pci.c:904-969` | `xen/arch/x86/hvm/vmsi.c:187-199` | `xen/drivers/passthrough/pci.c:885-895` |
| Qubes R4.4 (`main`, Xen 4.22.0) | `RELEASE-4.22.0` (`d45d5687f144`) | `xen/drivers/passthrough/pci.c:894-959` | `xen/arch/x86/hvm/vmsi.c:187-199` | `xen/drivers/passthrough/pci.c:875-885` |
| Upstream Xen `staging` | `e1b61f9f54f747f54d9e22de7eb3b0dad59ed1c0` (2026-12-14) | `xen/drivers/passthrough/pci.c:894-959` | `xen/arch/x86/hvm/vmsi.c:187-199` | `xen/drivers/passthrough/pci.c:875-885` |

## Mechanism

1. When HVM Guest A (`d1`) enables MSI-X on a passed-through `struct pci_dev *pdev`, `msixtbl_pt_register()` (`xen/arch/x86/hvm/vmsi.c:658`) inserts a `struct msixtbl_entry` pointing to `entry->pdev = pdev` onto `d1->arch.hvm.msixtbl_list`.
2. `msixtbl_pt_cleanup(d)` (`vmsi.c:784`) is called only on full domain destruction (`xen/arch/x86/hvm/hvm.c:741`).
3. On live force-detach (`xl pci-detach -f` -> `libxl_device_pci_destroy` -> `pci_remove_timeout` -> `pci_remove_detached` in `tools/libs/light/libxl_pci.c:2227-2360`), `libxl` revokes IOMEM/IOPORT permissions, resets the PCI device, calls `xc_deassign_device(d1, bdf)`, and removes the device from xenstore — without QEMU ever unbinding the guest's MSI-X PIRQs.
4. `deassign_device()` (`xen/drivers/passthrough/pci.c:904-969`) reassigns `pdev` to `dom_io` (quarantine) without removing `d1`'s `msixtbl_entry` from `d1->arch.hvm.msixtbl_list`.
5. When `pdev` is subsequently assigned to HVM Guest B (`d2`) (`assign_device()`), `d2` registers new `struct msi_desc` nodes on the **same `pdev->msi_list`**.
6. Because `msixtbl_find_entry()` (`vmsi.c:187-199`) walks `d->arch.hvm.msixtbl_list` without verifying `entry->pdev->domain == d` (and without `list_for_each_entry_rcu()`), any MMIO read or write by still-running Guest A to its old `gtable` GPA resolves through the stale `entry->pdev` directly onto **Guest B's live `pdev->msi_list`**, allowing Guest A to read Guest B's `msi_desc->msi_attrib.guest_masked` bits (`msixtbl_read()`) and invoke `guest_mask_msi_irq(desc, ...)` on Guest B's live hardware MSI-X IRQs (`msixtbl_write()`).
7. **Additional sibling path noted by source audit:** `pci_remove_device()` (`xen/drivers/passthrough/pci.c:885-895`) calls `free_pdev(pseg, pdev)` -> `xfree(pdev)` without cleaning `msixtbl_list`, which can leave a dangling `entry->pdev` pointer on physical PCI hot-removal while assigned to an HVM domain.

## Five-Arm Verification Results (Nested KVM + Emulated VT-d on `aws3`)

- **L0 host:** `aws3` (`<lab-host>`, `boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a`, `KSM on at L0`, `ksm_run=1`, QEMU Q35 + emulated VT-d, `0000:00:04.0` `e1000e`).

| Arm | Build (`xen.gz` sha256) | Config | dom0 `boot_id` | Guest A read of B's `[0,0,0]` | `xl debug-key M` after A mask=1 | Guest B MMIO read after A mask=1 | Verdict |
|---|---|---|---|---|---|---|---|
| 4.1 (stock dbg) | `stock-dbg` (`ebdb40a7f4b0db99`) | `debug=y` | `644cf57f-016b-46e0-a286-694419c3dd4c` | `before=[0x0,0x0,0x0]` (leaked) | `mask=1/ G/1` on B's IRQs (`36,37,42`) | `[0x1,0x1,0x1,0x0,0x0]` -> `[0x0,0x0,0x0,0x0,0x0]` | **CROSS_DOMAIN_MASK_CONFIRMED** |
| 4.2 (fixed dbg) | `c10fixed-dbg` (`9757bd38ead58ea1`) | `debug=y` + 09 fix | `bf9ff1d3-06ff-4e93-b3eb-b099a0862d4e` | `before=[0x1,0x1,0x1]` (own shadow only) | `mask=1/  /0` unchanged | `[0x0,0x0,0x0,0x0,0x0]` unchanged | **ISOLATED_NO_CROSS_DOMAIN_EFFECT** |
| 4.3 (reverted dbg) | `c10reverted-dbg` (`a2497d80fc4f1f53`) | `debug=y` (`patch -R`) | `45df7797-4c02-4483-84fc-e90731b2bb9a` | `before=[0x0,0x0,0x0]` (leaked) | `mask=1/ G/1` on B's IRQs (`40,41,42`) | `[0x1,0x1,0x1,0x0,0x0]` -> `[0x0,0x0,0x0,0x0,0x0]` | **CROSS_DOMAIN_MASK_CONFIRMED** |
| 4.4 (stock rel) | `stock-rel` (`03dfe4ae06c55412`) | `debug=n` (shipped) | `08b868b7-03b6-4820-9890-6ab2d93aade0` | `before=[0x0,0x0,0x0]` (leaked) | `mask=1/ G/1` on B's IRQs (`39,40,42`) | `[0x1,0x1,0x1,0x0,0x0]` -> `[0x0,0x0,0x0,0x0,0x0]` | **CROSS_DOMAIN_MASK_CONFIRMED** |
| 4.5 (fixed rel) | `c10fixed-rel` (`c58e83aee703fe7e`) | `debug=n` + 09 fix | `5ee10036-f7f4-427e-b32f-bb0be50dbb43` | `before=[0x1,0x1,0x1]` (own shadow only) | `mask=1/  /0` unchanged | `[0x0,0x0,0x0,0x0,0x0]` unchanged | **ISOLATED_NO_CROSS_DOMAIN_EFFECT** |

## Step 5 Normal-Use Regression Results (`aws3`, Linux HVM + `e1000e` `0000:00:04.0`, 3 MSI-X vectors)

| Build (`xen.gz` sha256) | dom0 `boot_id` | Linux `e1000e` MSI-X boot + `ping` + shutdown | Rapid assign/deassign | `xl dmesg` errors |
|---|---|---|---|---|
| `c10fixed-dbg` (`9757bd38ead58ea1`) | `7e6b6e1e-5ddc-4221-a511-a6128d4c0816` | **3/3** (0% packet loss, 3 MSI-X vecs, `timeout 120`) | interrupted at 25m monitor deadline | 0 |
| `bothfixed-rel` (`700264a664f11d97`) | `17acca3b-cb03-4222-aee7-7866cab8b145` | **3/3** (0% packet loss, 3 MSI-X vecs, `timeout 120`) | **6/6** | 0 |
| `c10fixed-rel` (`c58e83aee703fe7e`) | `c2a004bb-4b7a-4430-b71a-8cbac9044a3a` | 1/3 (Cycle 3 0% loss; Cycles 1–2 cut by initial `timeout 60` under load) | **6/6** | 0 |

## Raw Evidence Logs (`R/EXP-U55/logs/`)

- `step4-c10-{stock-dbg,c10fixed-dbg,c10reverted-dbg,stock-rel,c10fixed-rel}.log` (+ `-serial.log`)
- `step5-reg-{c10fixed-dbg,c10fixed-rel,bothfixed-rel}.log` (+ `-serial.log`)
