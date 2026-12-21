# Bug-Class Checklist — X44-0254 (`r44`)

Files reviewed in full:
- `tools/xenstored/domain.h:1-194`
- `tools/xenstored/hashtable.c:1-316`
- `tools/xenstored/list.h:1-283`
- `tools/xenstored/posix.c:1-438`

## a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked `domain.h:134-149` (`domain_memory_add_chk`, `domain_memory_add_nochk`) and all callers in `core.c:214,619-645,678,1101-1107,1172,3182` and `watch.c:295,313`: `len` is bounded to `XENSTORE_PAYLOAD_MAX` (4096) before adding `sizeof(bdata->hdr)` (16), so `int mem` cannot overflow or wrap from positive to negative; negative deltas for freeing/rollback stay within `ACC_NODESZ` + `XENSTORE_REL_PATH_MAX` + header size.
- Checked `hashtable.c:48-57` (`indexFor`, `loadlimit`): `tablelength` is always a positive element of `primes[]` (`11..1610612741`), unsigned modulo yields `[0, tablelength - 1]`; `pindex` is bounded by `PRIME_TABLE_LEN - 1` (`27`) at `hashtable.c:109`, and `loadlimit()` computes `((uint64_t)primes[pindex] * 65) / 100` (max `1,046,898,281 < UINT_MAX`).
- Checked `hashtable.c:113,121-122` (`hashtable_expand`): `(newsize - h->tablelength) * sizeof(*newtable)` uses `size_t` arithmetic with `newsize > h->tablelength` guaranteed by monotonic `primes[]`.
- Checked `hashtable.c:172,183,247` (`hashtable_add`, `hashtable_remove`): `entrycount` is decremented only after locating an existing entry, and incrementing to `UINT_MAX` is prevented by memory limits and domain quotas.
- Checked `posix.c:153,162` (`get_xenbus_evtchn`): `read(fd, str, sizeof(str) - 1)` leaves room for `str[rc] = '\0'` in `char str[20]`.
- Checked `posix.c:203-239` (`writefd`, `readfd`): `unsigned int len` is bounded to `XENSTORE_PAYLOAD_MAX` (4096) by `core.c:write_messages`/`handle_input`, avoiding `ssize_t` to `int` truncation.
- Checked `posix.c:243,379,395` (`socket_can_process`, `handle_special_fds`): every `poll_fds[]` lookup checks `idx != -1` first.
- Checked `posix.c:313-315` (`init_sockets`): `strlen(soc_str) >= sizeof(addr.sun_path)` is checked before `strcpy(addr.sun_path, soc_str)`.
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array indexing in `hashtable.c` (`primes[pindex]`, `h->table[index]`, `newtable[i]`, `newtable[index]`) and `posix.c` (`reopen_log_pipe[0..1]`, `str[rc]`, `poll_fds[...]`).
- `tools/xenstored` is a dom0 userspace daemon (not hypervisor code) and does not use `array_index_nospec()` or `evaluate_nospec()` anywhere in `tools/xenstored/`. All indices in `posix.c` and `primes[pindex]` are internal/dom0-only; `h->table[index]` is bounded via `indexFor()` unsigned modulo.
- Leads produced: none.

## c. Guest memory read twice (double fetch) or unchecked guest handles
- Checked all four files for hypervisor guest-memory helpers (`copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_okay`) and shared-ring reads.
- `domain.h`, `hashtable.c`, and `list.h` perform no guest-memory copies. `posix.c:183-201` (`xenbus_map`) maps `/proc/xen/xsd_kva` only when `domid == store_domid` (`domain.c:552`); guest xenbus ring reads occur in `domain.c:readchn` outside this chunk.
- Leads produced: none.

