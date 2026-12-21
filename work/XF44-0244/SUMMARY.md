# Chunk X44-0244 Review Summary

- Chunk: `X44-0244` (`r44`, class `G`, `tools/libs/light/libxl_utils.c:1-1270`)
- Tree comparison (`r43` vs `r44`): `tools/libs/light/libxl_utils.c` is byte-identical in `r43` and `r44` (`diff -u` empty).

## Counts

- Functions: 65
- Clean: 30
- Lead: 0
- Unreachable: 35
- Not-built: 0

`ledger_check.py X44-0244 LEDGER.tsv`: `OK X44-0244 rows=65`

## Leads by confidence

- High: 0
- Medium: 0
- Low: 0
- Unknown: 0

No security leads were identified under the Qubes OS threat model. Seven dom0-only non-security defects (including `libxl__recvmsg_fds` error-path NULL deref and infinite close loop, and `libxl_string_to_backend` dead `tap:` branch) are recorded in `FINDINGS.md` and `LEDGER.tsv`; none are reachable from an untrusted qube, stub domain, or driver domain.

## `scope.tsv` reachability assessment

`scope.tsv` class `G` is confirmed via callers that pass stubdom QMP replies (`libxl_bitmap_set`, `libxl_bitmap_reset`, `libxl_bitmap_test`, `libxl_bitmap_copy`, `libxl__enum_from_string`, `libxl_write_exactly`) and driver-domain backend XenStore nodes (`libxl__enum_from_string` via `libxl_device.c:155`) into `libxl_utils.c`. Direct XenStore reads inside `libxl_utils.c` itself (`libxl_domid_to_name`, `libxl_cpupoolid_to_name`, `libxl_get_stubdom_id`, `libxl_is_stubdom`) read only dom0-owned non-guest-writable nodes (`roperm` at `libxl_create.c:859-871` and `/local/pool` at `libxl_cpupool.c:177-183`).

## Model record

From the session transcript (`2026-12-21T04-31-10-552Z_01a296de-24d8-72f1-8ed7-a6482fa6a81a.jsonl`, no refusal fallbacks):
- Source audit and function-by-function ledger (`LEDGER.tsv`, `LEDGER.times`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- Bug-class checklist (`CHECKLIST.md`) and findings/duplicate verification (`FINDINGS.md`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- Gate verification and summary (`SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
