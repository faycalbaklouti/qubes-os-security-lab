# Lane Summary: XF43-0118

- **Chunk:** `X43-0118` | tree `r43` (Xen 4.19.6-9) | setup class `BOOT` | `xen/include/xen/byteorder/little_endian.h:1-102`
- **Deliverable directory:** `/srv/qubes-lab/runs/completion-20261212/XF43-0118/` on `aws`

## Counts

| Metric | Count |
|---|---:|
| Functions reviewed | 12 |
| `clean` | 0 |
| `lead` | 0 |
| `unreachable` | 1 (`__le32_to_cpup`, boot only via `xen/common/unxz.init.o`) |
| `not-built` | 11 (`built=no`, no compiled x86 callers) |
| Class changes | 0 |
| Leads | 0 |

## Gate verification

- `python3 /srv/lanes/xenwave/ledger_check.py X43-0118 LEDGER.tsv`: `OK X43-0118 rows=12` (exit 0).
- `LEDGER.times`: 12 UTC timestamp rows recorded alongside `LEDGER.tsv` in source order.
- Upstream/duplicate check: `xsa-history.tsv` has no XSAs for `xen/include/xen/byteorder/little_endian.h`; `r44` and newest upstream `QubesOS/xen` (HEAD `119f9b8f47`) removed the file in commit `de68c123ff73` ("xen: Remove old byteorder infrastructure").

## Models used (from session transcript)

Transcript verified from `PI_SESSION_FILE` (`/root/.omo/agent/sessions/--srv-lanes-XF43-0118--/2026-12-21T08-16-07-275Z_01a297ac-166b-7685-a98b-892afb2f419e.jsonl`); all assistant turns ran on `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`) with zero refusal fallbacks.

| Step | Model |
|---|---|
| Class check and caller tracing (`xenidx.py`, tree-wide grep, DWARF metadata) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Source review of `xen/include/xen/byteorder/little_endian.h:1-102` and callers | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Upstream / `xsa-history.tsv` / tracker duplicate checks | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Ledger recording, `ledger_check.py` validation, and lane notes (`FINDINGS.md`, `CLASS.md`, `SUMMARY.md`) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |

Source review only: no lab tests, no exploit/PoC code, no patches written, no public posts or pushes.
