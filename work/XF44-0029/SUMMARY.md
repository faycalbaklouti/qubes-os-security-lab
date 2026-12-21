# XF44-0029 Summary — Chunk X44-0029

- **Chunk:** `X44-0029` | **Tree:** `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue) | **Class:** `G` (`G02 HVM emulation`)
- **Files reviewed:** `xen/arch/x86/cpuid.c:1-544` (3 functions), `xen/arch/x86/emul-i8254.c:1-675` (24 functions) — 1,219 lines total
- **Model used:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`) for all steps (source review, caller tracing, bug-class pass, ledger verification)

## Function Verdict Counts

| Category | Count |
|---|---:|
| Total functions | 27 |
| `clean` | 20 |
| `lead` | 0 |
| `unreachable` | 7 |
| `not-built` | 0 |

Unreachable (7): `recheck_cpu_features` (host boot/hotplug/S3 resume), `pit_save`, `pit_check`, `pit_load` (dom0-only `XEN_DOMCTL_{get,set}hvmcontext`), `__hvm_register_PIT_save_and_restore` (`__initcall` at boot), `pit_init` (dom0 `XEN_DOMCTL_createdomain`), `pit_deinit` (domain destruction teardown).

## Leads by Confidence

- **High:** 0
- **Medium:** 0
- **Low:** 0

## Key Notes

1. **`scope.tsv` reachability corrections:**
   - `xen/arch/x86/cpuid.c`: in addition to HVM and PVH qubes, `guest_cpuid` and `cpuid_hypervisor_leaves` are reached by PV64 stub domains via `emulate_forced_invalid_op` (`xen/arch/x86/pv/emul-inv-op.c:55`) and `x86emul_cpuid` (`xen/arch/x86/pv/emul-priv-op.c:1356`).
   - `xen/arch/x86/emul-i8254.c`: under Qubes defaults (`libxl_x86.c:9-23`, `xen/arch/x86/domain.c:753-873`), `X86_EMU_PIT` is enabled for HVM domUs and PV dom0, **not** for PVH AppVMs (`X86_EMU_LAPIC` only) or PV64 stub domains (`emulation_flags = 0`, returning `~0` immediately in `pv_pit_handler`). HVM qubes (`sys-net`, `sys-usb`, user HVMs) reach the PIT/speaker handlers directly, and an HVM stubdom can indirectly invoke `pit_reset` on its target HVM guest via `HVMOP_set_param(HVM_PARAM_ACPI_S_STATE=3)`.
2. **Non-security dom0 bug noted (not a lead):** `pit_stop_channel0_irq` (`xen/arch/x86/emul-i8254.c:404`) tests `has_vpit(current->domain)` instead of `has_vpit(vpit_domain(pit))`. Guest HPET MMIO writes always have `current->domain == vpit_domain(pit)`, so there is no guest-triggerable security impact, but a PVH dom0 restoring an HVM guest via `hpet_load` -> `hpet_set_timer` (`hpet.c:699`) will silently skip stopping the target domain's PIT channel 0 timer.
3. **Validation:** `python3 /srv/lanes/xenwave/ledger_check.py X44-0029 LEDGER.tsv` passed (`OK X44-0029 rows=27`).
