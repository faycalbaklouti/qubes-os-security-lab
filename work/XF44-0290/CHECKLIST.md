# Bug-Class Checklist — X44-0290 (r44)

Chunk: `X44-0290` (`xen/arch/x86/x86_64/cpu_idle.c:1-111`, `xen/arch/x86/x86_64/cpufreq.c:1-75`, `xen/arch/x86/x86_64/mmconfig_64.c:1-233`, `xen/arch/x86/x86_64/pci.c:1-75`, `xen/arch/x86/x86_64/platform_hypercall.c:1-61`).

## a. Sizes, counts, and indices (overflow, truncation, signedness, off-by-one, upper bounds)

- Checked `cpu_idle.c:35-49` (`xlat_malloc`) and `xen/arch/x86/include/asm/x86_64/uaccess.h:26-38` (`xlat_page_left_size`, `xlat_malloc_array`):
  - `size = (size + 0x3fUL) & ~0x3fUL` at `cpu_idle.c:40` wraps to `0` if `size > SIZE_MAX - 0x3fUL`, bypassing `size > xlat_page_left_size(*xlat_page_current)` at `cpu_idle.c:42`. `xlat_malloc_array` computes `sizeof(_t) * (_c)` without overflow checks.
  - All callers (`cpu_idle.c:73,87`, `cpufreq.c:41,67`) are behind `xsm_platform_op(XSM_PRIV)` (`xen/arch/x86/platform_hypercall.c:254`) and pass either `1` or a `uint32_t` count (`power->count`), where `sizeof(xen_processor_cx_t) * UINT32_MAX < 2^39 << SIZE_MAX`.
- Checked `cpu_idle.c:85-102` (`compat_set_cx_pminfo`): loop counter `int i` compares against `uint32_t count`, but `xlat_malloc_array` bounds `count` by `COMPAT_ARG_XLAT_SIZE / sizeof(xen_processor_cx_t)` (well below `INT_MAX`).
- Checked `mmconfig_64.c:29-56` (`get_virt`, `pci_dev_base`):
  - `get_virt` verifies `cfg->pci_segment == seg && cfg->start_bus_number <= *bus && cfg->end_bus_number >= *bus` (`mmconfig_64.c:36-38`) before subtracting `cfg->start_bus_number`, keeping `*bus` in `0..255`.
  - `pci_dev_base` computes `addr + ((bus << 20) | (devfn << 12))` (`mmconfig_64.c:55`); `bus` and `devfn` are bounded to `0..255` by `pci_mmcfg_read`/`pci_mmcfg_write` (`mmconfig_64.c:64,94`) and `pci_sbdf_t` (`uint8_t`).
- Checked `mmconfig_64.c:58-114` (`pci_mmcfg_read`, `pci_mmcfg_write`):
  - Parameter `int reg` is signed and lines 64 and 94 check `(bus > 255) || (devfn > 255) || (reg > 4095)` without checking `reg < 0` or `reg + len > 4096`.
  - Traced all callers of `pci_mmcfg_read`/`pci_mmcfg_write` (`x86_64/pci.c:20,33,46,56,64,72` and `pv/ro-page-fault.c:334`) and every guest/stubdom/driver-domain reachable caller of `pci_conf_read*`/`pci_conf_write*` (`xen/arch/x86/msi.c`, `xen/drivers/pci/pci.c`, `xen/drivers/vpci/vpci.c`): all pass non-negative, aligned offsets with `reg + len <= 4096` and `len` in `{1, 2, 4}`.
- Checked `mmconfig_64.c:116-134,153-155,182-201,212-233` (`mcfg_ioremap`, `pci_mmcfg_arch_enable`, `pci_mmcfg_decode`, `pci_mmcfg_arch_init`):
  - Verified `mcfg_ioremap` virtual/physical base (`start_bus_number << 20`, `start_bus_number << (20 - PAGE_SHIFT)`), size `(end_bus_number - start_bus_number + 1) << 20`, and `virt + size < virt || virt + size > PCI_MCFG_VIRT_END` overflow/bounds check (`mmconfig_64.c:121-130`).
  - Verified `pci_mmcfg_decode` MFN range (`PFN_DOWN(cfg->address) + PCI_BDF(start_bus, 0, 0)` through `PCI_BDF(end_bus, ~0, ~0)`) yields `*bdf` in `0..0xffff`, matching the 65536-bit `ro_map` tested in `pci_ro_mmcfg_decode:209`.
  - Verified `mmcfg_pci_segment_shift` calculation in `pci_mmcfg_arch_init:228-231` prevents overlap between consecutive MCFG segments.
- Checked `x86_64/pci.c:11-75`: `PCI_CONF_ADDRESS(sbdf, reg)` is only used when `sbdf.seg == 0 && reg <= 255`; `reg & 3`, `reg & 2`, and `0` satisfy `(offset + bytes) <= 4`.
- Leads: none.

