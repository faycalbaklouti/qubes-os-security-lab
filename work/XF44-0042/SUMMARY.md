# Summary — Chunk X44-0042 (`r44`)

## Scope and Reachability
- Chunk: `X44-0042` (`r44`, class `G`, 1,042 lines, 31 functions):
  - `xen/arch/x86/hvm/rtc.c:1-928` (27 functions)
  - `xen/arch/x86/hvm/stdvga.c:1-114` (4 functions)
- `scope.tsv` reachability check: `scope.tsv` says both files are "reached by every HVM or PVH qube", which is inaccurate. Under Qubes OS defaults, `tools/libs/light/libxl_x86.c:10-17` sets `XEN_X86_EMU_RTC` and `XEN_X86_EMU_VGA` only for HVM domains (`XEN_X86_EMU_ALL & ~XEN_X86_EMU_VPCI`), whereas PVH domains get only `XEN_X86_EMU_LAPIC`. Both `rtc_init()` (`rtc.c:848`) and `stdvga_init()` (`stdvga.c:94`) return early for PVH guests. Under Qubes defaults these files are reached only by HVM qubes (including default PCI driver domains `sys-net` and `sys-usb`, forced to `virt_mode="hvm"` in `qubes-core-admin/qubes/vm/qubesvm.py:261-263`) and their stub domains (`rtc_reset()` via `HVM_PARAM_ACPI_S_STATE=3`; buffered ioreq ring consumption for `stdvga_mem_write()`).

## Counts (`LEDGER.tsv`)
- Functions reviewed: 31
- `clean`: 24
- `lead`: 2 (`rtc_ioport_write`, `rtc_ioport_read`, both part of single defect `X44-0042-01`)
- `unreachable`: 5 (`rtc_save`, `rtc_load`, `__hvm_register_RTC_save_and_restore`, `hw_rtc_io`, `stdvga_mem_read`)
- `not-built`: 0
- Distinct leads in `FINDINGS.md`: 1 (`X44-0042-01`)
- `ledger_check.py`: `OK X44-0042 rows=31`

## Leads by Confidence

### Medium defect / High trigger under Qubes defaults
- `X44-0042-01` (`xen/arch/x86/hvm/rtc.c:659`, also `rtc.c:488`): Missing `array_index_nospec()` on guest-controlled `s->hw.cmos_index` (`0..127`) indexing `s->hw.cmos_data[14]` in `rtc_ioport_read()` and `rtc_ioport_write()`, despite `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` (`xen/.config:70`) and consistent use of `array_index_nospec()` in sibling HVM devices (`vioapic.c`, `hpet.c`, `vlapic.c`, `vmsi.c`). Present identically in `r43`, `r44`, and newest upstream `dev-qubes` (`119f9b8f47`).

## Model Record (from session transcript)
- Source reading, per-function ledger audit, bug-class checklist, variant search, duplicate check, and internal lane reports (`LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; all assistant messages in the session transcript, zero refusal fallbacks).
- No patches, upstream prose, or user-facing docs were written (defensive source review only).
