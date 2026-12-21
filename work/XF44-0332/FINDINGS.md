# Findings — X44-0332

No guest-reachable security vulnerabilities were found in chunk `X44-0332`; all 25 functions in `xen/arch/x86/hvm/dom0_build.c` are `__init` boot-only code and remain class `BOOT` under Qubes OS defaults. One boot/firmware-only memory-safety defect in `acpi_set_intr_ovr()` is recorded below as a `code-note` lead (not a security issue under the Qubes OS threat model).

## LEAD X44-0332-01 | xen/arch/x86/hvm/dom0_build.c:882 | code-note: missing BAD_MADT_ENTRY bounds check in acpi_set_intr_ovr allows out-of-bounds read on truncated MADT interrupt override subtable

**Classification:** `code-note` (not security; boot/firmware only, requires `dom0=pvh`).

**Path:**
- `__start_xen()` (`xen/arch/x86/setup.c:2212`)
- `create_dom0()` (`xen/arch/x86/setup.c:1122`, sets `XEN_DOMCTL_CDF_hvm` only when `opt_dom0_pvh` is enabled via `dom0=pvh` at `:1055`)
- `construct_dom0()` (`xen/arch/x86/dom0_build.c:643`)
- `dom0_construct_pvh()` (`xen/arch/x86/hvm/dom0_build.c:1394`)
- `pvh_setup_acpi()` (`xen/arch/x86/hvm/dom0_build.c:1242`)
- `pvh_setup_acpi_madt()` (`xen/arch/x86/hvm/dom0_build.c:959`) -> `acpi_table_parse_madt(ACPI_MADT_TYPE_INTERRUPT_OVERRIDE, acpi_set_intr_ovr, acpi_intr_overrides)` (`xen/drivers/acpi/tables.c:391` -> `acpi_table_parse_entries` `:362` -> `acpi_parse_entries` `:320-341`)
- `acpi_set_intr_ovr()` (`xen/arch/x86/hvm/dom0_build.c:876-886`, dereference at `:882`)

**Defect description:**
`acpi_parse_entries()` (`xen/drivers/acpi/tables.c:320-341`) only checks that the 2-byte `struct acpi_subtable_header` lies strictly before `table_end` and that `entry->length >= sizeof(*entry)` (2 bytes) before invoking the callback:

```c
	while (((unsigned long)entry) + sizeof(struct acpi_subtable_header) <
	       table_end) {
		if (entry->length < sizeof(*entry)) {
			printk(KERN_ERR PREFIX "[%4.4s:%#x] Invalid length\n",
			       id, entry_id);
			return -ENODATA;
		}

		if (entry->type == entry_id
		    && (!max_entries || count < max_entries)) {
			if (handler(entry, table_end))
				return -EINVAL;
```

Every other MADT subtable handler in Xen (`xen/arch/x86/acpi/boot.c:98,156,197,213,230,247,266,291`, including `acpi_parse_int_src_ovr` at `:266`, and the Arm GIC handlers) checks `BAD_MADT_ENTRY(ptr, end)` (`xen/include/xen/acpi.h:51`), which verifies `(unsigned long)(entry) + sizeof(*(entry)) <= (end)` and `(entry)->header.length >= sizeof(*(entry))`.

`acpi_set_intr_ovr()` (`xen/arch/x86/hvm/dom0_build.c:876-886`) omits `BAD_MADT_ENTRY(intr, end)` and unconditionally copies the full 10-byte `struct acpi_madt_interrupt_override` (`#pragma pack(1)` in `xen/include/acpi/actbl1.h:675`):

```c
static int __init cf_check acpi_set_intr_ovr(
    struct acpi_subtable_header *header, const unsigned long end)
{
    const struct acpi_madt_interrupt_override *intr =
        container_of(header, struct acpi_madt_interrupt_override, header);

    *intsrcovr = *intr;
    intsrcovr++;

    return 0;
}
```

