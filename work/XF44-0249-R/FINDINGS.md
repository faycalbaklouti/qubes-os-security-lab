# Findings: X44-0249 (`tools/xenstored/core.c:1501-2929`)

Scope note verification: `scope.tsv` marks `tools/xenstored/core.c` class `G` ("C xenstored (what Qubes runs, OCaml tools are off): parses every qube's xenbus ring messages and keeps the per-domain nodes, watches, transactions and quotas"). Confirmed accurate against `qubes-vmm-xen/xen.spec.in` (lines 622, 706, 710: `oxenstored.service` is removed and `xenstored.service` is enabled). Every PVH/HVM qube, PV64 stub domain, and driver domain (`sys-net`, `sys-usb`) directly reaches `handle_input` -> `consider_message` -> `process_message` and all non-`XS_FLAG_PRIV` command handlers in this chunk.

---

## LEAD X44-0249R-01 | tools/xenstored/core.c:1867 | do_set_perms and do_write return errno=0 on write_node memory-quota failure, aborting dom0 xenstored at consider_message:2158 assert(conn->in == NULL)

- **Attacker path**:
  - Entry point: guest xenbus shared ring (`XS_SET_PERMS` or `XS_WRITE` on an existing node) -> `main` (`tools/xenstored/core.c:2868`) -> `handle_input` (`core.c:2230`) -> `consider_message` (`core.c:2156`) -> `process_message` (`core.c:2102`) -> `do_set_perms` (`core.c:1867`) or `do_write` (`core.c:1621`) -> `write_node` (`core.c:873`) -> `write_node_raw` (`core.c:854`) -> `db_write` (`core.c:621`) -> `domain_memory_add` (`domain.c:2084`).
- **What the attacker controls and what goes wrong**:
  - An unprivileged guest controls the number, names, values, and permissions of nodes under `/local/domain/<domid>/...` and can bring its accounted memory `d->acc_val[ACC_MEM]` to just below the default hard quota `quotas[ACC_MEM].val[Q_IDX_HARD]` = `2,621,440` bytes (2.5 MB; default `ACC_NODES = 1000`, `ACC_NODESZ = 2048`, `ACC_PATHLEN = 2048` allow up to ~4112 bytes per node, so ~640 ordinary nodes reach `2,621,436` bytes — 4 bytes below quota, where `domain_can_read` at `domain.c:536` still returns `true`).
  - The guest then sends `XS_SET_PERMS` on an existing node to add one permission entry (+8 bytes) or `XS_WRITE` on an existing node to grow its data by a few bytes so the updated node crosses `2,621,440` bytes:
    ```c
    /* tools/xenstored/core.c:1860-1868 (do_set_perms) */
    node_to_node_perms(node, &old_perms);
    if (domain_nbentry_dec(conn, get_node_owner(node)))
        return ENOMEM;
    node_perms_to_node(&perms, node);
    if (domain_nbentry_inc(conn, get_node_owner(node)))
        return ENOMEM;

    if (write_node(conn, node, NODE_MODIFY, false))
        return errno;
    ```
    ```c
    /* tools/xenstored/core.c:1618-1623 (do_write) */
    } else {
        node->data = in->buffer + offset;
        node->hdr.datalen = datalen;
        if (write_node(conn, node, NODE_MODIFY, false))
            return errno;
    }
    ```
  - Inside `domain_nbentry_inc` (`domain.c:2004`) -> `domain_acc_add` (`domain.c:1910`) -> `acc_add_changed_dom` (`domain.c:1057`), `errno` is explicitly set to `0` right before `write_node()` in `do_set_perms` (and in `do_write`, `errno` is `0` whenever the prior request cleared `errno`, e.g., after any successful write/mkdir/rm/set_perms).
  - Inside `write_node` (`core.c:873`) -> `write_node_raw` (`core.c:854-856`) -> `db_write` (`core.c:621-629`) -> `domain_memory_add` (`domain.c:2084-2085`):
    ```c
    /* tools/xenstored/domain.c:2084-2085 */
    if (domain_chk_quota(conn, ret + mem) && !no_quota_check)
        return ENOMEM;

    /* tools/xenstored/core.c:621-629 */
    ret = domain_memory_add(conn, new_domid, size + name_len,
                            no_quota_check);
    if (ret) {
        if (old_acc.memory)
            domain_memory_add_nochk(conn, old_domid,
                                    old_acc.memory + name_len);
        return ret;
    }

    /* tools/xenstored/core.c:854-856 */
    if (db_write(conn, db_name, data, size, &node->acc, mode,
                 no_quota_check))
        return EIO;
    ```
  - None of `domain_memory_add`, `db_write`, or `write_node_raw` sets `errno` on this failure path. On the first hit `domain_chk_quota` calls `syslog(LOG_ERR, ...)` and sets `domain->hard_quota_reported = true`; on any subsequent hit (or when `syslog()` preserves `errno == 0`), `domain_chk_quota` returns `true` immediately at `domain.c:2034-2035` without touching `errno`.
  - Thus `write_node()` returns `EIO` (non-zero) while `errno` is `0`. `do_set_perms` (line 1868) and `do_write` (line 1622) discard `write_node()`'s return value and return `errno` (`0`) without calling `send_ack()` / `send_reply()`.
  - `process_message` (`core.c:2102-2106`) sees `ret == 0`, skips `send_error()`, and returns with `conn->in` still non-NULL.
  - Consequences:
    - **Immediate dom0 `xenstored` crash (`SIGABRT`)** [`shown`]: `consider_message` (`core.c:2158`) executes `assert(conn->in == NULL);`. `tools/xenstored` is compiled without `-DNDEBUG`, so `xenstored` aborts immediately, killing XenStore host-wide for dom0 and all qubes.
    - **If built with `-DNDEBUG`, infinite busy-loop hang of `xenstored`** [`shown`]: `conn->in` remains allocated with `in->inhdr == false` and `in->used == in->hdr.msg.len`, and `req_prod != req_cons` or subsequent input re-enters `consider_message` on the same completed buffer without draining or freeing it, while `conn->acc_list` retains uncommitted entries.
