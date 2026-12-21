# Summary - XF44-0345 (Chunk X44-0345)

## Scope

- Chunk: `X44-0345` (tree `r44`, Xen 4.22.0 + qubes-vmm-xen `main` queue, class `BOOT`, 320 lines, 2 functions)
- File: `xen/arch/x86/tsx.c:1-320` (`parse_tsx`, `tsx_init`)

## Counts

| Metric | Count |
|---|---:|
| Functions reviewed | 2 |
| `unreachable` | 2 |
| `clean` | 0 |
| `lead` | 0 |
| `not-built` | 0 |
| Guest-reachable security leads | 0 |
| Memory-safety `code-note` leads | 0 |
| Class changes (`BOOT` -> other) | 0 |

## Findings and Class Check

- Both functions (`parse_tsx` at lines 28-38, `tsx_init` at lines 41-310) remain class `BOOT` (`0` class changes; details in `CLASS.md`). `parse_tsx` is a boot-only `static __init` `custom_param("tsx", ...)` handler freed in `init_done()`; `tsx_init` runs at BSP/AP boot and on `XSM_PRIV`-gated dom0-only S3 resume or CPU hotplug/core-parking with no guest-controlled inputs and `#GP` injected on guest TSX MSR accesses.
- Line-by-line review found no attacker reachability and no memory-safety defects (`0` leads; cross-checks against upstream Xen `119f9b8f47`, `r43`, `xsa-history.tsv` `XSA-305`/`XSA-377`, and `/srv/qubes-lab/tracker` are recorded in `FINDINGS.md`).

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0345 LEDGER.tsv`: `OK X44-0345 rows=2` (exit 0), verified on both local `aws2` and remote `aws:/srv/qubes-lab/runs/completion-20261212/XF44-0345/LEDGER.tsv`.
- `LEDGER.times` contains 2 UTC timestamps matching `parse_tsx` and `tsx_init` in source order.
- `FINDINGS.md` reports `No leads.` with zero `## LEAD` lines.

## Models used (from session transcript)

Verified from `PI_SESSION_FILE` (`/root/.omo/agent/sessions/--srv-lanes-XF44-0345--/2026-12-21T07-39-53-436Z_01a2978a-eadc-7eab-bba1-2e898448f203.jsonl`):

| Step | Model |
|---|---|
| Class check, caller tracing, and line-by-line source audit | `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`) |
| Upstream Xen, `r43`, `xsa-history.tsv`, and tracker cross-checks | `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`) |
| Internal lane artifacts (`LEDGER.tsv`, `LEDGER.times`, `CLASS.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`) | `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`) |

No refusal fallback model was invoked during this session. No submitted code or public user-facing prose was written.
