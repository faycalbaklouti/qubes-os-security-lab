# Findings - X44-0371

No guest-reachable security vulnerabilities were found in chunk `X44-0371` (`xen/drivers/acpi/apei/erst.c:1-843`, `xen/drivers/acpi/apei/hest.c:1-200`, tree `r44`). Zero functions moved to class `G` (22 built functions moved from `BOOT` to `D0`; 4 built functions remain `BOOT`; 14 functions are `not-built` under Qubes defaults).

One clear firmware-table memory-safety bug in `xen/drivers/acpi/apei/hest.c` is recorded below as a `code-note` lead (not a security issue under the Qubes OS threat model, because host firmware and dom0 are trusted).

## LEAD X44-0371-01 | xen/drivers/acpi/apei/hest.c:101 | code-note: apei_hest_parse() and hest_esrc_len() read HEST subtable fields past hest_tab->header.length before bounds checking

Classification: `code-note` (not security; firmware ACPI HEST table and dom0 PCI management only).

### Path

1. At boot, `__start_xen()` (`xen/arch/x86/setup.c:1993`) -> `acpi_boot_init()` (`xen/arch/x86/acpi/boot.c:760`) -> `acpi_hest_init()` (`xen/drivers/acpi/apei/hest.c:166-200`) fetches the physical address and length of the firmware ACPI `HEST` table via `acpi_get_table_phys(ACPI_SIG_HEST, 0, &hest_addr, &hest_len)` (`hest.c:180`), maps `PFN_UP(hest_addr + hest_len) - PFN_DOWN(hest_addr)` pages via `map_pages_to_xen()` (`hest.c:188-190`, return value unchecked), and stores `hest_tab = __va(hest_addr)` (`hest.c:191`) without validating `hest_len >= sizeof(*hest_tab)` or `hest_tab->header.length >= sizeof(*hest_tab)`.
2. At runtime (and hwdom setup), on Intel VT-d hosts with affected chipset PCI IDs (`0x8086` Tylersburg/Boxboro `0x3400..0x3411, 0x3420..0x3421`, JasperForest `0x3700..0x370f, 0x3720..0x3724`, or Sandybridge-EP `0x3c00..0x3c0b`), `setup_hwdom_device()` (`xen/drivers/passthrough/vtd/iommu.c:2415`) or dom0 PCI hypercalls (`PHYSDEVOP_pci_device_add` / `PHYSDEVOP_manage_pci_add*` gated by `xsm_resource_plug_pci(XSM_PRIV)` at `drivers/passthrough/pci.c:683`, or `XEN_DOMCTL_assign_device` / `deassign_device` / `destroydomain` gated by `xsm_domctl(XSM_PRIV)` at `common/domctl.c:548`) invoke `domain_context_mapping()` (`vtd/iommu.c:1848`) or `intel_iommu_enable_device()` (`vtd/iommu.c:2363`) -> `pci_vtd_quirk()` (`vtd/quirks.c:552`) -> `pcie_aer_get_firmware_first()` (`drivers/passthrough/pci.c:1445`) -> `apei_hest_parse(aer_hest_parse, &info)` (`hest.c:91-125`).
3. Inside `apei_hest_parse()`, line 101 calls `hest_esrc_len(hest_hdr)` (`hest.c:59-89`) before verifying that `hest_hdr` lies within `(void *)hest_tab + hest_tab->header.length`.

### Defect in code

```c
/* xen/drivers/acpi/apei/hest.c:59-89 */
static int hest_esrc_len(const struct acpi_hest_header *hest_hdr)
{
	u16 hest_type = hest_hdr->type;
	int len;

	if (hest_type >= ACPI_HEST_TYPE_RESERVED)
		return 0;

	len = hest_esrc_len_tab[hest_type];

	if (hest_type == ACPI_HEST_TYPE_IA32_CORRECTED_CHECK) {
		const struct acpi_hest_ia_corrected *cmc =
			container_of(hest_hdr,
				     const struct acpi_hest_ia_corrected,
				     header);

		len = sizeof(*cmc) + cmc->num_hardware_banks *
		      sizeof(struct acpi_hest_ia_error_bank);
	} else if (hest_type == ACPI_HEST_TYPE_IA32_CHECK) {
		const struct acpi_hest_ia_machine_check *mc =
			container_of(hest_hdr,
				     const struct acpi_hest_ia_machine_check,
				     header);

		len = sizeof(*mc) + mc->num_hardware_banks *
		      sizeof(struct acpi_hest_ia_error_bank);
	}
	BUG_ON(len == -1);

	return len;
}

/* xen/drivers/acpi/apei/hest.c:91-125 */
int apei_hest_parse(apei_hest_func_t func, void *data)
{
	struct acpi_hest_header *hest_hdr;
	int i, rc, len;

	if (hest_disable || !hest_tab)
		return -EINVAL;

	hest_hdr = (struct acpi_hest_header *)(hest_tab + 1);
	for (i = 0; i < hest_tab->error_source_count; i++) {
		len = hest_esrc_len(hest_hdr);
		if (!len) {
			printk(XENLOG_WARNING HEST_PFX
			       "Unknown or unused hardware error source "
			       "type: %d for hardware error source: %d\n",
			       hest_hdr->type, hest_hdr->source_id);
			return -EINVAL;
		}
		if ((void *)hest_hdr + len >
		    (void *)hest_tab + hest_tab->header.length) {
			printk(XENLOG_WARNING HEST_PFX
			       "Table contents overflow for hardware error source: %d\n",
			       hest_hdr->source_id);
			return -EINVAL;
		}

		rc = func(hest_hdr, data);
		if (rc)
			return rc;

		hest_hdr = (void *)hest_hdr + len;
	}

	return 0;
}
```

