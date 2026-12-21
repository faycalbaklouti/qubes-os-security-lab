# Findings — X44-0248 (`tools/xenstored/core.c:1-1500`)

## LEAD X44-0248R-01 | tools/xenstored/core.c:854 | Missing errno assignment in write_node_raw() and db_write() aborts xenstored at assert(conn->in == NULL) on ACC_MEM quota

- **Path from attacker to line:**
  1. Unprivileged domain writes an `XS_SET_PERMS` (or `XS_WRITE`) request to its xenbus shared ring.
  2. `main()` (`tools/xenstored/core.c:2868`) -> `handle_input()` (`tools/xenstored/core.c:2165,2230`) -> `consider_message()` (`tools/xenstored/core.c:2130,2156`) -> `process_message()` (`tools/xenstored/core.c:2063,2102`).
  3. `wire_funcs[XS_SET_PERMS].func` -> `do_set_perms()` (`tools/xenstored/core.c:1820,1861-1868`), or `wire_funcs[XS_WRITE].func` -> `do_write()` (`tools/xenstored/core.c:1594,1621-1622`).
  4. In `do_set_perms()`, `domain_nbentry_dec()` (`core.c:1861`) and `domain_nbentry_inc()` (`core.c:1864`) call `domain_acc_add()` (`domain.c:1910`) -> `acc_add_changed_dom()` (`domain.c:1057`), which unconditionally sets `errno = 0`.
  5. `do_set_perms()` calls `write_node(conn, node, NODE_MODIFY, false)` (`core.c:1867`) -> `write_node_raw()` (`core.c:873`) -> `db_write()` (`core.c:854`) -> `domain_memory_add()` (`core.c:621`, `domain.c:2071-2085`).
  6. When `ACC_MEM` hard quota is exceeded (`domain.c:2084`), `domain_memory_add()` returns `ENOMEM`, `db_write()` returns `ret` (`core.c:628`), and `write_node_raw()` returns `EIO` (`core.c:856`) — all without setting `errno`.
  7. Back in `do_set_perms()` (`core.c:1867-1868`) or `do_write()` (`core.c:1621-1622`), `return errno;` returns `0` without calling `send_ack()` or `send_error()`.
  8. `process_message()` (`core.c:2104`) skips `send_error()` because `ret == 0`, leaving `conn->in != NULL`; `consider_message()` (`core.c:2158`) immediately hits `assert(conn->in == NULL)` and terminates `xenstored` with `SIGABRT`.

