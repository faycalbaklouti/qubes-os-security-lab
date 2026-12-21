# Findings: X44-0249 (`tools/xenstored/core.c:1501-2929`)

## LEAD X44-0249-01 | tools/xenstored/core.c:1867 | do_set_perms and do_write discard write_node error and return errno 0, aborting xenstored at consider_message assert

- **Path from attacker to defect:**
  1. Any unprivileged domain (PVH/HVM AppVM, PV stub domain, or driver domain) writes an `XS_SET_PERMS` or `XS_WRITE` message into its xenbus shared ring and signals its xenstore event channel.
  2. `main()` (`tools/xenstored/core.c:2867-2868`) -> `handle_input()` (`tools/xenstored/core.c:2165-2230`) reads header and payload into `conn->in` without charging `ACC_MEM`, then calls `consider_message(conn)` (`tools/xenstored/core.c:2230`).
  3. `consider_message()` (`tools/xenstored/core.c:2156`) calls `process_message(conn, conn->in)`.
  4. `process_message()` (`tools/xenstored/core.c:2102`) dispatches to `do_set_perms()` (`tools/xenstored/core.c:1820`) or `do_write()` (`tools/xenstored/core.c:1594`).
  5. In `do_set_perms()`, lines `1861` and `1864` call `domain_nbentry_dec()` and `domain_nbentry_inc()` -> `domain_acc_add()` (`tools/xenstored/domain.c:1910`) -> `acc_add_changed_dom()` (`tools/xenstored/domain.c:1057`), which explicitly sets `errno = 0`.
  6. `do_set_perms()` (`tools/xenstored/core.c:1867`) or `do_write()` on an existing node (`tools/xenstored/core.c:1621`) calls `write_node(conn, node, NODE_MODIFY, false)` -> `write_node_raw()` (`tools/xenstored/core.c:873`) -> `db_write()` (`tools/xenstored/core.c:854`) -> `domain_memory_add(conn, new_domid, size + name_len, false)` (`tools/xenstored/core.c:621`).
  7. When the updated node crosses `quotas[ACC_MEM].val[Q_IDX_HARD]` (default 2.5 MB = 2,621,440 bytes), `domain_chk_quota()` (`tools/xenstored/domain.c:2033-2040`) returns `true`, `domain_memory_add()` returns `ENOMEM` without setting `errno` (`tools/xenstored/domain.c:2085`), `db_write()` restores the old memory count and returns `ENOMEM` without setting `errno` (`tools/xenstored/core.c:628`), and `write_node_raw()` returns `EIO` without setting `errno` (`tools/xenstored/core.c:856`).
  8. `do_set_perms()` (`tools/xenstored/core.c:1867-1868`) and `do_write()` (`tools/xenstored/core.c:1621-1622`) discard the non-zero return value of `write_node()` and execute `return errno;` (which is `0`).
  9. `process_message()` (`tools/xenstored/core.c:2104`) sees `ret == 0` so it skips `send_error()`; because the handler returned before `send_ack()`, `send_reply()` never ran and `conn->in` remains non-NULL.
  10. `consider_message()` (`tools/xenstored/core.c:2158`) evaluates `assert(conn->in == NULL)`.

- **Attacker control, missing check, and consequences:**
  - The attacker controls the node values, paths, and permission lists under `/local/domain/<domid>/` (up to `ACC_NODES` = 1000 nodes of up to `ACC_NODESZ` = 2048 bytes + `ACC_PATHLEN` = 2048 bytes = ~3.9 MB, exceeding the 2.5 MB `ACC_MEM` hard quota) and sends an `XS_SET_PERMS` (or `XS_WRITE` on an existing node) that increases node size across `ACC_MEM` while starting below `ACC_MEM` (so `domain_can_read()` at `domain.c:536` allows reading the request).
  - Quoted defective code (`tools/xenstored/core.c`):
    ```c
    /* do_write(), lines 1618-1623 */
    } else {
        node->data = in->buffer + offset;
        node->hdr.datalen = datalen;
        if (write_node(conn, node, NODE_MODIFY, false))
            return errno;
    }

    /* do_set_perms(), lines 1861-1868 */
    if (domain_nbentry_dec(conn, get_node_owner(node)))
        return ENOMEM;
    node_perms_to_node(&perms, node);
    if (domain_nbentry_inc(conn, get_node_owner(node)))
        return ENOMEM;

    if (write_node(conn, node, NODE_MODIFY, false))
        return errno;

    /* consider_message(), lines 2156-2158 */
    process_message(conn, conn->in);

    assert(conn->in == NULL);
    ```
  - Quoted callee chain that omits setting `errno` (`tools/xenstored/domain.c:1057,2084-2085` and `tools/xenstored/core.c:621-629,854-856`):
    ```c
    /* domain.c:1057 */
    errno = 0;
    /* domain.c:2084-2085 */
    if (domain_chk_quota(conn, ret + mem) && !no_quota_check)
        return ENOMEM;
    /* core.c:854-856 */
    if (db_write(conn, db_name, data, size, &node->acc, mode,
                 no_quota_check))
        return EIO;
    ```
  - Consequences:
    - `shown`: `do_set_perms()` returns `0` without calling `send_ack()` or `send_error()`, leaving `conn->in != NULL`, and `consider_message()` aborts `xenstored` with `SIGABRT` via `assert(conn->in == NULL)` (`core.c:2158`). The same `return 0` occurs in `do_write()` (`core.c:1622`) whenever `errno == 0` upon entry (for instance after any preceding request calling `acc_add_changed_dom()`, as `readchn()` performs no failing syscalls).
    - `shown`: In `do_write()`, if `errno` holds a stale non-zero value from an unrelated operation, `send_error()` returns that wrong error code instead of `EIO`/`ENOMEM`.
    - `inferred`: Even if `assert()` were disabled (`NDEBUG`), leaving `conn->in` non-NULL with `inhdr == false` and `used == hdr.msg.len` would leave `xenstored` re-executing the same request on subsequent `handle_input()` calls without advancing `req_cons`.
    - `inferred`: Because `xenstored.service` does not configure `Restart=always` and `launch-xenstore` / `xencommons` note that `xenstored` cannot be restarted, terminating dom0 `xenstored` breaks xenbus, qube startup/teardown, and qrexec/toolstack operations host-wide until reboot.

