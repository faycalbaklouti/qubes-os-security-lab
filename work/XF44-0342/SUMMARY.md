# Summary — XF44-0342 (Chunk X44-0342)

## Scope

- Chunk: `X44-0342` (tree `r44`, Xen 4.22.0 + qubes-vmm-xen `main` queue, class `BOOT`, 1,450 lines, 15 functions)
- File: `xen/arch/x86/spec_ctrl.c:1-1450`

## Counts

| Metric | Count |
|---|---:|
| Functions reviewed | 15 |
| `unreachable` | 15 |
| `clean` | 0 |
| `lead` | 0 |
| `not-built` | 0 |
| Guest-reachable security leads | 0 |
| Memory-safety `code-note` leads | 0 |
| Class changes (`BOOT` -> other) | 0 |

## Findings and Class Check

- All 15 functions in `xen/arch/x86/spec_ctrl.c:1-1450` are `static ... __init`, executed strictly once on the BSP during early boot (`__start_xen()` -> `cmdline_parse()` via `custom_param()` for 3 parsers; `__start_xen()` -> `init_speculation_mitigations()` for 12 calculation/diagnostic helpers), before dom0 creation and before `init_done()` frees `.init`. All 15 remain class `BOOT` (`0` class changes; details in `CLASS.md`).
- Full line-by-line review of all 15 functions found no attacker reachability and no memory-safety defects (`0` leads; details and non-lead cross-checks against upstream Xen `119f9b8f47`, `xsa-history.tsv`, `r43`, and the tracker are recorded in `FINDINGS.md`).

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0342 LEDGER.tsv`: `OK X44-0342 rows=15` (exit 0), verified on both local `aws2` and remote `aws:/srv/qubes-lab/runs/completion-20261212/XF44-0342/LEDGER.tsv`.
- Verified `LEDGER.times` has 15 UTC timestamps matching the 15 functions in source order.
- Verified `FINDINGS.md` contains no `## LEAD` lines (`0` leads).

## Models used (from session transcript)

Verified from `PI_SESSION_FILE` (`/root/.omo/agent/sessions/--srv-lanes-XF44-0342--/2026-12-21T07-34-19-495Z_01a29785-d267-76da-b8a9-00712a3001a1.jsonl`):

| Step | Model |
|---|---|
| Class check, caller tracing, and line-by-line source audit | `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`) |
| Upstream Xen, `r43`, `xsa-history.tsv`, and tracker cross-checks | `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`) |
| Internal lane artifacts (`LEDGER.tsv`, `LEDGER.times`, `CLASS.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`) | `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`) |

No refusal fallback model was invoked during this session. No submitted code or public user-facing prose was written.
