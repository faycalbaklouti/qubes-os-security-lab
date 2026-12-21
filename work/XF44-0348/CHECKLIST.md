# Bug-class checklist for X44-0348 (`xen/common/bunzip2.c`, `xen/common/decompress.c`)

All 8 functions remain class `BOOT` (dom0 boot-time `__init` code only, unmapped in `init_done()`). The checklist below records what was checked across all 776 lines (`xen/common/bunzip2.c:1-738` and `xen/common/decompress.c:1-38`).

- **a. Sizes, counts, and indices**:
  - Checked `get_bits()` (`bunzip2.c:107-143`): found `inbufCount` overwritten with `-1`/`0` on failed `fill()` at line 120, breaking `inbufPos == inbufCount` (line 117) and causing unbounded OOB read past `inbuf` at line 135 (**LEAD X44-0348-01**, `code-note`); also signed `1 << 31` shift UB at line 129 and `unsigned int len` -> `int len` narrowing at `start_bunzip:624`.
  - Checked `get_next_block()` (`bunzip2.c:147-509`):
    - Found off-by-one in selector MTF loop (`line 211`, `if (j >= groupCount)` permits `j == groupCount`) reading uninitialized `mtfSymbol[groupCount]` (line 214) and indexing `bd->groups[]` OOB at line 359 (**LEAD X44-0348-02**, `code-note`).
    - Found unbounded `RUNA`/`RUNB` accumulation (`lines 405-443`) overflowing signed `int` `runPos`/`t` (lines 422, 425) and `dbufCount + t` (line 436), bypassing `dbufCount + t >= dbufSize` and writing OOB past `bd->dbuf` at line 442 (**LEAD X44-0348-03**, `code-note`).
    - Verified mathematically: `symTotal <= 256` (`symCount <= 258 = MAX_SYMBOLS`), `nSelectors <= 32767 < sizeof(bd->selectors)`, `limit[]`/`base[]` computation cannot overflow 32-bit `int` (`max < 2^28`) and guarantees decoded index `0 <= idx < symCount` when `hufGroup` is valid, `origPtr < dbufCount <= dbufSize <= 900000`, `i << 8 < 2^28` in BWT inverse.
  - Checked `read_bunzip()` (`bunzip2.c:518-614`): `gotcount >= len` guards every `outbuf` write, `crc32Table` index is masked to `0..255`, `dbuf[pos]` stays in `[0, dbufCount)` assuming valid `dbuf` from `get_next_block()`.
  - Checked `decompress()` (`decompress.c:11-38`): every `memcmp` is guarded by exact `len >= N`.
- **b. Speculative array indexing (`array_index_nospec` / `evaluate_nospec`)**:
  - Not applicable: all 8 functions are `__init` boot-only code running before any guest or dom0 runs and unmapped in `init_done()`; no guest-controlled index reaches this chunk.
- **c. Double fetch / guest memory copies**:
  - None: operates only on boot-mapped dom0 kernel memory (`bootstrap_map_bm` -> `bzimage_parse`), no `copy_from_guest` / `copy_to_guest` calls.
- **d. Locking, RCU, teardown races, UAF**:
  - None: runs single-threaded on the BSP during `__start_xen()` before dom0 or AP guests run; no locks, RCU, or shared global state (all state lives in per-call `struct bunzip_data` freed before `bunzip2()` returns).
- **e. Reference counts and allocations**:
  - Checked all `malloc`/`large_malloc`/`free`/`large_free` paths in `start_bunzip()` (`lines 637-668`) and `bunzip2()` (`lines 685-737`): `bd`, `bd->dbuf`, `inbuf`, and `outbuf` are allocated and freed cleanly on every success and error path with no leak, NULL deref, or double-free.
- **f. Error paths leaving half-updated state**:
  - Checked `get_bits()` (`line 120`): overwrites `bd->inbufCount` with `<= 0` before checking error, corrupting buffer-empty invariant (covered by **LEAD X44-0348-01**).
  - Checked `get_next_block()` (`line 377`): ignores `bd->io_error` after fallback `get_bits()` and adds `maxLen - i` to `bd->inbufBitCount` at line 393 (noted under non-memory-safety notes in `FINDINGS.md`).
  - Checked `start_bunzip()` / `bunzip2()`: `bd` is zeroed via `memset` before failing, so `bunzip2()` cleanup safely checks `if (!bd)` and `if (bd->dbuf)`.
- **g. Hypercall continuations and preemption**:
  - Not applicable: no hypercall path; boot-only `__init` code.
- **h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`**:
  - None present in `xen/common/bunzip2.c` or `xen/common/decompress.c`.
- **i. Uninitialized data copied to guest**:
  - None: does not copy data to any guest. (Stack uninitialized byte read `mtfSymbol[groupCount]` stays internal to `get_next_block()` and causes OOB indexing, covered by **LEAD X44-0348-02**.)
- **j. 32-bit compat / PV vs HVM vs PVH / other vCPUs**:
  - `bzimage_parse()` is called identically by both `dom0_construct_pv` and `pvh_load_kernel` during dom0 boot; no guest PV/HVM/compat32 reach.
- **k. XSM**:
  - Not applicable: runs during `__start_xen()` prior to `xsm_set_system_active()` in `init_done()` (`xen/arch/x86/setup.c:838`); no guest or stub domain can invoke it.
- **l. XSA history**:
  - `xsa-history.tsv` lists `-` (no historical XSAs) for both `xen/common/bunzip2.c` and `xen/common/decompress.c`. Checked upstream commits `303d3ff85c` (`temp[]` `unsigned char` -> `unsigned short`) and `39798e95a9` (`origPtr >= dbufSize`), both present in `r44`, `r43`, and `dev-qubes`.