- **Preconditions under Qubes defaults and unknowns:**
  - Any unprivileged domain (PVH/HVM AppVM, PV stubdom, driver domain) with default xenstore access to its own `/local/domain/<domid>/` tree. No XSM (off in Qubes), no special devices, no live-update, no transactions needed.
  - Requires C `xenstored` compiled without `-DNDEBUG` and with default `ACC_MEM` (2.5 MB) reachable below `ACC_NODES * (ACC_NODESZ + ACC_PATHLEN)`.
  - Verified from `qubes-vmm-xen/xen.spec.in` (`%define build_ocaml 0`, no `-DNDEBUG` in `RPM_OPT_FLAGS` / `EXTRA_CFLAGS_XEN_TOOLS`) and `tools/xenstored/domain.c:96-109` (defaults: `ACC_NODES=1000`, `ACC_NODESZ=2048`, `ACC_PATHLEN=2048`, `ACC_MEM=2.5 MB`).
  - Unknown: whether dom0's installed `/etc/sysconfig/xencommons` on a live Qubes host overrides any `XENSTORED_ARGS` quotas (none are patched into `qubes-vmm-xen`, so defaults are expected).

- **Decisive observation for a lab test:**
  - On a live Qubes OS dom0 running stock C `xenstored`, have one unprivileged qube create nodes under its own `/local/domain/<domid>/` tree until its accounted `ACC_MEM` is a few bytes below 2,621,440 bytes, then issue an `XS_SET_PERMS` request adding permission entries to one of its own nodes so the new node size crosses the 2,621,440-byte hard quota. Observe `xenstored` aborting with `SIGABRT` on assertion `conn->in == NULL` at `core.c:2158` (logged via `systemd-coredump`/journal) and becoming unresponsive to `xenstore-ls` in dom0.

- **Duplicate search:**
  - `dev-qubes` (`4.23-unstable`): `git log -L` shows both `do_write()` (`core.c:1621-1622`) and `do_set_perms()` (`core.c:1867-1868`) remain unfixed on HEAD (`ce17dc6742`).
  - `xsa-history.tsv`: `XSA-481` (`4c61822b04`, CVE-2026-23555, reported by Marek Marczykowski-Gorecki) fixed the exact same `errno == 0` -> `assert(conn->in == NULL)` crash class in `canonicalize()`, but did not fix `do_write()` or `do_set_perms()` discarding `write_node()`'s return code.
  - Tracker (`/srv/qubes-lab/tracker`) and `docs/submissions.md`: grep for `do_set_perms`, `do_write`, `consider_message`, `write_node` found only `ENTRY-XEN-20261217` FINDING-03 (dom0-only `DOMID_ANY` NULL deref in `domain_alloc_permrefs`); no duplicate for this defect.

- **Other tree (`r43`):**
  - Identical defective code is present in `r43` (Xen 4.19.6) at `tools/xenstored/core.c:1614-1615` (`do_write`), `tools/xenstored/core.c:1860-1861` (`do_set_perms`), and `tools/xenstored/core.c:2144` (`consider_message`).

- **Variants (`xenidx.py` and grep):**
  - Ran `xenidx.py similar r44:tools/xenstored/core.c:do_set_perms`, `xenidx.py similar r44:tools/xenstored/core.c:do_write`, and `xenidx.py query --tree r44 "function returns errno after callee fails without setting errno"`, plus audited every `write_node()` and `return errno;` site across `tools/xenstored/`.
  - Checked all other `write_node()` callers: `create_node()` (`core.c:1556-1588`) properly captures `ret = write_node(...)` and assigns `errno = ret`; `remove_child_entry()` (`core.c:1670`) returns `write_node()`'s value directly; `manual_node_perms()` (`core.c:2299`) calls `barf_perror()` at startup.
  - Checked all other `return errno;` sites in `core.c`: `write_node_raw()` (`core.c:824-825`) returns `errno` if `domain_adjust_node_perms()` fails (talloc/malloc sets `errno = ENOMEM`); `do_get_perms()` (`core.c:1813`) relies on `node_perms_to_strings()` (`num_perms >= 1` always holds for valid nodes); `get_parent()` (`core.c:926`) explicitly sets `errno = ENOMEM`. Only `do_write()` (`core.c:1621-1622`) and `do_set_perms()` (`core.c:1867-1868`) discard `write_node()`'s return code.

- **Optional features / modes / parameters:**
  - `xenstored` daemon selection: Qubes defaults to C `xenstored` (`qubes-vmm-xen/xen.spec.in:4` `%define build_ocaml 0`, `qubes-core-admin-linux/system-config/75-qubes-dom0.preset:33`); guest cannot change.
  - Default `ACC_MEM` / `ACC_NODES` / `ACC_NODESZ` / `ACC_PATHLEN` quotas: hardcoded in `tools/xenstored/domain.c:95-110`, unoverridden in `launch-xenstore.in` and `qubes-vmm-xen/xen.spec.in`; guest cannot change.
  - `assert()` enabled: `NDEBUG` not set in `qubes-vmm-xen/xen.spec.in` or `tools/xenstored/Makefile*`; guest cannot change.

