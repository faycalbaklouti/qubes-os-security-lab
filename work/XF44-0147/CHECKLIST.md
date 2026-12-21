# XF44-0147 bug-class pass: xen/arch/x86/msi.c (r44, lines 1-1443)

Each class below says what was checked, where, and which leads it produced. Verdicts are in LEDGER.tsv and FINDINGS.md.

## a. Sizes, counts and indices from a guest

- `msi->entry_nr` (stubdom `PHYSDEVOP_map_pirq` `map.entry_nr`): MSI-X path bounded at msi.c:1070 (`entry_nr >= nr_entries`, int converted to unsigned so negatives fail). Multi-MSI path: only `nvec > dev->msi_maxvec` at msi.c:608; the 0 < nr <= 32 and power-of-two rounding live in `allocate_pirq()` (irq.c:2941-2949) and run only when the caller does not name the pirq. Produced X44-0147-02.
- `nr_page` in `msix_get_fixmap()` (msi.c:82-85): 64-bit page difference checked against 0 and `MAX_MSIX_TABLE_PAGES`. Clean.
- `bir` and VF index in `read_pci_mem_bar()` (msi.c:685-725): bounded by header type and `PCI_SRIOV_NUM_BARS`, `vf % stride`, `vf < num_vf`. Clean.
- `1 << pos` and `~0 >> (32 - msi_maxvec)` in `pci_msi_conf_write_intercept()` (msi.c:1310-1317): `msi_maxvec` is 1..32 from `multi_msi_capable()`, nvec <= maxvec. Clean for range; see class i/f for the bool conversion (X44-0147-06).
- `entry_paddr = table_paddr + entry_nr * 16` (msi.c:867): entry_nr already below `nr_entries`. Clean.

## b. Guest-controlled array indices without array_index_nospec()

- `msix->table_refcnt[nr_page]` / `table_idx[nr_page]` (msi.c:88-100): index from stubdom `entry_nr`, bounds check at msi.c:84 without `array_index_nospec()`. The arrays are 9 ints; the speculative window gives at most an out-of-bounds read of adjacent `arch_msix` fields under a spinlock. Xen's own comparable code (`msixtbl_write`, vmsi.c:431-442) uses `array_index_nospec()` for guest MMIO offsets, but the stubdom here is a privileged-over-target caller with a hypercall-time check. No lead; noted for the verifier.
- `entry[nr]` / `entry[i]` arrays in `msi_free_irq`, `pci_restore_msi_state`, `pci_msi_conf_write_intercept`: indices bounded by hypervisor `msi.nvec`. Clean.

## c. Double fetch, copy_from_guest, guest handles

No guest memory is read in this file. Hardware config-space and MMIO values are read once per decision except `msi_set_mask_bit()` (control read at msi.c:340, written back at 376), covered under class d. No handles. Nothing found.

## d. Locking

- `msi_set_mask_bit()` holds only the per-vector `desc->lock` (msi.c:322) while doing read-modify-write on per-device state: multi-MSI mask register `msi.mpos` (msi.c:332-335) and MSI-X `host_maskall` plus `msix_control_reg` (msi.c:339-377). Sibling vectors have their own `irq_desc` locks. `__pci_disable_msix()` (msi.c:1124-1151) and `pci_msi_conf_write_intercept()` (msi.c:1287) touch the same fields under other locks. Produced X44-0147-04.
- `msix_get_fixmap` / `msix_put_fixmap`: `table_lock` then `msix_fixmap_lock`, same order everywhere. Clean.
- `msi_compose_msg()` uses per-CPU `scratch_cpumask` with `desc->lock` held (IRQs off). Clean.
- Descriptor lifetime vs. RCU readers: `msi_free_irq()` (msi.c:564-565) frees with `xfree()` while `msixtbl_addr_to_desc()` readers run under `msixtbl_rcu_lock`. Produced X44-0147-03 (known, duplicate).
- `used_entries` in `msix_capability_init` / `_pci_cleanup_msix`: map and unmap of one device are serialised by the owning domain's `event_lock` (irq.c:3056, physdev.c:160). Clean.

## e. Reference counts

- `table_refcnt[]`: incremented in `msix_get_fixmap()` with rollback on fixmap exhaustion (msi.c:91-95), decremented in `msix_put_fixmap()`; puts happen once per `msi_free_irq()` and once per adjacent index. Clean.
- `used_entries`: `++` at msi.c:970 only on success, `--` in `_pci_cleanup_msix()` once per MSI-X descriptor or release_msix. Clean.
- `get_domain`/grant counts: none in this file.

## f. Error paths that leave state half-updated

- `msix_capability_init()` sets `msix->host_maskall = 1` (msi.c:775) and returns early at msi.c:784, 794, 828, 858, 883 without restoring the saved `maskall` (msi.c:760). Produced X44-0147-05 (known, duplicate).
- `msi_capability_init()` writes `PCI_MSI_FLAGS_QSIZE` from `multi_msi_enable(control, 0)` (all-ones field) before the allocation; covered in X44-0147-02.
- `__setup_msi_irq()` rolls back `desc->handler` and `desc->msi_desc` (msi.c:536-540). Clean.
- `pci_restore_msi_state()` error paths write MSI-X control back (msi.c:1367-1369, 1389-1390). dom0 only.

## g. Continuations and preemption

