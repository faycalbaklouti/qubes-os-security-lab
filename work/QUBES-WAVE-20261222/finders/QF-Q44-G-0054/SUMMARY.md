# Audit Summary: Q44-G-0054

- Chunk: `Q44-G-0054` (tree `r44`, class `G`, 170 lines)
- Files: `qubes-core-qubesdb/daemon/buffer.c:1-112`, `qubes-core-qubesdb/daemon/buffer.h:1-58`
- Tree commit: `ec6e829` (`version 4.3.4`; byte-identical in `r43`)
- Model run: `ai-gateway/gemini/gemini-4-neon` (`thinking=xhigh`)

## Function Counts (`LEDGER.tsv`)

- Total functions: 7
- Clean: 6 (`buffer_create`, `buffer_free`, `buffer_datacount`, `buffer_data`, `buffer_substract`, `buffer_secure_zero`)
- Lead: 1 (`buffer_append`)
- Unreachable: 0
- Not-built: 0

## Leads Grouped by Confidence (`FINDINGS.md`, 2 leads total)

### High (1)
- `LEAD Q44-G-0054-02` (`qubes-core-qubesdb/daemon/buffer.c:63`): Unbounded linear-growth `buffer_append()` lets any guest exhaust dom0 memory (bypassing DB-only quotas via `QDB_CMD_RM` / single-key `QDB_CMD_WRITE`) and peg a dom0 CPU core via `O(N^2 / 8192)` `memcpy` + `explicit_bzero` amplification, while ignored OOM returns (`db-cmds.c:201,222,345,364`) silently drop bytes and desynchronize vchan/socket framing. (Unbounded `vchan_buffer` is partially covered by unmerged upstream PR #80; `O(N^2)` amplification is new; present in `r44` and `r43`.)

### Medium (1)
- `LEAD Q44-G-0054-01` (`qubes-core-qubesdb/daemon/buffer.c:63`): Signed 32-bit `int` overflow in `size + b->data_offset + b->data_count > b->buffer_size` skips reallocation and writes out of bounds past `b->buffer` at `buffer.c:78` (with continuous linear OOB overwrite when `b->data_offset > 0`). (Previously fixed only in unmerged tracker patches and dropped from open PR #88/#89 rev2; present in `r44` and `r43`; medium confidence due to ~4 GiB dom0 RAM+swap and quadratic reallocation time required to reach `INT_MAX`.)

### Low (0)
- None.

## Notes
- Non-security UB hygiene (`buffer_append(b, NULL, 0)` calling `memcpy(dst, NULL, 0)` at `buffer.c:78` on backpressured flush paths `db-daemon.c:540,568`) and residual unzeroed slack in 8 KiB buffers (`buffer_substract` at `buffer.c:98-111`) are documented in `CHECKLIST.md` without being inflated into security leads.
- `ledger_check.py Q44-G-0054 LEDGER.tsv`: passed (`OK Q44-G-0054 rows=7`, exit code `0`).
