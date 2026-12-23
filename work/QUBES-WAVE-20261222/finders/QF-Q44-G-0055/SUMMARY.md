# Summary: Q44-G-0055 (`qubes-core-qubesdb/daemon/db-cmds.c:1-891`)

- **Chunk:** `Q44-G-0055` (`r44`, class `G`, 891 lines, `qubes-core-qubesdb/daemon/db-cmds.c:1-891`)
- **Comparison tree (`r43`):** `qubes-core-qubesdb/daemon/db-cmds.c`, `daemon/buffer.c`, and `daemon/db-core.c` are byte-for-byte identical between `r43` and `r44`.
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0055 LEDGER.tsv` -> `OK Q44-G-0055 rows=21` (exit `0`).
- **Model run:** `ai-gateway` / `gemini/gemini-4-neon` (`reasoning: xhigh`).

## Function Verdict Counts (`LEDGER.tsv`)
- **Total functions:** 21
- **clean:** 14
- **lead:** 7 (`vchan_write_nonblock`, `write_vchan_or_client`, `read_vchan_or_client`, `write_client_buffered`, `handle_write`, `handle_rm`, `handle_vchan_data`)
- **unreachable:** 0
- **not-built:** 0

## Leads Grouped by Confidence (`FINDINGS.md`: 5 leads covering 7 lead functions)

### High confidence (4)
1. **LEAD Q44-G-0055-01** (`qubes-core-qubesdb/daemon/db-cmds.c:713`, also `:145-155`, `:248`) — Blocking Xen vchan TOCTOU double-fetch (`libvchan_data_ready` -> `libvchan_recv` and `libvchan_buffer_space` -> `libvchan_write`, plus sign-conversion and stale-`errno` handling) allows any compromised guest to hang its dom0 `qubesdb-daemon` permanently, then trigger default-allowed `qubes.FeaturesRequest` / `qubes.NotifyTools` to deadlock dom0 `qubesd` system-wide across all qubes via blocking `qdb-client.c` reads. *(New system-wide `qubesd` deadlock chain; unsubmitted upstream; partially anticipated in an unsubmitted tracker draft patch.)*
2. **LEAD Q44-G-0055-02** (`qubes-core-qubesdb/daemon/db-cmds.c:201`, `:222`) — Unbounded `d->vchan_buffer` growth in `write_vchan_or_client` (with O(N^2) linear 8 KiB reallocation copies in `buffer.c:62-73`, ignored `buffer_append` failures dropping frames silently, and signed 32-bit `int` overflow near `INT_MAX`) lets a guest pausing vchan RX and flooding `QDB_CMD_RM` on a nonexistent key exhaust dom0 RAM/CPU while completely bypassing open PR `QubesOS/qubes-core-qubesdb#88`. *(Partially noted in tracker drafts; omitted from open PR `#88` and unmerged in `r44`/`r43`.)*
3. **LEAD Q44-G-0055-03** (`qubes-core-qubesdb/daemon/db-cmds.c:346`, `:365`) — Guest write floods on default `qubesd`-watched paths (`/qubes-block-devices`, `/qubes-usb-devices`) saturate `qubesd`'s single-threaded loop (running synchronous libvirt XML parsing per event) and grow `client->write_queue` in `write_client_buffered` without bound (bypassing both PR `#88` and `vchan_buffer` throttling), while an omitted `ret = 0;` on line 365 returns `-1` on initial `EAGAIN` to spam dom0 daemon logs and ignored `buffer_append` failures after partial writes risk misaligning framing into `qdb_read_watch`'s `assert()`. *(New default-Qubes attack chain and `ret = -1` log bug; unfixed in `r44`/`r43` and tracker patches.)*
4. **LEAD Q44-G-0055-04** (`qubes-core-qubesdb/daemon/db-cmds.c:429`) — Unbounded guest QubesDB entry/value writes in `handle_write` exhaust dom0 `qubesdb-daemon` memory (plus unchecked `write_vchan_or_client` replication calls at `:438-441`). *(Already reported in `ADV:06` and open PR `QubesOS/qubes-core-qubesdb#88`; unmerged in `r44`/`r43`.)*

### Medium confidence (0)
- None.

### Low confidence (1)
5. **LEAD Q44-G-0055-05** (`qubes-core-qubesdb/daemon/db-cmds.c:481`) — Empty-path `QDB_CMD_RM` from a guest triggers a 1-byte subobject out-of-bounds read `path[-1]` in `qubesdb_remove` (`db-core.c:158`). Aborts under `-fsanitize=bounds`, but in uninstrumented builds reads `hdr->type` (`4`) inside the stack `struct qdb_hdr` with no crash or disclosure (plus unchecked replication return at `:491` and missed child watches on prefix removal at `:498`). *(Already documented in `ADV:17` and `ADV:50`; unmerged in `r44`/`r43`.)*
