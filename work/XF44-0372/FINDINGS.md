# Findings - X44-0372

No security leads were found in chunk `X44-0372` (`xen/drivers/acpi/numa.c`, `xen/drivers/acpi/osl.c`, `xen/drivers/acpi/tables.c`). None of the 28 functions are reachable by an untrusted HVM or PVH qube, a PV stub domain, or a PCI-passthrough driver domain under Qubes OS defaults: 22 functions are `__init` boot-only code freed after boot, and the 6 non-`__init` runtime helpers in `xen/drivers/acpi/osl.c` are reached only through `XSM_PRIV` dom0 hypercalls (`do_platform_op`, `do_sysctl`), the Xen idle loop, the internal cpufreq governor timer, hardware MCE/ERST handling, or system reboot, using only firmware FADT/ERST or dom0-configured registers.

One boot-only, firmware-only memory-safety `code-note` was found in `acpi_parse_entries()` (with companion sites in `acpi_get_entry()` and `xen/drivers/acpi/numa.c`).

## LEAD X44-0372-01 | xen/drivers/acpi/tables.c:336 | code-note: acpi_parse_entries omits subtable-end bounds check against table_end, allowing OOB read in SRAT parsers on truncated firmware table

- **Kind:** `code-note` (not security: `__init` boot code parsing trusted firmware ACPI tables; unreachable by any guest, stub domain, driver domain, or runtime dom0 path).
- **Path:**
  - `__start_xen()` (`xen/arch/x86/setup.c:1711,1904`)
  - `srat_parse_regions()` (`xen/arch/x86/srat.c:298`) and `acpi_numa_init()` (`xen/drivers/acpi/numa.c:201,203,205`)
  - `acpi_table_parse_srat()` (`xen/drivers/acpi/numa.c:189-195`)
  - `acpi_table_parse_entries()` (`xen/drivers/acpi/tables.c:362-388`)
  - `acpi_parse_entries()` (`xen/drivers/acpi/tables.c:303-359`, loop at lines `334-352`)
  - Callbacks in `xen/drivers/acpi/numa.c`: `acpi_parse_x2apic_affinity()` (`:124-140`), `acpi_parse_processor_affinity()` (`:143-158`), `acpi_parse_memory_affinity()` (`:161-176`) -> `xen/arch/x86/srat.c`: `acpi_numa_x2apic_affinity_init()` (`:146-178`), `acpi_numa_processor_affinity_init()` (`:182-213`), `acpi_numa_memory_affinity_init()` (`:217-260`), plus `srat_parse_region()` (`xen/arch/x86/srat.c:264-286`).
  - Companion site in the same file: `acpi_get_entry()` (`xen/drivers/acpi/tables.c:265-279`, called by `acpi_table_get_entry_madt()` at `:298`, which is compiled into `tables.o` but only invoked on ARM).
- **What goes wrong:**
  `acpi_tb_verify_table()` (`xen/drivers/acpi/tables/tbinstal.c:74`) maps `table_desc->length` (= `table_header->length`) bytes of the firmware ACPI table via `acpi_os_map_memory()`. In `acpi_parse_entries()`, the subtable walk checks only that the 2-byte `struct acpi_subtable_header` fits strictly before `table_end` and that `entry->length >= 2`, never that `(unsigned long)entry + entry->length <= table_end`:

  ```c
  /* xen/drivers/acpi/tables.c:327-352 */
  	table_end = (unsigned long)table_header + table_header->length;

  	/* Parse all entries looking for a match. */

  	entry = (struct acpi_subtable_header *)
  	    ((unsigned long)table_header + table_size);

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

  			count++;
  		}

  		entry = (struct acpi_subtable_header *)
  		    ((unsigned long)entry + entry->length);
  	}
  ```

  While the x86 MADT handlers in `xen/arch/x86/acpi/boot.c` compensate by checking `BAD_MADT_ENTRY(entry, end)` (which validates `(unsigned long)(entry) + sizeof(*(entry)) <= end`), all three SRAT handlers in `xen/drivers/acpi/numa.c` ignore their `const unsigned long end` parameter:

  ```c
  /* xen/drivers/acpi/numa.c:161-176 */
  static int __init cf_check
  acpi_parse_memory_affinity(struct acpi_subtable_header *header,
  			   const unsigned long end)
  {
  	const struct acpi_srat_mem_affinity *memory_affinity
  		= container_of(header, struct acpi_srat_mem_affinity, header);

  	if (!header)
  		return -EINVAL;

  	acpi_table_print_srat_entry(header);

  	/* let architecture-dependent part to do it */
  	acpi_numa_memory_affinity_init(memory_affinity);

  	return 0;
  }
  ```

  Their `xen/arch/x86/srat.c` callees do not receive `end` and validate only `header.length` against `sizeof(*struct)` (`srat.c:153,189,224`), while `srat_parse_region()` (`srat.c:264`) checks neither `header->length` nor `end`. If a truncated trailing SRAT subtable has `table_end - (unsigned long)entry` between 3 bytes and `sizeof(*struct) - 1` while declaring `entry->length == sizeof(*struct)` (16, 24, or 40 bytes), `acpi_parse_entries()` passes it to the SRAT callback, the `srat.c` length check passes, and Xen reads up to 37 bytes past `table_end` (out of the ACPI table mapping, potentially faulting on an adjacent vmap guard page when mapped via `__vmap`, or reading adjacent memory). `acpi_get_entry()` (`tables.c:265-279`) omits the same `(unsigned long)entry + entry->length > table_end` check and returns `entry` without `table_end`.