## d. Locking, ordering, RCU, teardown races, and use-after-free
- C `xenstored` is single-threaded with no mutexes, spinlocks, or RCU; the only asynchronous entry point in this chunk is `posix.c:99-105` (`trigger_reopen_log`, `SIGHUP` handler), which performs a single async-signal-safe `write()` of one byte to `reopen_log_pipe[1]`.
- Checked `hashtable.c:256-278` (`hashtable_iterate`): saves `e = e->next` before invoking `func(f->k, f->v, arg)` so removing the current entry is safe, and checked all 6 callbacks in `tools/xenstored/` (`core.c:clean_store_`, `domain.c:check_domain`, `domain_check_acc_init_sub`, `domain_check_acc_cb`, `domain_reset_global_acc_sub`, `dump_state_domain`). Noted that `hashtable_iterate` caches `struct entry **table = h->table` at line 262 while testing `h->tablelength` at line 264, which would dangle if a callback inserted into `h` and triggered `hashtable_expand()`; verified none of the 6 current callbacks insert into the iterated table, and `check_domain` returns `1` to abort iteration whenever `talloc_unlink` can free another domain (`domain.c:727-728`).
- Checked `hashtable.c:208-225` (`hashtable_replace`) and `hashtable.c:228-254` (`hashtable_remove`): verified `core.c:db_write` and `transaction.c:409` pass freshly allocated buffers distinct from `e->v`, `e->k` is reparented to `e` (sibling of `e->v`) in `hashtable_add`, and `hashtable_remove` returns immediately after `talloc_free(e)`.
- Checked `list.h:55-198` and all callers of `list_add`, `list_add_tail`, `list_del`, `list_empty`, `list_top`, and `list_for_each_entry*` in `tools/xenstored/`: `list_del` poisons `next`/`prev`, and `core.c:2850-2880` explicitly avoids `list_for_each_entry_safe` over `connections` using talloc reference counts.
- Checked `posix.c:241-252` (`socket_can_process`): calls `talloc_free(conn)` on poll error revents; verified `core.c:2858,2865,2872` holds an extra talloc reference around both `conn_can_read` and `conn_can_write` and skips further use when `talloc_free(conn) == 0`, while `core.c:initialize_fds` only invokes `conn_can_read`/`conn_can_write` when `conn->domain != NULL`.
- Leads produced: none.

## e. Reference counts, ownership, leaks, and underflows on error paths
- Checked `hashtable.c:59-87` (`create_hashtable`): `talloc_free(h)` on `h->table` allocation failure.
- Checked `hashtable.c:164-197` (`hashtable_add`): `talloc_steal` of `k`/`v` happens only after `talloc_zero(h, struct entry)` succeeds; `--h->entrycount` rolls back on `ENOMEM`.
- Checked `hashtable.c:228-254` (`hashtable_remove`) and `280-283` (`hashtable_destroy`): `talloc_free(e)` / `talloc_free(h)` reclaims stolen keys and values cleanly.
- Checked file descriptor ownership in `posix.c`: `write_pidfile` (51-63), `finish_daemonize` (109-115), `get_xenbus_evtchn` (149-165), `xenbus_map` (188-198), `accept_connection` (276-285), `destroy_fds` (290-291), `handle_special_fds` (381-383). No guest-triggerable fd or memory leaks.
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked `hashtable.c:101-142` (`hashtable_expand`): restores `h->primeindex--` when `talloc_realloc` returns NULL, leaving `h->table`, `h->tablelength`, and `h->loadlimit` consistent.
- Checked `hashtable.c:164-197` (`hashtable_add`): ignores `hashtable_expand` failure intentionally and inserts into existing table; rolls back `entrycount` if `struct entry` allocation fails.
- Checked `posix.c:154-160` (`get_xenbus_evtchn`): preserves `errno` across `close(fd)`.
- Checked `posix.c:219-239` (`readfd`): noted dom0-only error-handling bug where `errno == EAGAIN` sets `rc = 0` at line 225 and then falls through to `if ((rc == 0) && (len != 0)) { errno = EBADF; rc = -1; }` at lines 233-235; unreachable from guests and dead while accepted socket fds remain blocking.
- Checked `posix.c:45-64` (`write_pidfile`): noted dom0-startup-only issue where `lockf(fd, F_TLOCK, 0)` is released by `close(fd)` at line 63 and existing longer pidfile contents are not truncated.
- Leads produced: none.

## g. Hypercall continuations, preemption, and unbounded work
- Checked `hashtable.c:89-99` (`hash`), `144-162` (`hashtable_search_entry`), `164-197` (`hashtable_add`), and `228-254` (`hashtable_remove`) together with `core.c:2312-2322` (`hash_from_key_fn`) and `domain.c:95-110` (`quotas`): `hash()` applies only a fixed, unkeyed bijective bit-mix to the unkeyed 32-bit DJB2 hash of guest-controlled node paths in the global `nodes` hashtable. Colliding paths share identical 32-bit `e->h`, survive `hashtable_expand()`, defeat the `hashvalue == e->h` short-circuit check, and force linear `strcmp()` scans across all colliding entries inside the single-threaded `xenstored` event loop (including unthrottled `XS_READ` requests and recursive `XS_RM` operations).
- Checked `hashtable.c:101-142` (`hashtable_expand`) in-place rehash loop for termination: elements with `index == i` advance `pE`; elements moved to `index != i` have `indexFor(newsize, e->h) == index`, so they are never moved again when visited at bucket `index`, guaranteeing O(`tablelength + entrycount`) termination without cycles.
- Checked `posix.c:207-214,223-230` (`writefd`, `readfd`): retry loops execute only on `EINTR`.
- Leads produced: `X44-0254-01`.

