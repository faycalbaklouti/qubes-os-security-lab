# Audit Summary: XF44-0033 (Chunk X44-0033)

Chunk: `X44-0033` (`r44`, class `G`, `xen/arch/x86/hvm/emulate.c:2947-3195`, 249 lines, 10 functions).

## Verdict Counts

| Category | Count |
|---|---:|
| Total functions | 10 |
| clean | 9 |
| lead | 1 |
| unreachable | 0 |
| not-built | 0 |

## Leads by Confidence

1. **X44-0033-01** (`xen/arch/x86/hvm/emulate.c:3166`, `hvmemul_write_cache`): `defect: high`, `trigger under Qubes defaults: high` (reachability) with debug-only host crash impact.
   - `hvmemul_write_cache` unconditionally overwrites already-cached `(gpa, size)` entries when `__hvm_copy` writes back a `> 8`-byte partial cache miss, breaking the replay-snapshot invariant of `hvmemul_cache`.
   - Present identically in both `r44`, `r43`, and newest upstream `dev-qubes` (`119f9b8f47`).
   - Impact distinction: triggers host `ASSERT` crashes (`emulate.c:1058` / `emulate.c:2748`) in `CONFIG_DEBUG=y` builds; under Qubes OS release builds (`# CONFIG_DEBUG is not set`), those assertions are compiled out and the demonstrated effect is limited to leaving stale `STATE_IORESP_READY` on the attacking HVM vCPU across VM entry (leading to guest self-`domain_crash` at `emulate.c:259` or stale I/O reply on its next exit). No host memory corruption, host crash, or cross-domain access was demonstrated on release builds.

## Scope Note Assessment

`scope.tsv` accurately classifies `xen/arch/x86/hvm/emulate.c` as class `G` (HVM/PVH emulation). Two chunk-specific refinements: `hvmemul_cache_init` runs only during dom0 vCPU creation (`hvm_vcpu_initialise`), and multi-pass IOREQ replay across `STATE_IORESP_READY` requires an HVM qube with a stubdom/device-model ioreq server (`sys-net`, `sys-usb`, or HVM AppVMs), not a PVH AppVM.

## Ledger Gate

`python3 /srv/lanes/xenwave/ledger_check.py X44-0033 LEDGER.tsv`: `OK X44-0033 rows=10`.

## Model Record

Verified from session transcript (`/root/.omo/agent/sessions/--srv-lanes-XF44-0033--/2026-12-21T00-15-27-892Z_01a295f4-0894-7ad8-abf9-bcd0b2b1c7b8.jsonl`):

| Step | Model |
|---|---|
| Source review, caller tracing, and LEDGER.tsv | `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`) |
| 12-class checklist (`CHECKLIST.md`) | `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`) |
| Lead analysis, r43/upstream/tracker checks, variants (`FINDINGS.md`) | `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`) |
| Summary and verification (`SUMMARY.md`) | `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`) |

No refusal-fallback models were used. No fix code, patches, or public prose were written by this Gemini session.
