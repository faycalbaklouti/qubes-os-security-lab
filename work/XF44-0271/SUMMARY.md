# Summary for Lane XF44-0271 (Chunk X44-0271)

## Chunk Scope

- Chunk: `X44-0271` | tree `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue) | initial class `D0`
- Files (769 lines, 23 functions):
  - `xen/arch/x86/cpu/mcheck/mctelem.c:1-554` (18 functions)
  - `xen/arch/x86/cpu/mcheck/non-fatal.c:1-48` (1 function)
  - `xen/arch/x86/cpu/mcheck/util.c:1-14` (1 function)
  - `xen/arch/x86/cpu/mcheck/x86_mca.h:1-153` (3 inline functions)

## Counts

| Metric | Count |
|---|---:|
| Functions reviewed | 23 |
| `clean` | 0 |
| `lead` | 1 (dom0-only `code-note`) |
| `unreachable` | 22 |
| `not-built` | 0 |
| Class changes (`D0` -> `G`) | 0 |
| Class changes (`D0` -> `BOOT`) | 2 (`mctelem_init`, `init_nonfatal_mce_checker`) |
| Functions kept `D0` | 21 |

## Leads

- `X44-0271-01` (`xen/arch/x86/cpu/mcheck/mctelem.c:541`, `code-note`, not security): duplicate `mctelem_ack()` during an active `mctelem_consume_oldest_begin()`..`mctelem_consume_oldest_end()` bracket steals the consumer's reference count, freeing the telemetry entry while in use (UAF on `tep->mcte_data` during `copy_to_guest()`) and triggering `BUG_ON(tep != mctctl.mctc_processing_head[which])` (or releasing a reallocated head entry) in `mctelem_consume_oldest_end()`. Ratings: `defect: medium`, `trigger under Qubes defaults: low` (dom0-only via `xsm_do_mca(XSM_PRIV)`).

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0271 LEDGER.tsv`: `OK X44-0271 rows=23` (exit 0).
- `FINDINGS.md` lead header verified against `wave_status.py` `LEAD_RE`.
- Upstream duplicate check against `aws:/srv/qubes-lab/repos/xen` (`dev-qubes` HEAD `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`): all 4 files are byte-identical to `r44`, and `mctelem_ack`/`mctelem_processing_release` are unchanged in `r43` as well.
- No tracker duplicate found and `xsa-history.tsv` has `-` for all 4 files.

## Model Record

Verified from the session transcript (`/root/.omo/agent/sessions/--srv-lanes-XF44-0271--/2026-12-21T06-30-15-094Z_01a2974b-2935-7b30-8e76-a5821a85bc5a.jsonl`):

- Source reading, caller/XSM class check, per-function audit, duplicate/variant search, and deliverables (`LEDGER.tsv`, `LEDGER.times`, `CLASS.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), 100% of assistant turns (no refusal fallbacks, no subagents).
