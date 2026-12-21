# Class Check - Chunk X43-0099

- **Chunk:** `X43-0099` (`r43` = Xen 4.19.6 + `qubes-vmm-xen` `release4.3` `60777e871b5a` rel 9, initial class `BOOT`)
- **Files:** `xen/arch/x86/acpi/boot.c:1-765` (19 functions), `xen/arch/x86/acpi/wakeup_prot.S:1-148` (2 functions)
- **Class changes:** `2` functions moved from `BOOT` to `D0` (`0` functions moved to `G`; `19` functions remain `BOOT`).

No function in chunk `X43-0099` is reachable by an untrusted attacker under the Qubes OS threat model (HVM or PVH qube, PV64 stub domain, or PCI-passthrough driver domain), either directly or via guest data forwarded by dom0 or the toolstack. Both assembly routines in `xen/arch/x86/acpi/wakeup_prot.S` reside in permanent `.text` and execute at runtime during dom0-initiated host ACPI S3 suspend/resume (matching the `D0` classification of `xen/arch/x86/acpi/power.c` in `scope.tsv`), so they move from `BOOT` to `D0`.

## Functions Moved to Another Class (`BOOT` -> `D0`, 2 functions)

| File | Function | Lines | Initial | Final | Path justifying move |
|---|---|---:|---|---|---|
| `xen/arch/x86/acpi/wakeup_prot.S` | `do_suspend_lowlevel` | 11-34 | `BOOT` | `D0` | Runtime-only host ACPI S3 suspend entry in `.text`, called from `enter_state(ACPI_STATE_S3)` (`xen/arch/x86/acpi/power.c:257`) <- `enter_state_helper()` (`power.c:341`) <- `acpi_enter_sleep()` (`power.c:399`) <- `do_platform_op()` / `compat_platform_op()` `XENPF_enter_acpi_sleep` (`xen/arch/x86/platform_hypercall.c:459-460`, `xen/arch/x86/x86_64/platform_hypercall.c:51`). Gated at `platform_hypercall.c:229` by `xsm_platform_op(XSM_PRIV, op->cmd)` (`xen/include/xsm/dummy.h:611-615`, `dummy.h:97-100` `is_control_domain(current->domain)` under Qubes `# CONFIG_XSM is not set`). |
| `xen/arch/x86/acpi/wakeup_prot.S` | `s3_resume` | 47-136 | `BOOT` | `D0` | Runtime-only host ACPI S3 resume entry in `.text`, jumped to from `wakeup_64` (`xen/arch/x86/boot/wakeup.S:159-160`) after firmware transfers control to the FACS waking vector programmed by `acpi_sleep_prepare()` (`power.c:167-180`), returning through `.Lsuspend_err` (`wakeup_prot.S:129-136`) to `enter_state()` (`power.c:257`) during the dom0-only `XENPF_enter_acpi_sleep` S3 cycle. Trampoline and `.data` state (`saved_rsp`, `saved_cr0`, `saved_ssp`, `saved_magic`) live in Xen private memory excluded from all domains. |

## Functions Remaining `BOOT` (19 functions, unchanged)

All 19 functions in `xen/arch/x86/acpi/boot.c` (`acpi_parse_madt`, `acpi_is_processor_usable`, `acpi_parse_x2apic`, `acpi_parse_lapic`, `acpi_parse_lapic_addr_ovr`, `acpi_parse_x2apic_nmi`, `acpi_parse_lapic_nmi`, `acpi_parse_ioapic`, `acpi_parse_int_src_ovr`, `acpi_parse_nmi_src`, `acpi_parse_hpet`, `acpi_invalidate_bgrt`, `acpi_fadt_parse_sleep_info`, `acpi_parse_fadt`, `acpi_parse_madt_lapic_entries`, `acpi_parse_madt_ioapic_entries`, `acpi_process_madt`, `acpi_boot_table_init`, `acpi_boot_init`) are marked `__init`, execute solely on the BSP from `__start_xen()` (`xen/arch/x86/setup.c:1538,1733,1824`) on trusted host firmware ACPI tables before any domain exists, and have their `.init.text` pages zeroed, unmapped, and freed by `init_done()` (`xen/arch/x86/setup.c:756-771`) before any guest runs.
