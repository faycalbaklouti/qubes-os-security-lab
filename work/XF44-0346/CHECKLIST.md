# Bug-Class Checklist — X44-0346

Chunk `X44-0346` (`r44`, 877 lines, 21 functions across `xen/arch/x86/x86_64/{acpi_mmcfg.c,mmconf-fam10h.c,mmconfig-shared.c,mmconfig.h}`).
Five functions in `mmconfig.h` moved from `BOOT` to `G` (`mmio_config_readb/w/l`, `mmio_config_writew/l`), and three functions moved from `BOOT` to `D0` (`mmio_config_writeb`, `pci_mmcfg_reserved`, `fam10h_check_enable_mmcfg`).

- **a. Sizes, counts, and indices (overflow, truncation, signedness, off-by-one, upper bound):**
  - `mmconfig.h:33-67` (`mmio_config_*`): no array indices or length arithmetic; callers in `mmconfig_64.c:64,94` check `bus <= 255`, `devfn <= 255`, `reg <= 4095`. All G-class callers (`drivers/pci/pci.c`, `arch/x86/msi.c`) pass unsigned, naturally aligned offsets (`pos & ~3`, `PCI_EXT_CAP_NEXT` masked `& 0xffcU`, `<= 4092`), so none spill across the 4096-byte device boundary even prior to upstream commit `6acdfad3da`.
  - `mmconfig-shared.c:451-483` (`pci_mmcfg_reserved`): compares `unsigned int i < pci_mmcfg_config_num` (`int`); all post-boot paths leave `pci_mmcfg_config_num >= 0` (`acpi_parse_mcfg` resets to 0 on allocation failure).
  - `mmconf-fam10h.c:82-104` (`get_fam10h_pci_mmconf_base`): `range[8]` insertion sort bounded by `i < 8`, `hi_mmio_num <= 8`; 64-bit `val` avoids 32-bit shift truncation.
  - `acpi_mmcfg.c:82-86` (`acpi_parse_mcfg`): `unsigned long i = header->length - sizeof(struct acpi_table_mcfg)` underflows if a malformed firmware MCFG table has `header->length < 44` (firmware trusted, boot-only; `xmalloc_array` rejects any wrapped negative count as `NULL`, preventing OOB heap writes).
  - `mmconfig-shared.c:388` (`pci_mmcfg_reject_broken`): `size = cfg->end_bus_number + 1 - cfg->start_bus_number; size <<= 20;` wraps if firmware MCFG has `end_bus_number < start_bus_number` (firmware trusted, boot-only).

- **b. Speculative array indices (`array_index_nospec` / `evaluate_nospec`):**
  - `mmconfig.h:33-67`: no array indexing.
  - `mmconfig-shared.c:460-465` (`pci_mmcfg_reserved`): scans `pci_mmcfg_config[i]` by value match rather than indexing by caller input, and is dom0-only (`XSM_PRIV`).
  - Remaining functions are boot-only on firmware/hardware state with no guest input.

- **c. Guest memory double fetch / `copy_from_guest` / `guest_handle_okay`:**
  - None of the 21 functions access guest memory directly. `do_physdev_op(PHYSDEVOP_pci_mmcfg_reserved)` (`xen/arch/x86/physdev.c:534`) performs one `copy_from_guest` into a stack local after `xsm_resource_setup_misc(XSM_PRIV)`. `mmconfig.h` operates only on Xen's `void __iomem *` MMCFG mapping.

- **d. Locking, RCU, races, and use-after-free / use-after-unmap:**
  - **Defect (`LEAD X44-0346-01`, `code-note`, dom0-only):** `pci_mmcfg_reserved()` (`mmconfig-shared.c:476-478`) calls `pci_mmcfg_arch_enable(i)` and `pci_mmcfg_arch_disable(i)` (`mmconfig_64.c:136-180`) with no lock and no RCU synchronization, while `pci_mmcfg_read()` and `pci_mmcfg_write()` (`mmconfig_64.c:58-114`, reached concurrently by guests, stub domains, and dom0) read `pci_mmcfg_virt[cfg_num].virt` locklessly and dereference it via `mmio_config_*`. Concurrent `PHYSDEVOP_pci_mmcfg_reserved(..., flags=0)` unmaps the MMCFG virtual range via `mcfg_ioremap(cfg, idx, 0)` out from under in-flight readers/writers (or races with `flags=XEN_PCI_MMCFG_RESERVED` to leave `.virt` non-NULL pointing to unmapped PTEs), causing an unhandled hypervisor `#PF`.
  - Remaining functions run single-threaded during boot (`__init`), or per-CPU during boot/S3/CPU-online (`fam10h_check_enable_mmcfg`, where BSP initializes `fam10h_pci_mmconf_base` before APs start).

