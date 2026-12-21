# Summary — XF43-0109 (Chunk X43-0109)

- **Chunk:** `X43-0109`
- **Tree:** `r43` (Xen 4.19.6 + qubes-vmm-xen `release4.3` rel 9)
- **File:** `xen/arch/x86/include/asm/mach-generic/mach_apic.h:1-77`
- **Setup class:** `BOOT`

## Counts

| Metric | Count |
|---|---:|
| Functions reviewed | 7 |
| `clean` | 0 |
| `lead` | 0 |
| `unreachable` | 7 |
| `not-built` | 0 |
| Leads | 0 |
| Class changes | 2 (`BOOT -> D0`: `apic_id_registered`, `set_apicid`; `0` moved to `G`) |

## Key results

- No function in `xen/arch/x86/include/asm/mach-generic/mach_apic.h:1-77` is reachable by an HVM or PVH qube, a stub domain, or a driver domain under Qubes OS defaults (`# CONFIG_XSM is not set`, `CONFIG_PV_SHIM` not set, `CONFIG_NR_CPUS=256`).
- Five functions (`enable_apic_mode`, `multi_timer_check`, `ioapic_phys_id_map`, `check_apicid_used`, `check_apicid_present`) remain `BOOT` (called only from `__init` paths).
- Two functions (`apic_id_registered`, `set_apicid`) are reclassified `BOOT -> D0` in `CLASS.md` because dom0-only `XSM_PRIV`-gated hypercalls (`XENPF_cpu_online`, `XENPF_core_parking`, `XENPF_enter_acpi_sleep`, `XEN_SYSCTL_cpu_hotplug`, and `XENPF_cpu_hotadd`) reach them post-boot via `setup_local_APIC()` and `cpu_add() -> mp_register_lapic() -> MP_processor_info_x()`.
- The non-function preprocessor macros in lines 10-25 (`INT_DELIVERY_MODE`, `INT_DEST_MODE`, `TARGET_CPUS`, `init_apic_ldr`, `cpu_mask_to_apicid`, `vector_allocation_cpumask`) are expanded in G-class `irq.c` and `msi.c`, were reviewed in full, and have no defects.
- In `r44` (Xen 4.22.0) and newest upstream (`4.23-unstable`), `mach_apic.h` was deleted in commit `b212fefc04` (`x86: Delete mach_apic.h`) after its functions were dropped and its `genapic` macros moved to `genapic.h` (`5eb9c14324`).
- `ledger_check.py`: `OK X43-0109 rows=7`.

## Model record (from session transcript)

Checked from `PI_SESSION_FILE` (`/root/.omo/agent/sessions/--srv-lanes-XF43-0109--/2026-12-21T08-10-17-605Z_01a297a6-c085-7ddd-930c-c19233b62037.jsonl`): all assistant turns ran on `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`), with zero refusal fallbacks.

- Class check and caller tracing: `ai-gateway/gemini/gemini-4-neon`
- Source review and bug-class checklist (a-l): `ai-gateway/gemini/gemini-4-neon`
- Upstream and XSA/tracker duplicate check: `ai-gateway/gemini/gemini-4-neon`
- Ledger, gate check, and deliverable notes: `ai-gateway/gemini/gemini-4-neon`