## b. Guest-controlled array indices without nospec

- Checked `mmconfig_64.c:34-42` (`get_virt`) and `mmconfig_64.c:186-198` (`pci_mmcfg_decode`): both iterate over `0 .. pci_mmcfg_config_num - 1` (boot-fixed count) comparing values rather than indexing arrays by guest-controlled inputs.
- Checked `mmconfig_64.c:55,75-82,103-110` (`pci_dev_base`, `pci_mmcfg_read`, `pci_mmcfg_write`): `seg`, `bus`, `devfn` on guest-reachable paths come from `pdev->sbdf` resolved by `pci_get_pdev(d, msi->sbdf)` (`xen/arch/x86/irq.c:2260`) or stored `desc->msi_desc->dev->sbdf`; `reg` is a fixed hypervisor offset or capability register offset, not an arbitrary guest index.
- Checked `x86_64/platform_hypercall.c:51` -> `xen/arch/x86/platform_hypercall.c:254`: `xsm_platform_op(XSM_PRIV, op->cmd)` calls `is_control_domain(current->domain)` (`xen/include/xen/sched.h:1164-1170`), which uses `evaluate_nospec(d->is_privileged)` before `switch (op->cmd)`.
- Checked `xen/arch/x86/pv/ro-page-fault.c:439` (caller of `pci_ro_mmcfg_decode` and `pci_mmcfg_write`): `is_hardware_domain(currd)` uses `evaluate_nospec(d == hardware_domain)` (`xen/include/xen/sched.h:1160`).
- Leads: none.

## c. Guest memory copies, double fetches, and unchecked handles

- Checked `x86_64/platform_hypercall.c:10-51` -> `xen/arch/x86/platform_hypercall.c:248-256` (`compat_platform_op`):
  - Copies `struct compat_platform_op` once from guest linear memory into stack variable `curop` via `copy_from_guest(op, u_xenpf_op, 1)` (`platform_hypercall.c:248`). No second fetch before `op->interface_version` and `xsm_platform_op(XSM_PRIV, op->cmd)`.
  - Verified `copy_from_user_hvm` (`xen/arch/x86/hvm/hvm.c:3482-3494`): when `curr->hcall_compat` is true (`hvm/hypercall.c:174`), `u_xenpf_op` comes from 32-bit zero-extended `regs->ebx` or `compat_multicall_entry.args[0]` (`0..0xffffffff`), whereas `COMPAT_ARG_XLAT_VIRT_BASE` lies in `PERDOMAIN_ALT_VIRT_START` (`PML4_ADDR(4) = 0x20000000000`, `xen/arch/x86/include/asm/config.h:162`), so `is_compat_arg_xlat_range(from, len)` cannot match a 32-bit guest handle.
- Checked `cpu_idle.c:51-111` (`copy_from_compat_state`, `compat_set_cx_pminfo`) and `cpufreq.c:33-75` (`compat_set_px_pminfo`, `compat_set_cppc_pminfo`):
  - `compat_handle_okay` checked before `guest_from_compat_handle` at `cpu_idle.c:55,92` and `cpufreq.c:47`.
  - `compat_set_cx_pminfo:98-100` uses checked `copy_from_guest_offset` into local `state` then translates into per-vCPU xlat buffer `xen_states[i]`. No `__copy_*` calls on unchecked handles. All behind `xsm_platform_op(XSM_PRIV)`.
- Checked `mmconfig_64.c` and `x86_64/pci.c`: neither performs guest memory copies.
- Leads: none.

## d. Locking, RCU, races with vCPU/domain teardown, and UAF

- Checked `mmconfig_64.c:26-46,58-114,136-180,212-233`:
  - `pci_mmcfg_virt` is allocated once in `__init pci_mmcfg_arch_init` (`mmconfig_64.c:219`) and never freed or reallocated.
  - `pci_mmcfg_read`/`pci_mmcfg_write` operate locklessly over mapped MMCONFIG space.
  - `pci_mmcfg_arch_enable`/`pci_mmcfg_arch_disable` update `pci_mmcfg_virt[idx].virt` and Xen mappings without synchronization against concurrent readers, but both are called only at boot or from dom0 `PHYSDEVOP_pci_mmcfg_reserved` (`xen/arch/x86/physdev.c:530`, `XSM_PRIV`).
