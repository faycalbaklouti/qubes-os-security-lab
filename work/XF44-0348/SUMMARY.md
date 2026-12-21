# Summary for XF44-0348 (chunk X44-0348)

- **Chunk**: `X44-0348` (`r44`, class `BOOT`, 776 lines, 8 functions: `xen/common/bunzip2.c:1-738`, `xen/common/decompress.c:1-38`)
- **Class changes**: `0` (all 8 functions remain `BOOT`; both files are compiled only into `*.init.o` and unmapped in `init_done()`, and `tools/libs/guest/xg_dom_decompress_unsafe_bzip2.c` is gated on `CONFIG_LIBXC_MINIOS=y` which Qubes disables via `%define build_stubdom 0`).

## Function counts (`LEDGER.tsv`)

| Metric | Count |
|---|---:|
| Total functions | 8 |
| `clean` | 0 |
| `lead` (`code-note`, boot only) | 2 (`get_bits`, `get_next_block`) |
| `unreachable` (boot only) | 6 (`read_bunzip`, `nofill`, `start_bunzip`, `bunzip2`, `error`, `decompress`) |
| `not-built` | 0 |

`ledger_check.py X44-0348 LEDGER.tsv`: `OK X44-0348 rows=8`.

## Leads (`FINDINGS.md`)

- **Security leads**: `0`
- **Code-note leads** (boot-only memory-safety defects, all `defect: high`, `trigger under Qubes defaults: low`, `confidence: high`): `3`
  1. `LEAD X44-0348-01` (`xen/common/bunzip2.c:120`, `get_bits`): failed `fill()` overwrites `inbufCount` with `-1`/`0` while `inbufPos` stays at buffer end, breaking `inbufPos == inbufCount` and causing unbounded OOB read past `inbuf` (tracked in tracker `p1-xen-419/0007`; still unfixed in upstream `dev-qubes` `119f9b8f47`).
  2. `LEAD X44-0348-02` (`xen/common/bunzip2.c:211`, `get_next_block`): off-by-one `j >= groupCount` in selector MTF loop reads uninitialized stack byte `mtfSymbol[groupCount]` (line 214) and indexes `bd->groups[]` OOB at line 359 (tracked in tracker `p1-xen-419/0009`; still unfixed in upstream `dev-qubes` `119f9b8f47`).
  3. `LEAD X44-0348-03` (`xen/common/bunzip2.c:422`, `get_next_block`): unbounded `RUNA`/`RUNB` accumulation overflows signed 32-bit `runPos`/`t` and `dbufCount + t`, bypassing `dbufCount + t >= dbufSize` and causing heap OOB write past `bd->dbuf` at line 442 (tracked in tracker `p1-xen-419/0008`; still unfixed in upstream `dev-qubes` `119f9b8f47`).

Additional non-memory-safety items (`bunzip2.c:129` signed `1 << 31` shift UB and `bunzip2.c:377,393` unchecked `bd->io_error` inflating `inbufBitCount >= 32`, tracked in `p1-xen-419/0019`; `start_bunzip:624` `unsigned int` -> `int` `len` narrowing; `bunzip2:703` caller-sized `outbuf` contract; `read_bunzip:608` 0-byte stream skipping `totalCRC` check) are recorded in `FINDINGS.md` without opening extra leads.

## Model record (from session transcript)

- **Class check, source audit, variant queries, ledger and deliverables**: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`, no fallback models invoked).
