# Chunk X44-0160 Bug-Class Checklist

Chunk: `X44-0160` | Tree: `r44` | File: `xen/drivers/passthrough/pci.c:1-1485` (45 functions)

## a. Sizes, counts, and indices from a guest
- Checked `get_pseg()` (`:78-81`), `pci_get_ro_map()` (`:135-140`), and `pci_get_pdev()` (`:548-578`): `seg` is `u16` passed to `radix_tree_lookup(&pci_segments, seg)`, which bounds-checks `index > radix_tree_maxindex(height)` (`xen/common/radix-tree.c:211`).
- Checked `pci_segments_iterate()` (`:112-128`): `uint16_t seg` increments via `pseg->nr + 1` and terminates on wraparound to `0` (`while (!rc && seg)`).
- Checked `alloc_pdev()` (`:359-368`, `:394-411`) and `free_pdev()` (`:447-453`): `sec_bus` and `sub_bus` are `unsigned int` loaded from `pci_conf_read8()` (`0..255`), safely indexing `bus2bridge[MAX_BUSES]` (`MAX_BUSES = 256`) and terminating at `256` without `u8` wraparound; phantom-stride probe loop uses 3-bit `sbdf.fn` with power-of-two `stride` doubling up to `8`.
- Checked `pci_get_real_pdev()` (`:529-546`): bitmask logic mutates `sbdf.devfn &= ~stride` and tests `stride != pdev->phantom_stride` (`:541`), dropping valid phantom functions (`fn=4` for `real_fn=0, stride=2`; `fn=5` for `real_fn=1, stride=2`; `fn=2,4,6` for `real_fn=0, stride=1`).
- Checked `pci_size_mem_bar()` (`:618-663`) and `pci_add_device()` (`:750-771`): `vf_rlen[PCI_SRIOV_NUM_BARS]` is checked by `BUILD_BUG_ON`, `PCI_BAR_LAST` is passed at `i == PCI_SRIOV_NUM_BARS - 1`, and `pci_size_mem_bar()` returns `1` or `2`; `size = -size` uses well-defined unsigned 64-bit negation.
- Checked `deassign_device()` (`:922-931`), `setup_one_hwdom_device()` (`:1272-1283`), and `pci_add_device()` (`:822-829`): phantom `devfn` / `func` loops check `PCI_SLOT(devfn) != PCI_SLOT(pdev->devfn)` or `PCI_SLOT(func)` and terminate cleanly even for slot 31 (`0xf8..0xff`).
- Checked `find_upstream_bridge()` (`:1135-1167`): `*bus` is `u8` (`0..255`), matching `bus2bridge[MAX_BUSES]` (`256`), and cycle detection stops at `cnt++ >= MAX_BUSES`.
- Checked `pci_check_disable_device()` (`:1191-1196`): checks `now < pdev->fault.time || now - pdev->fault.time > MILLISECS(10)` before subtracting timestamps; `pdev->fault.count` is `unsigned int` compared against `PT_FAULT_THRESHOLD` (`10`).
- Checked `parse_phantom_dev()` (`:148-181`, `__init`) and `parse_pci_param()` (`:188-231`, `__init`): `nr_phantom_devs >= ARRAY_SIZE(phantom_devs)` checked before indexing `phantom_devs[8]`; note `parse_phantom_dev()` truncates `simple_strtol()` into `u8 phantom.stride` before `switch`, on trusted Xen boot cmdline only.
- Leads produced: `X44-0160-01`.

## b. Guest-controlled array indices without nospec barriers
- Checked `pcidevs_lock_unsafe()` (`:56-59`) and `pcidevs_trylock_unsafe()` (`:71-74`): called exclusively via inline wrappers `pcidevs_lock()` (`xen/include/xen/pci.h:194-198`, calls `block_lock_speculation()`) and `pcidevs_trylock()` (`xen/include/xen/pci.h:202-205`, calls `lock_evaluate_nospec()`).
- Checked `bus2bridge[*bus]` in `find_upstream_bridge()` (`:1148-1156`) and `bus2bridge[sec_bus]` in `alloc_pdev()` (`:365-367`) / `free_pdev()` (`:452`): array size is `256` (`MAX_BUSES`), covering every possible `u8` value (`0..255`), so no bounds check can be speculatively bypassed.
- Checked `ro_map` allocation in `pci_ro_device()` (`:515-523`): sized for `PCI_BDF(-1, -1, -1) + 1` (65536 bits), covering every possible 16-bit BDF.
- Checked `ignore_bars[i]` (`:308`), `phantom_devs[i]` (`:387`), and `vf_rlen[i]` (`:765`): loop indices are hypervisor-internal constants, not guest-controlled.
- Leads produced: none.