- **Ratings:**
  - `defect: high` — `do_set_perms()` and `do_write()` unequivocally discard `write_node()`'s error code and return zeroed `errno`, directly violating `consider_message()`'s `assert(conn->in == NULL)` invariant (exact XSA-481/CVE-2026-23555 crash class).
  - `trigger under Qubes defaults: high` — any unprivileged qube can deterministically trigger it under default quotas using ordinary `XS_WRITE` and `XS_SET_PERMS` requests on its own subtree, crashing dom0 `xenstored`.

---

## LEAD X44-0249-02 | tools/xenstored/core.c:1737 | rm_node calls corrupt and full check_store when guest XS_RM inside transaction hits ACC_TRANSNODES in walk_node_tree

- **Path from attacker to defect:**
  1. Any unprivileged domain starts a transaction (`XS_TRANSACTION_START`), accesses distinct paths via `XS_READ` until `trans->nodes == 1021`, and sends `XS_RM` on a node `/local/domain/<domid>/p` that has at least one child `c`.
  2. `handle_input()` (`core.c:2230`) -> `consider_message()` (`core.c:2156`) -> `process_message()` (`core.c:2102`) -> `do_rm()` (`core.c:1758`).
  3. `do_rm()` (`core.c:1766`) calls `get_node()` on `p` (`trans->nodes` becomes 1022) and then `rm_node(conn, ctx, name)` (`core.c:1790`).
  4. `rm_node()` (`core.c:1731`) reads `parent` (`trans->nodes` becomes 1023) and calls `walk_node_tree(ctx, conn, name, &walkfuncs, (void *)name)` (`core.c:1735`).
  5. `walk_node_tree()` reads `p` (already in `trans->accessed`), descends to child `c`, and calls `read_node(conn, tmpctx, name)` (`core.c:1973`).
  6. `read_node()` (`core.c:770`) -> `read_node_helper()` (`core.c:745`) -> `access_node(conn, node, NODE_ACCESS_READ, NULL)` (`transaction.c:251`) evaluates `domain_max_chk(conn, ACC_TRANSNODES, trans->nodes + 1)` (1024 >= 1024 -> `true`), sets `trans->fail = true; errno = ENOSPC;`, and returns `ENOSPC`.
  7. `walk_node_tree()` (`core.c:1974-1981`) sees `!node` with `errno == ENOSPC` (`!= ENOENT`) and sets `ret = WALK_TREE_ERROR_STOP` (`-1`), returning `WALK_TREE_ERROR_STOP`.
  8. `rm_node()` (`core.c:1737-1746`) checks `if (ret == WALK_TREE_ERROR_STOP)` and calls `corrupt(conn, "error when deleting sub-nodes of %s\n", name)` -> `check_store()` (`core.c:2518`).

- **Attacker control, missing check, and consequences:**
  - The attacker controls transaction node accesses (`trans->nodes` up to `ACC_TRANSNODES - 1 = 1023`) and issues `XS_RM` on a node with an unaccessed child in that transaction.
  - Quoted defective code (`tools/xenstored/core.c`):
    ```c
    /* rm_node(), lines 1735-1749 */
    ret = walk_node_tree(ctx, conn, name, &walkfuncs, (void *)name);
    if (ret < 0) {
        if (ret == WALK_TREE_ERROR_STOP) {
            /*
             * This can't be triggered by an unprivileged guest,
             * so calling corrupt() is fine here.
             * In fact it is needed in order to fix a potential
             * accounting inconsistency.
             */
            corrupt(conn, "error when deleting sub-nodes of %s\n",
                name);
            errno = EIO;
        }
        return errno;
    }

    /* walk_node_tree(), lines 1973-1982 */
    node = read_node(conn, tmpctx, name);
    if (!node) {
        /* Child not found - should not happen! */
        /* ENOENT case can be handled by supplied function. */
        if (errno == ENOENT && funcs->enoent)
            ret = funcs->enoent(ctx, conn, parent, name,
                        arg);
        else
            ret = WALK_TREE_ERROR_STOP;
    ```
  - Consequences:
    - `shown`: `rm_node()`'s assumption that `WALK_TREE_ERROR_STOP` is unreachable by unprivileged guests is false. Although `delnode_sub()` (`core.c:1700-1702`) returns `WALK_TREE_SUCCESS_STOP` when `access_node(..., NODE_ACCESS_DELETE)` fails, `walk_node_tree()` hits `ACC_TRANSNODES` earlier inside `read_node()` and returns `WALK_TREE_ERROR_STOP`.
    - `shown`: Each `XS_RM` request triggers `corrupt()` (`core.c:2502-2521`), which writes 3 `syslog(LOG_ERR)` lines and runs `check_store()` (`core.c:2460-2498`): a full tree walk from `"/"` across all domains, two hashtable builds, `talloc_memdup`/`talloc_strdup` of every node and key, a full `check_transactions()` scan, and a full `nodes` hashtable iteration.
    - `shown`: Because `corrupt()` neither closes nor ignores `conn`, `trans->nodes` stays at 1023, and the `NODE_ACCESS_READ` failure never commits a transaction (zero WRL debit), repeating the single `XS_RM` message in the same transaction re-triggers `corrupt()` + `check_store()` on every message.
    - `inferred`: On a single-threaded dom0 `xenstored` holding thousands of nodes across many running qubes, repeated single-message `check_store()` triggers can starve `xenstored` CPU for all domains and flood dom0's syslog/journal.