## h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`, and `barf()` paths reachable by a guest
- Searched all four files for `assert`, `BUG`, `barf`, `exit`, and abort paths.
- `domain.h`, `hashtable.c`, and `list.h` contain no `assert`, `BUG`, or `barf` calls.
- All `barf`/`barf_perror`/`exit` calls in `posix.c` (`53,57,61,73,75,82,84,88,111,124,130,133,300,306,314,317,320,323,333,389,397`) lie on dom0 startup, dom0 live-update restore, internal `reopen_log_pipe`, or the dom0 UNIX listening socket; none are reachable by an unprivileged guest, stubdom, or driver domain.
- Leads produced: none.

## i. Uninitialized data copied to a guest
- Checked all allocations and writes in `domain.h`, `hashtable.c`, `list.h`, and `posix.c`.
- `hashtable.c` allocates via `talloc_zero`, `talloc_zero_array`, and `memset` on expanded tails (`66,70,121,180`) for internal daemon structures only.
- `posix.c:203-217` (`writefd`) transmits already-formatted `buffered_data` to dom0 UNIX socket clients; `posix.c:296-316` (`init_sockets`) initializes `addr.sun_family` and `addr.sun_path` for local `bind()` only. No uninitialized bytes are copied to any guest.
- Leads produced: none.

## j. 32-bit compat translation; PV vs HVM vs PVH paths; other vCPUs
- `tools/xenstored` is a 64-bit dom0 userspace process consuming the uniform architecture-neutral XenStore ring protocol (`struct xsd_sockmsg`) from all guest types (HVM, PVH, PV stubdom, driver domain). No 32-bit compat translation or per-vCPU state exists in these four files.
- Leads produced: none.

## k. XSM and privilege checks for stub domains and driver domains
- `xenstored` does not use hypervisor XSM hooks; access control uses `domain_is_unprivileged(conn)` / `domid_is_unprivileged()` and `conn->target`.
- Checked `posix.c:283` (`accept_connection`): assigns `conn->id = store_domid` to UNIX socket clients; access is restricted to dom0 via `/var/run/xenstored/socket` mode `0600` (`posix.c:319`, adjusted to `root:qubes 0660` in dom0 by Qubes `fix-dir-perms.sh`), inaccessible to guests, stubdoms, and driver domains.
- Checked `posix.c:137-201` (`unmap_xenbus`, `get_xenbus_evtchn`, `get_domain_evtchn`, `xenbus_map`): guarded by `domid == store_domid` (`domain.c:552,562`, `posix.c:177`), unreachable by guests, stubdoms, or driver domains.
- Leads produced: none.

## l. Chunk's own XSA history
- From `xsa-history.tsv`: `hashtable.c`, `list.h`, and `posix.c` have no prior XSAs (`-`).
- `domain.h` was touched by `XSA-115` (`190ddd3403ba`, special watches priv check), `XSA-206` (`083996c46b2d`, write transaction rate limit `wrl_*`), `XSA-322` (`496306324d8d`, revoke access rights for removed domains), `XSA-326` (`9c484bef8349`, quota control/accounting), `XSA-416` (`2a587de219cc`, temp alloc context), `XSA-417` (`ab128218225d`, node permission checks), and `XSA-419` (`755d3f9debf8`, remove nodes owned by destroyed domain).
- Re-checked the `domain.h` quota/memory accounting declarations (`enum accitem`, `quotas[ACC_N]`, `domain_memory_add_chk`, `domain_memory_add_nochk`) and their call sites for the same classes of bugs (quota bypass, accounting underflow, missing quota checks on guest-triggered memory growth): `domain_memory_add_chk` and `domain_memory_add_nochk` themselves correctly forward to `domain_memory_add(..., false/true)` with bounded sizes. Related quota-bypass/DoS surface noted in `hashtable.c:hash` (`X44-0254-01`) where WRL (from XSA-206) does not rate-limit reads hitting an unkeyed-hash collision bucket.
- Leads produced: `X44-0254-01`.