- **Preconditions under Qubes defaults**:
  - Any unprivileged PVH/HVM qube, PV64 stub domain, or driver domain with normal xenbus access. No special XSM policy or config required.
  - Unknown / not checked live: whether Qubes dom0 passes any custom `-Q memory=...` flag to `xenstored` at runtime (no override exists in `qubes-vmm-xen/xen.spec.in` or `tools/hotplug/Linux/launch-xenstore.in`; default is 2.5 MB, and any hard memory quota value below the guest's `ACC_NODES * (ACC_NODESZ + ACC_PATHLEN)` ceiling is equally reachable).
- **Decisive observation for a lab test**:
  - In a throwaway unprivileged qube, create nodes under its own `/local/domain/<domid>/` tree until `d->acc_val[ACC_MEM]` is a few bytes below the domain's hard memory quota, then send `XS_SET_PERMS` adding one permission entry to an existing node (or `XS_WRITE` growing an existing node's payload by a few bytes) so the updated node crosses the hard memory quota. Observe dom0 `xenstored` aborting with `SIGABRT` at `core.c:2158` (`Assertion 'conn->in == NULL' failed`).
- **Duplicate search**:
  - `git log -L :do_set_perms:tools/xenstored/core.c` and `:do_write:tools/xenstored/core.c` on newest upstream (`/srv/qubes-lab/repos/xen`, 4.23-unstable `HEAD`): neither site is fixed; both still execute `if (write_node(conn, node, NODE_MODIFY, false)) return errno;`.
  - `xsa-history.tsv`: exact same bug class as **XSA-481 / CVE-2026-23555** (`4c61822b04`, Feb 2026, *"tools/xenstored: fix canonicalize() error testing"*, reported by Marek Marczykowski-Gorecki), which only fixed `canonicalize()` returning `NULL` with `errno == 0` hitting `assert(conn->in == NULL)` in `consider_message()`.
  - Tracker grep (`/srv/qubes-lab/tracker`): `proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-releasedomain-watch/logs/r44-restore-default-crash.log` mentions `do_set_perms`, but that is an unrelated dom0 socket NULL deref (`conn->domain == NULL`) in `domain_alloc_permrefs` (`SIGSEGV`). Not a duplicate.
- **r43 comparison**:
  - Present in `r43` with identical code: `do_write` at `tools/xenstored/core.c:1614-1615`, `do_set_perms` at `core.c:1860-1861`, `write_node_raw` at `core.c:856-858`, `db_write` at `core.c:623-631`, `domain_memory_add` at `domain.c:1646-1647`, `consider_message` `assert(conn->in == NULL)` at `core.c:2144`.
- **Variants**:
  - Checked all callers of `write_node()` in `tools/xenstored/` via grep and `xenidx.py similar r44:tools/xenstored/core.c:do_set_perms` / `query "xenstored command handler returns errno when helper fails without setting errno"`:
    - `create_node` (`core.c:1556`): safe — captures `ret = write_node(...)` and assigns `errno = ret` at line 1588.
    - `remove_child_entry` (`core.c:1670`): safe — returns `write_node(...)` directly.
    - `manual_node_perms` (`core.c:2299`): startup only (`barf_perror`).
    - `write_node_raw` (`core.c:824-825`, outside chunk): also checks `if (domain_adjust_node_perms(node)) return errno;` where `domain_adjust_node_perms` (`domain.c:1827`) returns `ENOMEM` without setting `errno`, so on OOM `write_node_raw` returns `0` and silently drops the failure.
    - `do_write:1621` and `do_set_perms:1867` are the two guest-reachable `write_node()` sites that trigger the crash.
- **Optional features / modes / parameters**:
  - C `xenstored` daemon: Qubes default (`qubes-vmm-xen/xen.spec.in:622,706,710` removes `oxenstored.service` and enables `xenstored.service`).
  - `quotas[ACC_MEM].val[Q_IDX_HARD]`: upstream default 2.5 MB (`tools/xenstored/domain.c:100`), not overridden in `qubes-vmm-xen`; guest cannot change it.
  - `assert()` enabled (no `-DNDEBUG` in `tools/xenstored/Makefile` or `Config.mk`); guest cannot change it.
- **Ratings**:
  - `defect: high` — exact same XSA-481 `errno == 0` -> `assert(conn->in == NULL)` defect class in two core handlers, with `errno = 0` unconditionally set three lines earlier in `do_set_perms`.
  - `trigger under Qubes defaults: high` — deterministic, single-guest trigger with zero special privileges or configuration, crashing dom0 `xenstored` host-wide on both R4.3 and R4.4.

---

## LEAD X44-0249R-02 | tools/xenstored/core.c:1551 | create_node ACC_NODES quota check ignores buffered per-request and transaction accounting, allowing >2x node quota bypass

- **Attacker path**:
  - Entry point: guest xenbus shared ring (`XS_MKDIR` or `XS_WRITE` on a non-existent deep path) -> `handle_input` (`core.c:2230`) -> `consider_message` (`core.c:2156`) -> `process_message` (`core.c:2102`) -> `do_mkdir` (`core.c:1646`) or `do_write` (`core.c:1614`) -> `create_node` (`core.c:1548-1568`).