No hypercall continuations in this file. Loops are bounded: fixmap bitmap 512, `MAX_MSIX_TABLE_PAGES`, nvec <= 32, `msi_list` length (one entry per mapped vector). Nothing found.

## h. ASSERT-only checks, BUG/BUG_ON/domain_crash/panic reachable by a guest

- `BUG_ON(!entry)` (msi.c:310), `BUG_ON(!entry || !entry->dev)` (msi.c:323), `BUG_ON(list_empty())` (msi.c:1039, 1138): callers guarantee the condition. Clean.
- `BUG_ON(!(desc->status & IRQ_DISABLED))` (msi.c:413, 438): host=1 makes `msi_set_mask_bit()` return true for MSI and MSI-X. Clean.
- `WARN()` (msi.c:420, 431): non-fatal, reachable only on interrupt arrival / ratelimit / CPU offline or Xen-internal MSIs. Clean.
- `BUG()` in `write_msi_msg()` default case (msi.c:247) and `pci_restore_msi_state()` (msi.c:1404): type is always MSI/MSI-X; restore is dom0 only.
- Missing NULL check, not an assertion: `guest_mask_msi_irq()` dereferences `desc->msi_desc` (msi.c:425). Produced X44-0147-01 (known, duplicate).
- `ASSERT((msg->data & (entry[-nr].msi.nvec - 1)) == nr)` (msi.c:219): debug only; in release builds a non-power-of-two nvec (X44-0147-02 variant) is not caught here.
- `domain_crash(d)` at msi.c:965: crashes the target domain only when a domU maps MSI-X before dom0 prepared the table; affects only the caller's target.

## i. Data copied to a guest that wasn't fully initialised

No copies to guests in this file. `msi_compose_msg()` zeroes `msg` (msi.c:159). Value written into Xen state from guest-influenced data: `entry->msi_attrib.guest_masked = *data >> entry_nr` (msi.c:1313-1314) converts a whole shifted word to a 1-bit bool. Produced X44-0147-06.

## j. Compat, PV/HVM/PVH differences, other vCPUs

- No compat translation here; `do_physdev_op` compat wrapper copies the same structures.
- PVH qubes: no passthrough and no vPCI for domU in r44, so the MSI paths are reached by HVM qubes with a PV stub domain (sys-net, sys-usb) and by dom0. The scope note is accurate on that point; the "EOI and MSI-X table writes from the qube" reach this file through `msixtbl_write()` -> `guest_mask_msi_irq()` only.
- Other vCPUs: two vCPUs of one HVM qube writing different MSI-X table entries run `msi_set_mask_bit()` in parallel on sibling vectors (X44-0147-04).
- SR-IOV VFs: `memory_decoded()` uses the PF's `PCI_COMMAND` for a VF (msi.c:135-141). Produced X44-0147-07.

## k. XSM

- `PHYSDEVOP_map_pirq` / `unmap_pirq`: `xsm_map_domain_pirq`/`xsm_unmap_domain_pirq(XSM_DM_PRIV)` (physdev.c:112,145) lets the stub domain act on its target. Expected.
- `PHYSDEVOP_prepare_msix` / `release_msix`: `xsm_resource_setup_pci(XSM_PRIV)` (physdev.c:519). dom0 only. `pci_prepare_msix()` dereferences `pdev->msix` without a NULL check (msi.c:1168), dom0 only (noted in FINDINGS as a non-security note).
- `PHYSDEVOP_restore_msi[_ext]`: the handler takes `pcidevs_lock` and looks up the device before the XSM check, which sits inside `pci_restore_msi_state()` (msi.c:1344). Already recorded as X44-0011-04 by lane XF44-0011.
- `XEN_DOMCTL_bind_pt_irq` / `unbind_pt_irq`: `xsm_bind_pt_irq(XSM_DM_PRIV)` + `irq_access_permitted(currd, irq)` (x86/domctl.c:624-635). The stub domain has GSI permission through libxl `do_pci_add(stubdomid)` (libxl_pci.c:1397-1405, 1652-1655). Relevant to X44-0147-01.
- `pci_conf_write_intercept`: `xsm_pci_config_permission(XSM_HOOK)`; reached only from dom0 config writes.

## l. XSA history of this file

- XSA-129 (aa7c1fdf9dd0, 2015): added `pci_msi_conf_write_intercept()` to stop dom0 from clearing Xen's mask bits. The fix's own guest-mask bookkeeping at msi.c:1313-1314 (blame aa7c1fdf9dd, unchanged in r43 and upstream) misreads per-vector bits. X44-0147-06.
- XSA-237 (a46126fec20e and others, 2017): stub-domain/pirq handling hardening (MSI-X maskall, `host_maskall`/`guest_maskall` split). Re-checked every `host_maskall` writer: `msi_set_mask_bit`, `msix_capability_init`, `__pci_disable_msix`, `pci_reset_msix_state`, `pci_msi_conf_write_intercept`. Found the error-path leak (X44-0147-05, known) and the missing per-device lock (X44-0147-04).
- XSA-337 (cb5e9730862b and others, 2020): MSI-X/pirq setup and `write_msi_msg()` with interrupt remapping. Re-checked `write_msi_msg()` (IRTE update before register write, multi-MSI `nr` skip) and `msi_free_irq()` IRTE release. No new issue at those sites.
