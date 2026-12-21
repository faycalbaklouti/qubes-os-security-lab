# Summary — XF43-0004 (Chunk X43-0004)

- Chunk: `X43-0004` | tree `r43` | class `G` | `xen/arch/x86/include/asm/xenoprof.h:1-95`
- Gate check: `python3 /srv/lanes/xenwave/ledger_check.py X43-0004 LEDGER.tsv` -> `OK X43-0004 rows=5` (exit 0)

## Counts

- functions: 5
- clean: 0
- lead: 0
- unreachable: 1 (`xenoprof_backtrace_supported`)
- not-built: 4 (`passive_domain_do_rdmsr`, `passive_domain_do_wrmsr`, `passive_domain_destroy`, `nmi_oprofile_send_virq`)

## Leads by confidence

None (0 leads).

## Key conclusions

- Under Qubes 4.3 defaults (`CONFIG_XENOPROF=y`, `CONFIG_PV32` unset), `xen/arch/x86/include/asm/xenoprof.h` compiles only one inline function (`xenoprof_backtrace_supported`, lines 48-51, returning constant `1`), which is reachable solely via `XENOPROF_set_backtrace` (`xen/common/xenoprof.c:932`) by dom0 as `xenoprof_primary_profiler` (`xen/common/xenoprof.c:666-669,734`).
- The four `#else` inline stubs (lines 64-81) are excluded by `#ifdef CONFIG_XENOPROF` (`built=no`); their active declarations (lines 56-60) resolve to `xen/arch/x86/oprofile/nmi_int.c` (audited in chunk `X43-0005`).
- `scope.tsv` reachability discrepancy: `HYPERVISOR_xenoprof_op` is PV-only (`xen/include/hypercall-defs.c:269`), `xenoprof_backtrace_supported` is gated by `xenoprof_primary_profiler` (dom0 only) rather than active/passive lists, and `scope.tsv` omits the non-hypercall HVM/PVH VMX/SVM and NMI include sites (`vmx.c:41`, `svm.c:39`, `traps.c:58`).
- The file is absent from `r44` and removed upstream in `QubesOS/xen` (`69e8aaf9cc`, "xen: Drop xenoprofile support").

## Model record

- Session model (from runtime environment and transcript; no refusal fallbacks occurred): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`)
- Source reading and caller tracing: `ai-gateway/gemini/gemini-4-neon`
- Per-function ledger (`LEDGER.tsv`, `LEDGER.times`): `ai-gateway/gemini/gemini-4-neon`
- Bug-class audit (`CHECKLIST.md`) and findings/duplicate checks (`FINDINGS.md`): `ai-gateway/gemini/gemini-4-neon`
- Verification (`ledger_check.py`) and summary (`SUMMARY.md`): `ai-gateway/gemini/gemini-4-neon`
- Patches or user-facing prose written: none (internal defensive source-audit lane only)
