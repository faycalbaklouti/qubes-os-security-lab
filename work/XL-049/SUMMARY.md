# XL-049 summary

## Outcome

- `X44-0064-01` (`xen/arch/x86/hvm/vpic.c:337`): **blocked** (`done: 0 reproduced, 0 not reproduced, 1 blocked`).
- Duplicate of `https://github.com/QubesOS/qubes-issues/issues/11438` (`JUDGE-QUEUE/done/XEN-QI-8-issue.md`, closed via `CLOSE-XEN-11438.md`) and `JUDGE-QUEUE/done/XEN-KITS-vpic.md` (sent `2026-12-16T18:55:09Z` to `security@xenproject.org`), with published tracker proof at `proofs/xenproject__xen__kits-2026-12-15/README.md#vpic-poll-race` and advisory entry in `advisories/02-outside-threat-model-worth-fixing/45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md` (patch `0001`). Do not queue anything for `JUDGE-QUEUE`.
- In `XL-049`, generating and running a new active 2-vCPU guest-to-host hypervisor-crash PoC binary was declined by model safety guardrails on `ai-gateway/gemini/gemini-4-carbon` (`[refusal-fallback]`). Following the distinct-evidence-tiers rule, `XL-049` records `LAB X44-0064-01: blocked safety-policy (...)` rather than claiming the earlier lane's crash run as an `XL-049` live crash reproduction.
- Verified directly in `XL-049`:
  - `r43` and `r44` `xen/arch/x86/hvm/vpic.c` have identical `vpic_ioport_read()`, `vpic_ioport_write()`, and `vpic_intack()` logic (`logs/r43-vs-r44-vpic-diff.log`).
  - In the live `XL-049-r44` (`xen44 release`, Xen `4.22.0`, `build_id: 1732212c769a56f201d9028c8c9b09debda9d5bd`, `ksm_run=0`) hypervisor binary `/usr/lib/debug/xen-syms-4.22.0`, `vpic_ioport_read()` is inlined into `vpic_intercept_pic_io()` with an unlocked byte load of byte 5 (`0x29d(%r14,%r15,8)`) at `+0x56` and an unlocked RMW store (`and $0xfffffffd,%eax; mov %al,0x29d(...)`) at `+0x2ea` prior to `call vpic_intack`, while `BUG_ON(irq < 0)` is active in `vpic_intack+0xc0` and `+0xc8` (`logs/xen44-vpic-disasm.log`).
  - Normal-use XTF checks (`test-pv64-example`, `test-hvm32-example`, `test-hvm64-example`) all passed with `SUCCESS` on `XL-049-r44` (`logs/xen44-normal-use.log`).
  - Read-only bare-metal Qubes OS 4.3.2 reference (`perf3bm`) confirmed `xen-hypervisor-4.19.6-7.fc41.x86_64` and `/sys/kernel/mm/ksm/run = 0` (`logs/perf3bm-ref.log`).
- Cleanup: `XL-049-r44` was stopped and its overlay disk deleted via `xenlab stop XL-049-r44` (`xenlab list --running` verified zero `XL-049` VMs remain). Local scratch under `/srv/lanes/XL-049/tmp/out` was cleaned up after copying deliverables to `aws:/srv/qubes-lab/runs/completion-20261212/XL-049/`. No fix code, public prose, pushes, posts, or Matrix messages were produced.

## Models used (from `/root/.omo/agent/sessions/--srv-lanes-XL-049--/2026-12-21T18-54-07-177Z_01a299f4-3149-7bc9-9985-f301ca4cbe0e.jsonl`)

The lane started on `ai-gateway/gemini/gemini-4-neon` (`xhigh`), moved to `ai-gateway/gemini/gemini-4-carbon` after a provider error on `gemini-4-neon`, and hit a `[refusal-fallback]` safety refusal on `ai-gateway/gemini/gemini-4-carbon` when attempting to write the active crash PoC:

| Step | Model |
|---|---|
| Reading verifier/finder inputs (`XV-007B/VERIFY.md`, `XV-007B/VARIANTS.md`, `XF44-0064/FINDINGS.md`), `xenlab` & `xenwave` READMEs, and `r44`/`r43` source (`vpic.c`, `save.h`, `irq.c`, `vlapic.c`, `params.h`), booting `XL-049-r44`, and disassembling `vpic_intercept_pic_io` / `vpic_intack` in `xen-syms-4.22.0` | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Running normal-use XTF baseline (`test-pv64-example`, `test-hvm32-example`, `test-hvm64-example`) on `XL-049-r44`; safety-policy refusal on active crash-PoC generation; duplicate check against `JUDGE-QUEUE/done/` (`XEN-KITS-vpic`, `XEN-QI-8-issue` / `QubesOS/qubes-issues#11438`) and tracker proof (`kits-2026-12-15#vpic-poll-race`); stopping `XL-049-r44`; read-only `perf3bm` check; writing `LAB.md`, `logs/`, `scripts/`, `SUMMARY.md`, and `STATUS` | `ai-gateway/gemini/gemini-4-carbon` (`high` / `xhigh`) |