- **What the attacker controls and what goes wrong:**
  An unprivileged domain controls its own nodes, payloads, permissions, and transactions under `/local/domain/<domid>/` up to default quotas (`ACC_NODES=1000`, `ACC_NODESZ=2048`, `ACC_TRANS=10`, `ACC_TRANSNODES=1024`, `ACC_MEM=2.5 MiB` in `domain.c:95-110`). By growing its accounted memory just below the `2,621,440`-byte `ACC_MEM` hard quota (so `domain_can_read()` at `domain.c:536` still accepts the next request) and then sending `XS_SET_PERMS` (adding permission entries to an owned node so the new size crosses `2,621,440` bytes) or `XS_WRITE` (extending an existing node's data across `2,621,440` bytes when `errno == 0`), the guest triggers the quota error in `db_write()` / `write_node_raw()`:

  ```c
  /* tools/xenstored/core.c:621-629 (db_write) */
  ret = domain_memory_add(conn, new_domid, size + name_len,
                          no_quota_check);
  if (ret) {
      /* Error path, so no quota check. */
      if (old_acc.memory)
          domain_memory_add_nochk(conn, old_domid,
                                  old_acc.memory + name_len);
      return ret;
  }

  /* tools/xenstored/core.c:854-856 (write_node_raw) */
  if (db_write(conn, db_name, data, size, &node->acc, mode,
               no_quota_check))
      return EIO;

  /* tools/xenstored/core.c:1864-1868 (do_set_perms) */
  if (domain_nbentry_inc(conn, get_node_owner(node)))
      return ENOMEM;

  if (write_node(conn, node, NODE_MODIFY, false))
      return errno;

  /* tools/xenstored/core.c:2156-2158 (consider_message) */
  process_message(conn, conn->in);

  assert(conn->in == NULL);
  ```

  In `do_set_perms()`, `domain_nbentry_inc()` calls `acc_add_changed_dom()` (`domain.c:1057`), which sets `errno = 0` immediately before `write_node()`. If the first quota hit invokes `syslog()` (`domain.c:2036`) and somehow alters `errno`, `domain->hard_quota_reported` is set to `true` while `db_write()` rolls `ACC_MEM` back below quota; a second identical `XS_SET_PERMS` takes the early `if (domain->hard_quota_reported) return true;` path (`domain.c:2034-2035`) with zero syscalls between `errno = 0` and `return errno`.
  - **Consequence 1 (`shown`):** `do_set_perms()` (`core.c:1868`) — and `do_write()` (`core.c:1622`) whenever `errno == 0` — returns `0` to `process_message()` without sending a reply or error, leaving `conn->in != NULL`, which triggers `assert(conn->in == NULL)` (`core.c:2158`) and aborts `xenstored` (`SIGABRT`).
  - **Consequence 2 (`shown`):** Even if `errno` happens to be non-zero in `do_write()`, `do_write()` returns the stale unrelated `errno` rather than `ENOMEM`/`EIO`.
  - **Consequence 3 (`inferred`):** Crashing dom0's `xenstored` breaks all Xenstore operations host-wide (qube startup/shutdown, device attachment, qrexec/qubesdb bootstrap) until reboot (`xenstored.service` has `RefuseManualStop=true` and no `Restart=`).

- **Preconditions under Qubes defaults:**
  - Any unprivileged domain (PVH AppVM, HVM qube, PV stubdom, or driver domain) with default xenbus access to `/local/domain/<domid>/`.
  - Default Qubes `xenstored` build (C `xenstored`, compiled without `-DNDEBUG`) and default `ACC_MEM` hard quota (`2.5 MiB`). No XSM policy, special device, or dom0 interaction required.
  - What could not be established from source alone: whether any Qubes-specific dom0 runtime wrapper or systemd drop-in overrides `XENSTORED_ARGS` (none found in `qubes-vmm-xen` or `qubes-core-admin`, but live dom0 `/etc/sysconfig/xencommons` was not inspected in this source-only review).

- **Decisive observation for a lab test:**
  Run an unprivileged qube to populate nodes/transactions under `/local/domain/<domid>/` until its `ACC_MEM` is a few bytes below `2,621,440` bytes (`xenstore-control quota` in dom0 confirms), then issue `XS_SET_PERMS` adding one permission entry on an owned node (twice if needed so `hard_quota_reported` is set). Observe dom0 `xenstored` aborting with `Assertion 'conn->in == NULL' failed` (`SIGABRT`) in the journal and `xenstored` PID exiting.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` (`dev-qubes`, HEAD `119f9b8f47`): `git log -L :db_write:tools/xenstored/core.c` and `git log -L :write_node_raw:tools/xenstored/core.c` confirm both `db_write()` (`core.c:623-628`) and `write_node_raw()` (`core.c:854-856`) are unchanged and unfixed. Introduced in XSA-326 commit `00e9e32d02` (`tools/xenstore: add memory accounting for nodes`), which added `domain_memory_add()` returning `ret` without setting `errno`.
  - `xsa-history.tsv`: no XSA fixes this missing `errno` assignment.
  - `/srv/qubes-lab/tracker`: grep for `write_node_raw`, `db_write`, and `do_set_perms` returned zero hits for `xenstored`.

- **Comparison with `r43`:**
  `r43` (`tools/xenstored/core.c`, Xen 4.19.6 / Qubes 4.3) has the exact same code in `db_write()`, `write_node_raw()`, `write_node()`, `do_write()`, `do_set_perms()`, and `consider_message()`.

- **Variants checked:**
  - `xenidx.py similar r44:tools/xenstored/core.c:write_node_raw` (top hits: `write_node`, `db_write`, `do_write`, `create_node`, `read_node`, `access_node`, `read_node_helper`, `manual_node_perms`, `read_node_alloc`) and `xenidx.py similar r44:tools/xenstored/core.c:db_write` (also `domain_nbentry_inc`, `db_delete`, `domain_memory_add`).
  - `xenidx.py query --tree r44 "returns error code without setting errno while caller returns errno"` plus full grep of `return errno;` across `tools/xenstored/`:
    - `do_write()` (`core.c:1621-1622`) and `do_set_perms()` (`core.c:1867-1868`): both exhibit the bug (`if (write_node(...)) return errno;`).
    - `create_node()` (`core.c:1556-1588`): safe (captures `ret = write_node(...)` and assigns `errno = ret` at line 1588).
    - `delete_child()` (`core.c:1681`): safe (explicitly assigns `errno = remove_child_entry(...) ? EIO : 0`).
    - `write_node_raw()` (`core.c:824-825`): minor same-pattern variant — calls `if (domain_adjust_node_perms(node)) return errno;` where `domain_adjust_node_perms()` (`domain.c:1827`) returns `ENOMEM` without assigning `errno` (mitigated in practice because glibc `malloc` sets `errno = ENOMEM` on OOM).
    - `domain_memory_add()` (`domain.c:2076-2085`): returns `ENOMEM` on quota exceeded without setting `errno`, feeding `db_write()` (`core.c:628`).

- **Optional features / parameters and Qubes defaults:**
  - Xenstore implementation: C `xenstored` (`qubes-vmm-xen/xen.spec.in:621-623,706,710,1015`, OCaml `oxenstored` disabled; guest cannot change).
  - `NDEBUG`: not defined in `tools/xenstored/Makefile*` or `qubes-vmm-xen/xen.spec.in` (`assert()` compiled in; guest cannot change).
  - `quotas[ACC_MEM]`: hard limit `2.5 MiB` (`tools/xenstored/domain.c:99-101`), no override in `sysconfig.xencommons.in` (`XENSTORED_ARGS=`; guest cannot change).

- **Ratings:**
  - `defect: high` — clear contract mismatch (`db_write` and `write_node_raw` return non-zero without setting `errno`, while `do_set_perms` and `do_write` return `errno`), deterministically hitting `assert(conn->in == NULL)` after `acc_add_changed_dom()` zeroes `errno`.
  - `trigger under Qubes defaults: high` — any unprivileged qube can reach `ACC_MEM = 2.5 MiB` under default quotas (via nodes and/or transactions) and trigger `XS_SET_PERMS` or `XS_WRITE` on its own nodes to crash dom0 `xenstored`.

---

## LEAD X44-0248R-02 | tools/xenstored/core.c:1160 | Quadratic O(N^2) duplicate scan over conn->out_list in send_event() before quota check hangs single-threaded xenstored

- **Path from attacker to line:**
  1. Unprivileged domain registers up to `ACC_WATCH` (128) relative watches on a short path under `/local/domain/<domid>/` with distinct 1-byte tokens, modifies up to `ACC_NODES`/`ACC_TRANSNODES` (~1000) child nodes in one transaction, and sends `XS_TRANSACTION_END` (`"T"`).
  2. `main()` (`core.c:2868`) -> `handle_input()` (`core.c:2165,2230`) -> `consider_message()` (`core.c:2130,2156`) -> `process_message()` (`core.c:2063,2102`) -> `do_transaction_end()` (`transaction.c:518,547`) -> `finalize_transaction()` (`transaction.c:358,424`).
  3. For each of the ~1000 modified nodes in `trans->accessed`, `finalize_transaction()` calls `fire_watches()` (`watch.c:130,178`), which iterates all 128 matching watches and calls `send_event()` (`core.c:1131`) up to ~128,000 times synchronously inside one non-preemptible request handler.
  4. On each call where `path[0] != '@'`, `send_event()` executes the linear loop at `core.c:1160-1170` across every entry already on `conn->out_list` BEFORE checking `domain_memory_add_chk()` at `core.c:1172`.

- **What the attacker controls and what goes wrong:**
  Under default quotas (`domain.c:95-110`: `ACC_NODES=1000`, `ACC_WATCH=128`, `ACC_TRANSNODES=1024`, `ACC_MEM=2,621,440` bytes), a guest chooses short relative watch paths and 1-byte tokens so `len = strlen(path) + 1 + strlen(token) + 1` is as small as 6-8 bytes, making `len + sizeof(bdata->hdr)` only 22-24 bytes per queued event. Because `send_event()` accounts only `len + sizeof(bdata->hdr)` (ignoring `sizeof(struct buffered_data)` and two talloc chunk headers), ~109,000 distinct watch events fit within the `2.5 MiB` `ACC_MEM` quota while consuming ~30-35 MiB of actual heap.

  ```c
  /* tools/xenstored/core.c:1160-1175 (send_event) */
  if (path[0] != '@') {
      list_for_each_entry(bd, &conn->out_list, list) {
          if (bd->watch_event && bd->hdr.msg.len == len &&
              !memcmp(bdata->buffer, bd->buffer, len)) {
              trace("dropping duplicate watch %s %s for domain %u\n",
                    path, token, conn->id);
              talloc_free(bdata);
              return;
          }
      }
  }

  if (domain_memory_add_chk(conn, conn->id, len + sizeof(bdata->hdr))) {
      talloc_free(bdata);
      return;
  }
  ```

  - **Consequence 1 (`shown`):** Growing `conn->out_list` to `N ≈ 109,000` entries inside a single `XS_TRANSACTION_END` performs `N*(N-1)/2 ≈ 5.9 × 10^9` list iterations in `send_event()`.
  - **Consequence 2 (`shown`):** Because the duplicate scan (`core.c:1160-1170`) runs BEFORE `domain_memory_add_chk()` (`core.c:1172`), after `ACC_MEM` is saturated the remaining ~18,000 `send_event()` calls in the same transaction commit still scan all ~109,000 entries before being rejected (`+1.9 × 10^9` more iterations, totaling ~7.8 billion pointer-chasing iterations in one unpreemptible handler).
  - **Consequence 3 (`shown`):** `send_event()` allocates both `struct buffered_data` via `new_buffer()` (`core.c:1142`) and a separate `talloc_array()` (`core.c:1146`) even when `len <= DEFAULT_BUFFER_SIZE`, while billing only `len + sizeof(bdata->hdr)` (~24 B) to `ACC_MEM`, giving >12x real heap amplification (~35 MiB actual RSS per 2.5 MiB accounted) that exceeds CPU L2/L3 caches during the scan.
  - **Consequence 4 (`inferred`):** Because `xenstored` is single-threaded, one guest request stalls dom0 `xenstored` at 100% CPU for tens of seconds to minutes, freezing all Xenstore traffic for dom0 and every other qube. Once the stall exceeds `timeout_watch_event_msec` (20 s, `core.c:70`), `check_event_timeout()` (`core.c:254-277`) immediately flushes all ~109,000 expired events on the next poll cycle, restoring `ACC_MEM` and `ACC_OUTST` so the guest can repeat the stall indefinitely (WRL debit for 1 transaction commit recovers in milliseconds).

- **Preconditions under Qubes defaults:**
  - Any single unprivileged domain (PVH AppVM, HVM qube, PV stubdom, or driver domain) with normal access to its own `/local/domain/<domid>/` subtree.
  - Default C `xenstored` quotas and `timeout_watch_event_msec = 20000`. No cross-domain watches, special permissions, or dom0 interaction needed.
  - What could not be established from source alone: exact wall-clock duration of ~7.8 billion list-node traversals on Qubes hardware (depends on CPU/DRAM cache latency; estimated tens of seconds to >1 minute).

- **Decisive observation for a lab test:**
  From an unprivileged qube, create ~990 short child nodes under one directory, register 128 relative watches with distinct 1-byte tokens on that directory, modify all ~990 nodes in one transaction, and commit it. Measure `xenstored` CPU utilization and dom0 `xenstore-read /local/domain/0/name` latency during the commit; observe a multi-second to multi-minute complete freeze of all dom0 and sibling-qube Xenstore requests while `xenstored` spins at 100% CPU inside `send_event()`.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` (`dev-qubes`, HEAD `119f9b8f47`): `git log -L :send_event:tools/xenstored/core.c` shows `send_event()` has not changed since XSA-326 commit `d0740236fd`; the `O(N)` scan from `b5c0bdb96d` still precedes `domain_memory_add_chk()` from `f6d0013364`.
  - `xsa-history.tsv`: XSA-326 introduced the duplicate-watch scan and response memory accounting; no subsequent XSA fixed the `O(N^2)` complexity or check ordering.
  - `/srv/qubes-lab/tracker`: grep for `send_event` found no `xenstored` entries.

- **Comparison with `r43`:**
  `r43` (`tools/xenstored/core.c`, Xen 4.19.6 / Qubes 4.3) has byte-identical `send_event()` code.

- **Variants checked:**
  - `xenidx.py similar r44:tools/xenstored/core.c:send_event`: `send_reply`, `fire_watches`, `do_watch`, `check_event_timeout`, `add_buffered_data`, `write_messages`, `add_watch`.
  - `xenidx.py query --tree r44 "linear scan over outgoing buffer list for duplicate watch events before memory quota check"`: `check_event_timeout`, `queue_watches`, `do_watch`, `conn_delete_all_watches`.
  - Inspection of hits:
    - `free_buffered_data()` (`core.c:206-211`): breaks on the first `req->timeout_msec != 0` (`O(1)` for queued watch events).
    - `check_event_timeout()` (`core.c:256-277`): linear `O(N)` once per timeout tick, not `O(N^2)` per event.
    - `do_watch()` (`watch.c:253-257`): scans `conn->watches`, bounded by `ACC_WATCH = 128`.
    - `fire_watches()` (`watch.c:147-181`): amplifies each modified node by `ACC_WATCH` (128) calls into `send_event()`.
    - `send_reply()` (`core.c:1076-1124`): uses `default_buffer` for `<= 16` B and does not scan `out_list`.

- **Optional features / parameters and Qubes defaults:**
  - C `xenstored` (`qubes-vmm-xen/xen.spec.in:621-623,706,1015`), default quotas (`domain.c:95-110`: `ACC_NODES=1000`, `ACC_WATCH=128`, `ACC_TRANSNODES=1024`, `ACC_MEM=2.5 MiB`), `timeout_watch_event_msec=20000` (`core.c:70`), WRL (`WRL_RATE=200`, `WRL_DBURST=10`, `domain.c:182-183`). None are guest-changeable.

- **Ratings:**
  - `defect: high` — unambiguous `O(N^2)` algorithmic complexity over a ~10^5-element linked list inside a single-threaded daemon's synchronous request path, compounded by running the scan before the `ACC_MEM` quota rejection.
  - `trigger under Qubes defaults: high` — directly reachable by any unprivileged qube using only its own `/local/domain/<domid>/` nodes, watches, and one transaction under unmodified Qubes defaults.

---

## LEAD X44-0248R-03 | tools/xenstored/core.c:1172 | send_event() charges watch-event memory to watcher's ACC_MEM quota enabling cross-domain quota exhaustion and silent event drops

- **Path from attacker to line:**
  1. Unprivileged attacker domain `domA` modifies nodes under a path writable by `domA` and watched by another domain `domV` (an unprivileged driver domain such as `sys-net`/`sys-usb`, an HVM stubdom, or a dom0 daemon) — for example `/local/domain/<domA>/device/...` or `/local/domain/<domA>` — batching up to `ACC_TRANSNODES` (1024) distinct long-path nodes in `XS_TRANSACTION_END`.
  2. `main()` (`core.c:2868`) -> `handle_input()` (`core.c:2230`) -> `consider_message()` (`core.c:2156`) -> `process_message()` (`core.c:2102`) -> `do_transaction_end()` (`transaction.c:547`) -> `finalize_transaction()` (`transaction.c:424`) -> `fire_watches()` (`watch.c:130,178`) -> `send_event(req, i, ...)` (`core.c:1131,1172-1181`), where `i` (`conn`) is the watcher `domV` and `req` is `domA`'s `conn->in`.

- **What the attacker controls and what goes wrong:**
  `domA` controls the number of modified nodes per transaction (up to `ACC_TRANSNODES = 1024`) and their relative path lengths (up to `ACC_PATHLEN = 2048` bytes), producing watch events up to ~2 KiB each (up to ~2 MiB per matching watch on `domV` in a single synchronous transaction commit, and up to `ACC_OUTST = 20` concurrent unacked commits). In `send_event()`:

  ```c
  /* tools/xenstored/core.c:1172-1181 (send_event) */
  if (domain_memory_add_chk(conn, conn->id, len + sizeof(bdata->hdr))) {
      talloc_free(bdata);
      return;
  }

  if (timeout_watch_event_msec && domain_is_unprivileged(conn)) {
      bdata->timeout_msec = get_now_msec() + timeout_watch_event_msec;
      if (!conn->timeout_msec)
          conn->timeout_msec = bdata->timeout_msec;
  }
  ```

  `send_event()` charges `len + sizeof(bdata->hdr)` to **`conn->id` (the watcher)**, not to `req->pend.ref.domid` (the modifying domain `domA`). Because `xenstored` is single-threaded, `domV` cannot drain any output from `domV->out_list` while `domA`'s `finalize_transaction()` is running.
  - **Consequence 1 (`shown`):** A single transaction commit (or two commits within `ACC_OUTST = 20`) from `domA` synchronously adds ~2 MiB per matching watch to `domV`'s `ACC_MEM` (`d->acc_val[ACC_MEM]`), exhausting `domV`'s `2.5 MiB` hard quota even when `domV` is actively reading its xenbus ring.
  - **Consequence 2 (`shown`):** Once `domV`'s `ACC_MEM` reaches hard quota, `send_event()` at `core.c:1172-1174` silently drops all further watch events for `domV` — including legitimate events from dom0, `@releaseDomain`, or other peer domains — and `domV`'s own `XS_WRITE`/`XS_SET_PERMS`/`XS_WATCH`/`XS_READ` (>16 B) calls fail with `ENOMEM`/`EIO` (and `XS_SET_PERMS`/`XS_WRITE` on `domV` can trigger Lead `X44-0248R-01`'s `assert` crash).
  - **Consequence 3 (`shown`):** When the watcher `conn` is privileged (`dom0`), `domain_chk_quota()` returns `false` (`domain.c:2026`) and `core.c:1177` skips `timeout_watch_event_msec`, so `domA` can queue up to `ACC_OUTST * ACC_TRANSNODES * ~2 KiB ≈ 40 MiB` per dom0 watch with no memory quota and no expiration if a dom0 watcher pauses or is slow.
  - **Consequence 4 (`inferred`):** In Qubes OS, driver domains (`sys-net`, `sys-usb`) and HVM stubdomains watch guest frontend subtrees; a malicious AppVM can exhaust its backend driver domain's `ACC_MEM` quota, dropping backend/hotplug watch events for other qubes sharing `sys-net` or `sys-usb`.

- **Preconditions under Qubes defaults:**
  - An unprivileged guest `domA` and a second domain `domV` (driver domain `sys-net`/`sys-usb`, stubdom, or dom0 daemon) holding a subtree watch (without depth limit, or depth >= 1) on a path writable by `domA`.
  - What could not be established from source alone: the exact watch paths and depth flags registered by Qubes's `sys-net`/`sys-usb` Linux xenbus backends (`xen-netback`, `xen-blkback`, `usbback`) and HVM stubdom `qemu` on a live Qubes 4.3/4.4 host (specifically whether those watches cover a subtree where `domA` can create/modify many distinct child paths, vs watching only a single leaf node such as `.../state` where deduplication at `core.c:1160` collapses repeated writes).

- **Decisive observation for a lab test:**
  On a live Qubes host, inspect active watches for `sys-net`, `sys-usb`, an HVM stubdom, and dom0 daemons; for any subtree watch covering a guest-writable directory under `/local/domain/<domA>/`, commit a transaction from `domA` creating/modifying ~1000 long-path nodes under that watched subtree and check `xenstore-control quota <domV>` and dom0 syslog for `"Domain <domV> exceeds hard memory quota"` and dropped watch events on `domV`.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` (`dev-qubes`, HEAD `119f9b8f47`): `git log -L :send_event:tools/xenstored/core.c` confirms `core.c:1172` (`domain_memory_add_chk(conn, conn->id, ...)`) and `core.c:1177` (`domain_is_unprivileged(conn)`) are unchanged since XSA-326 commits `f6d0013364` and `d0740236fd`.
  - `xsa-history.tsv`: no XSA fixes cross-domain watcher `ACC_MEM` billing.
  - `/srv/qubes-lab/tracker`: grep for `send_event` found no `xenstored` entries.

- **Comparison with `r43`:**
  `r43` (`tools/xenstored/core.c`, Xen 4.19.6 / Qubes 4.3) has byte-identical `send_event()` code.

- **Variants checked:**
  - `xenidx.py similar r44:tools/xenstored/core.c:send_event` and `xenidx.py query --tree r44 "linear scan over outgoing buffer list for duplicate watch events before memory quota check"`:
    - `send_reply()` (`core.c:1106`): charges `conn->id` where `conn` IS the requesting domain itself — no cross-domain billing issue.
    - `add_watch()` (`watch.c:213`): charges `conn->id` where `conn` IS the domain registering the watch — no cross-domain billing issue.
    - `db_write()` (`core.c:612,621`): charges node owner (and `construct_node()` forces `perms[0].id = conn->id` for unprivileged creators at `core.c:1483-1484`) — no cross-domain billing on node creation.
    - `check_event_timeout()` (`core.c:261`) + `send_event()` (`core.c:1184-1186`): related note — a malicious guest watching a backend node writable by `sys-net` can partially fill its own `rsp` ring so 1 byte of a single watch event is written (`used > 0`), preventing `check_event_timeout()` from timing it out and pinning 1 of `sys-net`'s 20 `ACC_OUTST` slots (at most 1 slot per malicious guest).

- **Optional features / parameters and Qubes defaults:**
  - C `xenstored` (`qubes-vmm-xen/xen.spec.in:621-623,706,1015`), `quotas[ACC_MEM] = 2.5 MiB` (`domain.c:99-101`), `quotas[ACC_TRANSNODES] = 1024` (`domain.c:104`), `quotas[ACC_PATHLEN] = 2048` (`domain.c:106-108`), `timeout_watch_event_msec = 20000` (`core.c:70`). None are guest-changeable.
  - Subtree vs leaf-only watch depth on Qubes backend driver domains / stubdoms / dom0 daemons: `unknown` (requires live inspection of registered watches).

- **Ratings:**
  - `defect: medium` — charging watch-event memory to the watcher rather than the triggering domain violates per-domain quota isolation and allows one domain's writes to drop another domain's watch events or stall its xenbus quota, and leaves privileged watchers without quota or timeout.
  - `trigger under Qubes defaults: unknown` — depends on whether `sys-net`, `sys-usb`, stubdoms, or dom0 daemons hold subtree watches (rather than single-leaf watches) over guest-writable paths under Qubes OS defaults.
