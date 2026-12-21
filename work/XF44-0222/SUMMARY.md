# Summary — Chunk X44-0222 (`XF44-0222`)

- **Chunk:** `X44-0222` (`r44`, class `G` / `G11 dom0 tools`)
- **Range:** `tools/libs/light/libxl_dm.c:917-2391` (1475 lines, 12 functions)
- **Model (from session transcript):** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`) — used for all steps (source review, ledger, bug-class checklist, findings, verification).

## Counts

| Metric | Count |
|---|---:|
| Functions | 12 |
| Clean | 12 |
| Lead | 0 |
| Unreachable | 0 |
| Not-built | 0 |

## Leads by confidence

None (0 leads).

## Scope & Reachability Note Check

`scope.tsv` marks `tools/libs/light/libxl_dm.c` as class `G` because other functions in the file (outside this chunk, e.g., `stubdom_xswait_cb` at line 2605 and QMP reply callbacks at lines 3088–3353) read stubdom-writable XenStore nodes or QMP replies. Within lines 917–2391, all 12 functions execute in trusted dom0 during domain creation before either the guest or stubdom is unpaused, reading only dom0-constructed `guest_config`/`state` or dom0-owned `roperm` XenStore nodes. The only non-dom0-influenced value entering the chunk is the completion status `ret` to `spawn_stub_pcis_dm()` (line 2233) after `libxl__add_disks()`, which is cleanly checked and propagated. Five minor dom0-only bugs (outside the Qubes threat model) are recorded in `FINDINGS.md` and `CHECKLIST.md`.

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0222 LEDGER.tsv`: `OK X44-0222 rows=12` (exit 0).
- `LEDGER.times`: 12 sequential timestamps recorded per function in source order.
- Deliverables synced to `aws:/srv/qubes-lab/runs/completion-20261212/XF44-0222/`: `LEDGER.tsv`, `LEDGER.times`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`.