## c. Guest memory double fetch and guest copy helpers
- Checked all 45 functions in `xen/drivers/passthrough/pci.c:1-1485`: none call `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay`. Hypercall argument copies occur in callers (`xen/arch/x86/physdev.c`, `xen/drivers/pci/physdev.c`, `xen/drivers/passthrough/pci.c:1758+`) before entering functions in this chunk.
- Leads produced: none.

## d. Locking, lock order, RCU, teardown races, and use-after-free
- Checked `pci_segments` radix tree (`:76-140`): `alloc_pseg()` inserts under `pcidevs_lock()` or at `__init`, nodes are never removed/freed, and `radix_tree_extend()` / `radix_tree_insert()` publish pointers with `rcu_assign_pointer()`, matching `rcu_dereference()` in `radix_tree_lookup_element()`.
- Checked `pci_get_pdev()` (`:548-578`): when `is_hardware_domain(d)` is true (`:560-571`), it walks `pseg->alldevs_list` (protected only by `pcidevs_lock()`) even though callers `physdev_map_pirq()` (`xen/arch/x86/physdev.c:125`) -> `map_domain_pirq()` (`xen/arch/x86/irq.c:2260`) and `vpci_read()`/`vpci_write()` (`xen/drivers/vpci/vpci.c:495,498,619,622`) hold only `d->pci_lock`, racing with `alloc_pdev()`/`free_pdev()` list mutations and `xfree(pdev)`.
- Checked `pci_add_device()` (`:701-717` and `:818-830`): (1) line 714 calls `free_pdev(pseg, pdev)` when `info->is_virtfn` names a missing PF even if `alloc_pdev()` returned an already-existing assigned `pdev` still linked on `pdev->domain->pdev_list` (or a PF with VFs); (2) lines 821-822 dereference `pdev->sbdf` and `pdev->phantom_stride` after `pcidevs_unlock()` at line 818, racing with `pci_remove_device()`.
- Checked `pci_remove_device()` (`:849-890`): holds `pcidevs_lock()`, acquires `write_lock(&pdev->domain->pci_lock)` in documented lock order (`pcidevs_lock` -> `d->pci_lock`) before `vpci_deassign_device()` and `list_del(&pdev->domain_list)`, and blocks PF removal while `vf_list` is non-empty (`:853-873`).
- Checked `deassign_device()` (`:894-959`) and `pci_release_devices()` (`:961-1018`): `pcidevs_lock()` is held throughout; `d->pci_lock` is dropped around `deassign_device()` and re-acquired before re-scanning `d->pdev_list` for `pdev` (`:1000-1007`), avoiding stale-iterator or wrong-list corruption if `reassign_device()` moved `pdev` before `vpci_assign_device()` failed.
- Checked `find_upstream_bridge()` (`:1135-1167`): acquires `pseg->bus2bridge_lock` IRQ-safely (`:1151`), matching `alloc_pdev()` (`:362`) and `free_pdev()` (`:450`), but checks `!pseg->bus2bridge[*bus].map` unlocked at line 1148 while initializing `ret = 1` at line 1138, racing with concurrent `free_pdev()` when invoked from `set_msi_source_id()` without `pcidevs_lock()`.
- Checked `pci_check_disable_device()` (`:1181-1207`): called from tasklet context (`vtd_fault_tasklet`, `amd_iommu_irq_tasklet`), acquires and releases `pcidevs_lock()` at lines 1187/1198, then dereferences `pdev->sbdf` twice at lines 1205-1206 after unlocking, racing with `pci_remove_device()` -> `free_pdev()` -> `xfree(pdev)`.
- Leads produced: `X44-0160-02`, `X44-0160-03`, `X44-0160-04`, `X44-0160-05`, `X44-0160-06`.

