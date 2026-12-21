# Findings - X44-0309

No guest-reachable security vulnerabilities were found in chunk `X44-0309` (`xen/drivers/pci/physdev.c:1-141`, tree `r44`). Although `pci_physdev_op()` is reclassified from `D0` to `G` because PV64 stub domains reach it before XSM checks (see `CLASS.md`), the pre-XSM code performs only checked fixed-size guest copies, flag masking, a bounded `pxm_to_node()` scan (at most `MAX_NUMNODES` = 64 entries), and an RCU-safe `get_pseg()` lookup before every operation fails with `-EPERM` at its `XSM_PRIV` check.

One dom0-only memory-safety defect in `PHYSDEVOP_pci_device_reset` is recorded below as a `code-note` lead (not a security issue under the Qubes OS threat model).

## LEAD X44-0309-01 | xen/drivers/pci/physdev.c:105 | code-note: pci_physdev_op(PHYSDEVOP_pci_device_reset) dereferences pdev->domain->pci_lock without checking pdev->domain != NULL

Classification: `code-note` (not security; dom0-only via `PHYSDEVOP_pci_device_reset`).

### Path

1. Dom0 invokes `__HYPERVISOR_physdev_op(PHYSDEVOP_pci_device_reset, arg)` (PV64 dom0 enters `do_physdev_op()` at `xen/arch/x86/physdev.c:191`; PVH dom0 passes `is_hardware_domain(currd)` in `hvm_physdev_op()` at `xen/arch/x86/hvm/hypercall.c:89-91` and enters `do_physdev_op()`).
2. `do_physdev_op()` dispatches `default:` at `xen/arch/x86/physdev.c:655` to `pci_physdev_op(cmd, arg)` (`xen/drivers/pci/physdev.c:11`).
3. Inside `case PHYSDEVOP_pci_device_reset:` (`xen/drivers/pci/physdev.c:71-123`), dom0 passes `copy_from_guest(&dev_reset, arg, 1)` (`:81`), `dev_reset.flags & ~PCI_DEVICE_RESET_MASK` (`:85`), and `xsm_resource_setup_pci(XSM_PRIV, sbdf.sbdf)` (`:92`, allowing `is_control_domain(current->domain)` in `xen/include/xsm/dummy.h:93-95,407-412`).
4. Line 96 acquires `pcidevs_lock()`, and line 97 calls `pdev = pci_get_pdev(NULL, sbdf)` (`xen/drivers/passthrough/pci.c:548-578`).
5. Because `d == NULL`, `pci_get_pdev(NULL, sbdf)` walks `pseg->alldevs_list` (`pci.c:567-570`) and returns any matching `struct pci_dev` regardless of whether `pdev->domain` is `NULL`.
6. Line 98 checks only `if ( !pdev )`, omitting a check for `!pdev->domain`, and line 105 executes `write_lock(&pdev->domain->pci_lock)`, dereferencing `NULL + offsetof(struct domain, pci_lock)` inside Xen ring 0.

### Defect in code

```c
// xen/drivers/pci/physdev.c:96-106
        pcidevs_lock();
        pdev = pci_get_pdev(NULL, sbdf);
        if ( !pdev )
        {
            pcidevs_unlock();
            ret = -ENODEV;
            break;
        }

        write_lock(&pdev->domain->pci_lock);
        pcidevs_unlock();
```

A `struct pci_dev` can legitimately remain on `pseg->alldevs_list` with `pdev->domain == NULL`:

