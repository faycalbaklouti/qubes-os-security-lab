# Summary -- XF44-0337 (Chunk X44-0337)

Reviewed all 35 functions across `xen/arch/x86/mpparse.c:1-1110` (29 functions) and `xen/arch/x86/numa.c:1-128` (6 functions) in the `r44` Xen tree (Xen 4.22.0 + qubes-vmm-xen `main` queue), verified reachability classes against Qubes OS 4.4 defaults (`!CONFIG_XSM`, `!CONFIG_PV_SHIM_EXCLUSIVE`, `!CONFIG_DEBUG`), checked the newest upstream `dev-qubes` tree (`119f9b8f47`) and `r43` (Xen 4.19.6), and verified `LEDGER.tsv` with `ledger_check.py` (`OK X44-0337 rows=35`).

## Counts

| Metric | Count |
|---|---:|
| Total functions | 35 |
| `clean` | 2 |
| `lead` | 2 (1 security lead, 1 dom0-only `code-note`) |
| `unreachable` | 31 (27 boot/firmware-only, 4 dom0-only) |
| `not-built` | 0 |
| Class changes total | 8 (3 `BOOT` -> `G`, 5 `BOOT` -> `D0`) |

## Class changes (`CLASS.md`)

- **Moved `BOOT` -> `G` (3 functions):** `mp_find_ioapic` (`mpparse.c:851-865`), `highest_gsi` (`mpparse.c:913-920`), `io_apic_gsi_base` (`mpparse.c:922-925`). All three are reachable pre-XSM from any unprivileged PVH, HVM, or PV64 guest via `__HYPERVISOR_domctl(XEN_DOMCTL_gsi_permission)` (`xen/common/domctl.c:538-542` -> `xen/arch/x86/domctl.c:302` -> `gsi_2_irq()` at `xen/arch/x86/io_apic.c:997-1014`, before `xsm_irq_permission(XSM_PRIV)` at `arch/x86/domctl.c:309`).
- **Moved `BOOT` -> `D0` (5 functions):** `MP_processor_info_x` (`mpparse.c:134-202`), `mp_register_lapic` (`mpparse.c:806-825`), `mp_unregister_lapic` (`mpparse.c:827-839`), `mp_register_gsi` (`mpparse.c:1038-1108`), and `arch_numa_disabled` (`numa.c:44-47`). All five have runtime dom0-only entry points (`XENPF_cpu_hotadd`, `PHYSDEVOP_setup_gsi`, or PVH hardware-domain `vioapic_hwdom_map_gsi`).
- **Remaining `BOOT` (27 functions):** 22 in `xen/arch/x86/mpparse.c` and 5 in `xen/arch/x86/numa.c`, all `__init` or static helpers called exclusively during early boot and firmware table parsing.

## Leads (`FINDINGS.md`)

| Lead | Location | Kind | Defect / Trigger under Qubes defaults | Confidence | Notes |
|---|---|---|---|---|---|
| `X44-0337-01` | `xen/arch/x86/mpparse.c:862` | security (`G`) | `medium` / `medium` | high | Un-rate-limited `printk(KERN_ERR)` in `mp_find_ioapic()` reachable pre-XSM from any guest via `XEN_DOMCTL_gsi_permission` on GSI holes (or `nr_ioapics == 0`); pre-XSM call in `arch/x86/domctl.c:302` and this printk were previously noted in `XF44-0005-04` (`XV-001B`) and `XF44-0018-01`; `r44`/upstream only (`r43` unaffected). |
| `X44-0337-02` | `xen/arch/x86/mpparse.c:1080` | `code-note` (`D0`) | `low` / `low` | high | `mp_register_gsi()` accesses `irq_to_desc(gsi)->lock` without checking `gsi < nr_irqs_gsi` or `nr_irqs`; heap OOB in PVH dom0 if `nr_irqs` is capped below `highest_gsi() + 1` on Xen cmdline (not triggered under Qubes defaults). |

## Model record

From the session transcript (`/root/.omo/agent/sessions/--srv-lanes-XF44-0337--/2026-12-21T07-34-00-431Z_01a29785-87ef-7dd7-8814-36bebb34470b.jsonl`):
- Every step (input inspection, caller tracing, class check, 35-function source audit, ledger generation, bug-class checklist, duplicate and variant search, and report writing): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`). No refusal fallback occurred.
- Models used: `ai-gateway/gemini/gemini-4-neon` (all steps).
