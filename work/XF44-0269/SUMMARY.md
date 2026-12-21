# Summary: XF44-0269 (Chunk X44-0269)

Chunk: `X44-0269` | tree `r44` | class `G` | `xen/arch/x86/cpu/mcheck/mce.h:1-248;xen/arch/x86/cpu/mcheck/mce_amd.c:1-342` (590 lines, 14 functions)

## Counts

| Metric | Count |
|---|---:|
| Functions | 14 |
| Clean | 3 |
| Lead | 0 |
| Unreachable | 11 |
| Not-built | 0 |

## Leads by Confidence

- High: 0
- Medium: 0
- Low: 0

No security leads were found.

## Scope, Tree, and Gate Notes

- `scope.tsv` reachability check:
  - `xen/arch/x86/cpu/mcheck/mce.h` (class `G`) is accurate: `mce_vendor_bank_msr()`, `mce_bank_msr()`, and `vmce_has_lmce()` are reached by HVM, PVH, and PV64 stub-domain guests through `guest_rdmsr()`/`guest_wrmsr()` (`msr.c`) and `vmce_rdmsr()`/`vmce_wrmsr()` (`vmce.c`). `mca_rdmsr()` is host-MCE/dom0-only.
  - `xen/arch/x86/cpu/mcheck/mce_amd.c` (class `G`) is inaccurate at runtime: `vmce_amd_rdmsr()` and `vmce_amd_wrmsr()` are statically referenced by `bank_mce_rdmsr()`/`bank_mce_wrmsr()` (`vmce.c:152,287`), but `guest_rdmsr()`/`guest_wrmsr()` (`msr.c:216-224,538-544`) never dispatch `MSR_F10_MC4_MISC1..3`, `mce_vendor_bank_msr()` rejects `MSR_P5_MC_*` and `0x280..0x29f` on AMD/Hygon, and `bank_mce_rdmsr()`/`bank_mce_wrmsr()` handle all `0x400..0x47f` MSRs before `default:`. All other 8 functions in `mce_amd.c` are host CPU boot/resume or host `#MC`/dom0-only `do_mca` handlers, so `mce_amd.c` is effectively `D0`/`BOOT` at runtime.
- Non-security host-only bugs noted in `FINDINGS.md`:
  - `mce_amd.c:330` (`amd_mcheck_init`): writes Intel `MSR_PPIN_CTL` (`0x4e`) instead of AMD `MSR_AMD_PPIN_CTL` (`0xc00102f0U`) via `wrmsr_safe()` (present in `r43`, `r44`, and upstream `dev-qubes`; host boot/resume only).
  - `mce_amd.c:100,113-114,139-140` (`mc_ec2type`, `mc_amd_recoverable_scan`, `mc_amd_addrcheck`): `BUG()` on non-compound AMD MCA error codes (host `#MC`/dom0-only; already reported on `xen-devel` 2026-10..12).
- Tree comparison (`r43` vs `r44` vs upstream `QubesOS/xen` `dev-qubes`):
  - `mce.h` differs from `r43` only in header include ordering/addition of `<asm/msr.h>`.
  - `mce_amd.c` differs from `r43` only in `rdmsr_safe(..., &val)` pointer argument, `default: break;`, and `bsp` vs `c == &boot_cpu_data` in `amd_mcheck_init()`. Upstream `dev-qubes` has only one subsequent cleanup commit (`328c07bd1a x86/MCE: purge mce_amd.h`).
- Ledger gate: `python3 /srv/lanes/xenwave/ledger_check.py X44-0269 LEDGER.tsv` passed (`OK X44-0269 rows=14`).
- Execution host: `qubes-lab-aws2` (`boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636`).

## Models Used (from Session Transcript)

All steps in this lane ran on `ai-gateway/gemini/gemini-4-neon` (`PI_REASONING_LEVEL=xhigh`; verified from the session JSONL transcript, with zero refusal fallbacks):
- Setup, metadata inspection, and source-order function audit (`LEDGER.tsv`, `LEDGER.times`): `ai-gateway/gemini/gemini-4-neon`
- Bug-class checklist pass (`CHECKLIST.md`) and `scope.tsv` reachability verification: `ai-gateway/gemini/gemini-4-neon`
- `r43`/upstream/tracker comparison and findings write-up (`FINDINGS.md`): `ai-gateway/gemini/gemini-4-neon`
- Ledger validation (`ledger_check.py`), summary (`SUMMARY.md`), and `STATUS`: `ai-gateway/gemini/gemini-4-neon`