- In `pci_add_device()` (`xen/drivers/passthrough/pci.c:693,781-810`), `alloc_pdev()` links the newly allocated `pdev` into `pseg->alldevs_list` with `pdev->domain = NULL` (`pci.c:335,346`). If `vpci_assign_device(pdev)` fails (`pci.c:790-799`, e.g., CardBus bridge header type `PCI_HEADER_TYPE_CARDBUS` returning `-EOPNOTSUPP` at `xen/drivers/vpci/header.c:769-770`, or `-ENOMEM`) or `iommu_add_device(pdev)` fails (`pci.c:801-810`, e.g., `intel_iommu_add_device()` failing on missing DRHD / allocation error, or `amd_iommu_add_device()` returning `-ENODEV`, `-EPERM`, `-ENOMEM`, or `-ENOSPC` at `xen/drivers/passthrough/amd/pci_amd_iommu.c:595,602,618,644`), `pci_add_device()` resets `pdev->domain = NULL` and jumps to `out:` without calling `free_pdev(pseg, pdev)`.
- In `pci_ro_device()` (`xen/drivers/passthrough/pci.c:509-515`), if `alloc_xenheap_pages()` fails after `alloc_pdev()`, `pdev` remains on `pseg->alldevs_list` with `pdev->domain == NULL`.
- At boot (`xen/drivers/passthrough/x86/iommu.c:101,132` and `xen/drivers/passthrough/iommu.c:271,562-571`), if `scan_pci_devices()` populates `alldevs_list` with `pdev->domain = NULL` and `iommu_init_ops->setup()` then fails (without `iommu=force`), `iommu_enabled` becomes `false` and `iommu_hwdom_init()` returns early at `iommu.c:271` before `setup_hwdom_pci_devices()`, leaving all boot-scanned `pdev` entries with `pdev->domain == NULL`.

All sibling consumers of `pdev->domain` in `xen/drivers/passthrough/pci.c` explicitly handle `pdev->domain == NULL` (`pci_remove_device()` at `pci.c:875` checks `if ( pdev->domain )` before `write_lock(&pdev->domain->pci_lock)`, and `iommu_add_device()`, `iommu_enable_device()`, and `iommu_remove_device()` check `if ( !pdev->domain )` at `pci.c:1494,1523,1541`). Adding `|| !pdev->domain` to the guard at `xen/drivers/pci/physdev.c:98` prevents the NULL dereference.

### Preconditions and Qubes OS defaults

- Caller privilege: dom0 only (`XSM_PRIV` at `xen/drivers/pci/physdev.c:92`; under Qubes defaults `# CONFIG_XSM is not set`, `is_control_domain(current->domain)` permits only dom0). An untrusted HVM/PVH qube, PV64 stub domain, or driver domain cannot reach line 96.
- Optional features and Qubes defaults:
  - `CONFIG_HAS_PCI=y`, `CONFIG_HAS_VPCI=y` (both enabled in Qubes `xen/.config`).
  - `is_pci_passthrough_enabled()` and `arch_pci_device_physdevop()` are always `true` on x86 (`xen/arch/x86/include/asm/pci.h:55-68`).
  - `PHYSDEVOP_pci_device_reset` is triggered by dom0 (intended primarily for PVH dom0 with vPCI; Qubes 4.4 defaults to PV dom0, where `has_vpci(hardware_domain)` is false, though the NULL dereference at line 105 occurs before `vpci_reset_device()` checks `has_vpci()`).
  - Requires a `struct pci_dev` on `pseg->alldevs_list` with `pdev->domain == NULL` (from a failed `pci_add_device()`, failed `pci_ro_device()`, or failed IOMMU setup after `scan_pci_devices()`), followed by a dom0 `PHYSDEVOP_pci_device_reset` call targeting that SBDF.

### Duplicate search and cross-tree comparison

