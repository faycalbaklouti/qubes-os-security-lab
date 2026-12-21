# Summary: XF44-0360 (`X44-0360`, `xen/common/xz/dec_lzma2.c:1-1192`)

## Counts

- Chunk: `X44-0360` (tree `r44`, class `BOOT`, `xen/common/xz/dec_lzma2.c:1-1192`)
- Functions reviewed: 30
  - `clean`: 0
  - `lead`: 0
  - `unreachable`: 30 (all boot only)
  - `not-built`: 0
- Leads: 0 (0 security, 0 `code-note`)
- Class changes: 0 (all 30 functions confirmed `BOOT`)
- Ledger gate: `OK X44-0360 rows=30` (`ledger_check.py` exit 0)

## Context & Freshness

- `xen/common/xz/dec_lzma2.c` is identical across `r43`, `r44`, and upstream `QubesOS/xen` (`119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`).
- `xsa-history.tsv` has no XSAs for `xen/common/xz/dec_lzma2.c`, and `scope.tsv` lists no Qubes patches touching it.
- Verified `tools/libs/guest/xg_dom_decompress_unsafe_xz.c` (`#include "../../xen/common/unxz.c"`) is guarded by `CONFIG_LIBXC_MINIOS=y` and is not built in Qubes dom0 tools.

## Model Record (from session transcript)

- Transcript: `/root/.omo/agent/sessions/--srv-lanes-XF44-0360--/2026-12-21T07-46-10-052Z_01a29790-aa04-7b2f-8169-4994c730d350.jsonl`
- Class check, full 30-function source audit, ledger generation, and verification: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant messages in session).
