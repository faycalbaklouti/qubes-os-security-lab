# EXP-U55 Covered Clean Surfaces

This file records the MSI, MSI-X, HVM vMSI-X, PCI passthrough, and QEMU device-model code paths audited in EXP-U55 that held up cleanly against the Qubes OS threat model, with exact source citations across shipped Xen 4.19.6-7 (`QubesOS/qubes-vmm-xen` `release4.3` `9a0e6ec`), Xen 4.22.0 (`d45d5687f144`), upstream Xen `staging` (`e1b61f9f54f7`, fetched 2026-12-15), and Qubes R4.3.2 stubdomain QEMU 9.0.2 (`QubesOS/qubes-vmm-xen-stubdom-linux` `release4.3` `45b6b86`).

## 1. Non-RCU `pdev->msi_list` walkers outside `msixtbl_addr_to_desc()`

Every other walker of `pdev->msi_list` in Xen 4.19.6-7, 4.22.0, and `staging` holds `pcidevs_lock()` (or runs only on domain/device teardown under `pcidevs_lock()`):

- `xen/arch/x86/msi.c:570` (`find_msi_entry()`): called only from `__pci_enable_msi()` (`msi.c:1032, 1040`), `__pci_enable_msix()` (`msi.c:1089, 1097`), and `pci_msi_conf_write_intercept()` (`msi.c:1292, 1309`), all of which run under `pcidevs_lock()` (or `ASSERT_PDEV_LIST_IS_READ_LOCKED()` / `pci_lock` on staging).
- `xen/arch/x86/msi.c:1229` (`msi_free_irqs()` -> `pci_cleanup_msi()`): called only from `pci_remove_device()` (`xen/drivers/passthrough/pci.c:892`) while holding `pcidevs_lock()`.
- `xen/arch/x86/msi.c:1345` (`pci_restore_msi_state()`): explicitly asserts `ASSERT(pcidevs_locked())` at `msi.c:1357`.
- `xen/drivers/passthrough/msi.c:81-85` (`pdev_dump_msi()`): called only from `_dump_pci_devices()` (`xen/drivers/passthrough/pci.c:1403`) under `pcidevs_lock()` (`pci.c:1413`).

## 2. `msix_capability_init()` error-path `xfree(entry)` calls

- `xen/arch/x86/msi.c:845, 876, 901` (4.22.0: `:827, 857, 882`; staging: `:826, 856, 881`): every early `xfree(entry)` executes before `list_add_tail(&entry->list, &dev->msi_list)` (`msi.c:920` / `:901` / `:900`). Because `entry` is never published on `dev->msi_list` along those paths, direct `xfree(entry)` cannot race `msixtbl_addr_to_desc()`.

## 3. `msix_put_fixmap()` in `msi_free_irq()` relative to `msixtbl_read()` / `msixtbl_write()`

- `xen/arch/x86/msi.c:559-561`: `msix_put_fixmap()` releases `entry->mask_base` before `list_del()` / `xfree()`.
- `msixtbl_read()` (`xen/arch/x86/hvm/vmsi.c:425-433`) reads only `msi_desc->msi_attrib.guest_masked`; it never dereferences `msi_desc->mask_base`.
- `msixtbl_write()` (`xen/arch/x86/hvm/vmsi.c:508-524`) only reaches `guest_mask_msi_irq(desc, ...)` (which accesses `mask_base`) after acquiring `desc->lock` and verifying `desc->msi_desc` is non-NULL (and with the H3 fix, `desc->msi_desc == msi_desc`). `unmap_domain_pirq()` (`xen/arch/x86/irq.c:2470-2474`) clears `desc->msi_desc = NULL` under `desc->lock` before calling `msi_free_irq(msi_desc)` (`irq.c:2490`). Therefore `msix_put_fixmap()` cannot race `mask_base` access in `msixtbl_read()` or `msixtbl_write()`.

## 4. `msix_write_completion()` pointer lifetime

- `xen/arch/x86/hvm/vmsi.c:814-824` (staging `:767-777`): calls `msixtbl_addr_to_desc()` inside `rcu_read_lock(&msixtbl_rcu_lock)` and only tests `desc != NULL` after `rcu_read_unlock(&msixtbl_rcu_lock)`; it never dereferences `desc` outside the RCU read-side critical section. (Inside the RCU read section it still inherits the `msixtbl_addr_to_desc()` list-walk race fixed by H3 and the `msixtbl_find_entry()` check fixed by C10.)

