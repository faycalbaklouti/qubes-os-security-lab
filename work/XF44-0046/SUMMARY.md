# Summary: XF44-0046 (Chunk X44-0046)

Chunk: `X44-0046` | tree `r44` | class `G` | `xen/arch/x86/hvm/svm/svm.c:1-1463` (1,463 lines, 52 functions)

## Counts

- Functions audited: 52
- `clean`: 30
- `lead`: 3
- `unreachable`: 19
- `not-built`: 0
- `ledger_check.py`: `OK X44-0046 rows=52`

## Reachability Note Check (`scope.tsv`)

`scope.tsv` describes `xen/arch/x86/hvm/svm/svm.c` as reached by every HVM or PVH qube. Two corrections apply to `svm.c:1-1463`:
- PV64 stub domains also reach this chunk on AMD hosts directly via `svm_load_segs_prefetch()` (`svm.c:1452`, called from `domain.c:2154`) and indirectly into `svm_inject_event()` (`svm.c:1233`) via `XEN_DMOP_inject_event` (`dm.c:302` -> `hvm.c:545`).
- 19 of the 52 functions in lines 1-1463 are boot, CPU hotplug, domain/vCPU lifecycle, or dom0-only (`XSM_PRIV`) and are unreachable by untrusted domains under Qubes defaults.

## Leads by Confidence

### High defect / Low trigger under Qubes defaults

1. **`X44-0046-01`** (`xen/arch/x86/hvm/svm/svm.c:241`, `svm_intercept_msr`): Masks `msr &= 0x1fff` before `monitored_msr(d, msr)`, checking the low MSR bitmap instead of the high bank for `0xc0000000..0xc0001fff` and dropping intercepts on monitored high MSRs. Unfixed upstream; identical in `r43`; requires dom0-only `vm_event` MSR monitoring.
2. **`X44-0046-02`** (`xen/arch/x86/hvm/svm/svm.c:260`, `svm_enable_msr_interception`): Clear dom0-only bug. Calls `svm_intercept_msr(v, msr, MSR_INTERCEPT_WRITE)` for any `monitor_bitmap_for_msr`-accepted MSR, causing an unconditional release-build `BUG_ON(msr_bit == NULL)` at `svm.c:240` for `0x40000000..0x40001fff` and clearing read intercepts for `0xc0000000..0xc0001fff`. Unfixed upstream; identical in `r43`; dom0-only (`XSM_PRIV`).
3. **`X44-0046-03`** (`xen/arch/x86/hvm/svm/svm.c:1272`, `svm_inject_event`): Compromised PV64 stubdom `XEN_DMOP_inject_event` reaches `svm_inject_event()` unvalidated, triggering debug-only host `ASSERT` crashes (`svm.c:1272`, `svm.c:1352`; partial duplicate of tracker-only `EXP-U19-05`), while `svm.c:1335-1339` also forces `X86_ET_EXT_INTR`/`X86_ET_NMI` into `X86_ET_HW_EXC` on AMD SVM (`VMEXIT_INVALID` -> `domain_crash()` on target HVM guest on release builds). Unfixed upstream; same logic in `r43`.

## Model Record

- Finding, source review, bug-class audit, duplicate/variant checks, and lane deliverables (`LEDGER.tsv`, `LEDGER.times`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`). No fix code or public user-facing prose was written.
