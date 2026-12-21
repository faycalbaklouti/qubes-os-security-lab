# Summary — XF44-0178 (Chunk X44-0178)

## Counts
- Functions reviewed: 10
- Clean: 8 (`cpu_has`, `boot_cpu_has`, `get_stack_page`, `get_cpu_info_from_stack`, `get_cpu_info`, `x86_bp_width`, `lgdt`, `lldt`)
- Lead: 0
- Unreachable: 2 (`lidt`, `ltr`)
- Not-built: 0

## Leads by confidence
- High: 0
- Medium: 0
- Low: 0

## Scope verification
- `cpufeature.h` (`G`), `current.h` (`G`), `debugreg.h` (`G`), and `desc.h` (`G`) match file-level class `G` because each contains at least one inline function invoked on guest- or PV64-stubdom-reachable paths.
- Within `desc.h`, `lidt` and `ltr` are strictly boot, AP-bringup, and S3-resume (`traps-setup.c`) and unreachable from guests, stub domains, or driver domains. Within `debugreg.h`, `x86_bp_width` is reached only by PV64 stub domains (`pv/emul-priv-op.c:350`), not HVM/PVH qubes.

## Verification
- `python3 /srv/lanes/xenwave/ledger_check.py X44-0178 LEDGER.tsv`: `OK X44-0178 rows=10`
- All 900 lines read in <=200-line chunks in source order; `LEDGER.tsv` and `LEDGER.times` appended incrementally per function.

## Model record
- Source review, caller/macro tracing, bug-class pass (a-l), XSA history verification, and report generation: `ai-gateway/gemini/gemini-4-neon` (`xhigh` reasoning; read-only audit, no submitted code or public prose produced).