- **What the attacker controls and what goes wrong**:
  - `construct_node()` (`core.c:1429-1495`) creates all missing path components for a single `XS_MKDIR` / `XS_WRITE` request. With `ACC_PATHLEN` = `XENSTORE_REL_PATH_MAX` = 2048 (`domain.c:107`, `xs_wire.h:121`), a relative path like `a/a/a/.../a` creates up to `1024` nested nodes in a single request.
  - `create_node()` writes them in a loop:
    ```c
    /* tools/xenstored/core.c:1548-1568 */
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
  - `ACC_NODES` is `0 < ACC_REQ_N` (`domain.h:28-29`), so `domain_nbentry_inc()` -> `domain_acc_add()` (`domain.c:1900-1913`) does **not** increment `d->acc_val[ACC_NODES]`; it buffers `+1` in `conn->acc_list` until `acc_commit()` runs inside `send_reply()` (`core.c:1084`) after `create_node()` returns.
  - Meanwhile, `domain_quota_add_exceeds(conn->domain, ACC_NODES, 1)` (`domain.c:425-431`) checks only `d->acc_val[ACC_NODES] + 1 >= quota`, completely ignoring `conn->acc_list` (and `trans->changed_domains` when inside a transaction).
  - Consequences:
    - **Persistent >2x `ACC_NODES` hard quota bypass in one request** [`shown`]: Starting from `d->acc_val[ACC_NODES] == 998` (below hard quota 1000, since `998 + 1 < 1000`), every iteration of a 1024-level `XS_MKDIR`/`XS_WRITE` passes `domain_quota_add_exceeds(conn->domain, ACC_NODES, 1)`, creating 1024 new nodes and committing `d->acc_val[ACC_NODES] = 2022` (over 2x the default quota of 1000). If a lower per-domain quota (e.g., 10) is set, the same single call overshoots it by 1024 nodes.
    - **In-transaction node-quota check skipped across multiple calls** [`shown`]: While inside a transaction, `acc_commit()` merges `conn->acc_list` into `trans->changed_domains`, leaving `d->acc_val[ACC_NODES]` unchanged across multiple `XS_WRITE`/`XS_MKDIR` requests (commit is still bounded by `acc_fix_domains` at `XS_TRANSACTION_END("T")` and `ACC_TRANSNODES = 1024`).
- **Preconditions under Qubes defaults**:
  - Qubes OS R4.4 (Xen 4.22 / `r44`). Any unprivileged PVH/HVM qube, stubdom, or driver domain. Default `ACC_NODES = 1000`, `ACC_PATHLEN = 2048`.
- **Decisive observation for a lab test**:
  - In an unprivileged qube on Xen 4.22 (`r44`), create 998 nodes under `/local/domain/<domid>/`, then issue one `XS_MKDIR` for a 2047-byte nested path (`a/a/.../a`, 1024 components). Observe `XS_MKDIR` succeeding (`OK`) instead of returning `ENOSPC`, and `xenstore-control quota-get <domid>` showing `nodes` > 2000 against hard quota 1000.
- **Duplicate search**:
  - `git log -L :create_node:tools/xenstored/core.c` on newest upstream (`/srv/qubes-lab/repos/xen`): introduced by commit `70fcc2531c` (*"tools/xenstored: add central quota check functions"*, Mar 2026), which replaced `domain_nbentry(conn) >= hard_quotas[ACC_NODES].val` with `domain_quota_add_exceeds(conn->domain, ACC_NODES, 1)`. Still unfixed on newest upstream `HEAD`.
  - `xsa-history.tsv`: regression of XSA-115 node quota enforcement.
  - Tracker grep (`/srv/qubes-lab/tracker`): no matches for `create_node` or this quota regression.
- **r43 comparison**:
  - **Not present in `r43`**. In `r43` (`core.c:1543-1544`), `create_node()` calls `domain_nbentry(conn) >= hard_quotas[ACC_NODES].val`, where `domain_nbentry()` called `domain_acc_add(conn, conn->id, ACC_NODES, 0, true)`, which included both `conn->acc_list` and `trans->changed_domains`.
- **Variants**:
  - Checked all other callers of `domain_quota_add_exceeds()` via grep and `xenidx.py query "xenstored node quota check ignoring buffered accounting or transaction accounting"`:
    - `transaction.c:481` (`ACC_TRANS`), `watch.c:259` (`ACC_WATCH`), `domain.c:534,536` (`ACC_OUTST`, `ACC_MEM`): all are `>= ACC_REQ_N` (unbuffered, updated immediately) -> unaffected.
    - `domain.c:1004` (`acc_fix_domains`): explicitly passes `cd->acc[ACC_NODES]` at commit time -> unaffected.
    - `core.c:1551` is the sole affected call site.
- **Optional features / modes / parameters**:
  - Xen 4.22 C `xenstored` (Qubes R4.4 default via `qubes-vmm-xen/xen.spec.in`); default `ACC_NODES = 1000`, `ACC_PATHLEN = 2048` (`domain.c:96,107`). Guest cannot change quotas.
- **Ratings**:
  - `defect: high` — clear regression in commit `70fcc2531c` where a buffered accounting counter is checked via an unbuffered helper inside a loop.
  - `trigger under Qubes defaults: high` — trivial single-request trigger on R4.4 (`r44`); not present on R4.3 (`r43`).

---

## LEAD X44-0249R-03 | tools/xenstored/core.c:1844 | do_set_perms calls domain_alloc_permrefs and returns ENOENT before permission/owner checks, giving any qube a real-time domid existence oracle

- **Attacker path**:
  - Entry point: guest xenbus shared ring (`XS_SET_PERMS`) -> `handle_input` (`core.c:2230`) -> `consider_message` (`core.c:2156`) -> `process_message` (`core.c:2102`) -> `do_set_perms` (`core.c:1844-1858`) -> `domain_alloc_permrefs` (`domain.c:1774-1800`).
- **What the attacker controls and what goes wrong**:
  - An unprivileged guest sends `XS_SET_PERMS` with any existing path (even `"/"` or one of its own nodes `/local/domain/<self>/x`) and a single permission string `"n<probe_domid>"` where `<probe_domid>` is any integer domid chosen by the attacker:
    ```c
    /* tools/xenstored/core.c:1844-1858 */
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
  - `domain_alloc_permrefs()` (`domain.c:1789-1796`) checks `find_domain_struct(domid)` and, if absent from `domhash`, queries Xen directly via `xenmanage_get_domain_info(xm_handle, domid, NULL, NULL, &unique_id)`:
    ```c
    /* tools/xenstored/domain.c:1789-1796 */
    d = find_domain_struct(domid);
    if (!d) {
        if (xenmanage_get_domain_info(xm_handle, domid, NULL,
                                      NULL, &unique_id))
            perms->p[i].perms |= XS_PERM_IGNORE;
        else if (!alloc_domain(NULL, domid, unique_id))
            return ENOMEM;
    }
    ```
  - Because lines 1844-1847 execute **before** `get_node()` (line 1850) and **before** the unprivileged owner-change rejection (lines 1856-1858):
    - **Cross-domain domid existence oracle** [`shown`]: For a non-existent `<probe_domid>`, `domain_alloc_permrefs()` sets `XS_PERM_IGNORE` on `perms.p[0]` and line 1847 returns `ENOENT`. For an existing `<probe_domid>` (any active qube, stubdom, or even a domain created in Xen before xenstore introduction), `XS_PERM_IGNORE` is not set and execution reaches line 1853 (`EACCES` on `"/"`) or line 1858 (`EPERM` on an owned node). Polling domid ranges lets an unprivileged qube enumerate all active domids and detect when other qubes or disposables start and stop in real time, bypassing Qubes' restriction on reading `/local/domain` (`n0`) and `XS_IS_DOMAIN_INTRODUCED` (`XS_FLAG_PRIV`).
    - **Unauthenticated `struct domain` allocation in `domhash` before permission check** [`shown`]: If `<probe_domid>` exists in Xen (hypervisor) but has not been introduced to `xenstored`, `domain_alloc_permrefs()` calls `alloc_domain(NULL, domid, unique_id)` (`domain.c:1794`), mutating `xenstored`'s global `domhash` before verifying that the caller owns the target node or is allowed to change ownership.