- **Preconditions (with Qubes defaults):**
  - `CONFIG_ACPI=y` (default in Qubes `xen/.config`), `CONFIG_NUMA=y` (default), `CONFIG_ACPI_NUMA=y` (default), `# CONFIG_DEBUG is not set`, `ACPI_DEBUG_OUTPUT` undefined.
  - Firmware must supply a malformed/truncated ACPI SRAT table whose `table_header->length` cuts off a trailing affinity subtable whose `entry->length` still matches the expected structure size (or, for `srat_parse_region()`, any truncated memory-affinity subtable). Firmware is trusted under the Qubes OS threat model, and all affected functions are `__init` and freed after boot.
- **Duplicate search:**
  - Newest upstream tree (`ssh aws` `/srv/qubes-lab/repos/xen` at `119f9b8f47`): `xen/drivers/acpi/numa.c`, `xen/drivers/acpi/osl.c`, and `xen/drivers/acpi/tables.c` are byte-identical to `r44`. `git log -L 303,359:xen/drivers/acpi/tables.c` shows `9c1e8cae65` ("ACPI: Prevent acpi_table_entries from falling into a infinite loop") added `entry->length < sizeof(*entry)`, but neither `acpi_parse_entries()` nor `acpi_get_entry()` (`c86fcdfb99`) checks `(unsigned long)entry + entry->length > table_end`, and `git log -L 124,176:xen/drivers/acpi/numa.c` shows `end` has remained unused since the initial Linux 2.6 import.
  - `xsa-history.tsv`: no XSAs listed for `xen/drivers/acpi/numa.c`, `xen/drivers/acpi/osl.c`, or `xen/drivers/acpi/tables.c`.
  - Public tracker (`/srv/qubes-lab/tracker`): grep for `acpi_parse_entries`, `acpi_get_entry`, and `acpi_numa_init` returned only wave metadata and index output; no prior finding or advisory.
- **Other tree (`r43`):**
  Present identically in `r43` (`xen/drivers/acpi/tables.c` is byte-identical to `r44`; `xen/drivers/acpi/numa.c` differs only by `#include <xen/lib.h>`).
- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/drivers/acpi/tables.c:acpi_parse_entries -k 12` and `xenidx.py query --tree r44 "parse ACPI table subtable entries loop check entry length against table end" -k 10`:
    - `xen/drivers/acpi/tables.c:acpi_get_entry` (rank 3 similar, rank 2 query): same missing `(unsigned long)entry + entry->length > table_end` check, noted above (uncalled on x86).
    - `xen/drivers/acpi/apei/erst.c:erst_check_table` (rank 11 similar, rank 4 query): properly checks `erst_tab->header.length < sizeof(*erst_tab)` and `erst_tab->entries != (erst_tab->header.length - sizeof(*erst_tab)) / sizeof(struct acpi_erst_entry)` before entry iteration.
    - `xen/drivers/acpi/apei/apei-base.c:apei_exec_for_each_entry` (rank 7 similar): iterates fixed-size array validated by `erst_check_table`.
- **Ratings:**
  - `defect: low` - Clear out-of-bounds read of up to 37 bytes past `table_end` on a malformed/truncated firmware SRAT subtable (and the same missing check in ARM-only `acpi_get_entry()`), but restricted to boot-time parsing of trusted firmware tables with no write primitive or runtime impact.
  - `trigger under Qubes defaults: low` - Requires broken/truncated firmware SRAT tables at boot; unreachable by any untrusted guest, stub domain, driver domain, or runtime dom0 interface.

## Non-lead audit notes (cleared or non-memory-safety)

- **`xen/drivers/acpi/osl.c:121,136,165,192` (`acpi_os_{read,write}_{port,memory}` `BUG()` on unsupported width):** Calling `acpi_os_{read,write}_port` with `width > 32` (for example from dom0 `XENPF_set_processor_pminfo(XEN_PM_PX)` via `cpufreq/acpi.c`, already noted in `XF44-0261`, or a 64-bit `SYSTEM_IO` GAR in firmware ERST) or `acpi_os_{read,write}_memory` with `width` outside `{8,16,32}` (from firmware FADT `sleep_control`/`sleep_status`) hits `BUG()`. Not memory safety and trusted dom0/firmware only.
- **`xen/drivers/acpi/osl.c:76-104,143-198` (`acpi_os_{read,write}_memory` calling `__vmap`/`vunmap` in IRQ-off contexts):** If firmware FADT places PM or reset registers in `ACPI_ADR_SPACE_SYSTEM_MEMORY` above 1 MiB, runtime paths (`acpi_processor_idle` with IRQs off and `c3_cpu_status.lock` held, `enter_state`, `acpi_reboot`) call `acpi_os_map_memory`/`acpi_os_unmap_memory` -> `__vmap`/`vunmap`, which performs `map_pages_to_xen` TLB flushes. Context/deadlock quirk on rare MMIO FADT registers, not a memory-safety bug.
- **`xen/drivers/acpi/osl.c:202-243` (`is_xmalloc_memory` page-alignment assumption):** If `acpi_os_alloc_memory` or `acpi_os_zalloc_memory` were ever called after `SYS_STATE_early_boot` with `sz >= PAGE_SIZE`, `_xmalloc` (`xmalloc_whole_pages`) would return a page-aligned pointer, failing `ASSERT(!ptr || is_xmalloc_memory(ptr))` in debug builds and leaking in `acpi_os_free_memory` in release builds. Unreachable on x86 because `acpi_boot_table_init()` runs strictly during `SYS_STATE_early_boot` (`setup.c:1708,1902`, before `system_state = SYS_STATE_boot` at `:1939`), and only an assertion/leak rather than memory corruption.
- **`xen/drivers/acpi/tables.c:354-357` (`acpi_parse_entries` dead truncation warning):** `count++` at `:347` is gated by `(!max_entries || count < max_entries)` at `:343`, so `count > max_entries` at `:354` is never true. Benign logging bug only.