`apei_hest_parse()` attempts to guard against truncated or count-mismatched HEST tables at lines 109-115, but performs the bounds check only after dereferencing `hest_hdr` past the end of `hest_tab`:

1. `acpi_hest_init()` never verifies `hest_tab->header.length >= sizeof(*hest_tab)` (40 bytes under `#pragma pack(1)` in `xen/include/acpi/actbl.h:79` and `actbl1.h:79`), so a table shorter than 40 bytes causes `hest_tab->error_source_count` (offset 36) and `hest_tab + 1` (offset 40) to start past `hest_tab->header.length`.
2. On each loop iteration, before checking `(void *)hest_hdr + sizeof(*hest_hdr) <= (void *)hest_tab + hest_tab->header.length`, line 101 calls `hest_esrc_len(hest_hdr)`, which reads `hest_hdr->type` (offset +0..+1) out of bounds whenever `error_source_count` overstates the remaining bytes.
3. If `hest_hdr->type` is `ACPI_HEST_TYPE_IA32_CHECK` (`0`, which also matches zero-filled padding past a table end) or `ACPI_HEST_TYPE_IA32_CORRECTED_CHECK` (`1`), `hest_esrc_len()` reads `mc->num_hardware_banks` at offset +32 (`sizeof(*mc) == 40`) or `cmc->num_hardware_banks` at offset +44 (`sizeof(*cmc) == 48`) before verifying that `sizeof(*mc)` or `sizeof(*cmc)` bytes remain in `hest_tab->header.length`.
4. Even on the error paths at lines 106-107 and 113, `printk` reads `hest_hdr->type` and `hest_hdr->source_id` (+2..+3) out of bounds. If `hest_addr + hest_len` ends on a 4 KiB page boundary, `map_pages_to_xen()` at `hest.c:188-190` maps only through `PFN_UP(hest_addr + hest_len)`, so an out-of-bounds read crosses into the next physical page (potentially unmapped, causing a hypervisor page fault).

### Preconditions (with Qubes defaults)

- `CONFIG_ACPI=y` (enabled in Qubes `r44` `xen/.config`).
- `hest_disable` boot parameter is false (default in Qubes; not set on Xen command line).
- Host firmware provides an ACPI `HEST` table whose `header.length` is shorter than `sizeof(*hest_tab)` (40 bytes) or shorter than the subtables implied by `error_source_count` (or has a truncated type 0/1 subtable). Firmware is trusted under the Qubes OS threat model.
- Either `CONFIG_X86_MCE` would need to be enabled (not defined anywhere in Xen; `hest.c:160` sets `acpi_disable_cmcff` to `1`, compiling out the boot-time `apei_hest_parse(hest_parse_cmc, NULL)` call), or the host runs Intel VT-d with one of the legacy Intel chipset device IDs handled in `pci_vtd_quirk()` (`vtd/quirks.c:516-552`: Tylersburg/Boxboro, JasperForest, Sandybridge-EP) with `PCI_EXT_CAP_ID_ERR` and `PCI_CAP_ID_EXP` present, reaching `pcie_aer_get_firmware_first()` during boot (`setup_hwdom_device`) or dom0 PCI management (`CONFIG_XSM` is unset in Qubes `xen/.config`, so dummy policy restricts `PHYSDEVOP_pci_device_add`, `PHYSDEVOP_manage_pci_add*`, and `XEN_DOMCTL_{assign,deassign}_device`/`destroydomain` to dom0).

### Duplicate search and variants