- **Newest upstream Xen (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`):** **Unfixed.** `git log -L 96,122:xen/drivers/pci/physdev.c` shows only the introducing commit `9a2d7b5bb6` (2024-09-09, `xen/pci: Add hypercall to support reset of pcidev`) and `2b434157fb` (2026-09-01, MISRA 2.1 `BUILD_ERROR` on the unreachable `default:` at line 117). Lines 97-105 are unchanged in upstream HEAD.
- **`xsa-history.tsv`:** No XSAs touch `xen/drivers/pci/physdev.c`.
- **Tracker grep (`/srv/qubes-lab/tracker`):** No advisory, proof, or lead filed for this defect. One passing variant remark in `work/XF44-0160/FINDINGS.md:147` noted `drivers/pci/physdev.c:105-106 ... (note: assumes pdev->domain != NULL, outside this chunk)`.
- **`r43` comparison (`/srv/lanes/xenwave/trees/r43/xen/drivers/pci/physdev.c`):** **Not present in `r43`** (Xen 4.19.6); `PHYSDEVOP_pci_device_reset` was introduced after 4.19 in commit `9a2d7b5bb6` (present in `r44`, Xen 4.22.0).

### Variants checked

- Ran `xenidx.py similar r44:xen/drivers/pci/physdev.c:pci_physdev_op -k 15` and `xenidx.py query --tree r44 "pci_get_pdev dereference pdev->domain pci_lock without checking pdev->domain NULL" -k 15`, plus grepped all `pci_get_pdev(NULL, ...)` call sites across `r44/xen/`:
  - `xen/drivers/passthrough/pci.c:875` (`pci_remove_device`): checks `if ( pdev->domain )` before `write_lock(&pdev->domain->pci_lock)`.
  - `xen/drivers/passthrough/pci.c:1576-1586` (`device_assigned`): compares `pdev->domain != hardware_domain && pdev->domain != dom_io` without dereferencing.
  - `xen/drivers/passthrough/pci.c:1607-1609` (`assign_device`): preceded by `device_assigned()` guaranteeing `pdev->domain` is `hardware_domain` or `dom_io`.
  - `xen/drivers/passthrough/pci.c:1303-1310` (`_setup_hwdom_pci_devices`): explicitly checks `if ( !pdev->domain )`.
  - `xen/arch/x86/physdev.c:570,586` (`PHYSDEVOP_restore_msi*` -> `pci_restore_msi_state()`): does not dereference `pdev->domain->pci_lock`.
  - `xen/common/sysctl.c:443-449`, `xen/arch/x86/pci.c:96-98`, `xen/arch/x86/msi.c:1165-1168`, `xen/drivers/char/ns16550.c:504-505`, `xen/drivers/video/vga.c:113-116`, `xen/drivers/passthrough/amd/iommu_map.c:716-719`, `xen/drivers/passthrough/amd/iommu_init.c:746,1282`: none dereferences `pdev->domain->pci_lock`.
  - `xen/drivers/pci/physdev.c:105` is the only `pci_get_pdev(NULL, ...)` caller that directly dereferences `pdev->domain->pci_lock` without checking `pdev->domain != NULL`.

### Ratings

- `defect: medium` — Clear ring-0 NULL pointer dereference crashing the Xen hypervisor (`write_lock(&pdev->domain->pci_lock)` when `pdev->domain == NULL`), downgraded from high because only trusted dom0 can invoke the post-XSM path (`code-note`, not a guest-to-Xen security boundary break).
- `trigger under Qubes defaults: low` — Requires dom0 to issue `PHYSDEVOP_pci_device_reset` for a device left on `alldevs_list` with `pdev->domain == NULL` after a failed `pci_add_device()` or failed IOMMU initialization; Qubes 4.4 defaults to PV dom0 (no vPCI) and dom0 is trusted.

---

## Bug-Class Checklist (items a-l of XEN-FINDER.template.md, METHOD step 4)

Because `pci_physdev_op()` (`xen/drivers/pci/physdev.c:11-131`) is reclassified to `G` (PV64 stub-domain reachability before XSM checks), every checklist item a-l was verified across lines 1-141:

- **a. Sizes, counts, and indices from a guest:**
  - `copy_from_guest(&add, arg, 1)` (`:26`), `copy_from_guest(&dev, arg, 1)` (`:64`), and `copy_from_guest(&dev_reset, arg, 1)` (`:81`) copy constant count `1` of fixed-size structs.
  - `copy_from_guest_offset(&pxm, arg, optarr_off, 1)` (`:42-46`) uses compile-time constant `optarr_off = offsetof(struct physdev_pci_device_add, optarr) / sizeof(add.optarr[0]) = 12 / 4 = 3` (`XEN_FLEX_ARRAY_DIM` is empty under C99+, `xen/include/public/xen.h:44-45`, so `sizeof(struct physdev_pci_device_add) == 12`). Because `sizeof(pxm) == 4`, the read address is `(unsigned long)arg.p + 12` for 4 bytes. Even if a PV64 guest passes `arg.p = 0xfffffffffffffff4UL` (which passes `__addr_ok()` at `xen/arch/x86/include/asm/x86_64/uaccess.h:47-49`), `(unsigned long)arg.p + 12` wraps to `0x0`, which `copy_from_guest_pv()` still validates via `access_ok(0, 4)` and reads only guest virtual address `0x0`, never hypervisor memory.
  - `dev_reset.flags` is masked with `~PCI_DEVICE_RESET_MASK` (`:85`), rejecting undefined bits with `-EINVAL`. `pxm_to_node(pxm)` (`xen/arch/x86/srat.c:40-52`) compares unsigned `pxm < ARRAY_SIZE(pxm2node)` (`MAX_NUMNODES` = 64, `xen/arch/Kconfig:26-30`) and loops over at most 64 entries.
- **b. Speculative array indexing (`array_index_nospec` / `evaluate_nospec`):**
  - `xen/drivers/pci/physdev.c` contains no array indexing.
  - Pre-XSM `PHYSDEVOP_pci_device_add` passes guest-controlled `uint32_t pxm` into `pxm_to_node(pxm)` (`xen/arch/x86/srat.c:44`), which indexes `pxm2node[pxm]` under `if (pxm < ARRAY_SIZE(pxm2node))` without `array_index_nospec()`. However, `srat.c` is outside this chunk, the returned `node` is never used as a memory index (it is passed to `pci_add_device()`, which immediately returns `-EPERM` at `pci.c:683`), and the speculative load `pxm2node[pxm].pxm` is only compared for equality with `pxm` itself rather than feeding a secret-dependent cache load.
  - Pre-XSM `PHYSDEVOP_pci_device_remove` calls `get_pseg(seg)` (`pci.c:836` -> `radix_tree_lookup()`), where every radix-tree level index is bitwise-masked with `RADIX_TREE_MAP_MASK`.
- **c. Guest memory double-fetch / unchecked handles:**
  - All guest copies use checked `copy_from_guest` / `copy_from_guest_offset` (no `__copy_*`).
  - Under C99+, `sizeof(struct physdev_pci_device_add)` is 12 bytes (excluding `optarr[]`), so line 26 and line 46 read disjoint fields (`[0..11]` and `[12..15]`). Even if compiled with `XEN_FLEX_ARRAY_DIM == 1`, `add.optarr[0]` is never read from `add`, so there is no double-fetch TOCTOU.
- **d. Locking, races, teardown, UAF, and NULL dereference:**
  - **Defect found (`X44-0309-01`, `code-note`):** Missing `!pdev->domain` check at `xen/drivers/pci/physdev.c:98` before `write_lock(&pdev->domain->pci_lock)` at line 105.
  - Checked lock ordering and lifetime when `pdev->domain != NULL` (`:96-120`): acquires `pcidevs_lock()`, then `write_lock(&pdev->domain->pci_lock)`, then releases `pcidevs_unlock()`. Every code path that frees `pdev` (`pci_remove_device()` at `pci.c:877`), reassigns `pdev->domain` (`assign_device()` at `pci.c:1616`, `deassign_device()` at `pci.c:933`, `vtd/iommu.c:2806`, `amd/pci_amd_iommu.c:488`), or tears down the owning domain (`pci_release_devices()` at `pci.c:975` -> `deassign_device()` at `:933`) acquires `write_lock(&pdev->domain->pci_lock)` first, so neither `pdev` nor `pdev->domain` can be freed or reassigned while `PHYSDEVOP_pci_device_reset` holds `pdev->domain->pci_lock`. Checked `vpci_reset_device()` (`vpci.h:241-245` -> `vpci_deassign_device()`, `vpci_assign_device()`, `vpci_init_header()`, `vpci_init_capabilities()`, `init_msi`, `init_msix`, `init_rebar`): none drops `pdev->domain->pci_lock` at runtime (`apply_map()` is `__init` and only called when `system_state < SYS_STATE_active`, `header.c:503-513`). `dom_xen` and `dom_io` both initialize `pci_lock` via `domain_create()` (`xen/common/domain.c:965,1135,1167`).
  - Checked pre-XSM `get_pseg(seg)` in `pci_remove_device()` (`pci.c:836`): `radix_tree_lookup()` uses `rcu_dereference()` and `pci_segments` entries are never deleted; result is discarded when `xsm_resource_unplug_pci()` returns `-EPERM` (`pci.c:840`).
- **e. Reference counts:**
  - `pci_physdev_op()` acquires no page, domain, or grant references. Owning domain lifetime during `PHYSDEVOP_pci_device_reset` is serialized by `pdev->domain->pci_lock` against `domain_relinquish_resources()` -> `pci_release_devices()`.
- **f. Error paths leaving state half-updated:**
  - All early error paths (`-EOPNOTSUPP`, `-EFAULT`, `-EINVAL`, `-EPERM`, `-ENODEV`) exit cleanly with no locks held and no partial state written. Inside `vpci_reset_device()`, if `vpci_assign_device()` fails after `vpci_deassign_device()`, `vpci_assign_device()` cleans up via `vpci_deassign_device()` (`xen/drivers/vpci/vpci.c:165-166`) leaving `pdev->vpci == NULL`, and `write_unlock(&pdev->domain->pci_lock)` always runs at line 120.
- **g. Hypercall continuations and preemption:**
  - No loops and no `hypercall_create_continuation()` calls in `xen/drivers/pci/physdev.c`. Pre-XSM `pxm_to_node()` loops over at most `MAX_NUMNODES` (64) entries.
- **h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`:**
  - None in `xen/drivers/pci/physdev.c`. Downstream `ASSERT(rw_is_write_locked(&pdev->domain->pci_lock))` (`vpci.c:94,131`) and `ASSERT(!pdev->vpci)` (`vpci.c:137`) are satisfied on the non-NULL `pdev->domain` path.
- **i. Uninitialized data copied to a guest:**
  - `pci_physdev_op()` never calls `copy_to_guest()` or `__copy_to_guest()`. (Internal minor note: when `!(add.flags & XEN_PCI_DEV_VIRTFN)`, `pdev_info.physfn` is left uninitialized on the stack and copied into `pdev->info` at `pci.c:701`, but `pdev->info.physfn` is only ever read inside `if ( pdev->info.is_virtfn )` and never exposed to any guest.)
- **j. 32-bit compat translation; PV/HVM/PVH differences:**
  - PV64 vs HVM/PVH asymmetry is the reason for the `D0 -> G` class change (`hvm_physdev_op()` blocks non-hardware HVM/PVH domains before `do_physdev_op()`, whereas PV64 stub domains call `do_physdev_op()` directly).
  - `CONFIG_PV32` is off in Qubes `xen/.config`. `compat_physdev_op()` (`xen/arch/x86/x86_64/physdev.c:88`) calls the single native `pci_physdev_op()`. All three argument structs (`physdev_pci_device_add`, `physdev_pci_device`, `pci_device_reset`) use explicit fixed-width fields with identical 32-bit and 64-bit layouts (`CHECK_physdev_pci_device_add` and `CHECK_physdev_pci_device` exist at `x86_64/physdev.c:71-77`; `struct pci_device_reset` lacks a `CHECK_` macro there, though its layout is `{ uint16_t, uint8_t, uint8_t, uint32_t }`, 8 bytes, 4-byte aligned on both 32-bit and 64-bit).
- **k. XSM:**
  - All three operations enforce `XSM_PRIV` (`xsm_resource_plug_pci` at `pci.c:683`, `xsm_resource_unplug_pci` at `pci.c:840`, `xsm_resource_setup_pci` at `physdev.c:92`), restricting privileged execution to dom0 (`is_control_domain(current->domain)` under dummy XSM). Stub domains and driver domains cannot pass any of the three checks.
- **l. Chunk XSA history:**
  - `xsa-history.tsv` lists no XSAs for `xen/drivers/pci/physdev.c`.