- Checked `x86_64/pci.c:14-75`: CF8/CFC fallback calls `pci_conf_read`/`pci_conf_write` (`xen/arch/x86/pci.c:17,49`), which acquire `spin_lock_irqsave(&pci_config_lock, flags)`. Guest-reachable callers in `xen/arch/x86/msi.c` hold `d->pci_lock`/`pcidevs_lock`/`desc->lock` around device state.
- Checked `x86_64/platform_hypercall.c` (`compat_platform_op`): `xenpf_lock` (`platform_hypercall.c:263`) is acquired only after `xsm_platform_op(XSM_PRIV, op->cmd)`.
- Checked `cpu_idle.c` and `cpufreq.c`: operate exclusively on the current vCPU's private `COMPAT_ARG_XLAT_VIRT_BASE` page.
- Leads: none.

## e. Reference counts

- Checked all 5 files (`cpu_idle.c`, `cpufreq.c`, `mmconfig_64.c`, `pci.c`, `platform_hypercall.c`): none acquires, transfers, or releases page, domain, RCU, or grant reference counts.
- Leads: none.

## f. Error paths leaving state half-updated

- Checked `cpu_idle.c:65-111` and `cpufreq.c:33-75`: `xlat_page_current` is a local stack variable and the per-vCPU xlat buffer is transient scratch space reset on entry; error returns leave no persistent state modified.
- Checked `mmconfig_64.c:64-71` (`pci_mmcfg_read`): sets `*value = -1` on every `-EINVAL` return.
- Checked `mmconfig_64.c:136-180` (`pci_mmcfg_arch_enable`, `pci_mmcfg_arch_disable`): if `rangeset_add_range(mmio_ro_ranges, ...)` fails at line 155, MCFG remains enabled with an error logged; `pci_mmcfg_arch_disable` clears `virt` and unmaps pages without removing `mmio_ro_ranges` entries. Both are boot/dom0-only (`XSM_PRIV`).
- Checked `mmconfig_64.c:219-224` (`pci_mmcfg_arch_init`): resets `pci_mmcfg_config_num = 0` when `xzalloc_array` returns NULL.
- Checked `x86_64/pci.c:53-75` (`pci_conf_write8/16/32`): return value of `pci_mmcfg_write` is ignored (matching PCI config write semantics when no aperture exists).
- Leads: none.

## g. Hypercall continuations and preemption

- Checked `x86_64/platform_hypercall.c:51` -> `xen/arch/x86/platform_hypercall.c:263-266`: `hypercall_create_continuation(__HYPERVISOR_platform_op, "h", u_xenpf_op)` is only reachable after `xsm_platform_op(XSM_PRIV, op->cmd)` at line 254.
- Checked loops in `cpu_idle.c:96` (`compat_set_cx_pminfo`, bounded by `COMPAT_ARG_XLAT_SIZE / sizeof(xen_processor_cx_t)` and behind `XSM_PRIV`), `mmconfig_64.c:34` (`get_virt`), `mmconfig_64.c:186` (`pci_mmcfg_decode`), and `mmconfig_64.c:226-229` (`pci_mmcfg_arch_init`): all bounded by boot-fixed `pci_mmcfg_config_num` (and 8-bit `end_bus_number`).
- Leads: none.

## h. ASSERT(), BUG(), BUG_ON(), domain_crash(), and panic()

- Checked all 5 files: no `ASSERT`, `BUG`, `BUG_ON`, `domain_crash`, or `panic` calls appear in the chunk itself.
- Checked callees from `x86_64/pci.c:24,37,50,58,66,74` into `xen/arch/x86/pci.c:22,41,53` (`BUG_ON((offset + bytes) > 4)` and `default: BUG()`):
  - `pci_conf_read8`/`pci_conf_write8` pass `offset = reg & 3`, `bytes = 1` (`max 4 <= 4`).
  - `pci_conf_read16`/`pci_conf_write16` pass `offset = reg & 2`, `bytes = 2` (`max 4 <= 4`).
  - `pci_conf_read32`/`pci_conf_write32` pass `offset = 0`, `bytes = 4` (`4 <= 4`).
  - None of these can trigger `BUG_ON` or `default: BUG()`.
- Leads: none.

## i. Uninitialized data copied to a guest

- Checked `x86_64/platform_hypercall.c` (`compat_platform_op` entry): no data is copied back to the guest before `xsm_platform_op(XSM_PRIV, op->cmd)`.
- Checked `cpu_idle.c` and `cpufreq.c`: one-way translation from guest input into hypervisor xlat buffer; nothing copied out to a guest.
- Checked `mmconfig_64.c:58-86` (`pci_mmcfg_read`): `*value` is initialized to `-1` on error and written for `len` in `{1, 2, 4}`. `switch (len)` lacks a `default:` branch, which would leave `*value` untouched for invalid `len`, but every caller (`x86_64/pci.c:20,33,46`) passes constant `1`, `2`, or `4`.
- Leads: none.

## j. 32-bit compat translation; PV vs HVM vs PVH; other vCPUs