## e. Reference counts
- Checked all 45 functions in `xen/drivers/passthrough/pci.c:1-1485`: none acquire or release page references (`get_page`/`put_page`), domain references (`get_domain`/`put_domain`/`rcu_lock_domain_by_id`), or grant map counts. `pdev` lifetime is managed via `pcidevs_lock()` and list membership (`pseg->alldevs_list`, `d->pdev_list`, `pf_pdev->vf_list`), checked under class `d`.
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked `alloc_pseg()` (`:95-109`): frees `pseg` if `radix_tree_insert()` fails.
- Checked `alloc_pdev()` (`:328-346`): frees `pdev` if `pdev_msi_init()` fails, before adding to `pseg->alldevs_list`.
- Checked `pci_size_mem_bar()` (`:632-643`): line 632 writes `~0` to the BAR config register before checking `if ( flags & PCI_BAR_LAST )` at line 635; on the early return at line 642, the original `bar` value is never restored and `*paddr` is not written. All callers (`pci_add_device`, `vpci_init_header`, `rebar_ctrl_write`) are dom0/hwdom-only under Qubes defaults and require malformed hardware advertising a 64-bit BAR in the final BAR slot.
- Checked `pci_add_device()` (`:699-734` and `:781-810`): lines 792-799 and 802-810 cleanly roll back `domain_list`, `vpci`, and `pdev->domain = NULL` when `vpci_assign_device()` or `iommu_add_device()` fails. However, lines 701-717 overwrite `pdev->info` and call `free_pdev()` on an already-existing assigned `pdev` without cleaning up `domain_list`/`vpci`/`msi`/`iommu` (`X44-0160-05`), and line 726 has no `pf_pdev != pdev` check (self-loop on `vf_list` if dom0 supplies `physfn` equal to `pdev`).
- Checked `deassign_device()` (`:922-942`): if `reassign_device()` fails mid-loop on a phantom function (`:929`) or on the main function (`:940`) after earlier phantom functions were moved to `target`, `deassign_device()` does not mark `pdev->broken = true` or roll back the moved phantom functions, and `vpci_deassign_device()` (`:934`) is not undone if line 938 fails. Under Qubes default `CONFIG_IOMMU_QUARANTINE_BASIC=y`, `target` for a domU is `dom_io` (empty quarantine tables), so partially moved phantom functions do not gain access to `hardware_domain`.
- Checked `pci_release_devices()` (`:990-1013`): preserves any `pdev` that failed `deassign_device()` by moving it to `failed_pdevs` only if still present on `d->pdev_list`, then splices `failed_pdevs` back onto `d->pdev_list`.
- Leads produced: `X44-0160-05`.

## g. Hypercall continuations and preemption
- Checked `pci_release_devices()` (`:961-1018`): calls `arch_pci_clean_pirqs(d)` (`:968`), which may return `-ERESTART` when `pt_pirq_softirq_active()` is true (`xen/drivers/passthrough/x86/hvm.c:1035`). On non-zero return, `pci_release_devices()` unlocks `pcidevs_lock()` and propagates `-ERESTART` to `domain_relinquish_resources()` (`xen/arch/x86/domain.c:2483`), which does not advance `PROGRESS` and restarts cleanly via `domain_kill()` continuation. Already-processed DPCI PIRQs have `pirq_dpci->flags = 0`, guaranteeing forward progress. The subsequent `d->pdev_list` loop is bounded by the number of PCI devices dom0 assigned to `d`.
- Checked `_setup_hwdom_pci_devices()` (`:1327-1340`): `__hwdom_init` boot-only; drops `pcidevs_lock()` and calls `process_pending_softirqs()` periodically.
- Checked `pci_segments_iterate()` (`:112-128`), `find_upstream_bridge()` (`:1152-1162`), and `pci_check_extcfg()` (`:1113-1116`): all loops are strictly bounded (`<= 65536` segments in boot/keyhandler paths, `MAX_BUSES = 256` hops, 15 extended-config aliases).
- Leads produced: none.

