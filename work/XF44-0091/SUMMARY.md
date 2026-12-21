# Summary — XF44-0091

Chunk: `X44-0091` (`r44`, class `G`, `xen/arch/x86/traps.c:1479-2689`, 1,211 lines, 27 functions)

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 27 |
| `clean` | 19 |
| `lead` | 2 |
| `unreachable` | 5 |
| `not-built` | 1 |

Breakdown:
- `lead` (2): `entry_from_pv`, `handle_eretu_event`
- `unreachable` (5): `do_early_page_fault` (early BSP `__init`), `io_check_error` (hardware ISA/LPC IOCK# on port `0x61`), `unknown_nmi_error` (platform hardware unknown NMI on BSP), `set_nmi_callback` (boot/dom0/crash internal only), `unset_nmi_callback` (zero callers in tree)
- `not-built` (1): `check_ist_exit` (`#ifdef CONFIG_DEBUG`, off in Qubes `xen/.config`)
- `clean` (19): `handle_ldt_mapping_fault`, `handle_gdt_ldt_mapping_fault`, `__page_fault_type`, `spurious_page_fault`, `fixup_page_fault`, `handle_PF`, `handle_PF_IDT`, `pci_serr_nmicont`, `nmi_hwdom_report`, `pci_serr_error`, `do_nmi`, `nmi_check_continuation`, `trigger_nmi_continuation`, `do_device_not_available`, `handle_DB`, `handle_DB_IDT`, `do_entry_CP`, `asm_domain_crash_synchronous`, `entry_from_xen`

Note on `scope.tsv`: `scope.tsv` correctly classifies `xen/arch/x86/traps.c` as `G` for PV64 stub domains; in addition, passed-through PCI devices in driver domains (`sys-net`, `sys-usb`) can potentially trigger `do_nmi` -> `pci_serr_error` -> `nmi_hwdom_report` / `trigger_nmi_continuation` / `nmi_check_continuation` / `pci_serr_nmicont`, which under Qubes release default `opt_nmi="dom0"` (`traps.c:64`) forward to dom0 and defer logging without panicking.

## Leads by Confidence

| Lead ID | Location | Summary | Defect | Trigger (Qubes defaults) | Duplicate status |
|---|---|---|---|---|---|
| `X44-0091-02` | `xen/arch/x86/traps.c:2578` | `handle_eretu_event()` reverses `*cpu_regs_fred_info(regs) = *cpu_regs_fred_info(gregs)`, leaking stale per-CPU event data (`%cr2`, `#DB`, NMI, `XFD_ERR`) across PV64 domains (including PV dom0) on ERETU `#PF` | high | high (default on AMD FRED CPUs; opt-in `fred=1` on Intel) | Duplicate of `EXP-U56-F01` (`tracker/work/EXP-U56-ver/SUMMARY.md`); still unfixed in upstream `dev-qubes` `119f9b8f47` |
| `X44-0091-01` | `xen/arch/x86/traps.c:2458` | `entry_from_pv()` clears `X86_EFLAGS_IF` on FRED `SYSENTER` (`case 2`), and `eretu_exit_to_guest` returns to Ring-3 PV64 guest with hardware interrupts disabled (pCPU hang on release / `ASSERT` panic on debug) | high | low (requires Intel FRED + opt-in `fred=1`; AMD Long Mode raises `#UD` on `SYSENTER`) | Duplicate of `EXP-U71/finding-01` and `X44-0014-01`; still unfixed in upstream `dev-qubes` `119f9b8f47` |

Both leads are confirmed duplicates of earlier lanes (`EXP-U56-F01`, `EXP-U71/finding-01`, `X44-0014-01`); per the no-duplicate-submission and source-review-only rules, nothing was queued to `JUDGE-QUEUE` and no proof folder was created.

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0091 LEDGER.tsv`: `OK X44-0091 rows=27`
- `LEDGER.times`: 27 sequential UTC timestamps recorded during per-function audit.
- Deliverables synced to `/srv/qubes-lab/runs/completion-20261212/XF44-0091/` on `aws`.

## Model Record

Measured from session transcript `/root/.omo/agent/sessions/--srv-lanes-XF44-0091--/2026-12-21T01-29-57-055Z_01a29638-3a3f-73f6-af4f-d8d1ff03f3e0.jsonl`:

| Model | Steps |
|---|---|
| `ai-gateway/gemini/gemini-4-neon` (`xhigh`) | Full sequential source audit of all 27 functions (`LEDGER.tsv`, `LEDGER.times`), bug-class review (`CHECKLIST.md`), variant searches (`xenidx.py`), upstream/tracker/r43 duplicate checks, lead write-up (`FINDINGS.md`), `ledger_check.py` validation, `SUMMARY.md`, and `STATUS` (zero refusal fallbacks; internal lane records only, no submitted code or public prose written) |