- **Preconditions under Qubes defaults**:
  - Any unprivileged PVH/HVM qube, stubdom, or driver domain. No special permissions or configuration required (works even on path `"/"` without owning any node).
  - Note: on R4.4 (Xen 4.22), `@releaseDomain` is readable by all domains (revealing domid shutdowns via watches, documented in tracker), whereas this bug leaks **currently active** and **newly started** domids on both R4.3 (where `@releaseDomain` is `n0`) and R4.4.
- **Decisive observation for a lab test**:
  - From an unprivileged qube (on R4.3 or R4.4), send `XS_SET_PERMS` for path `"/"` (or an owned node) with permission `"n<domid>"` for an active victim qube's domid vs an unused domid. Observe `EACCES` (or `EPERM` on an owned node) for the active victim domid and `ENOENT` for the unused domid, switching from `ENOENT` to `EACCES`/`EPERM` when a new qube starts.
- **Duplicate search**:
  - `git log -L :do_set_perms:tools/xenstored/core.c` on newest upstream (`/srv/qubes-lab/repos/xen`): lines 1844-1858 unchanged on `HEAD`.
  - `xsa-history.tsv`: not addressed by XSA-417 or earlier XSAs.
  - Tracker grep (`/srv/qubes-lab/tracker`): not present; `rdevel-4.22.0-releasedomain-watch` covers only `@releaseDomain` permissions and a dom0 socket NULL deref in `domain_alloc_permrefs`.
- **r43 comparison**:
  - Present in `r43` at `tools/xenstored/core.c:1837-1851` (calls `domain_alloc_permrefs(&perms)` and checks `perms.p[0].perms & XS_PERM_IGNORE -> ENOENT` before `get_node` and `EPERM`).
- **Variants**:
  - Checked `xenidx.py similar r44:tools/xenstored/core.c:do_set_perms` and `query "xenstored delete subtree or set permissions checking domain existence before owner permission"`:
    - `do_get_perms` (`core.c:1807`): checks `XS_PERM_READ` first; `xenstore_perm_to_string` masks `XS_PERM_IGNORE`.
    - `do_is_domain_introduced` (`domain.c`, `XS_FLAG_PRIV`): rejected at `process_message:2080`.
    - `do_get_domain_path` (`domain.c`): returns `/local/domain/<domid>` string without checking domain existence.
    - `do_set_perms` (`core.c:1844-1847`) is the unique unprivileged domid-existence probe.
- **Optional features / modes / parameters**:
  - C `xenstored` default on Qubes R4.3 and R4.4; no optional features required.
- **Ratings**:
  - `defect: high` — checks target domain existence (and allocates `domhash` state) before validating caller permissions and ownership constraints, directly leaking cross-domain state.
  - `trigger under Qubes defaults: high` — works out of the box from any unprivileged qube on both R4.3 and R4.4.

---

## LEAD X44-0249R-04 | tools/xenstored/core.c:1981 | walk_node_tree maps transaction ACC_TRANSNODES ENOSPC to WALK_TREE_ERROR_STOP, letting any qube trigger rm_node corrupt()/check_store() in an unthrottled loop

- **Attacker path**:
  - Entry point: guest xenbus shared ring (`XS_RM` inside an open transaction) -> `handle_input` (`core.c:2230`) -> `consider_message` (`core.c:2156`) -> `process_message` (`core.c:2102`) -> `do_rm` (`core.c:1790`) -> `rm_node` (`core.c:1735`) -> `walk_node_tree` (`core.c:1973-1981`) -> `read_node` (`core.c:770`) -> `read_node_helper` (`core.c:745`) -> `access_node` (`transaction.c:251`) -> returns `WALK_TREE_ERROR_STOP` to `rm_node` (`core.c:1737-1744`) -> `corrupt` (`core.c:2518`) -> `check_store` (`core.c:2460`).
- **What the attacker controls and what goes wrong**:
  - An unprivileged guest creates a single 2-node subtree `/local/domain/<id>/d` with one child `/local/domain/<id>/d/c`, starts one transaction `T`, issues 1021 `XS_READ`s on distinct non-existent paths (each `read_node_alloc` at `core.c:712` calls `access_node` and increments `trans->nodes`), plus reads `/local/domain/<id>` and `/local/domain/<id>/d` so `trans->nodes == 1023` (1 below default `ACC_TRANSNODES = 1024`, `domain.c:104`).
  - The guest then sends `XS_RM /local/domain/<id>/d` in transaction `T`:
    - `do_rm` (`core.c:1766`) and `rm_node` (`core.c:1731`) read `d` and `/local/domain/<id>`, both already in `trans->accessed` (`trans->nodes` remains `1023`).
    - `walk_node_tree()` reads `d` (already in `trans->accessed`), then descends to child `d/c` and calls `read_node()` at line 1973:
      ```c
      /* tools/xenstored/core.c:1973-1987 */
      node = read_node(conn, tmpctx, name);
      if (!node) {
          /* Child not found - should not happen! */
          /* ENOENT case can be handled by supplied function. */
          if (errno == ENOENT && funcs->enoent)
              ret = funcs->enoent(ctx, conn, parent, name,
                                  arg);
          else
              ret = WALK_TREE_ERROR_STOP;
          if (!parent)
              break;
          if (ret == WALK_TREE_RM_CHILDENTRY)
              ret = rm_from_parent(conn, parent, name);
          if (ret < 0)
              break;
      ```
    - Inside `read_node()` -> `access_node()` (`transaction.c:251-254`), `domain_max_chk(conn, ACC_TRANSNODES, 1024)` returns `true`, setting `trans->fail = true`, `errno = ENOSPC`, and returning `ENOSPC`.
    - `read_node()` returns `NULL` with `errno == ENOSPC` (`!= ENOENT`), so `walk_node_tree:1981` sets `ret = WALK_TREE_ERROR_STOP` (`-1`) and returns `-1` to `rm_node()`.
    - `rm_node()` assumes `WALK_TREE_ERROR_STOP` cannot be caused by an unprivileged guest:
      ```c
      /* tools/xenstored/core.c:1735-1748 */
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
      ```
  - Consequences:
    - **Unthrottled host-wide `xenstored` CPU DoS and dom0 log flood** [`shown`]: `corrupt()` logs a corruption message and calls `check_store()` (`core.c:2460-2498`), which synchronously walks every node of every domain in the entire XenStore database, allocates a fresh `checkstore` hashtable duplicating all path strings, iterates all connections' transactions, iterates the entire `nodes` hashtable in `clean_store()`, and reconciles all domain counters.
    - **Zero WRL throttling and infinite reuse of one transaction** [`shown`]: `transaction_lookup()` (`transaction.c:457-469`) does not reject transactions with `trans->fail == true`, `d/c` was not added to `trans->accessed` (`trans->nodes` stays `1023`), `d` was not deleted, and WRL debit (`wrl_apply_debit_direct` / `wrl_apply_debit_trans_commit`) is never charged on failed in-transaction `XS_RM`. Thus the guest can send `XS_RM /local/domain/<id>/d` in the same transaction continuously at ring speed, running full-DB `check_store()` scans on every single message in single-threaded `xenstored`.
    - **Wrong error returned to guest** [`shown`]: `rm_node:1746` overwrites `ENOSPC` with `EIO` (whereas `delnode_sub:1701` tried to return `WALK_TREE_SUCCESS_STOP` to preserve `ENOSPC` without calling `corrupt()`, which is unreachable because `walk_node_tree:1973` already called `read_node()`).
