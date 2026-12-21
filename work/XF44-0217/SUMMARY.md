# Summary: XF44-0217 (`X44-0217` — `tools/libs/light/libxl_device.c:1-1497`, tree `r44`)

## Counts
- functions: 44
- clean: 43
- lead: 0
- unreachable: 1 (`libxl__device_physdisk_major_minor`, hidden symbol with zero callers in `r44`)
- not-built: 0

## Leads by confidence
- high: 0
- medium: 0
- low: 0

No security leads were found under the Qubes OS threat model. Six clear non-security or dom0-only bugs were noted in `FINDINGS.md` and `CHECKLIST.md` (including Qubes patch `0605`'s uninitialized `libxl_dominfo_dispose` / unchecked `NULL` `be_path` in `libxl__initiate_device_generic_remove`, `device_qemu_timeout`'s `XBT_NULL` read/write inside transaction `t`, the already-tracked `LIBXL__FORCE_AUTO` -> `LIBXL__FORCE_ON` detach desync, and the already-tracked dom0-only `device_virtdisk_matches` / `libxl__device_disk_dev_number` parser edge cases).

## Reachability audit (`scope.tsv`)
- Class `G` holds because driver domains (`sys-net`, `sys-usb`, block-backend qubes) and stubdomains acting as device backends control `<be_path>/state` and `<be_path>` existence read in `dom0`.
- `scope.tsv`'s generic note is overbroad for lines 1-1497: no guest frontend `/local/domain/<guest_id>/` nodes, no `device-model/<id>/` nodes, and no QMP replies are read in this chunk.

## Verification
- `python3 /srv/lanes/xenwave/ledger_check.py X44-0217 LEDGER.tsv`: `OK X44-0217 rows=44` (exit 0).
- `LEDGER.times`: 44 sequential function timestamps recorded during source-order review.
- `r43` comparison: all 44 functions in chunk `X44-0217` are identical between `r43` and `r44`.

## Model record (from session transcript)
- Model: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), 100% of assistant turns; no refusal fallbacks occurred.
- Steps performed (internal audit only; no submitted code or public prose):
  - Source review & ledger (`LEDGER.tsv`, `LEDGER.times`): `ai-gateway/gemini/gemini-4-neon`
  - Bug-class audit & XSA history check (`CHECKLIST.md`): `ai-gateway/gemini/gemini-4-neon`
  - Duplicate/tracker search, `r43` diff & notes (`FINDINGS.md`, `SUMMARY.md`): `ai-gateway/gemini/gemini-4-neon`