## h. ASSERT-only checks, BUG/BUG_ON, domain_crash, and panic paths
- Checked `alloc_pdev()` (`:374`): `BUG_ON(!pos);` in `case DEV_TYPE_PCIe_ENDPOINT:` assumes `pci_find_cap_offset(pdev->sbdf, PCI_CAP_ID_EXP)` still succeeds after `pdev_type()` found it at line 351; a hot-unplugged or flaky PCIe device returning `0xffff` between lines 351 and 373 during dom0 `pci_add_device()` would trigger `BUG_ON(!pos)`. All callers of `alloc_pdev()` are `__init` or dom0-only `XSM_PRIV`.
- Checked `pci_get_pdev()` (`:552`): `ASSERT(d || pcidevs_locked());` is stripped in Qubes release builds (`CONFIG_DEBUG` off); all `d == NULL` callers in `r44` were verified to hold `pcidevs_lock()` (except `__init` single-threaded `vtd/quirks.c:421`), while `is_hardware_domain(d)` callers lack `pcidevs_lock()` (`X44-0160-03`).
- Checked `pci_size_mem_bar()` (`:629-631`): debug-only `ASSERT`s on `flags` and `PCI_BASE_ADDRESS_SPACE_MEMORY`; stripped in release builds and dom0/hwdom-only.
- Checked `pci_add_device()` (`:769`) and `deassign_device()` (`:905`): `ASSERT(ret)` (always 1 or 2) and `ASSERT(pcidevs_locked())` (all callers hold `pcidevs_lock()`).
- No `domain_crash()` or `panic()` calls exist in lines `1-1485`.
- Leads produced: `X44-0160-03`.

## i. Uninitialised data copied to a guest
- Checked all 45 functions in `xen/drivers/passthrough/pci.c:1-1485`: none copy structures to guest memory.
- Checked stack output parameters passed within Xen: `find_upstream_bridge()` (`:1135-1167`) leaves caller's `*secbus` uninitialised while returning `1` when the unlocked check at line 1148 races with `free_pdev()` (`X44-0160-04`), and `pci_size_mem_bar()` (`:635-642`) does not initialize `*paddr` when returning `1` with `*psize = 0` on `PCI_BAR_LAST` (checked by `vpci_init_header` via `size == 0`, while `rebar_ctrl_write` passes pre-initialized `&bar->addr`).
- Leads produced: `X44-0160-04`.

## j. 32-bit compat translation, PV/HVM/PVH differences, and other vCPUs
- Qubes `r44` builds with `CONFIG_PV32` disabled (`# CONFIG_PV32 is not set` in `xen/.config`). Compat `PHYSDEVOP` paths are not reachable from 32-bit PV guests, and `hvm_physdev_op()` (`xen/arch/x86/hvm/hypercall.c:72-97`) blocks HVM/PVH guests from calling `PHYSDEVOP_restore_msi*` and `PHYSDEVOP_pci_device_{add,remove}` / `manage_pci_*`.
- PV64 stub domains reach `do_physdev_op()` directly (entering `pci_add_device` up to `:683`, `pci_remove_device` up to `:840`, `PHYSDEVOP_restore_msi*` -> `pcidevs_lock`/`pci_get_pdev(NULL, ...)`, and `PHYSDEVOP_map_pirq`/`unmap_pirq`).
- HVM driver domains (`sys-net`/`sys-usb`) reach `pci_check_disable_device()` -> `pci_get_real_pdev()` indirectly through hardware IOMMU DMA faults (`vtd_fault_tasklet` / `amd_iommu_irq_tasklet`), independent of guest vCPU mode.
- Checked multi-CPU concurrency across vCPUs/tasklets: `pci_check_disable_device()` (`X44-0160-02`), `pci_get_pdev()` (`X44-0160-03`), `find_upstream_bridge()` (`X44-0160-04`), and `pci_add_device()` (`X44-0160-06`) have cross-CPU lock/lifetime races.
- Leads produced: `X44-0160-02`, `X44-0160-03`, `X44-0160-04`, `X44-0160-06`.