- **Newest upstream tree (`ssh aws` `/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, 2026-11-22):** `diff -u` against `r44` `xen/drivers/acpi/apei/hest.c` is empty. `git log -- xen/drivers/acpi/apei/hest.c` shows only the initial import (`1cc37ba8dbd8`) and mechanical cleanups (`443701ef0c`, `0b6b51a69f`, `ffdeb6dea5`, `56773dfd5d`, `e0d0961f3f`, `8e36c668ca`); the bounds check was never fixed upstream.
- **`r43` tree (`/srv/lanes/xenwave/trees/r43/xen/drivers/acpi/apei/hest.c`):** Byte-identical to `r44` (same defect present).
- **`xsa-history.tsv`:** Lists `XSA-59:1cc37ba8dbd8(+3)` for `hest.c`, which is the commit that introduced `hest.c` to honor firmware-first AER mode in the XSA-59 VT-d quirk; no XSA addressed HEST table bounds checking.
- **Tracker (`/srv/qubes-lab/tracker` on `aws`):** `grep` for `apei_hest_parse`, `hest_esrc_len`, and `hest.c` returned no existing finding or note.
- **Variants (`xenidx.py similar` on `apei_hest_parse` and `hest_esrc_len`; `xenidx.py query` for ACPI subtable parsers):**
  - `xen/drivers/acpi/apei/erst.c:erst_check_table` (`756-779`, in this chunk): properly checks `erst_tab->header.length < sizeof(*erst_tab)` and `erst_tab->entries != (erst_tab->header.length - sizeof(*erst_tab)) / sizeof(struct acpi_erst_entry)` before any entry is indexed; clean.
  - `xen/drivers/acpi/tables.c:acpi_parse_entries` (`303-359`, outside this chunk, X44-0372): separate chunk.

### Ratings

- `defect: low` - Clear check-after-dereference out-of-bounds read of up to 45 bytes past `hest_tab->header.length` (potentially faulting if the HEST table ends on a 4 KiB page boundary), but read-only and triggered solely by a malformed/truncated trusted firmware ACPI HEST table with no attacker-controlled data and no write primitive.
- `trigger under Qubes defaults: low` - Requires both a buggy/truncated host firmware HEST table and a legacy Intel Tylersburg/JasperForest/Sandybridge-EP VT-d host invoking `pci_vtd_quirk()` -> `pcie_aer_get_firmware_first()` (boot-time `hest_parse_cmc` is compiled out under `!CONFIG_X86_MCE`), and no unprivileged qube, stub domain, or driver domain can supply HEST table contents.

---

## Non-lead code observations (not memory-safety leads)

The following non-security, non-memory-safety defects were observed during the exhaustive review of `erst.c` and are noted for completeness (not filed as `## LEAD` entries per METHOD step 3):

1. `erst_exec_move_data()` (`erst.c:244-276`): guards `ioremap()` with `if (in_irq()) return -EBUSY;`, which does not detect `#MC` exception context (`do_machine_check()` calls `mce_enter()`, not `irq_enter()`) or IRQs-disabled spinlock context (`erst_write()` holds `erst_lock` via `spin_trylock_irqsave()` at `erst.c:629`). If a firmware ERST write sequence uses `ACPI_ERST_MOVE_DATA` during a fatal MCE panic, `ioremap()` -> `__vmap()` (`spin_lock(&vm_lock)`, `alloc_domheap_page()`) and `iounmap()` -> `vunmap()` -> `flush_area_mask(&cpu_online_map, ...)` (`xen/arch/x86/smp.c:267`) can self-deadlock on `vm_lock` or hang waiting for TLB-flush IPIs from other CPUs trapped in `#MC`.
2. `erst_timedout()` (`erst.c:106-115`) and `erst_exec_stall_while_true()` (`erst.c:186-206`): in `(int64_t)*t < spin_unit`, `u64 spin_unit` converts the left-hand side back to unsigned `u64`, making the signed cast a no-op; if malformed firmware sets `ctx->var1 == 0`, `stall_time` is `0`, `*t` never decrements, and `erst_exec_stall_while_true()` loops indefinitely.
3. `erst_exec_ctx_init()` (`erst.c:357-361`) / `apei_exec_ctx_init()` (`apei-base.c:56-68`, chunk X44-0370): stack-allocated `struct apei_exec_context ctx` in `erst_get_erange()` (`:365`) and `__erst_write_to_storage()` (`:455`) leaves `value`, `var1`, `var2`, `src_base`, and `dst_base` uninitialized until firmware actions load them.
4. `erst_init()` (`erst.c:801,829`): ignores the return value of `map_pages_to_xen()` and never checks `ERST_RANGE_RESERVED` or `erst_erange.size == 0` (though `erst_write()` rejects writes when `record->record_length > erst_erange.size`).
5. `__erst_read()` (`erst.c:660-680`, `not-built`): dead `#ifndef NDEBUG` code (excluded under Qubes `!CONFIG_DEBUG` and removed upstream in commit `c6bd6cd2db`) did not check `rcd_tmp->record_length <= erst_erange.size` and read `rcd_tmp->record_length` twice from MMIO.
