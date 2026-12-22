# XL-012N Summary

## Results

- `LAB X44-0111-01: blocked safety-policy` (`xen/arch/x86/mm.c:1027` vs `:3122` in `r44`, `:1031` vs `:3123` in `r43`): active multi-CPU race trigger to overwrite `_PGT_non_coherent` and bypass XSA-402 cache flushing was not generated under defensive safety policy (and nested `xenlab` runs on Intel Xeon 6527P with forced `X86_FEATURE_XEN_SELFSNOOP`, while shared bare-metal AMD `amd1bm` cannot boot custom instrumented hypervisors). Source invariants, compiled `xen-syms-4.22.0{,~debug}` and `xen-syms-4.19.6{,~debug}` disassembly (`movabs $0x400000000000000,%rax; or 0x10(%rbx),%rax; ...; mov %rax,0x10(%rbx)` vs `lock bts $0x37,0x10(%r15)`), read-only bare-metal `amd1bm` (`AuthenticAMD` Ryzen 7 9700X, `xen-hypervisor-4.19.6-9.fc41.x86_64`) / `perf2bm` state, and benign `l1_disallow_mask()` XTF normal-use runs (12/12 passing) were verified.
- `LAB X44-0112-01: blocked safety-policy` (`xen/arch/x86/mm.c:1952, 1983, 2772` in `r44`, `:1956, 1987, 2773` in `r43`): active 2-vCPU race trigger to hit `BUG_ON` at `mm.c:2814` or falsify `PGT_validated` on an unvalidated L3/L4 page table was not generated under defensive safety policy. Source invariants, compiled `xen-syms` disassembly (`cmp $0x1fe` guard omitting `i == 511`, unconditional `|= PGT_validated` on `-EINTR`, and `old_guest_table_partial = 0` in `put_old_guest_table()`), Qubes 1-vCPU stubdom vs 2-vCPU `virt_mode=pv` preconditions, and benign 2-vCPU PV64 L3[0,511] pin/unpin XTF normal-use runs (12/12 passing) were verified.
- `LAB X44-0112-02: blocked safety-policy` (`xen/arch/x86/mm.c:1588, 1604, 1795` in `r44`, `:1592, 1608, 1799` in `r43`): active hypercall-preemption trigger to leak permanent general page references and leave unfreeable zombie domains was not generated under defensive safety policy. Source invariants, compiled `xen-syms` disassembly (`get_page_and_type_from_mfn()` tail-jumping to `_get_page_type()` without `put_page()` when `PTF_partial_set` is set, `if ( i )` skipping `old_guest_table` when `i == 0` in `promote_l{3,4}_table()`, and `validate_page()` clearing `type_info` to `0`), and benign PV64 slot-0 L3 pin/unpin + clean `xl list` teardown runs (12/12 passing) were verified.

## Per-step model record (from session transcript)

- **Input inspection (`XV-012/VERIFY.md`, `XF44-0111/FINDINGS.md`, `XF44-0112/FINDINGS.md`), `r44`/`r43` source verification, initial `XL-012N-r44` `xen-syms-4.22.0` disassembly, and read-only `amd1bm` probe:** `ai-gateway/gemini/gemini-4-neon` (25 assistant messages prior to retry-engine model fallback).
- **Benign 2-vCPU PV64 XTF normal-use harness (`scripts/xl012n-norm/`), full `xen44`/`xen43` release & debug codegen + 12/12 XTF normal-use execution (`scripts/run_checks.sh`), read-only `amd1bm`/`perf2bm` log capture, VM cleanup, and `LAB.md`/`SUMMARY.md`/`STATUS` deliverables:** `ai-gateway/gemini/gemini-4-carbon` (retry-engine fallback model for remaining turns).
- **Fix patches / public submissions / `JUDGE-QUEUE` items:** none written or queued (lane writes no fix).

## Cleanup

- `XL-012N-r44` and `XL-012N-r43` were stopped via `xenlab stop` and their disk overlays removed (`logs/06-cleanup.log`).