## k. XSM checks
- Qubes builds with `# CONFIG_XSM is not set` (dummy policy in `xen/include/xsm/dummy.h`: `XSM_PRIV` requires `is_control_domain(current->domain)`, `XSM_DM_PRIV` permits the target domain's device model / stub domain).
- Checked `pci_add_device()` (`:683`): enforces `xsm_resource_plug_pci(XSM_PRIV, (seg << 16) | (bus << 8) | devfn)` before `pcidevs_lock()` or state mutation.
- Checked `pci_remove_device()` (`:840`): enforces `xsm_resource_unplug_pci(XSM_PRIV, (seg << 16) | (bus << 8) | devfn)` before `pcidevs_lock()` or state mutation (`get_pseg(seg)` at `:836` is a read-only radix lookup whose result is unused on error).
- Checked callers entering this chunk without `XSM_PRIV`: `PHYSDEVOP_restore_msi` and `PHYSDEVOP_restore_msi_ext` (`xen/arch/x86/physdev.c:569-588`, outside this chunk and already tracked as `X44-0011-04`) acquire `pcidevs_lock()` and call `pci_get_pdev(NULL, ...)` before `pci_restore_msi_state()` checks `xsm_resource_setup_pci(XSM_PRIV)`.
- Checked `pci_get_pdev()`, `find_upstream_bridge()`, `pdev_type()`, `pci_check_disable_device()`, `pci_get_real_pdev()`: internal helpers whose authorization belongs to their hypercall/IOMMU callers (`physdev_map_pirq` checks `XSM_DM_PRIV` + `irq_access_permitted`; IOMMU fault handlers are hardware-driven).
- Leads produced: none inside this chunk.

## l. Chunk XSA history (`xsa-history.tsv`)
- `XSA-59` (`1cc37ba8dbd8`, APEI firmware-first HEST parsing, `:1361-1447`): checked `hest_match_pci()`, `hest_match_type()`, `hest_source_is_pcie_aer()`, `aer_hest_parse()`, `pcie_aer_get_firmware_first()`; `apei_hest_parse()` validates entry lengths against `hest_tab->header.length` and `pcie_aer_get_firmware_first()` checks `PCI_CAP_ID_EXP` first.
- `XSA-302` (`319f9a0ba94c`), `XSA-306` (`ba2ab00bbb8c`), `XSA-400` (`14dd241aad8a`, PCI device quarantining): checked `deassign_device()` (`:910-945`) and `pci_release_devices()` (`:961-1018`); Qubes sets `CONFIG_IOMMU_QUARANTINE_BASIC=y` so `iommu_quarantine` defaults to `IOMMU_quarantine_basic`, forcing deassigned devices to `dom_io` with per-device quarantine page tables unless already deassigning from `dom_io`.
- `XSA-360` (`4170218cb965`): checked `pci.c:1-1485` (quarantine/MSI/cleanup paths); no residual gap found in lines `1-1485`.
- `XSA-449` (`cb4ecb3cc17b`, phantom function assignment failure): checked phantom-function code in `alloc_pdev()` (`:376-413`), `pci_get_real_pdev()` (`:529-546`), `deassign_device()` (`:922-942`), and `setup_one_hwdom_device()` (`:1272-1283`). `pci_get_real_pdev()` has a separate phantom-function lookup regression from commit `f5234f3633` (`X44-0160-01`). `deassign_device()` does not mark `pdev->broken` on partial phantom-function reassignment failure (noted under class `f`, mitigated by `dom_io` quarantine under Qubes defaults).
- `XSA-453` (`197ecd838a2a`, inline lock wrappers): checked `pcidevs_lock_unsafe()` (`:56-59`), `pcidevs_trylock_unsafe()` (`:71-74`), and `xen/include/xen/pci.h:194-205`; both wrappers are `static always_inline` with speculation barriers and no direct `_unsafe` callers exist.
- `XSA-467` (`39bc6af3ba48`, IRQ-safe `bus2bridge_lock`): checked `alloc_pdev()` (`:362,369`), `free_pdev()` (`:450,453`), and `find_upstream_bridge()` (`:1135-1167`). All three sites use `spin_lock_irqsave`/`spin_unlock_irqrestore`, but `find_upstream_bridge()` retained an unlocked read at line 1148 paired with `ret = 1` at line 1138, leaving a TOCTOU race against `free_pdev()` (`X44-0160-04`).
- `XSA-492` (`eab54f074f17`, drop `{,de}assign_{,dt}device` XSM hooks): affects `iommu_do_pci_domctl()` outside lines `1-1485`.
- Leads produced: `X44-0160-01`, `X44-0160-04`.