- **Preconditions under Qubes defaults and unknowns:**
  - Any unprivileged domain with default xenstore access (PVH/HVM AppVM, stubdom, driver domain). Uses default `ACC_TRANSNODES = 1024` (`tools/xenstored/domain.c:104`).
  - Note: even nonexistent paths read inside a transaction increment `trans->nodes` (`core.c:712`), so the guest only needs 2 actual nodes (`p` and `p/c`).
  - Unknown: exact CPU latency per `check_store()` call on a live Qubes dom0 depends on total host node count.

- **Decisive observation for a lab test:**
  - Have an unprivileged qube create two nodes (`p` and `p/c`), open a transaction, issue 1021 `XS_READ` calls on distinct relative names, and then send `XS_RM` on `p` in that transaction. Observe `EIO` returned to the guest and dom0 syslog recording `corruption detected by connection <domid>: err No space left on device: error when deleting sub-nodes of ...`, `Checking store ...`, and `Checking store complete.`, repeating on each subsequent `XS_RM` on `p` in the same transaction.

- **Duplicate search:**
  - `dev-qubes` (`4.23-unstable`): `git log -L` shows `rm_node()` (`core.c:1735-1749`, comment added in `a4ffaa0824`) and `walk_node_tree()` (`core.c:1973-1988`, `0d7c5d19bc`) are unchanged on HEAD (`ce17dc6742`).
  - `xsa-history.tsv`: XSA-418 (`297ac246a5`) / XSA-326 added treewalk deletion and the erroneous comment claiming unprivileged guests cannot trigger `WALK_TREE_ERROR_STOP`.
  - Tracker (`/srv/qubes-lab/tracker`) and `docs/submissions.md`: grep for `rm_node`, `walk_node_tree`, `WALK_TREE_ERROR_STOP` returned zero duplicates.

- **Other tree (`r43`):**
  - Identical code is present in `r43` (Xen 4.19.6) at `tools/xenstored/core.c:1728-1742` (`rm_node`) and `tools/xenstored/core.c:1966-1975` (`walk_node_tree`).

- **Variants (`xenidx.py`):**
  - Ran `xenidx.py similar r44:tools/xenstored/core.c:rm_node`, `xenidx.py similar r44:tools/xenstored/core.c:walk_node_tree`, and `xenidx.py query --tree r44 "tree walk error calls corrupt check_store on guest quota error"`.
  - Checked all other `walk_node_tree()` callers (`check_store`, `dump_state_nodes`, `domain_tree_remove`): all pass `conn == NULL` (no transaction / no guest `ACC_TRANSNODES` quota). Checked all other `corrupt()` callers (`ask_parents`, `destroy_node_rm`, `delete_child`, `domain_acc_add`, `do_transaction_end`): none can be triggered via `ACC_TRANSNODES` exhaustion.

- **Optional features / modes / parameters:**
  - `ACC_TRANSNODES` hard quota: default `1024` (`tools/xenstored/domain.c:104`), not overridden by Qubes; guest cannot change.
  - C `xenstored` daemon: Qubes default (`qubes-vmm-xen/xen.spec.in:4`); guest cannot change.

- **Ratings:**
  - `defect: high` — `rm_node()` explicitly documents a false security invariant and fails to distinguish quota errors (`ENOSPC`) from store corruption when calling `corrupt()`/`check_store()`.
  - `trigger under Qubes defaults: high` — any unprivileged qube can trigger repeated full `check_store()` scans and syslog floods with zero WRL debit using standard `XS_TRANSACTION_START`, `XS_READ`, and `XS_RM`.

---

## LEAD X44-0249-03 | tools/xenstored/core.c:1844 | do_set_perms checks domain_alloc_permrefs before permission and owner checks, exposing an unthrottled live-domid existence oracle

- **Path from attacker to defect:**
  1. Any unprivileged domain sends `XS_SET_PERMS` with any path (e.g. `"/"` or one of its own nodes) and first permission entry specifying an arbitrary target `domid` (`perms.p[0].id = <probe_domid>`).
  2. `handle_input()` (`core.c:2230`) -> `consider_message()` (`core.c:2156`) -> `process_message()` (`core.c:2102`) -> `do_set_perms()` (`core.c:1820`).
  3. `do_set_perms()` (`core.c:1844`) calls `domain_alloc_permrefs(conn, &perms)` (`tools/xenstored/domain.c:1774-1800`) **before** `get_node()` (`core.c:1850`) and **before** the unprivileged owner-change restriction (`core.c:1856-1858`).
  4. `domain_alloc_permrefs()` (`domain.c:1789-1796`) looks up `domid` in `domhash` (`find_domain_struct(domid)`) and, if absent, queries Xen via `xenmanage_get_domain_info(xm_handle, domid, NULL, NULL, &unique_id)`. If the domain does not exist, it sets `perms->p[0].perms |= XS_PERM_IGNORE`; if the domain exists (even if not yet introduced to xenstored), it leaves `XS_PERM_IGNORE` unset and calls `alloc_domain(NULL, domid, unique_id)`.
  5. `do_set_perms()` (`core.c:1846-1847`) checks `if (perms.p[0].perms & XS_PERM_IGNORE) return ENOENT;`, returning `ENOENT` for non-existent domids and proceeding to `get_node()` / owner check (`EACCES` or `EPERM`) for live domids.

