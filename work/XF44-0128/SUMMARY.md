# Summary: XF44-0128 (Chunk X44-0128)

Chunk: `X44-0128` | tree `r44` (Xen `RELEASE-4.22.0` + `qubes-vmm-xen` `main` `9b0525df4bcc`) | class `G` (`G06 memory ops`) | `xen/arch/x86/x86_64/compat/mm.c:1-337` (`337` lines, `2` functions)

## Counts

| Metric | Count |
|---|---:|
| Functions | 2 |
| Clean | 2 |
| Lead | 0 |
| Unreachable | 0 |
| Not-built | 0 |

`ledger_check.py X44-0128 LEDGER.tsv`: `OK X44-0128 rows=2` (exit 0).

## Leads by Confidence

- High: 0
- Medium: 0
- Low: 0

No security leads were found under the Qubes OS threat model.

## Scope, Parity, and Non-Security Code Notes

- **`scope.tsv` reachability check**: Class `G` is accurate because HVM and PVH qubes (including HVM PCI driver domains such as `sys-net` and `sys-usb`) reach both `compat_arch_memory_op` (`hvm_memory_op` -> `compat_memory_op` -> `compat_arch_memory_op`) and `compat_mmuext_op` via `call_handlers_hvm32` when making hypercalls or `compat_multicall` at CPL 0 in non-64-bit mode. However, the generic `G06` note in `scope.tsv` is inaccurate where it says "for every qube" and lists `XENMEM_access_op`, `p2m`, `HAP`, `altp2m`, and `nested p2m`: PV64 domains (including Qubes' PV64 Linux stub domains) never reach `compat/mm.c` because `CONFIG_PV32` is unset in `xen/.config`, `XENMEM_access_op` is handled in `compat_memory_op` (`xen/common/compat/memory.c:383-399`), and `compat/mm.c` contains only 32-bit compat wrappers for architecture `XENMEM_*` sub-ops and `mmuext_op`.
- **Tree parity**: `xen/arch/x86/x86_64/compat/mm.c` is byte-identical across `r44` (`4.22.0-1`), `r43` (`4.19.6-9`), and upstream `QubesOS/xen` `dev-qubes` (`119f9b8f47a2`).
- **Non-security code notes (dom0 / `CONFIG_PV32=y` only, documented in `FINDINGS.md`)**:
  1. `xen/arch/x86/x86_64/compat/mm.c:307`: `mcs->compat_call.args[1] += count - i;` updates the wrong member of the `struct mc_state` union (`leftover from commit ca938d8cc6d3`, May 2007), so `xlat_multicall_entry(mcs)` in `compat_multicall` overwrites it with `mcs->call.args[1]`, silently dropping `count - 341` trailing `mmuext_op` entries when `count > 341` preempts mid-batch inside a compat multicall.
  2. `xen/arch/x86/x86_64/compat/mm.c:300-310`: incomplete XSA-45 batch-continuation handling (`commit a3e049f8e86f`) when `arg1 == MMU_UPDATE_PREEMPTED` drops `count - 341` trailing entries if the 341st entry of a `count > 341` call finishes with `rc == 0` while setting `curr->arch.old_guest_table != NULL`, and calls `domain_crash(current->domain)` via `hypercall_xlat_continuation` if `i == 0` with caller-set `MMU_UPDATE_PREEMPTED` when a pre-existing `old_guest_table` preempts in `put_old_guest_table(curr)`. Under Qubes defaults (`CONFIG_PV32=n`, `CONFIG_XSM=n`), `do_mmuext_op` rejects all untrusted HVM/PVH callers at `xen/arch/x86/mm.c:3495-3509` before any continuation can be created.

## Models Used (from Session Transcripts)

- **Attempt 1 (`/srv/lanes/XF44-0128/attempt-1/out.jsonl`)**:
  - Source review and incremental `LEDGER.tsv` / `LEDGER.times` generation: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, 29 completed assistant turns; attempt 1 then terminated after 20 consecutive upstream 502 proxy errors).
- **Attempt 2 — resumed session (`/srv/lanes/XF44-0128/out.jsonl`, session `01a29677-e374-7bc0-ae51-4c75728e26fc`)**:
  - Independent source re-verification, caller/callee tracing, XSA/git history check, and `r43`/`dev-qubes` diffing: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, 14 completed assistant turns) and `ai-gateway/gemini/gemini-4-carbon` (automatic retry-engine fallback after `gemini-4-neon` error).
  - Bug-class audit (`CHECKLIST.md`), `xenidx.py` variant search, `FINDINGS.md`, `SUMMARY.md`, `ledger_check.py` verification, and `STATUS`: `ai-gateway/gemini/gemini-4-carbon`.
- No submitted patches or public user-facing prose were written by this finder lane.
