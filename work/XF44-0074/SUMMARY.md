# Summary: XF44-0074

Chunk: `X44-0074` (`r44`, class `G`, `G02 HVM emulation`) — `xen/arch/x86/x86_emulate/decode.c:1000-1928` (929 lines).

## Function Counts

- Functions: 1
- Clean: 0
- Lead: 1 (`x86emul_decode`, lines 1003-1928)
- Unreachable: 0
- Not-built: 0

## Leads by Confidence

- **High (`defect: high`, `trigger under Qubes defaults: high`) — known published XSA, unapplied in `r44` and `r43`**:
  - `X44-0074-01` (`xen/arch/x86/x86_emulate/decode.c:1021`): `pv_emulate_sw_interrupt()` (`emul-priv-op.c:1445-1460`) leaves `ctxt.ctxt.addr_size == 0` and `ctxt.ctxt.cpu_policy == NULL` when calling `x86_decode_insn()` -> `x86emul_decode()`. Causes deterministic single-vCPU 32-bit `RIP` truncation for `RIP >= 4 GiB`, ring-0 NULL pointer dereference in `decode_twobyte()` (`decode.c:783`, host DoS), and `ASSERT_UNREACHABLE()` at `decode.c:1123` (hard release-build `BUG()` in `r43` at `decode.c:1122`). Matches **XSA-551 / CVE-2026-142568** (tracked in `/srv/qubes-lab/tracker` as `#11327` `11327-05`), which is still unapplied in `r44` (4.22.0-1), `r43` (4.19.6-9), and `/srv/qubes-lab/repos/xen` (`dev-qubes` `119f9b8f47`).
- **Medium (`defect: medium`, `trigger under Qubes defaults: high` for BMI1/BMI2, `low` for `CMPccXADD`) — new architectural emulation defect (no host crash/isolation break)**:
  - `X44-0074-02` (`xen/arch/x86/x86_emulate/decode.c:1136`): `x86emul_decode()` checks `s->rex_prefix || s->vex.pfx` on VEX/XOP/EVEX prefixes but omits `s->lock_prefix`. Allows `LOCK` + BMI1/BMI2 `SrcMem` instructions to issue memory/MMIO reads before `#UD`, and allows `LOCK CMPccXADD` (`0xf0` + `VEX.66.0F38.E0..EF`) to execute instead of raising `#UD`. Still present in `r43`, `r44`, and upstream `HEAD` (`119f9b8f47`).
- **Medium (`defect: medium`, `trigger under Qubes defaults: medium`) — new architectural emulation defect (no host crash/cross-domain leak)**:
  - `X44-0074-03` (`xen/arch/x86/x86_emulate/decode.c:1185`): non-64-bit EVEX decoding preserves `s->evex.RX = 0` for `TwoOp` `#UD` checks, while `copy_EVEX()` (`x86_emulate.c:99-106`) only masks `(evex).reg |= 8` and omits `(evex).RX = 1`, causing 64-bit host stubs to read `ZMM16..ZMM23` instead of `ZMM0..ZMM7` for 32-bit guests executing 3-operand EVEX instructions with `EVEX.V' == 0`. Still present in `r43`, `r44`, and upstream `HEAD` (`119f9b8f47`).

## Scope Reachability Note Check

`scope.tsv` lists `xen/arch/x86/x86_emulate/decode.c` as reached only by HVM and PVH qubes. This is incomplete: PV64 domains (Qubes OS Linux stub domains `*-dm` for HVM qubes) directly reach `x86emul_decode()` via `pv_emulate_sw_interrupt()` (`emul-priv-op.c:1460`), `pv_emulate_privileged_op()` (`emul-priv-op.c:1393`), and `pv_ro_page_fault()` (`ro-page-fault.c:287`).

## Model Record

- Session model (all steps: source review, caller tracing, bug-class checklist, duplicate/r43/upstream/tracker/xenidx verification, and deliverable writing): `ai-gateway/gemini/gemini-4-neon:xhigh` (100% of assistant turns; no refusal fallback triggered; no subagents started).