- **Attacker control, missing check, and consequences:**
  - The attacker controls arbitrary `perms.p[0].id` values (any candidate domid 0..32751) in `XS_SET_PERMS`.
  - Quoted defective code (`tools/xenstored/core.c:1844-1858`):
    ```c
    if (domain_alloc_permrefs(conn, &perms))
        return ENOMEM;
    if (perms.p[0].perms & XS_PERM_IGNORE)
        return ENOENT;

    /* We must own node to do this (tools can do this too). */
    node = get_node(conn, ctx, in->buffer, &name,
            XS_PERM_WRITE | XS_PERM_OWNER, true);
    if (!node)
        return errno;

    /* Unprivileged domains may not change the owner. */
    if (domain_is_unprivileged(conn) &&
        perms.p[0].id != get_node_owner(node))
        return EPERM;
    ```
  - Consequences:
    - `shown`: Distinct error return (`ENOENT` when `<probe_domid>` does not exist in Xen vs `EACCES`/`EPERM` when `<probe_domid>` exists) lets any unprivileged qube enumerate every currently running domain ID on the host (AppVMs, disposables, stubdoms, system qubes, and booting unintroduced domains).
    - `shown`: Because the request fails before `write_node()`/`access_node()`, zero WRL debit is charged, allowing continuous unthrottled polling of domain creation and destruction across the host (even on R4.3 where `@releaseDomain` is restricted to `priv_domid`).
    - `shown`: For existing domains not yet introduced to `xenstored`, `domain_alloc_permrefs()` (`domain.c:1794`) also executes `xenmanage_get_domain_info()` and allocates a `struct domain` in `domhash` on behalf of an unprivileged caller whose request is about to be rejected with `EACCES`/`EPERM`.
    - `inferred`: Combined with Qubes's sequential non-reused domids, an isolated qube can monitor host VM count, start/stop timing of other qubes (including disposable VMs and HVM + stubdom pairs), and co-residency.

- **Preconditions under Qubes defaults and unknowns:**
  - Any unprivileged domain (PVH/HVM AppVM, stubdom, driver domain). No special privileges, watches, or transactions required; works on both R4.3 and R4.4 regardless of `@releaseDomain` permissions.
  - Unknown: whether upstream Xen treats domid existence disclosure via `XS_SET_PERMS` as within Xen's security threat model (Qubes's threat model treats cross-qube VM-lifecycle/domid disclosure as an information leak, as seen in `ENTRY-XEN-20261217` FINDING-02).