- **Preconditions under Qubes defaults**:
  - Any unprivileged PVH/HVM qube, stubdom, or driver domain. Default `ACC_TRANSNODES = 1024` (`domain.c:104`).
- **Decisive observation for a lab test**:
  - In a throwaway qube, create `/local/domain/<domid>/d` and `/local/domain/<domid>/d/c`, open one transaction, read 1021 non-existent paths plus `/local/domain/<domid>` and `d`, then send `XS_RM d` repeatedly in that transaction. Observe `XS_RM` returning `EIO` (not `ENOSPC`), dom0 logs filling with `corruption detected by connection <domid>: err No space left on device: error when deleting sub-nodes of ...` and `Checking store ...` / `Checking store complete.`, and single-threaded `xenstored` CPU saturating at ~100% stalling XenStore requests from dom0 and other qubes.
- **Duplicate search**:
  - `git log -L :walk_node_tree:tools/xenstored/core.c` and `:rm_node:tools/xenstored/core.c` on newest upstream (`/srv/qubes-lab/repos/xen`): unchanged on `HEAD` since `a4ffaa0824` (May 2023).
  - `xsa-history.tsv`: introduced by interaction between `ea16962053` (XSA-418) and `a4ffaa0824`.
  - Tracker grep (`/srv/qubes-lab/tracker`): no matches for `walk_node_tree` or `rm_node`.
- **r43 comparison**:
  - Present in `r43` with identical code: `rm_node` at `core.c:1728-1742` and `walk_node_tree` at `core.c:1966-1975`.
- **Variants**:
  - Checked all `walk_node_tree()` callers via grep and `xenidx.py similar r44:tools/xenstored/core.c:walk_node_tree` / `query "walk_node_tree error calling corrupt check_store on transaction quota limit"`:
    - `check_store` (`core.c:2485`), `domain_tree_remove` (`domain.c:625,629,630`), `dump_state_nodes` (`core.c:3126`): all pass `conn = NULL` (no transaction), so `read_node` cannot hit `ACC_TRANSNODES`.
    - `rm_node` (`core.c:1735`) is the only caller passing a guest `conn` with an active transaction.
- **Optional features / modes / parameters**:
  - C `xenstored` default on Qubes R4.3 and R4.4; default `ACC_TRANSNODES = 1024` (`domain.c:104`). Guest cannot disable `ACC_TRANSNODES`.
- **Ratings**:
  - `defect: high` — `rm_node`'s comment explicitly relies on an invariant (`WALK_TREE_ERROR_STOP` cannot be triggered by an unprivileged guest) that `walk_node_tree:1981` directly violates on `ACC_TRANSNODES` `ENOSPC`.
  - `trigger under Qubes defaults: high` — trivially triggerable from any unprivileged qube in a tight unthrottled loop on both R4.3 and R4.4, stalling host-wide `xenstored` and flooding dom0 logs.

---

## LEAD X44-0249R-05 | tools/xenstored/core.c:1700 | delnode_sub mutates transaction accessed_node (ta_node=false) before domain_nbentry_dec error check without db_delete or fail_transaction

- **Attacker path**:
  - Entry point: guest xenbus shared ring (`XS_RM` inside a transaction) -> `handle_input` (`core.c:2230`) -> `consider_message` (`core.c:2156`) -> `process_message` (`core.c:2102`) -> `do_rm` (`core.c:1790`) -> `rm_node` (`core.c:1735`) -> `walk_node_tree` (`core.c:1949`) -> `walk_call_func` (`core.c:1913`) -> `delnode_sub` (`core.c:1691-1719`).