## 5. `msixtbl_pt_cleanup()` on normal domain destruction

- `xen/arch/x86/hvm/hvm.c:741`: `hvm_domain_destroy()` calls `msixtbl_pt_cleanup(d)` (`vmsi.c:784-800`), which removes every `msixtbl_entry` via `del_msixtbl_entry()` (`list_del_rcu` + `call_rcu`) under `write_lock(&d->event_lock)`.
- Therefore, when a Qubes OS HVM qube (such as `sys-net` or `sys-usb`) is shut down or restarted before its PCI device is assigned to another qube, no stale `msixtbl_entry` survives in the destroyed domain. The stale entry bug (EXP-U39-09) requires live deassignment from a still-running HVM domain (e.g., `xl pci-detach -f` or a `libxl` detach-timeout path) without QEMU unbinding all MSI-X PIRQs first.

## 6. Qubes stubdomain QEMU 9.0.2 MSI-X patches (`qubes-vmm-xen-stubdom-linux` `45b6b86`)

- `0006-Do-not-access-dev-mem-in-MSI-X-PCI-passthrough-on-Xe.patch`: removes `/dev/mem` mmap when `XENFEAT_dm_msix_all_writes` is advertised by Xen (`xen/common/kernel.c:640` advertises it in Xen 4.19.6-7), falling back to `entry->latch(VECTOR_CTRL)` and returning `0xFFFFFFFF` for QEMU-side PBA reads (Xen handles PBA/adjacent reads in-hypervisor). Introduces no new MSI-X lifetime or privilege flaw; preserves exact `xen_pt_msixctrl_reg_write()` -> `xen_pt_msix_disable()` -> `msi_msix_disable()` hypercall order.
- `0007-Conditionally-disable-MSI-X-cap.patch`: hides `PCI_CAP_ID_MSIX` in stubdom only when `XENFEAT_dm_msix_all_writes` is absent; on R4.3.2 (`Xen 4.19.6-7`), MSI-X remains enabled for HVM guests as intended.

## 7. `adjacent_read()` / `adjacent_write()` via stale `msixtbl_entry` on `e1000e`

- `xen/arch/x86/hvm/vmsi.c:229-360`: `adjacent_read()` and `adjacent_write()` access hardware via `msix->adj_access_idx[ADJ_IDX_FIRST/LAST]`, which are populated only in the `else` branch of `msix_capability_init()` (`xen/arch/x86/msi.c:923-950`) called via `PHYSDEVOP_prepare_msix` (`desc == NULL`).
- On `e1000e` (`00:04.0`), BAR3 table offset is `0x0000` (`ADJ_IDX_FIRST` unused) and PBA offset is `0x2000`. In standard `xl`/QEMU HVM passthrough (`PHYSDEVOP_map_pirq` with `desc != NULL`), `adj_access_idx` remains `0`, so `get_adjacent_idx()` returns `0` (`adjacent_read()` returns `~0UL`, `adjacent_write()` is a no-op). On configurations where dom0 calls `PHYSDEVOP_prepare_msix` on a device whose MSI-X table shares a 4 KiB page with non-PBA device registers, a stale `msixtbl_entry` would additionally reach `adjacent_read()`/`adjacent_write()` (untested live; noted as a secondary implication of EXP-U39-09).

## 8. Lock ordering of `pcidevs_lock()` -> `d->event_lock` in `deassign_device()` fix

- `xen/arch/x86/irq.c:2500-2501` (`free_domain_pirqs()`) and `xen/drivers/passthrough/pci.c:974-976` (`pci_release_devices()` -> `arch_pci_clean_pirqs()`) already acquire `write_lock(&d->event_lock)` while holding `pcidevs_lock()`.
- Calling `msixtbl_pt_cleanup_pdev(d, pdev)` inside `deassign_device()` (which asserts `pcidevs_locked()`) follows the existing Xen lock hierarchy and triggers zero lock-order assertions under `CONFIG_DEBUG=y`.