- **e. Reference counts:**
  - None in this chunk (no `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain`, or grant map counts).

- **f. Error paths leaving state half-updated:**
  - `mmconfig-shared.c:77-80` (`pci_mmcfg_e7520`), `:131-134` (`pci_mmcfg_intel_945`), `:180-184` (`pci_mmcfg_amd_fam10h`): on `xzalloc`/`xmalloc_array` failure at early boot, return `NULL` without resetting `pci_mmcfg_config_num = 0`; if no ACPI MCFG table exists and `pci_mmcfg_arch_init()`'s `xzalloc_array` subsequently succeeds, `mmconfig_64.c:228` dereferences `pci_mmcfg_config[0]` (`NULL`). Boot-only early OOM on legacy 2004-2009 chipsets (not triggerable by dom0 or guests; noted here rather than filed as a lead).
  - `mmconfig-shared.c:237-265` (`pci_mmcfg_nvidia_mcp55`): `xmalloc_array` return value is not checked for `NULL`, but lines 216-281 are dead code because line 213 returns `NULL` when `!acpi_disabled` while its sole caller path (`acpi_mmcfg_init:418`) returns when `acpi_disabled` is true.
  - `acpi_mmcfg.c:94-109` (`acpi_parse_mcfg`): properly resets `pci_mmcfg_config_num = 0` and frees `pci_mmcfg_config` on error.
  - `mmconfig.h:33-67`: no error paths or mutable state.

- **g. Hypercall continuations, preemption, and unbounded loops:**
  - `pci_mmcfg_reserved` loops over `pci_mmcfg_config_num` (small firmware MCFG count, dom0-only).
  - `mmconfig.h`: single `mov` instruction per helper, no loops.

- **h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`:**
  - None in any of the four files in `X44-0346`.

- **i. Uninitialized data copied to a guest:**
  - `mmio_config_read{b,w,l}` (`mmconfig.h:33-52`) always write exact-width `%al`/`%ax`/`%eax` via `"=a" (val)` and return zero-extended values to `pci_mmcfg_read`.
  - `pci_mmcfg_reject_broken` (`mmconfig-shared.c:373,380`) passes uninitialized `int year` to `dmi_get_date()`, which unconditionally initializes `*yearp = 0` on all paths (`xen/arch/x86/dmi_scan.c:751,791-793`).

- **j. 32-bit compat translation; PV / HVM / PVH differences; other vCPUs:**
  - `CONFIG_PV32` is disabled in Qubes (`xen/.config:23`).
  - `mmconfig.h` is x86_64-only.
  - `pv_ro_page_fault` -> `mmcfg_intercept_write` (`ro-page-fault.c:334,436`) is restricted to PV hardware domain (`is_hardware_domain(currd)`).
  - `register_vpci_mmcfg_handler` (`physdev.c:555`) is gated by `has_vpci(currd)` and `XSM_PRIV` (dom0 only; Qubes dom0 is PV and domUs run without `XEN_X86_EMU_VPCI`).

- **k. XSM checks:**
  - `PHYSDEVOP_pci_mmcfg_reserved`: `xsm_resource_setup_misc(XSM_PRIV)` at `xen/arch/x86/physdev.c:530` (dummy policy allows control domain / dom0 only).
  - `XENPF_enter_acpi_sleep` / `XENPF_cpu_online`: `xsm_platform_op(XSM_PRIV)` at `xen/arch/x86/platform_hypercall.c:254` (dom0 only).
  - `PHYSDEVOP_map_pirq` / `PHYSDEVOP_unmap_pirq`: `xsm_map_domain_pirq` / `xsm_unmap_domain_pirq(XSM_DM_PRIV, d)` at `xen/arch/x86/physdev.c:112,145` (allows stub domain for its target HVM domain `d`), further gated by `pci_get_pdev(d, msi->sbdf)` at `xen/arch/x86/irq.c:2260` so a stub domain can only touch PCI devices assigned to `d`.

- **l. Chunk XSA history:**
  - `xsa-history.tsv` lists no XSAs for `acpi_mmcfg.c`, `mmconf-fam10h.c`, `mmconfig-shared.c`, or `mmconfig.h` (nor for `mmconfig_64.c` or `x86_64/pci.c`). Nearby `msi.c` (XSA-129, XSA-237, XSA-337) and `physdev.c` (XSA-13, XSA-16, XSA-21, XSA-46, XSA-87, XSA-237) fixes do not leave residual issues in this chunk.
