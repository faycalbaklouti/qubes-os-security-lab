# Summary — XF44-0254 (`X44-0254`, tree `r44`)

## Counts
- **Total functions:** 53
- **clean:** 25
- **lead:** 1
- **unreachable:** 21
- **not-built:** 6

Breakdown by file:
- `tools/xenstored/domain.h` (lines 1-194): 2 functions (`2 clean`)
- `tools/xenstored/hashtable.c` (lines 1-316): 12 functions (`11 clean`, `1 lead`)
- `tools/xenstored/list.h` (lines 1-283): 12 functions (`6 clean`, `6 not-built`)
- `tools/xenstored/posix.c` (lines 1-438): 27 functions (`6 clean`, `21 unreachable`)

`ledger_check.py X44-0254 LEDGER.tsv`: `OK X44-0254 rows=53`.

## Leads by confidence
- **Medium defect / High trigger under Qubes defaults (1 lead):**
  - `X44-0254-01` (`tools/xenstored/hashtable.c:89`, `hash()`): Unkeyed deterministic 32-bit mixer over unkeyed 32-bit DJB2 (`core.c:2312`) in single-threaded C `xenstored` allows any unprivileged guest, stubdom, or driver domain to insert colliding paths under `/local/domain/<domid>/` with identical 32-bit `e->h`, surviving table expansion and forcing linear `strcmp()` chains on unthrottled reads and recursive deletes (CPU/latency DoS; exact wall-clock impact needs lab measurement). Same code is present in `r43` and upstream `xen.git` HEAD `119f9b8f47`.

## Verification of `scope.tsv` reachability note
- `domain.h`, `hashtable.c`: `scope.tsv` class `G` and note are accurate — guest XenStore requests reach both inline wrappers in `domain.h` and the lookup/insert/replace/remove/expand path in `hashtable.c`.
- `list.h`: `scope.tsv` class `G` is accurate for the 6 compiled inline helpers (`__list_add`, `list_add`, `list_add_tail`, `__list_del`, `list_del`, `list_empty`), while the other 6 inline helpers (`list_del_init`, `list_move`, `list_move_tail`, `__list_splice`, `list_splice`, `list_splice_init`) are unused and not built (`built=no`).
- `posix.c`: `scope.tsv` overstates guest reachability by using the generic note *"parses every qube's xenbus ring messages"*. In fact, guest rings are handled by `domain_funcs` in `domain.c` (using `xengnttab_map_grant_ref`), not `posix.c`. In `posix.c`, 21 of 27 functions are dom0-only startup, `SIGHUP`, live-update, `store_domid`-only `/proc/xen/xsd_*`, or dom0 UNIX socket setup/accept/read (`unreachable` from guests, stubdoms, and driver domains). Only 6 functions (`set_special_fds`, `handle_special_fds`, `socket_can_process`, `socket_can_read`, `socket_can_write`, `writefd`) run during guest-driven operation, and only `writefd` touches guest-originated bytes (when writing guest node values or watch paths out to dom0 UNIX socket clients).

## Clear non-security / dom0-only / latent code defects noted (not guest-triggerable leads)
1. `tools/xenstored/hashtable.c:262,264` (`hashtable_iterate`): Caches `struct entry **table = h->table` while re-reading `h->tablelength` across `func()`. Contrary to the API comment in `hashtable.h:101-103` ("Inserting entries is allowed"), a callback inserting into `h` and triggering `hashtable_expand()` would cause a heap use-after-free and out-of-bounds read on `table[i]`. Verified none of the 6 current callbacks in `tools/xenstored/` insert into the iterated table.
2. `tools/xenstored/posix.c:224-236` (`readfd`): When `read()` fails with `EAGAIN`, line 225 sets `rc = 0`, which immediately falls through to `if ((rc == 0) && (len != 0)) { errno = EBADF; rc = -1; }` at lines 233-235, disconnecting the client instead of returning 0 bytes. Dom0-only UNIX socket path and currently dead because accepted fds are blocking.
3. `tools/xenstored/posix.c:56-63` (`write_pidfile`): `lockf(fd, F_TLOCK, 0)` is released immediately by `close(fd)` at line 63, and `write()` does not truncate a previously longer PID file. Dom0 startup only.
4. `tools/xenstored/posix.c:91,316-319` (`daemonize`, `init_sockets`): `umask(0)` before `bind()` and `chmod(soc_str, 0600)` leaves a brief world-writable socket window during dom0 startup. Dom0 is trusted.

## Model record
- Session model (from transcript / `PI_*` environment): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`).
- Steps performed by this model: chunk metadata inspection, full source-order reading and auditing of all 53 functions (`LEDGER.tsv` and `LEDGER.times`), bug-class sweep (`CHECKLIST.md`), `r43` comparison, upstream `xen.git` and tracker duplicate search, `xenidx.py` variant analysis (`FINDINGS.md`), and summary/gate verification (`SUMMARY.md`, `STATUS`). No refusal fallbacks occurred.