If a firmware MADT contains a truncated `ACPI_MADT_TYPE_INTERRUPT_OVERRIDE` subtable at the end of the table (3 to 9 bytes remaining before `table_end`, or `header->length` in `2..9`), `*intsrcovr = *intr` reads up to 7 bytes past `table_end`. Because `acpi_tb_verify_table()` (`xen/drivers/acpi/tables/tbinstal.c:74`) maps the MADT via `acpi_os_map_memory(table_desc->address, table_desc->length)` using `PFN_UP(offs + size)` vmap pages (`xen/drivers/acpi/osl.c:89`), reading past `table_end` can fault on an unmapped guard page if `table_end` is page-aligned, or otherwise copy up to 7 out-of-bounds bytes into the crafted dom0 MADT.

The paired counting callback `acpi_count_intr_ovr()` (`xen/arch/x86/hvm/dom0_build.c:869-874`) also omits `BAD_MADT_ENTRY`, and `pvh_setup_acpi_madt()` ignores the return values of both `acpi_table_parse_madt()` calls (`:900`, `:959`). Both callbacks and the caller's error handling need to validate `BAD_MADT_ENTRY` consistently so that the counted size and copied entries remain matched and malformed entries are rejected.

**Preconditions (and Qubes OS defaults):**
- Booting dom0 in PVH mode (`dom0=pvh` on Xen's command line). Under Qubes OS defaults (`CONFIG_PV=y` in `xen/.config`, `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"`), `opt_dom0_pvh` is `false` (`xen/arch/x86/dom0_build.c:268`) and PV dom0 is used, so this code does not run by default.
- A firmware ACPI MADT containing a truncated `ACPI_MADT_TYPE_INTERRUPT_OVERRIDE` subtable (`header->length < 10` or `(unsigned long)header + 10 > table_end`). Firmware is trusted under the Qubes OS threat model.
- Earlier boot validation in `acpi_parse_madt_ioapic_entries()` (`xen/arch/x86/acpi/boot.c:635`) calls `acpi_parse_int_src_ovr()` (which does check `BAD_MADT_ENTRY`), so reaching a truncated subtable in `acpi_set_intr_ovr()` requires one of two conditions:
  1. `noapic` (`skip_ioapic_setup`) or `acpi=noirq` (`acpi_noirq`) is passed on Xen's command line (both off by default in Qubes): `acpi_parse_madt_ioapic_entries()` returns `-ENODEV` at `boot.c:608,621` without parsing interrupt overrides, and `acpi_process_madt()` (`boot.c:681`) only disables ACPI when `error == -EINVAL`, leaving ACPI active for `pvh_setup_acpi_madt()`.
  2. The MADT has more than `MAX_IRQ_SOURCES` (256, `xen/arch/x86/include/asm/mpspec.h:7`) interrupt override entries: `acpi_parse_madt_ioapic_entries()` caps `acpi_parse_int_src_ovr()` at `MAX_IRQ_SOURCES`, whereas `pvh_setup_acpi_madt()` passes `UINT_MAX` and `acpi_intr_overrides`, visiting entries past index 255 without prior `BAD_MADT_ENTRY` validation.

**Duplicate search:**
- Newest upstream Xen (`/srv/qubes-lab/repos/xen` on `aws`, HEAD `119f9b8f47`): `acpi_count_intr_ovr()` and `acpi_set_intr_ovr()` are unchanged at `xen/arch/x86/hvm/dom0_build.c:869-886` (originally split into this file in `7eb3fc22c7`). Not fixed upstream.
- `xsa-history.tsv`: lists only `XSA-378` (`6b4f6a31ace1(+4)`) for `xen/arch/x86/hvm/dom0_build.c`, which deduplicated low-1MB p2m/MMIO mappings in `pvh_populate_p2m()` and `pvh_setup_acpi()` and is unrelated to MADT interrupt override parsing.
- Tracker (`/srv/qubes-lab/tracker` on `aws`): grep for `acpi_set_intr_ovr`, `acpi_count_intr_ovr`, and `BAD_MADT_ENTRY` returned no existing issue, advisory, or finding.
- `r43` comparison: `/srv/lanes/xenwave/trees/r43/xen/arch/x86/hvm/dom0_build.c:865-882` has identical `acpi_count_intr_ovr()` and `acpi_set_intr_ovr()` code.

**Variants checked:**
- `xenidx.py similar r44:xen/arch/x86/hvm/dom0_build.c:acpi_set_intr_ovr -k 10`:
  - `acpi_count_intr_ovr` (`xen/arch/x86/hvm/dom0_build.c:869-874`): paired callback; does not read past `header`, but also lacks `BAD_MADT_ENTRY`.
  - `acpi_parse_int_src_ovr` (`xen/arch/x86/acpi/boot.c:259-283`) and `acpi_parse_lapic_addr_ovr` (`boot.c:190-203`): both call `BAD_MADT_ENTRY(..., end)`.
  - Checked all other `acpi_table_parse_madt()` callbacks across `r44` (`xen/arch/x86/acpi/boot.c:98,156,197,213,230,247,266,291` and `xen/arch/arm/gic-{v2,v3,v3-its}.c`): every other MADT callback checks `BAD_MADT_ENTRY`.
- `xenidx.py query --tree r44 "ACPI MADT subtable handler dereferencing header without BAD_MADT_ENTRY bounds check" -k 10`:
  - `acpi_table_print_madt_entry` (`xen/drivers/acpi/tables.c:48-240`): only invoked by `acpi/boot.c` callbacks after `BAD_MADT_ENTRY` has already passed.

**Ratings:**
- `defect: low` — bounded out-of-bounds read of at most 7 bytes past `table_end` during early boot from a malformed firmware MADT, which can either page-fault at boot (if `table_end` is page-aligned in vmap) or copy up to 7 adjacent bytes into dom0's crafted MADT.
- `trigger under Qubes defaults: low` — Qubes OS boots dom0 as PV by default (`opt_dom0_pvh=false`), firmware is trusted, and reaching an unvalidated subtable additionally requires `noapic`/`acpi=noirq` or more than 256 MADT interrupt override entries.

## Non-memory-safety notes (not filed as leads)

For completeness of the `r44` record, three boot-only non-memory-safety bugs were also observed in `xen/arch/x86/hvm/dom0_build.c` (none cause Xen memory corruption and none are attacker-reachable):

- `pvh_add_mem_range()` (`:229-233`): when merging `[s, e)` immediately before an existing region `[rs, re)` of the same type (`rs == e`), `r44` sets `d->arch.e820[i].addr = s` without adding `e - s` to `d->arch.e820[i].size`, truncating the merged dom0 E820 entry. Already fixed upstream in commit `5dbe9edbbffc` ("x86/PVH: correct PVH Dom0 E820 region merge", 2026-10-06).
- `pvh_steal_ram()` (`:203`): `(entry->addr + entry->size - size) & ~(align - 1)` does not check `entry->addr + entry->size < size`; if no RAM entry in `[1MB, 4GB)` fits and a low RAM entry has `addr + size < size` (e.g., 4 KB entry with a >4 KB MADT), unsigned 64-bit underflow wraps `*addr` near `UINT64_MAX`, passing `*addr >= entry->addr` and `*addr >= MB(1)`, corrupting `entry->size` before `hvm_copy_to_guest_phys()` fails cleanly on the unmapped GFN and panics dom0 construction.
- `find_kernel_memory()` (`:596,599`): `parms->phys_max` is `uint32_t` (default `0xffffffff`), so `parms->phys_max + 1` wraps to `0` in 32-bit arithmetic (and `~(align - 1)` at `:599` is also 32-bit `unsigned int`), causing any E820 RAM region crossing 4 GB to fail `kend <= end` and be skipped.
