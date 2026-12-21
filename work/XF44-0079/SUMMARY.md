# Summary: Lane XF44-0079 (Chunk X44-0079)

Chunk: `X44-0079` | tree `r44` (Xen 4.22.0 + Qubes `main` queue) | class `G` (`G02 HVM emulation`) | `xen/arch/x86/x86_emulate/x86_emulate.c:8402-8696` (295 lines, 3 functions).

## Function Counts

| Category | Count | Functions |
|---|---:|---|
| Total functions | 3 | `x86_emul_rmw`, `build_assertions`, `x86_emulate_wrapper` |
| `clean` | 0 | - |
| `lead` | 1 | `x86_emul_rmw` (`8415-8618`) |
| `unreachable` | 1 | `build_assertions` (`8621-8639`) |
| `not-built` | 1 | `x86_emulate_wrapper` (`8646-8695`) |

## Reachability Note Verification (`scope.tsv`)

`scope.tsv` classifies `xen/arch/x86/x86_emulate/x86_emulate.c` as class `G` ("reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default"). Verified against `r44`:
- `x86_emul_rmw` (`built=yes`) is called solely by `hvmemul_rmw()` (`xen/arch/x86/hvm/emulate.c:1557,1568`) through `hvm_emulate_ops.rmw` (`hvm/emulate.c:2700`), which is reached by HVM and PVH guests (including driver domains such as `sys-net` and `sys-usb`) and not by PV64 stub domains (`pv/` never sets `.rmw`). The `scope.tsv` reachability note is accurate for this function.
- `build_assertions` (`built=no`) is a `static __init __maybe_unused` function containing only `BUILD_BUG_ON()` checks with zero callers; it is elided from `xen-syms`.
- `x86_emulate_wrapper` (`built=no`) is guarded by `#ifndef NDEBUG` (`8641`); Qubes `xen/.config:140` leaves `CONFIG_DEBUG` unset, causing `xen/include/xen/config.h:89` to define `NDEBUG`.

## Leads by Confidence

- **High defect / Low trigger under Qubes defaults:**
  - `X44-0079-01` (`xen/arch/x86/x86_emulate/x86_emulate.c:8615`): In `x86_emul_rmw()`'s `rmw_cmpccxadd` case (`8488-8515`), any exception caught by `invoke_stub()` jumps to `emulation_stub_failure:` (`8615-8616`), skips `put_stub(stub)`, and returns `X86EMUL_stub_failure` to `x86_emulate()` (`8136-8137`). `x86_emulate()`'s handler (`8391-8392`) then passes its own uninitialized `stub.func` (`NULL`) to `gprintk(XENLOG_INFO, "  stub: %15ph\n", stub.func)`, which unconditionally invokes `vsnprintf()` before log-level filtering (`console.c:1017`, holding `console_lock` with IRQs off) and dereferences `NULL` in `vsprintf.c:377`, causing a Ring-0 hypervisor panic instead of injecting `#UD` or crashing only the domain. Still unfixed in upstream Xen (`dev-qubes` `119f9b8f47`); absent in `r43` (Xen 4.19.6), while the identical variant in `xen/arch/x86/x86_emulate/fpu.c:x86emul_fpu` (`486-487`) is present in both `r43` and `r44`.

Additional non-security / out-of-chunk observations recorded in `CHECKLIST.md`:
- `LOCK` (`0xF0`) prefix before VEX `CMP<cc>XADD` is not rejected with `#UD` by `decode.c:1136`, `x86_emulate.c:6832`, or `x86_emul_rmw:8488` (emulation inaccuracy only, no host security impact).
- Xen never clears Intel `MSR_TEST_CTRL.SPLITLOCK_DETECT` (bit 29) at boot; if host BIOS/firmware enables it, cache-line-straddling guest RAM accesses in `x86_emul_rmw()` raise Ring-0 `#AC` (direct `fatal_trap` for non-stub `COND_LOCK`/`xchg`, or `emulation_stub_failure` -> NULL dereference for `rmw_cmpccxadd`).

## Model Record

- **Session model (from environment / transcript):** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`), no refusal fallback occurred.
- **Steps performed by `ai-gateway/gemini/gemini-4-neon (xhigh)`:**
  - Chunk metadata inspection, incremental per-function source review (`LEDGER.tsv`, `LEDGER.times`), and caller/input/check tracing in `r44`.
  - Bug-class checklist pass (`CHECKLIST.md`, classes a–l) and XSA history review.
  - Lead analysis (`FINDINGS.md`), upstream Xen git log duplicate check, `r43` comparison, tracker duplicate grep, and `xenidx.py` variant search.
  - Gate verification (`ledger_check.py`) and delivery of internal lane artifacts (`SUMMARY.md`, `STATUS`).
- No fix code, patches, or public prose were written in this lane.