- **Decisive observation for a lab test:**
  - From an unprivileged qube, send `XS_SET_PERMS` on `"/"` (or one of the qube's own nodes) with a single permission `"n<D>"` where `<D>` is a known running unrelated qube's domid, and compare the error against an unused domid `<U>`. Observe `EACCES` (on `"/"`) or `EPERM` (on own node) for live `<D>` versus `ENOENT` for unused `<U>`.

- **Duplicate search:**
  - `dev-qubes` (`4.23-unstable`): `git log -L` shows `core.c:1844-1858` unchanged on HEAD (`ce17dc6742`).
  - `xsa-history.tsv`: XSA-322 / XSA-417 touched `do_set_perms()` permission handling without moving `domain_alloc_permrefs()` after `get_node()` and the owner-change check.
  - Tracker (`/srv/qubes-lab/tracker`) and `docs/submissions.md`: `ENTRY-XEN-20261217` reported FINDING-02 (`@releaseDomain` world-readable `WATCHDEPTH` in R4.4 `setup_structure()`) and FINDING-03 (dom0-only `DOMID_ANY` NULL deref in `domain_alloc_permrefs()`). Neither covers the unprivileged `do_set_perms()` `ENOENT` vs `EACCES`/`EPERM` live-domid existence oracle on both R4.3 and R4.4. (One earlier xenidx search in `work/XV-014/xenidx-runs.tsv` listed `domain_alloc_permrefs` at rank 12 for a hypervisor query, with no finding filed on `do_set_perms`.)

- **Other tree (`r43`):**
  - Identical ordering and oracle exist in `r43` (Xen 4.19.6) at `tools/xenstored/core.c:1837-1851` (`domain_alloc_permrefs(&perms)` and `XS_PERM_IGNORE -> ENOENT` before `get_node()` and `EPERM`).

- **Variants (`xenidx.py`):**
  - Ran `xenidx.py similar r44:tools/xenstored/core.c:do_set_perms` and `xenidx.py query --tree r44 "check domain existence before checking permissions on node"`.
  - Checked `do_get_feature()` (`domain.c:1371`, checks `domain_is_unprivileged()` before `find_or_alloc_existing_domain()`), `do_get_domain_path()` (`domain.c:1298`, formats string without domain lookup), `do_is_domain_introduced()` (`XS_FLAG_PRIV`), and `do_get_perms()` (`core.c:1807`, masks `XS_PERM_IGNORE` in `xenstore_perm_to_string()` so `perms[1..4]` do not leak via `XS_GET_PERMS`). No other unprivileged xenstored handler exposes this oracle.

- **Optional features / modes / parameters:**
  - C `xenstored` daemon: Qubes default (`qubes-vmm-xen/xen.spec.in:4`); guest cannot change.

- **Ratings:**
  - `defect: high` — domain existence lookup (`domain_alloc_permrefs()` + `ENOENT`) runs before both node permission verification and the unprivileged owner-change check.
  - `trigger under Qubes defaults: high` — any unprivileged qube on R4.3 or R4.4 can query arbitrary domids with a single unthrottled `XS_SET_PERMS` request.

---

## LEAD X44-0249-04 | tools/xenstored/core.c:1551 | create_node ACC_NODES quota check ignores conn->acc_list allowing ~1024-node overshoot, and domain_nbentry_inc error skips rollback

- **Path from attacker to defect:**
  1. Any unprivileged domain sends a single `XS_MKDIR` or `XS_WRITE` outside a transaction with a deep relative path of missing components (up to 2047 chars = 1024 single-character components within `ACC_PATHLEN = 2048`).
  2. `handle_input()` (`core.c:2230`) -> `consider_message()` (`core.c:2156`) -> `process_message()` (`core.c:2102`) -> `do_mkdir()` (`core.c:1646`) or `do_write()` (`core.c:1614`) -> `create_node()` (`core.c:1525`).
  3. `construct_node()` (`core.c:1429-1495`) builds a chain of `N` (up to 1024) new `struct node` entries, all with `i->parent != NULL`.
  4. In `create_node()`'s bottom-up loop (`core.c:1548-1568`), each iteration checks `domain_quota_add_exceeds(conn->domain, ACC_NODES, 1)` (`core.c:1551`) and accounts the created node via `domain_nbentry_inc(conn, get_node_owner(i))` (`core.c:1563`).
  5. Because `conn->in != NULL` and `ACC_NODES < ACC_REQ_N`, `domain_nbentry_inc()` -> `domain_acc_add()` (`domain.c:1900-1912`) buffers `+1` in `conn->acc_list` and does **not** update `conn->domain->acc_val[ACC_NODES]` until `acc_commit(conn)` inside `send_reply()` (`core.c:1084`).
  6. `domain_quota_add_exceeds()` (`domain.c:425-431`) only checks `d->acc_val[ACC_NODES] + 1 >= quota`, completely ignoring `conn->acc_list`.

- **Attacker control, missing check, and consequences:**
  - The attacker controls its current node count (e.g., 998 out of 1000 hard quota) and supplies a single multi-component relative path of up to 1024 missing nodes in `XS_MKDIR`/`XS_WRITE`.
  - Quoted defective code (`tools/xenstored/core.c:1548-1568`):
    ```c
    for (i = node; i; i = i->parent) {
        /* i->parent is set for each new node, so check quota. */
        if (i->parent &&
            domain_quota_add_exceeds(conn->domain, ACC_NODES, 1)) {
            ret = ENOSPC;
            goto err;
        }

        ret = write_node(conn, i, i->parent ? NODE_CREATE : NODE_MODIFY,
                 false);
        if (ret)
            goto err;

        /* Account for new node */
        if (i->parent) {
            if (domain_nbentry_inc(conn, get_node_owner(i))) {
                destroy_node_rm(conn, i);
                return NULL;
            }
        }
    }
    ```
  - Consequences:
    - `shown`: Starting at `acc_val[ACC_NODES] == 998` (< hard quota 1000), every iteration evaluates `998 + 1 < 1000`, so all 1024 new nodes (~1.1 MB total, well under `ACC_MEM = 2.5 MB`) are written and committed by `acc_commit(conn)`, overshooting the per-domain `nodes` hard quota from 1000 to ~2022 (> 2x quota) in one request. (Subsequent requests are blocked once `acc_val[ACC_NODES] >= 1000`; transactions still catch the overshoot at commit via `acc_fix_domains()`.)
    - `shown`: Separate error-path defect at lines `1563-1566`: if `domain_nbentry_inc()` fails (e.g., OOM in `acc_get_changed_domain()`), it calls `destroy_node_rm(conn, i)` and returns `NULL` directly instead of calling `destroy_node()` / `goto err;`, omitting `fail_transaction(conn->transaction)` (leaving `i` in `trans->accessed` as modified after deleting it from the DB) and skipping rollback of earlier loop iterations `node..i`. (Note: for an unprivileged guest, `conn->acc_list` only allocates on iteration 1, so only `fail_transaction()` is skipped under OOM.)

- **Preconditions under Qubes defaults and unknowns:**
  - Any unprivileged domain on Qubes R4.4 (Xen 4.22.0) using default quotas (`ACC_NODES=1000`, `ACC_PATHLEN=2048`, `ACC_MEM=2.5 MB`).
  - Impact is bounded to a one-shot overshoot of at most `ACC_PATHLEN / 2` (~1024) nodes and remains capped by `ACC_MEM = 2.5 MB`.

- **Decisive observation for a lab test:**
  - On R4.4 `xenstored`, have an unprivileged qube create 998 nodes, verify a single-level `XS_MKDIR` of one more node still succeeds or at 998 nodes issue one `XS_MKDIR` with a 2047-byte relative path of 1024 single-character components. Observe `XS_MKDIR` returning `OK` instead of `ENOSPC`, and dom0 `xenstore-control quota` reporting the domain's node count at ~2022 (> 1000 hard quota).

- **Duplicate search:**
  - `dev-qubes` (`4.23-unstable`): `git log -L` shows this regression was introduced in upstream commit `70fcc2531c` (`tools/xenstored: add central quota check functions`), which replaced `domain_nbentry(conn) >= hard_quotas[ACC_NODES].val` with `domain_quota_add_exceeds(conn->domain, ACC_NODES, 1)`, and remains unfixed on HEAD (`ce17dc6742`).
  - `xsa-history.tsv`: XSA-414 (`1cd3cc7ea2`) and XSA-415 (`5d71766bd1`) hardened `create_node()`'s `err:` rollback path but missed lines `1563-1566`.
  - Tracker (`/srv/qubes-lab/tracker`) and `docs/submissions.md`: no duplicate found for either the `ACC_NODES` bypass or the `1563-1566` rollback gap.

- **Other tree (`r43`):**
  - The `ACC_NODES` bypass does **not** affect `r43` (Xen 4.19.6), where `core.c:1544` calls `domain_nbentry(conn)` -> `domain_acc_add(conn, conn->id, ACC_NODES, 0, true)` (`r43` `domain.c:1581`), which includes `conn->acc_list`.
  - The incomplete `domain_nbentry_inc()` rollback at lines `1556-1559` **is** present identically in `r43`.

- **Variants (`xenidx.py` and grep):**
  - Ran `xenidx.py similar r44:tools/xenstored/core.c:create_node` and `xenidx.py query --tree r44 "quota check in loop ignores buffered uncommitted increments"`, plus grepped all callers of `domain_quota_add_exceeds()`.
  - Checked other `domain_quota_add_exceeds()` callers: `do_transaction_start()` (`transaction.c:481`, `ACC_TRANS` is immediately updated), `do_watch()` (`watch.c:259`, `ACC_WATCH` is immediately updated), `domain_can_read()` (`domain.c:534,536`, `ACC_OUTST`/`ACC_MEM` are immediately updated), `acc_fix_domains()` (`domain.c:1004`, passes total `cd->acc[ACC_NODES]`). Only `ACC_NODES` is `< ACC_REQ_N` (buffered in `conn->acc_list`), so `create_node()` (`core.c:1551`) is the only affected caller.

- **Optional features / modes / parameters:**
  - `ACC_NODES` (default 1000) and `ACC_PATHLEN` (default 2048) in `tools/xenstored/domain.c:96,106`; Qubes uses defaults; guest cannot change.

- **Ratings:**
  - `defect: high` — clear regression in `70fcc2531c` where a loop quota check never sees nodes created by earlier iterations of the same loop, plus incomplete rollback at `core.c:1563-1566`.
  - `trigger under Qubes defaults: high` — any unprivileged qube on R4.4 can exceed its `nodes` hard quota by ~1024 nodes in one `XS_MKDIR`/`XS_WRITE` (security impact is low because total memory remains capped by `ACC_MEM`).

---

## LEAD X44-0249-05 | tools/xenstored/core.c:1915 | walk_call_func converts WALK_TREE_RM_CHILDENTRY to WALK_TREE_OK instead of WALK_TREE_SKIP_CHILDREN on enter callbacks

- **Path from attacker to defect:**
  1. `check_store()` (`core.c:2460-2498`, reachable on startup, via `XS_CONTROL check`, or via guest-triggered `corrupt()` in `X44-0249-02`) calls `walk_node_tree(ctx, NULL, "/", &walkfuncs, &data)` with `walkfuncs.enter = check_store_step`.
  2. If a parent node contains a duplicated child entry, `check_store_step()` (`core.c:2384-2387`) detects `node->name` is already in `data->reachable` and returns `WALK_TREE_RM_CHILDENTRY` (`2`).
  3. `walk_node_tree()` (`core.c:1996-1997`) calls `walk_call_func(ctx, conn, node, parent, arg, funcs->enter)`.
  4. `walk_call_func()` (`core.c:1914-1915`) calls `rm_from_parent(conn, parent, node->name)`, which returns `WALK_TREE_OK` (`0`) on success, overwriting `ret = 0`.
  5. On the next iteration of `walk_node_tree()` (`core.c:1946`), `if (ret || node->childoff >= node->hdr.childlen)` evaluates false because `ret == 0`, so `walk_node_tree()` still descends into `node`'s children instead of skipping them.

- **Attacker control, missing check, and consequences:**
  - Requires a pre-existing duplicated child entry in a parent's `children` list (not creatable through normal guest commands alone).
  - Quoted defective code (`tools/xenstored/core.c:1913-1917` vs contract `tools/xenstored/core.h:460-465`):
    ```c
    /* core.h:460-462 */
     *  WALK_TREE_RM_CHILDENTRY: Remove the child entry from its parent and write
     *       the modified parent node back to the data base, implies to not descend
     *       below the current node, but to continue the walk

    /* core.c:1913-1917 */
    ret = func(ctx, conn, node, arg);
    if (ret == WALK_TREE_RM_CHILDENTRY && parent)
        ret = rm_from_parent(conn, parent, node->name);

    return ret;
    ```
  - Consequences:
    - `shown`: Violates the documented `WALK_TREE_RM_CHILDENTRY` contract when invoked from `funcs->enter`; `walk_node_tree()` descends into the already-visited subtree instead of skipping children.
    - `shown`: During `check_store()`, every child of the duplicated node is already in `data->reachable`, so `check_store_step()` returns `WALK_TREE_RM_CHILDENTRY` for every child as well, causing `rm_from_parent()` to delete all child entries from the legitimate node in the database (corrupting valid store data during store recovery).

- **Preconditions under Qubes defaults and unknowns:**
  - Requires a corrupted parent node containing a duplicate child name before `check_store()` runs; no direct unprivileged guest trigger for creating a duplicate child entry was found in this chunk.

- **Decisive observation for a lab test:**
  - In a unit/harness test of `check_store()` against a DB where a parent node lists child `"a"` twice and `"/a"` has child `"b"`, run `check_store()`. Observe `"check_store: '/a/b' is duplicated!"` logged and `"b"` deleted from `"/a"`'s children list, leaving `"/a/b"` orphaned and deleted by `clean_store()`.

- **Duplicate search:**
  - `dev-qubes` (`4.23-unstable`): `git log -L` shows `walk_call_func()` (`core.c:1910-1918`, introduced in `0d7c5d19bc`) unchanged on HEAD (`ce17dc6742`).
  - `xsa-history.tsv` and tracker (`/srv/qubes-lab/tracker`): no duplicate found.

- **Other tree (`r43`):**
  - Identical code is present in `r43` (Xen 4.19.6) at `tools/xenstored/core.c:1906-1910`.

- **Variants (`xenidx.py`):**
  - Ran `xenidx.py similar r44:tools/xenstored/core.c:walk_call_func` and `xenidx.py query --tree r44 "tree walk remove child entry callback skips children"`.
  - Checked all other `WALK_TREE_RM_CHILDENTRY` sites: `delnode_sub()` (`core.c:1718`) is a `funcs->exit` callback (already exiting node, so returning `WALK_TREE_OK` is safe); `check_store_enoent()` (`core.c:2402`) runs in the `!node` branch of `walk_node_tree()` (`core.c:1984-1990`) which restores `node = parent; continue;` without descending. Only `walk_call_func()` on `funcs->enter` is defective.

- **Optional features / modes / parameters:**
  - C `xenstored` daemon: Qubes default (`qubes-vmm-xen/xen.spec.in:4`); guest cannot change.

- **Ratings:**
  - `defect: high` — directly contradicts `core.h:460-462` and destroys legitimate child links during `check_store()` recovery.
  - `trigger under Qubes defaults: low` — requires prior DB corruption (a duplicated child entry in a parent node) to reach `check_store_step()` line `2386`.

---

## LEAD X44-0249-06 | tools/xenstored/core.c:2920 | dump_input_buffered_data passes hlen 0 to fwrite when guest leaves c->in with inhdr true and used 0, aborting dom0 live-update

- **Path from attacker to defect:**
  1. An unprivileged guest sets `intf->req_prod != intf->req_cons` so `domain_can_read()` (`domain.c:540`) returns `true`, then resets `req_prod = req_cons` before `readchn()` (`domain.c:497-516`) executes, causing `readchn()` to copy 0 bytes and return `0`.
  2. `handle_input()` (`core.c:2171-2191`) allocates `conn->in = new_buffer(conn)` (`inhdr = true, used = 0`), adds `bytes = 0` to `in->used`, sees `in->used != sizeof(in->hdr)`, and returns with `conn->in != NULL`, `inhdr == true`, `used == 0`.
  3. When dom0 initiates `XS_CONTROL live-update`, `lu_dump_state()` (`lu.c:308`) -> `dump_state_connections()` -> `dump_state_buffered_data()` (`core.c:2956`) calls `dump_input_buffered_data(fp, c->in, &len)`.
  4. `dump_input_buffered_data()` (`core.c:2917-2921`) computes `hlen = in->inhdr ? in->used : sizeof(in->hdr)` (`0`) and calls `fwrite(&in->hdr, 0, 1, fp)`.

- **Attacker control, missing check, and consequences:**
  - The guest controls its shared ring `req_prod`/`req_cons` indexes to leave `c->in` allocated with `inhdr == true` and `used == 0`.
  - Quoted defective code (`tools/xenstored/core.c:2913-2929`):
    ```c
    static const char *dump_input_buffered_data(FILE *fp,
                                                const struct buffered_data *in,
                                                unsigned int *total_len)
    {
        unsigned int hlen = in->inhdr ? in->used : sizeof(in->hdr);

        *total_len += hlen;
        if (fp && fwrite(&in->hdr, hlen, 1, fp) != 1)
            return "Dump read data error";
        if (!in->inhdr && in->used) {
            *total_len += in->used;
            if (fp && fwrite(in->buffer, in->used, 1, fp) != 1)
                return "Dump read data error";
        }

        return NULL;
    }
    ```
  - Consequences:
    - `shown`: By C11/POSIX (and glibc), `fwrite(ptr, 0, 1, fp)` returns `0`, which is `!= 1`, so line `2920-2921` returns `"Dump read data error"` and aborts dom0's live-update state dump. Notice that line `2922` (`if (!in->inhdr && in->used)`) and `dump_state_buffered_data()` (`core.c:2977`) explicitly guard against zero-length `fwrite()`, whereas line `2920` omits `hlen &&`.

- **Preconditions under Qubes defaults and unknowns:**
  - Requires dom0 to invoke `XS_CONTROL live-update` (which Qubes OS does not run automatically by default) and the guest to win a timing window between `domain_can_read()` and `readchn()` (or hold a zero-byte `c->in` after any earlier `readchn() == 0`).

- **Decisive observation for a lab test:**
  - On a system with C `xenstored` live-update enabled, have a guest race `req_prod` so `conn->in` has `inhdr == true` and `used == 0`, then run `xenstore-control live-update` from dom0. Observe live-update failing with `"Dump read data error"`.

- **Duplicate search:**
  - `dev-qubes` (`4.23-unstable`): `git log -L` shows `dump_input_buffered_data()` (`core.c:2913-2929`, introduced in `54f73e6fc6`) unchanged on HEAD (`ce17dc6742`).
  - `xsa-history.tsv` and tracker (`/srv/qubes-lab/tracker`): no duplicate found (`XSA-514` / `EXP-U56` concerned `watch.c` live-update `pad`, not `dump_input_buffered_data()`).

- **Other tree (`r43`):**
  - Identical code is present in `r43` (Xen 4.19.6) at `tools/xenstored/core.c:2877-2893`.

- **Variants (`xenidx.py`):**
  - Ran `xenidx.py similar r44:tools/xenstored/core.c:dump_input_buffered_data` and `xenidx.py query --tree r44 "live update dump fwrite buffered header length zero"`.
  - Checked `dump_state_buffered_data()` (`core.c:2966-2985`): guards `out->hdr.msg.len` at line `2977` and `out->inhdr` implies `out->used < sizeof(out->hdr)` at line `2971`, so zero-length `fwrite()` does not occur on output buffers.

- **Optional features / modes / parameters:**
  - Live-update support (`NO_LIVE_UPDATE` undefined on Linux because `O_CLOEXEC` is defined in `core.h:40-46`): compiled into Qubes `xenstored`, but dom0 does not invoke live-update by default in Qubes OS; guest cannot trigger live-update.

- **Ratings:**
  - `defect: medium` — missing `hlen` guard before `fwrite(&in->hdr, hlen, 1, fp) != 1` causes spurious failure whenever `in->inhdr && in->used == 0`.
  - `trigger under Qubes defaults: low` — requires dom0 to initiate `xenstored` live-update (not used by default in Qubes OS) while a guest holds a zero-byte `c->in`.