- Checked `x86_64/platform_hypercall.c:10-51`:
  - `COMPAT`, `xen_platform_op` -> `compat_platform_op`, `do_platform_op(x)` -> `compat_platform_op(_##x)`, `typedef int ret_t`, and five `CHECK_pf_*` layout assertions (`pcpuinfo`, `pcpu_version`, `ucode_revision`, `enter_acpi_sleep`, `resource_entry`).
  - Dispatched via `call_handlers_hvm32` (`xen/include/hypercall-defs.c:239`, `xen/arch/x86/hvm/hypercall.c:174-176`) for HVM/PVH guests in 32-bit/16-bit/real mode (`CONFIG_PV32` is off in Qubes `xen/.config`). Argument `u_xenpf_op` is zero-extended from 32-bit `regs->ebx` (or `compat_multicall_entry.args[0]`).
  - Rejected at `xsm_platform_op(XSM_PRIV, op->cmd)` before any compat sub-op translation or cross-vCPU work runs.
- Checked `cpu_idle.c:30` (`CHECK_processor_csd`) and `cpufreq.c:29` (`CHECK_processor_px`): compile-time parity checks for pass-through compat handles; both files are behind `xsm_platform_op(XSM_PRIV)`.
- Checked `mmconfig_64.c` and `x86_64/pci.c`: architecture-wide x86_64 PCI accessors shared across PV/HVM/PVH paths without mode-dependent translation; `pv_ro_page_fault` caller of `pci_ro_mmcfg_decode`/`pci_mmcfg_write` is gated by `is_hardware_domain(currd)` (`pv/ro-page-fault.c:439`).
- Leads: none.

## k. XSM checks (stub domain and driver domain reachability)

- Checked `x86_64/platform_hypercall.c` (`compat_platform_op`) -> `xen/arch/x86/platform_hypercall.c:254`: `xsm_platform_op(XSM_PRIV, op->cmd)` checks `is_control_domain(current->domain)` (`xen/include/xsm/dummy.h:97-100,606-610`). Blocks HVM/PVH qubes, PV64 stub domains, and driver domains under Qubes defaults (`CONFIG_XSM` unset).
- Checked `mmconfig_64.c` (`mcfg_ioremap`, `pci_mmcfg_arch_enable`, `pci_mmcfg_arch_disable`) -> `xen/arch/x86/physdev.c:530`: `xsm_resource_setup_misc(XSM_PRIV)` restricts `PHYSDEVOP_pci_mmcfg_reserved` to dom0.
- Checked `mmconfig_64.c` (`get_virt`, `pci_dev_base`, `pci_mmcfg_read`, `pci_mmcfg_write`) and `x86_64/pci.c` (`pci_conf_read8/16/32`, `pci_conf_write16/32`):
  - Stub domains pass `xsm_map_domain_pirq(XSM_DM_PRIV, d)` / `xsm_unmap_domain_pirq(XSM_DM_PRIV, d)` (`xen/arch/x86/physdev.c:112,145`), and `map_domain_pirq` enforces `irq_access_permitted(current->domain, irq)` (`irq.c:2196`) and `pci_get_pdev(d, msi->sbdf)` (`irq.c:2260`), scoping PCI config access to devices assigned to `d`.
  - HVM driver domains (`sys-net`, `sys-usb`) reach `msi_set_mask_bit` via `msixtbl_write` (`hvm/vmsi.c:481`) and `pirq_guest_eoi` strictly on their own mapped MSI/MSI-X descriptors.
  - `XEN_X86_EMU_VPCI` is cleared for domUs in `tools/libs/light/libxl_x86.c:11`, and `vpci_read_hw`/`vpci_write_hw`/`vpci_hw_write8` are gated by `is_hardware_domain` / `is_hwdom`.
- Leads: none.

## l. XSA history

- `xsa-history.tsv` lists no direct XSAs for any of the 5 files in `X44-0290`.
- Checked adjacent files with XSA history:
  - `xen/arch/x86/platform_hypercall.c`: XSA-499 (`4ef45cbe3142`, moving resource-plug/unplug XSM checks into `flask_platform_op`). Already present in r44 (`xen/arch/x86/platform_hypercall.c:254` runs `xsm_platform_op(XSM_PRIV, op->cmd)` unconditionally before `switch (op->cmd)`).
  - `xen/arch/x86/acpi/cpu_idle.c`: XSA-471. `x86_64/cpu_idle.c` is only a compat wrapper gated by `xsm_platform_op(XSM_PRIV)`.
  - `xen/drivers/passthrough/pci.c` and `xen/drivers/pci/pci.c`: XSA-59/302/306/360/400/449/453/467/492. Verified `x86_64/pci.c` and `mmconfig_64.c` perform no device ownership decisions themselves and receive only assigned `pdev->sbdf` and fixed capability/MSI offsets from guest-reachable callers.
- Leads: none.
