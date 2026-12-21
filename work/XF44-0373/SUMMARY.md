# Summary: XF44-0373 (Chunk X44-0373)

- Chunk: `X44-0373` (tree `r44`, class `BOOT`, 1,409 lines, 18 functions)
- Files:
  - `xen/drivers/acpi/tables/tbfadt.c:1-480` (5 functions)
  - `xen/drivers/acpi/tables/tbinstal.c:1-150` (2 functions)
  - `xen/drivers/acpi/tables/tbutils.c:1-525` (7 functions)
  - `xen/drivers/acpi/tables/tbxface.c:1-254` (4 functions)

## Counts

- Functions reviewed: 18
- clean: 0
- lead: 0
- unreachable: 18
- not-built: 0
- Class changes: 0 (all 18 functions remain `BOOT`)
- `ledger_check.py`: `OK X44-0373 rows=18`

## Freshness and Comparison

- Upstream `QubesOS/xen` `dev-qubes` HEAD (`119f9b8f47`): all four files are byte-identical to `r44`.
- `r43` comparison: `tbinstal.c`, `tbutils.c`, and `tbxface.c` are identical; `tbfadt.c` differs only by `#include <xen/inttypes.h>` in `r44`.
- `xsa-history.tsv`: no XSAs touching any of the four files.

## Models Used

- Source review, caller/class verification, bug-class audit, ledger and notes: `ai-gateway/gemini/gemini-4-neon` (xhigh), verified from `/srv/lanes/XF44-0373/out.jsonl` (no refusal fallback triggered; no subagents used).
