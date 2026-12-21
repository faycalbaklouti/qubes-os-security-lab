# Summary — XF43-0076 (`X43-0076`)

- **Chunk:** `X43-0076` | tree `r43` | class `G` | `tools/libs/light/libxl_internal.h:1268-2344` (1,077 lines)
- **Model (from session transcript):** `ai-gateway/gemini/gemini-4-neon` (`xhigh` reasoning, 100% of assistant messages; no refusal fallbacks)

## Function counts

| Metric | Count |
|---|---:|
| Total functions | 19 |
| clean | 16 |
| lead | 0 |
| unreachable | 0 |
| not-built | 3 |

`not-built` functions (`built=no`, zero callers in `r43`):
- `libxl__ev_devstate_init` (`1662-1665`)
- `libxl__spawn_inuse` (`1909-1910`)
- `libxl__json_object_is_double` (`2223-2226`)

## Leads by confidence

- High: 0
- Medium: 0
- Low: 0
- Total leads: 0

## Verification and scope notes

- `ledger_check.py`: `OK X43-0076 rows=19` (exit 0).
- `LEDGER.times`: 19 sequential UTC timestamps (`2026-12-21T06:13:16Z` through `2026-12-21T06:21:02Z`) recorded as each function was read and audited in source order.
- `scope.tsv` class `G` is confirmed accurate for this chunk: 10 built `libxl__json_object_{is,get}_*` helpers execute on untrusted QMP JSON replies from stubdomain QEMU and `libxl__ev_devstate_cancel` executes on driver-domain xenstore `state` watch callbacks; 6 built functions operate only on trusted dom0 config or dom0-only `/libxl/<domid>/dm-version` (`noperm`, despite a stale comment at line 2325 naming `/local/domain/$domid/dm-version`); 3 static inline helpers are unused (`not-built`).
- Full bug-class pass (a-l), XSA history review (`XSA-57`, `XSA-175`, `XSA-258`, `XSA-368`, `XSA-409`, `XSA-443`), Qubes patch review (`606`, `607`), and `r43`/`r44` comparison found no defects in this chunk.
