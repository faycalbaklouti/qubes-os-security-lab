# Summary - XF44-0372 (Chunk X44-0372)

- **Chunk:** `X44-0372` (`r44`, initial class `BOOT`, 944 lines, 28 functions)
- **Files:** `xen/drivers/acpi/numa.c:1-215` (8 functions), `xen/drivers/acpi/osl.c:1-243` (10 functions), `xen/drivers/acpi/tables.c:1-486` (10 functions)
- **Host:** `qubes-lab-aws2` (boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`)

## Counts

- **Functions audited:** 28 / 28 (`ledger_check.py`: `OK X44-0372 rows=28`)
- **Verdicts:**
  - `unreachable`: 27
  - `lead`: 1 (`code-note`, not security)
  - `clean`: 0
  - `not-built`: 0
- **Class changes:** 6 (`BOOT` -> `D0`, all in `xen/drivers/acpi/osl.c`; 0 moved to `G`; 22 remain `BOOT`)
- **Security leads:** 0
- **Code-note leads:** 1
  - `X44-0372-01` (`xen/drivers/acpi/tables.c:336`, `acpi_parse_entries`, with companion `acpi_get_entry` at `:265` and unused `end` in `numa.c:124,143,161`): `defect: low`, `trigger under Qubes defaults: low` (boot-only, trusted firmware SRAT table).

## Class Check Summary

- **Moved `BOOT` -> `D0` (6):** `acpi_os_map_memory`, `acpi_os_unmap_memory`, `acpi_os_read_port`, `acpi_os_write_port`, `acpi_os_read_memory`, `acpi_os_write_memory` in `xen/drivers/acpi/osl.c`. All six are non-`__init` runtime helpers called by `D0`-class power-management, idle, cpufreq, MCE/ERST, and reboot paths (`hwregs.c`, `cpufreq/acpi.c`, `cpu_idle.c`, `power.c`, `reboot.c`, `apei-io.c`).
- **Moved to `G` (0):** Under Qubes OS defaults (`# CONFIG_XSM is not set`), every hypercall reaching these helpers (`do_platform_op`, `do_sysctl`) enforces `XSM_PRIV` (dom0 only), and the remaining runtime callers (idle loop, cpufreq timer, MCE/ERST, reboot) pass only firmware FADT/ERST or dom0-configured registers.
- **Unchanged `BOOT` (22):** All 8 functions in `numa.c`, 4 `__init` functions in `osl.c` (`acpi_os_get_root_pointer`, `acpi_os_alloc_memory`, `acpi_os_zalloc_memory`, `acpi_os_free_memory`), and all 10 functions in `tables.c` are `__init` and run only during Xen boot.

## Model Record (from session transcript)

- **Class check, source audit, variant search, ledger, and internal reports:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; all assistant messages in session `01a2979c-0b97-7a9f-86a7-216e98e86254`, no refusal fallbacks). No patches, upstream texts, or user-facing docs were generated.
