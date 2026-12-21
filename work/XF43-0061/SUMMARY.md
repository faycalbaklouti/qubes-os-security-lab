# Summary — XF43-0061 (Chunk X43-0061)

- **Chunk:** `X43-0061` | tree `r43` (Xen 4.19.6 + `release4.3` rel 9) | class `G` | `xen/lib/muldiv64.c:1-44`
- **Counts:**
  - `functions`: 1
  - `clean`: 1 (`muldiv64`)
  - `lead`: 0
  - `unreachable`: 0
  - `not-built`: 0
- **Leads by confidence:**
  - `high`: 0
  - `medium`: 0
  - `low`: 0
  - None.

## Scope and Reachability Note

`scope.tsv:372` classifies `xen/lib/muldiv64.c` as class `G` (accurate), with the generic `G10` description. Against the `r43` source:
- Only **HVM** domains (such as `sys-net`, `sys-usb`, and HVM AppVMs/StandaloneVMs) reach `muldiv64()` via PIT/speaker I/O ports `0x40-0x43` and `0x61` (`libxl_x86.c:11` sets `XEN_X86_EMU_PIT` -> `xen/arch/x86/emul-i8254.c:64` `get_count()`).
- **PVH** qubes (`libxl_x86.c:16`, `XEN_X86_EMU_LAPIC` only) and **PV stub domains** (`libxl_x86.c:19`, `emulation_flags = 0`; `xen/arch/x86/domain.c:821-822` grants `XEN_X86_EMU_PIT` on PV only to dom0) do not reach `muldiv64()`.
- The other two x86 callers (`xen/arch/x86/time.c:342` `calibrate_tsc()` and `time.c:1147` `calibrate_apic_timer()`) are `__init` boot-only.

## Key Verification Facts

- Under `r43/xen/.config` (`CONFIG_X86=y`, `CONFIG_X86_64=y`, no LTO), `xen/lib/muldiv64.c` compiles only the `#ifdef CONFIG_X86` inline-asm branch (`mulq %1; divq %2` with `"+a"(a)`, `"rm"((uint64_t)b)`, `"rm"((uint64_t)c)`, clobber `"rdx"`) as an out-of-line 18-byte object (`lib/muldiv64.o`, `meta/r43/build/dwarf-functions.tsv:13315`).
- In `get_count()`, `b = PIT_FREQ` (`1193182`) and `c = SYSTEM_TIME_HZ` (`1000000000ULL`) are compile-time constants with `0 < b < c`. For every `uint64_t a` (even wrapped up to `UINT64_MAX`), `high64(a * b) <= 1193181 < c` and `c != 0`, so `divq` cannot raise `#DE`.
- Both `__init` callers guard `actual > target` (and `calibrate_apic_timer()` right-shifts both operands to fit `uint32_t`, keeping `c >= 1` and `b <= c`).
- `ledger_check.py X43-0061 LEDGER.tsv` passed (`OK X43-0061 rows=1`).

## Model Record (from session transcript)

- Source review, caller/reachability tracing, bug-class checklist, duplicate/`r44` comparison, and lane deliverables (`LEDGER.tsv`, `LEDGER.times`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`). No refusal-fallback model was invoked; no submitted patches or user-facing public prose were written.