- **What the attacker controls and what goes wrong**:
  - Inside `delnode_sub()`:
    ```c
    /* tools/xenstored/core.c:1699-1709 */
    /* Any error here will probably be repeated for all following calls. */
    ret = access_node(conn, node, NODE_ACCESS_DELETE, &db_name);
    if (ret > 0)
        return WALK_TREE_SUCCESS_STOP;

    if (domain_nbentry_dec(conn, get_node_owner(node)))
        return WALK_TREE_ERROR_STOP;

    if (!ret)
        db_delete(conn, db_name, &node->acc);
    ```
  - Commit `a4ffaa0824` moved `domain_nbentry_dec()` before `db_delete()` with the commit message *"This requires to call domain_nbentry_dec() before any changes to the data base, as it can return an error now"*, but left `domain_nbentry_dec()` **after** `access_node(conn, node, NODE_ACCESS_DELETE, &db_name)`.
  - Inside a transaction, `node` is already in `trans->accessed` (added by `walk_node_tree:1973` -> `read_node()`), so `access_node(NODE_ACCESS_DELETE)` (`transaction.c:300-313`) mutates the existing `accessed_node` entry `i` in place:
    ```c
    /* tools/xenstored/transaction.c:300-313 */
    if (type != NODE_ACCESS_READ)
        i->modified = true;
    ...
    if (db_name) {
        *db_name = i->trans_name;
        if (type == NODE_ACCESS_WRITE)
            i->ta_node = true;
        if (type == NODE_ACCESS_DELETE)
            i->ta_node = false;
    }
    ```
  - If `domain_nbentry_dec(conn, get_node_owner(node))` at line 1704 then fails (returns non-zero, e.g. on OOM in `acc_get_changed_domain()` when recording a changed domain, or if `find_domain_struct(owner)` returns NULL):
    - **Permanent leak of `<gen>/<node>` in `nodes` hashtable** [`shown`]: `db_delete(conn, db_name, &node->acc)` at line 1708 is skipped while `i->ta_node` was already cleared to `false`. When the transaction later ends or aborts, `destroy_transaction()` (`transaction.c:443`) skips `i` because `i->ta_node` is `false`; `check_transactions()` (`transaction.c:600`) skips `i`, and `clean_store_()` (`core.c:2420-2427`, Lead 06) cannot remove it because the live transaction's `<gen>` is still in `reachable` (and even after transaction close, `clean_store_` truncates the key before calling `db_delete`).
    - **Transaction remains committable in a corrupt state (missing `fail_transaction`)** [`shown`]: Unlike `write_node()` (XSA-421) and `destroy_node()` (XSA-415), neither `delnode_sub()` nor `rm_node()` calls `fail_transaction(conn->transaction)` on `WALK_TREE_ERROR_STOP`. Because `trans->fail` stays `false`, the client can still commit (`XS_TRANSACTION_END("T")`). `finalize_transaction()` (`transaction.c:414-422`) then sees `i->modified == true`, `i->ta_node == false`, and `i->generation != NO_GENERATION`, so it deletes the global node `i->node` even though `delnode_sub` aborted before returning `WALK_TREE_RM_CHILDENTRY` (so the parent's `children` list still references the deleted child, and `send_error` dropped `conn->acc_list`, leaving `ACC_NODES` permanently skewed until a subsequent `check_store()`).
    - **Dead error check at lines 1701-1702** [`shown`]: `if (ret > 0) return WALK_TREE_SUCCESS_STOP;` cannot fire for `walk_node_tree` callers because `walk_node_tree:1973` already called `read_node()` -> `access_node(READ)`, which failed first with `ENOSPC` and returned `WALK_TREE_ERROR_STOP` (Lead 04).
- **Preconditions under Qubes defaults**:
  - Requires `domain_nbentry_dec()` to fail inside an active transaction: either dom0 `xenstored` OOM in `acc_get_changed_domain()` (`domain.c:1036`, e.g., when a guest deletes a subtree containing a node owned by another domain such as `libxl` `ro_fents` owned by `backend_domid` whose `changed_domain` entry has not yet been allocated in `conn->acc_list`), or a pre-existing missing-domain DB inconsistency. (Note also `acc_add_changed_dom` at `domain.c:1053-1055` fails to set `errno = ENOMEM` when `acc_get_changed_domain` returns NULL, so OOM only causes `domain_nbentry_dec` to return an error if `errno` was already non-zero; otherwise the decrement is silently lost.)
- **Decisive observation for a lab test**:
  - Under fault injection (making `acc_get_changed_domain` fail with `ENOMEM` or injecting a missing-owner node) during an in-transaction `XS_RM`, observe `delnode_sub` returning `WALK_TREE_ERROR_STOP` with `i->ta_node == false` while `<gen>/<node>` remains in `nodes` and `trans->fail == false`; then commit the transaction (`XS_TRANSACTION_END("T")`) and observe `finalize_transaction` deleting the global node while leaving its dangling name in the parent's `children` list and leaving `<gen>/<node>` permanently in `nodes`.
- **Duplicate search**:
  - `git log -L :delnode_sub:tools/xenstored/core.c` on newest upstream (`/srv/qubes-lab/repos/xen`): lines 1700-1708 unchanged since `a4ffaa0824` (May 2023; only `d58175d7f6` touched line 1715 `watch_match`).
  - `xsa-history.tsv`: incomplete application of the XSA-415 / XSA-421 `fail_transaction` invariant in `delnode_sub` / `rm_node`.
  - Tracker grep (`/srv/qubes-lab/tracker`): no matches for `delnode_sub`.
- **r43 comparison**:
  - Present in `r43` with identical code at `tools/xenstored/core.c:1693-1701`.
- **Variants**:
  - Checked `xenidx.py similar r44:tools/xenstored/core.c:delnode_sub`:
    - `destroy_node` (`core.c:1519-1520`) and `write_node` (`core.c:874-880`): both call `fail_transaction(conn->transaction)`.
    - `create_node` (`core.c:1563-1566`): has the analogous missing `fail_transaction` + missing rollback on `domain_nbentry_inc` failure (Lead 08).
    - `domain_tree_remove_sub` (`domain.c:568-618`): passes `conn = NULL` (no transaction).
- **Optional features / modes / parameters**:
  - C `xenstored` default on Qubes R4.3 and R4.4.
- **Ratings**:
  - `defect: high` — `delnode_sub` violates its own commit `a4ffaa0824` precondition by mutating transaction state in `access_node` before a fallible `domain_nbentry_dec`, without `fail_transaction()` or rollback, causing permanent DB entry leak and dangling child reference on commit.
  - `trigger under Qubes defaults: low` — requires dom0 `xenstored` memory exhaustion in `acc_get_changed_domain()` (with non-zero `errno`) or a pre-existing missing-domain DB inconsistency.

---

## LEAD X44-0249R-06 | tools/xenstored/core.c:2427 | clean_store_ truncates transaction keys at first slash before db_delete, preventing check_store from ever deleting orphaned transaction nodes

- **Attacker path**:
  - Entry point: triggered whenever `check_store()` runs (`corrupt()` via Lead 04, startup, or dom0 `XS_CONTROL check`) -> `clean_store` (`core.c:2442`) -> `hashtable_iterate(nodes, clean_store_, data->reachable)` -> `clean_store_` (`core.c:2409-2433`).
- **What the attacker controls and what goes wrong**:
  - Transaction nodes are stored in `nodes` under keys of the form `"<generation>/<path>"` (e.g., `"42/local/domain/5/foo"`). `clean_store_()` checks whether each key in `nodes` is in `reachable`:
    ```c
    /* tools/xenstored/core.c:2409-2433 */
    static int clean_store_(const void *key, void *val, void *private)
    {
        struct hashtable *reachable = private;
        char *slash;
        char *name = talloc_strdup(NULL, key);

        if (!name) {
            log("clean_store: ENOMEM");
            return 1;
        }

        if (name[0] != '/') {
            slash = strchr(name, '/');
            if (slash)
                *slash = 0;
        }
        if (!hashtable_search(reachable, name)) {
            log("clean_store: '%s' is orphaned!", name);
            db_delete(NULL, name, NULL);
        }

        talloc_free(name);

        return 0;
    }
    ```
  - Consequences:
    - **Orphaned transaction nodes can never be deleted by `check_store()`** [`shown`]: For any non-`'/'` key `"<gen>/<path>"`, lines 2420-2424 overwrite the first `'/'` with `'\0'`, turning `name` into `"<gen>"`. When `"<gen>"` is not in `reachable`, line 2427 calls `db_delete(NULL, name, NULL)` with `"<gen>"` instead of `key` (`"<gen>/<path>"`). `hashtable_remove(nodes, "<gen>")` finds nothing, so the orphaned entry remains in `nodes` permanently and is logged on every subsequent `check_store()`.
    - **Orphaned nodes belonging to a live transaction are never detected** [`shown`]: Because `check_transactions()` (`transaction.c:596`) adds `"<gen>"` itself into `reachable` and `clean_store_` strips `"/<path>"` before looking up `reachable`, an orphaned entry `"<gen>/<path>"` whose `accessed_node` has `ta_node == false` (such as from Lead 05) matches `"<gen>"` in `reachable` and is ignored even though `check_transactions()` also recorded the exact `i->trans_name` strings at `transaction.c:602`.
    - **Wrong domain memory accounting if deletion were fixed with `conn == NULL`** [`inferred`]: `db_delete(NULL, key, NULL)` passes `conn = NULL`, so `get_acc_domid(NULL, "<gen>/<path>", acc->domid)` (`core.c:591`) returns the node owner's domid instead of the transaction owner's domid.
- **Preconditions under Qubes defaults**:
  - Requires an orphaned transaction entry to exist in `nodes` (e.g., via Lead 05 or another transaction error) when `check_store()` runs.
- **Decisive observation for a lab test**:
  - Insert a transaction-prefixed key `"99999/local/domain/1/orphan"` into `nodes` (with no active transaction of generation `99999`) and run `check_store()`. Observe `clean_store: '99999' is orphaned!` logged on the first `check_store()` AND logged again on a second `check_store()` because `"99999/local/domain/1/orphan"` was never removed from `nodes`.
- **Duplicate search**:
  - `git log -L :clean_store_:tools/xenstored/core.c` on newest upstream (`/srv/qubes-lab/repos/xen`): lines 2420-2428 unchanged on `HEAD`.
  - `xsa-history.tsv`: not addressed by any XSA.
  - Tracker grep (`/srv/qubes-lab/tracker`): no matches for `clean_store_`.
- **r43 comparison**:
  - Present in `r43` with identical code at `tools/xenstored/core.c:2381-2405`.
- **Variants**:
  - Checked `check_transactions` (`transaction.c:585-615`) and `check_store` (`core.c:2460-2498`): `check_transactions` already populates `reachable` with exact `i->trans_name` for every `i->ta_node == true`, so the `*slash = 0` truncation in `clean_store_` contradicts `check_transactions` as well as breaking `db_delete`.
- **Optional features / modes / parameters**:
  - C `xenstored` default on Qubes R4.3 and R4.4.
- **Ratings**:
  - `defect: medium` — clear logic bug that breaks orphan cleanup of transaction entries in `check_store()`.
  - `trigger under Qubes defaults: low` — requires a prior error path (such as Lead 05) to leave an orphaned transaction node in `nodes`.

---

## LEAD X44-0249R-07 | tools/xenstored/core.c:2920 | dump_input_buffered_data calls fwrite with size 0 when in->inhdr && in->used == 0, aborting dom0 live-update

- **Attacker path**:
  - Setup from guest: guest xenbus shared ring race between `conn_can_read` (`domain.c:540`) and `handle_input` (`core.c:2171-2191`) -> `readchn` (`domain.c:489-517`).
  - Trigger during dom0 live-update: dom0 `XS_CONTROL live-update` -> `lu.c` -> `dump_state_buffered_data` (`core.c:2956`) -> `dump_input_buffered_data` (`core.c:2913-2929`).
- **What the attacker controls and what goes wrong**:
  - A guest can set `intf->req_prod = intf->req_cons + 1` in its xenbus ring so `domain_can_read()` (`domain.c:540`) sees `req_cons != req_prod`, then roll `intf->req_prod` back to `intf->req_cons` before `handle_input()` calls `readchn()`.
  - `handle_input()` allocates `conn->in = new_buffer(conn)` (`in->inhdr = true`, `in->used = 0`, `core.c:2171-2176`), calls `readchn()` which reads `0` bytes (`avail == 0`, returns `0`), adds `0` to `in->used`, sees `in->used != sizeof(in->hdr)`, and returns with `conn->in != NULL`, `in->inhdr == true`, and `in->used == 0`.
  - If dom0 subsequently initiates `xenstored` live-update, `dump_state_buffered_data` (`core.c:2956`) passes `c->in` to `dump_input_buffered_data()`:
    ```c
    /* tools/xenstored/core.c:2913-2929 */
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
    - **Dom0 `xenstored` live-update failure** [`shown`]: When `in->inhdr == true` and `in->used == 0`, `hlen` is `0`. Per C99/POSIX, `fwrite(&in->hdr, 0, 1, fp)` returns `0` (not `1`), so `fwrite(...) != 1` is true and `dump_input_buffered_data()` returns `"Dump read data error"`, aborting live-update. (Line 2922 guards `in->used` before calling `fwrite` on the payload, but line 2920 omits `hlen &&` before calling `fwrite` on the header.)
- **Preconditions under Qubes defaults**:
  - Requires dom0 to invoke `xenstore-control live-update` (not used by Qubes OS during normal operation, though live-update is compiled in since `NO_LIVE_UPDATE` is not set).
  - Requires a guest to race `req_prod` back to `req_cons` between `domain_can_read()` and `readchn()`.
- **Decisive observation for a lab test**:
  - Place a guest connection into state `c->in != NULL, c->in->inhdr == true, c->in->used == 0` (by racing `req_prod` back to `req_cons`), then invoke `xenstore-control live-update` from dom0. Observe live-update failing with `"Dump read data error"`.
- **Duplicate search**:
  - `git log -L :dump_input_buffered_data:tools/xenstored/core.c` on newest upstream (`/srv/qubes-lab/repos/xen`): lines 2917-2921 unchanged on `HEAD`.
  - `xsa-history.tsv`: not addressed by any XSA.
  - Tracker grep (`/srv/qubes-lab/tracker`): advisory 65 mentions an unchecked `fdopen()` in `xenstored` live update, not `dump_input_buffered_data` `fwrite` size 0.
- **r43 comparison**:
  - Present in `r43` with identical code at `tools/xenstored/core.c:2877-2893`.
- **Variants**:
  - Checked `dump_state_buffered_data` (`core.c:2932-2965`): delayed requests at line 2951 assert `!req->in->inhdr` (`hlen == sizeof(in->hdr) > 0`), so only `c->in` at line 2956 can reach `hlen == 0`. `dump_state_global` (`core.c:2896-2911`) uses constant non-zero `sizeof(head)` / `sizeof(glb)`.
- **Optional features / modes / parameters**:
  - `NO_LIVE_UPDATE` is unset in Xen builds (live-update is compiled in), but Qubes OS does not run `xenstored` live-update by default.
- **Ratings**:
  - `defect: medium` — classic zero-size `fwrite(..., 0, 1, fp) != 1` bug breaking live-update serialization.
  - `trigger under Qubes defaults: low` — requires dom0 to run `xenstored` live-update (not default in Qubes) plus a timing race on `req_prod`.

---

## LEAD X44-0249R-08 | tools/xenstored/core.c:1563 | create_node domain_nbentry_inc failure skips rollback of previously written child nodes and skips fail_transaction

- **Attacker path**:
  - Entry point: guest xenbus shared ring (`XS_WRITE` or `XS_MKDIR` creating new node(s), especially inside a transaction) -> `handle_input` (`core.c:2230`) -> `consider_message` (`core.c:2156`) -> `process_message` (`core.c:2102`) -> `do_write` (`core.c:1614`) / `do_mkdir` (`core.c:1646`) -> `create_node` (`core.c:1561-1567`).
- **What the attacker controls and what goes wrong**:
  - Inside `create_node()`:
    ```c
    /* tools/xenstored/core.c:1548-1590 */
    for (i = node; i; i = i->parent) {
        ...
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
    return node;

    err:
    for (j = node; j != i; j = j->parent)
        destroy_node(conn, j);
    ...
    ```
  - When `domain_nbentry_inc(conn, get_node_owner(i))` fails at line 1563, `create_node` calls only `destroy_node_rm(conn, i)` and immediately returns `NULL`, bypassing the `err:` unwind loop (`destroy_node(conn, j)` for `j = node .. i-1`, which deletes previously written child nodes and calls `fail_transaction(conn->transaction)`):
  - Consequences:
    - **Missing `fail_transaction()` on in-transaction node creation failure** [`shown`]: `write_node(conn, i, NODE_CREATE, false)` at line 1556 already set `an->ta_node = true` and `an->modified = true` in `trans->accessed`. `destroy_node_rm(conn, i)` deletes `<gen>/<i>` from `nodes` without calling `fail_transaction(conn->transaction)` (unlike `destroy_node()` at line 1519, added by XSA-415). If the guest commits the transaction, `finalize_transaction()` (`transaction.c:388-413`) sees `an->ta_node == true`, gets `NULL` from `db_fetch(an->trans_name)`, and sets `*is_corrupt = true` -> `corrupt(conn, "transaction inconsistency")`.
    - **Orphaned DB entries if `i != node`** [`shown`]: Any child nodes `node .. child_of_i` written in earlier loop iterations are never deleted from `nodes`, while the existing parent was never updated to list them. (For an unprivileged guest, `construct_node:1483-1484` makes every new node owned by `conn->id`, so `acc_get_changed_domain` only allocates on the first node `i == node`, where no earlier child nodes exist; multi-node orphaning requires a privileged caller creating a multi-level path across different inherited owners plus OOM.)
- **Preconditions under Qubes defaults**:
  - For an unprivileged guest: requires dom0 `xenstored` OOM in `acc_get_changed_domain()` (`domain.c:1036`, with non-zero `errno`) during the first iteration (`i == node`) of `create_node()` inside a transaction.
- **Decisive observation for a lab test**:
  - Inject an allocation failure in `acc_get_changed_domain()` during an in-transaction `XS_MKDIR` of a new node. Observe `create_node` returning `NULL` while `trans->fail` remains `false` and `an->ta_node` remains `true` for the deleted `<gen>/<node>`; committing the transaction then triggers `corrupt(conn, "transaction inconsistency")`.
- **Duplicate search**:
  - `git log -L :create_node:tools/xenstored/core.c` on newest upstream (`/srv/qubes-lab/repos/xen`): lines 1563-1566 unchanged on `HEAD`.
  - `xsa-history.tsv`: incomplete fix of XSA-414 (`1cd3cc7ea2`) and XSA-415 (`5d71766bd1`).
  - Tracker grep (`/srv/qubes-lab/tracker`): no matches.
- **r43 comparison**:
  - Present in `r43` with identical code at `tools/xenstored/core.c:1556-1559`.
- **Variants**:
  - Checked `xenidx.py similar r44:tools/xenstored/core.c:create_node`: `delnode_sub:1700-1705` has the analogous missing `fail_transaction` on `domain_nbentry_dec` failure (Lead 05).
- **Optional features / modes / parameters**:
  - C `xenstored` default on Qubes R4.3 and R4.4.
- **Ratings**:
  - `defect: medium` — clear error-path oversight bypassing `err:` rollback and `fail_transaction()`.
  - `trigger under Qubes defaults: low` — requires dom0 `xenstored` OOM in `acc_get_changed_domain()`.
