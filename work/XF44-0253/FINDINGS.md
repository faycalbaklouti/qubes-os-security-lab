# Findings — Chunk X44-0253 (`tools/xenstored/domain.c:1447-2506`, r44)

## LEAD X44-0253-01 | tools/xenstored/domain.c:1789 | Unprivileged cross-domain domid existence oracle, unthrottled domctl amplification, and unintroduced domain pre-allocation in `domain_alloc_permrefs()`

### Path from attacker
- Entry point: any guest Xenstore ring request `XS_SET_PERMS` (`wire_funcs[XS_SET_PERMS]`, no `XS_FLAG_PRIV`).
- Call chain:
  1. `process_message()` (`tools/xenstored/core.c:2063-2108`) -> `wire_funcs[XS_SET_PERMS].func` (`core.c:2032, 2102`)
  2. `do_set_perms()` (`tools/xenstored/core.c:1820-1858`) parses guest-supplied `perms.p[]` via `xenstore_strings_to_perms()` (`core.c:1841`)
  3. `domain_alloc_permrefs(conn, &perms)` (`tools/xenstored/core.c:1844` -> `tools/xenstored/domain.c:1774-1800`) runs **before** `get_node()` (`core.c:1850`) and **before** `domain_is_unprivileged(conn) && perms.p[0].id != get_node_owner(node)` (`core.c:1856-1858`)
  4. `find_domain_struct(domid)` (`domain.c:1789`) -> `xenmanage_get_domain_info(xm_handle, domid, NULL, NULL, &unique_id)` (`domain.c:1791`) -> `alloc_domain(NULL, domid, unique_id)` (`domain.c:1794`)
  5. Back in `do_set_perms()`: `if (perms.p[0].perms & XS_PERM_IGNORE) return ENOENT;` (`core.c:1846-1847`)

### What the attacker controls and what goes wrong
An unprivileged guest controls the path string and `perms.p[0..num-1]` (up to `ACC_NPERM - 1 = 4` entries in r44, each with an arbitrary 32-bit `id`).

Quoted code (`tools/xenstored/domain.c:1781-1797` and `tools/xenstored/core.c:1844-1858`):
```c
/* tools/xenstored/domain.c:1781-1797 */
	for (i = 0; i < perms->num; i++) {
		domid = perms->p[i].id;
		if (domid == DOMID_ANY) {
			if (!(conn->domain->features &
			      XENSTORE_SERVER_FEATURE_DOMID_ANY))
				perms->p[i].perms |= XS_PERM_IGNORE;
			continue;
		}
		d = find_domain_struct(domid);
		if (!d) {
			if (xenmanage_get_domain_info(xm_handle, domid, NULL,
						      NULL, &unique_id))
				perms->p[i].perms |= XS_PERM_IGNORE;
			else if (!alloc_domain(NULL, domid, unique_id))
				return ENOMEM;
		}
	}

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

Consequences:
1. **`shown` — Cross-domain domid existence oracle**: Sending `XS_SET_PERMS` with `perms[0].id = <target_domid>` returns `ENOENT` (`core.c:1847`) when `<target_domid>` does not exist in Xen (and is not in `domhash`), versus `EPERM` (on a guest-owned node, `core.c:1858`) or `EACCES` (on `/`, `core.c:1850-1853`) when `<target_domid>` exists in Xen (including unintroduced or shutting-down domains). This leaks all active domids and domain creation/destruction timing across qubes, bypassing `XS_IS_DOMAIN_INTRODUCED` (`XS_FLAG_PRIV`, `core.c:2036`, XSA-115) and `/local/domain` permissions.
2. **`shown` — Unthrottled `XEN_DOMCTL_get_domain_state` hypercall amplification**: Non-existent domids are never cached in `domhash`, and because `do_set_perms()` returns `ENOENT` at `core.c:1847` before `write_node()`, `wrl_apply_debit_direct()` is never called. Every `XS_SET_PERMS` request containing up to `ACC_NPERM - 1` (`4`) non-existent domids triggers that many privileged `XEN_DOMCTL_get_domain_state` hypercalls from dom0 `xenstored` into Xen with zero WRL debit.
3. **`shown` — Unintroduced `struct domain` insertion breaking dom0 live update**: If `<target_domid>` exists in Xen but has not been introduced via `XS_INTRODUCE`, `domain_alloc_permrefs()` calls `alloc_domain(NULL, domid, unique_id)` (`domain.c:1794`), leaving an unintroduced `struct domain` in `domhash` even though `do_set_perms()` immediately fails with `EPERM`/`EACCES`. If dom0 performs a `xenstored` live update while that unintroduced, nodeless domain is in `domhash`, `dump_state_domains()` (`lu.c:339`, `domain.c:2341`) serializes it, while `dump_state_connections()` and `dump_state_nodes()` do not emit any record for it; on restore, `read_state_domain()` (`domain.c:2354-2356`) calls `find_domain_struct()` -> `NULL` -> `barf("referenced domain not found")`, aborting `xenstored`.

### Preconditions under Qubes defaults
- Any unprivileged PVH or HVM AppVM, DispVM, stub domain, or driver domain (`sys-net`, `sys-usb`) under default Qubes OS R4.3 and R4.4 (C `xenstored`, XSM off, default quotas).
- No special config, extra privileges, or user interaction required for consequences 1 and 2. Consequence 3 additionally requires dom0 to perform a `xenstored` live update while an unintroduced domain exists in Xen.
- Not established: actual CPU impact of unthrottled `XEN_DOMCTL_get_domain_state` rate on a live Qubes dom0 (source review only).

### Decisive observation for a lab test
From an unprivileged qube sending `XS_SET_PERMS` on an owned node (or `/`) with `perms[0]` set to a running peer qube's domid vs an unused domid: observe `EPERM` (or `EACCES`) for every existing domid and `ENOENT` for every non-existent domid, while `XS_IS_DOMAIN_INTRODUCED` returns `EACCES` and `xenstored` performs `XEN_DOMCTL_get_domain_state` calls without WRL throttling on repeated `ENOENT` probes.

### Duplicate search
- Newest upstream (`QubesOS/xen` `dev-qubes` on `aws`): `git log -L 1774,1800:tools/xenstored/domain.c` shows latest commits `42aeed3b53`, `d885b9daf4`, `c7b8d5e9df`; still unfixed.
- `xsa-history.tsv`: XSA-115 (`fa2307be61`) gated `XS_IS_DOMAIN_INTRODUCED` with `XS_FLAG_PRIV`, XSA-206 (`083996c46b`) added WRL, XSA-417 (`ab12821822`) touched permission checks; none fixed `domain_alloc_permrefs` ordering.
- Tracker grep (`/srv/qubes-lab/tracker`): `work/XV-014/xenidx-runs.tsv:649` listed `domain_alloc_permrefs` only as a `xenidx` query hit from another chunk (`X44-0131-01`). No advisory, PR, issue, or finding covers this oracle/amplification bug (note: the separate `DOMID_ANY` NULL deref at line 1784 IS a known duplicate — see `LEAD X44-0253-02`).

### Comparison with r43
Present in `r43` (`tools/xenstored/domain.c:1334-1352`, using `get_domain_info()` instead of `xenmanage_get_domain_info()`, called from `core.c:1836` before `get_node()`/`EPERM`). Consequence 3 (`read_state_domain` `barf`) is r44-only because `dump_state_domains`/`read_state_domain` were added in Xen 4.22.

### Variants
- `xenidx.py similar r44:tools/xenstored/domain.c:domain_alloc_permrefs`:
  - `domain_adjust_node_perms` (`domain.c:1806-1836`): checks `domhash` only (no domctl), separate issue in `LEAD X44-0253-03`.
  - `acc_fix_domains` (`domain.c:991-1011`): calls `find_or_alloc_existing_domain`, only on domains already in `trans->changed_domains`.
  - `find_or_alloc_existing_domain` (`domain.c:911-930`): callers (`do_get_quota`, `do_set_quota`, `do_get_feature`, `do_set_feature`, `acc_fix_domains`, `domain_acc_add`) are either `XS_FLAG_PRIV` or operate on trusted/owned domids (note `do_get_feature` checks `domain_is_unprivileged(conn)` at `domain.c:1371` before calling `parse_domid`/`find_domain_struct`).
  - `do_set_perms` (`core.c:1820-1874`): direct caller of this defect.
- `xenidx.py query --tree r44 "domain lookup returning error before permission or ownership check"`:
  - `check_domain` (`domain.c:734`), `find_domain_by_domid` (`domain.c:976`), `tools/console/daemon/io.c:lookup_domain` (`894`): dom0/internal only.
  - `xen/common/domain.c:rcu_lock_remote_domain_by_id` (`1278`), `get_domain_state` (`211`): hypervisor-side helpers outside this chunk.

### Optional features / parameters
- C `xenstored` daemon: Qubes default (`qubes-vmm-xen/xen.spec.in:622, 710` disables `oxenstored.service` and enables `xenstored.service`); guest cannot change.
- `ACC_NPERM` quota: default `5` (`tools/xenstored/domain.c:105`, allowing up to 4 permissions per request under `val >= quota`); no override in `launch-xenstore.in` / `sysconfig.xencommons.in`; guest cannot change.
- `xenstored` live update (for consequence 3 only): dom0-initiated via `XS_CONTROL live-update`; not enabled automatically under Qubes defaults; guest cannot trigger.

### Ratings
- `defect: high` — Unprivileged `XS_SET_PERMS` invokes privileged domain-existence lookup and `domhash` allocation before ownership/access checks and before WRL debit, violating the XSA-115 `XS_IS_DOMAIN_INTRODUCED` boundary and XSA-206 rate-limiting design.
- `trigger under Qubes defaults: high` — Reachable immediately from any default PVH/HVM AppVM, DispVM, stubdom, or driver domain over its xenbus ring with no extra configuration (consequence 3 alone requires dom0 live update).

---

## LEAD X44-0253-02 | tools/xenstored/domain.c:1784 | NULL pointer dereference in `domain_alloc_permrefs()` on dom0 Unix-socket `XS_SET_PERMS` with `DOMID_ANY` (dom0-only clear bug; known duplicate)

### Path from attacker
- Entry point: dom0 privileged Unix-socket client (`/var/run/xenstored/socket`, where `add_socket_connection()` in `posix.c:283` leaves `conn->domain == NULL`) sending `XS_SET_PERMS` with any permission entry having `id == DOMID_ANY` (`0x7FF5` = `32757`).
- Call chain:
  1. `process_message()` (`core.c:2102`) -> `do_set_perms()` (`core.c:1820-1844`)
  2. `xenstore_strings_to_perms()` (`tools/include/xen-tools/xenstore-common.h:70`) parses `"r32757"`/`"r0x7ff5"` into `perms.p[i].id = DOMID_ANY`
  3. `domain_alloc_permrefs(conn, &perms)` (`domain.c:1783-1785`) dereferences `conn->domain->features` while `conn->domain == NULL`.

### What the attacker controls and what goes wrong
Quoted code (`tools/xenstored/domain.c:1783-1788`):
```c
		if (domid == DOMID_ANY) {
			if (!(conn->domain->features &
			      XENSTORE_SERVER_FEATURE_DOMID_ANY))
				perms->p[i].perms |= XS_PERM_IGNORE;
			continue;
		}
```
Compare with `feature_available()` (`domain.c:395-401`), which explicitly checks `if (!conn->domain)`.

Consequences:
1. **`shown` — Immediate `xenstored` SIGSEGV crash on dom0 socket call**: Any dom0 Unix-socket client (e.g. `xenstore-chmod @releaseDomain n0 r32757`) dereferences `NULL->features` and crashes `xenstored`, taking down Xenstore host-wide.
2. **Not guest-triggerable**: Unprivileged guest ring connections always have `conn->domain != NULL` (`domain.c:969`). Recorded only as a clear dom0-only bug per audit instructions.

### Preconditions under Qubes defaults
- Dom0 privileged Unix-socket client issuing `XS_SET_PERMS` with `DOMID_ANY` on R4.4 (Xen 4.22+). Cannot be triggered by an untrusted guest, stub domain, or driver domain directly; no dom0 tool in `libxl` or `qubes-core-admin` was found to pass guest-supplied `DOMID_ANY` permissions to `xs_set_permissions()`.

### Decisive observation for a lab test
Running a dom0 Unix-socket `XS_SET_PERMS` command containing `r32757` (`DOMID_ANY`) against R4.4 `xenstored` immediately terminates `xenstored` with `SIGSEGV` in `domain_alloc_permrefs()` at `domain.c:1784`.

### Duplicate search
- **Duplicate of our own earlier finding**: `ENTRY-XEN-20261217` `FINDING-03` (`work/ENTRY-XEN-20261217/FINDINGS.md:54-78`), earlier 11 Dec xen-devel RFC (`patches/verified/ecosystem-xenstored-20261211/07-...`), and advisory 60 row "DOMID_ANY NULL dereference".
- Newest upstream (`QubesOS/xen` `dev-qubes` on `aws`): introduced by `42aeed3b53`; still unfixed at `domain.c:1784`.
- `xsa-history.tsv`: no XSA.

### Comparison with r43
Not present in `r43` (Xen 4.19.6 predates `DOMID_ANY` permission support).

### Variants
- Checked all dereferences of `conn->domain` across `tools/xenstored/domain.c` in r44:
  - `feature_available` (`domain.c:397`): checks `if (!conn->domain)`.
  - `ignore_connection` (`domain.c:1091`): checks `if (conn->domain && ...)`.
  - `domain_acc_add` (`domain.c:1882`), `domain_max_chk` (`domain.c:1993`), `domain_chk_quota` (`domain.c:2026`): all guard `conn->domain`.
  - `get_implicit_path` (`domain.c:1570`): guards `if (!conn->domain)`.
  - `do_get_feature` (`domain.c:1367`): checks `conn->domain ? conn->domain->features : XENSTORE_FEATURES`.
  - `domain_alloc_permrefs` (`domain.c:1784`) is the sole missing NULL check in `domain.c`.

### Optional features / parameters
- `XENSTORE_SERVER_FEATURE_DOMID_ANY`: enabled by default in r44 (`domain.c:48`); guest cannot change.
- Unix socket connection: default transport for dom0 `libxl`/`xenstore-*` tools (`posix.c:283`); guests cannot open it.

### Ratings
- `defect: high` — Unconditional NULL pointer dereference crashing dom0 `xenstored` on valid `DOMID_ANY` syntax over Unix socket (already confirmed live in `ENTRY-XEN-20261217-ver2`).
- `trigger under Qubes defaults: low` — Dom0-only trigger; not reachable from untrusted qubes, stub domains, or driver domains under the threat model, and already tracked as a duplicate.

---

## LEAD X44-0253-03 | tools/xenstored/domain.c:1806 | Transaction commit bypasses `domain_adjust_node_perms()` generation check, restoring stripped dead-domain permissions across domid reuse

### Path from attacker
- Entry point: `XS_TRANSACTION_START`, `XS_WRITE`/`XS_SET_PERMS`, and `XS_TRANSACTION_END` (`"T"`), followed by subsequent node reads (`XS_READ`/`XS_WRITE`) by a new domain reusing a destroyed domain's domid.
- Call chain:
  1. Node `N` exists at generation `G0` with `perms = [owner=A, r/w/b(old_B)]` (`old_B->generation <= G0`).
  2. Owner `A` starts transaction `T` and reads + writes `N` inside `T`: `read_node()` -> `read_node_helper()` (`core.c:738`) -> `domain_adjust_node_perms()` (`domain.c:1806`) sees `old_B` alive (`chk_domain_generation()` at `domain.c:1757-1764` returns `true`); `access_node()` (`transaction.c:285-294`) records `i->generation = G0` and writes `T/N` with live `perms[1] = r/w/b(old_B)`.
  3. `old_B` is destroyed: `destroy_domain()` (`domain.c:670`) -> `domain_tree_remove()` (`domain.c:620`) -> `domain_tree_remove_sub()` (`domain.c:598-615`) removes `old_B` from global `N` and calls `write_node_raw(NULL, node->name, node, NODE_MODIFY, true)` (`domain.c:609`) **without incrementing `node->hdr.generation`** (global `N` keeps `generation = G0`).
  4. `new_B` is created reusing `domid == old_B`, receiving `new_B->generation = G1` (`G1 > G0`, `domain.c:882`).
  5. `A` commits `T`: `do_transaction_end()` (`transaction.c:547`) -> `finalize_transaction()` (`transaction.c:366-410`) checks `i->generation (G0) == hdr->generation (G0)` (no `EAGAIN`), sets `own->generation = ++generation` (`G2 > G1`, `transaction.c:406`), and writes `T/N` directly to global DB via `db_write()` (`transaction.c:409`), bypassing `domain_adjust_node_perms()`.
  6. `new_B` accesses `N`: `read_node_helper()` (`core.c:738`) -> `domain_adjust_node_perms()` (`domain.c:1815`) -> `chk_domain_generation(domB, G2)` checks `new_B->generation (G1) <= G2` -> **`true`**.

### What the attacker controls and what goes wrong
Quoted code (`tools/xenstored/domain.c:1806-1836`, `domain.c:598-615`, `transaction.c:367-410`):
```c
/* tools/xenstored/domain.c:1812-1816 */
	for (i = 1; i < node->hdr.num_perms; i++) {
		if ((perms[i].perms & XS_PERM_IGNORE) ||
		    perms[i].id == DOMID_ANY ||
		    chk_domain_generation(perms[i].id, node->hdr.generation))
			continue;

/* tools/xenstored/domain.c:598-615 (domain_tree_remove_sub) */
	for (i = 1; i < node->hdr.num_perms; i++) {
		if (node->perms[i].id != domain->domid)
			continue;
		memmove(node->perms + i, node->perms + i + 1,
			sizeof(*node->perms) * (node->hdr.num_perms - i - 1));
		node->hdr.num_perms--;
		i--;
		node_changed = true;
	}
	if (node_changed) {
		if (write_node_raw(NULL, node->name, node, NODE_MODIFY, true)) {
...
/* tools/xenstored/transaction.c:405-410 (finalize_transaction) */
				own = (struct node_hdr *)hdr;
				own->generation = ++generation;
				mode = (i->generation == NO_GENERATION)
				       ? NODE_CREATE : NODE_MODIFY;
				*is_corrupt |= db_write(conn, i->node, own,
							size, NULL, mode, true);
```
(The same bypass also occurs if `A` creates a new node `N2` inside `T` with `perms[1] = old_B`, `old_B` dies, `new_B` reuses the domid, and `A` commits `T`: `i->generation == NO_GENERATION` matches missing global `N2`, and `finalize_transaction()` sets `own->generation = ++generation > new_B->generation` without running `domain_adjust_node_perms()`.)

Consequences:
1. **`shown` — Dead-domain permission entry silently restored**: `domain_tree_remove_sub()`'s removal of `old_B` from global `N` is overwritten on transaction commit because `write_node_raw()` left `node->hdr.generation` unchanged, preventing `EAGAIN`.
2. **`shown` — Cross-domain permission inheritance on upstream Xen (bypass of XSA-322/418/440)**: When domids are reused (upstream Xen without Qubes Patch 1011), `finalize_transaction()` stamps `T/N` with `generation = G2 > new_B->generation`, causing `domain_adjust_node_perms()` / `chk_domain_generation()` to treat `old_B`'s stale ACL entry as valid for `new_B`, granting `new_B` unauthorized read/write access to `N`.

### Preconditions under Qubes defaults
- **Blocked from cross-domain permission inheritance under Qubes defaults by Qubes Patch 1011**: `1011-Always-allocate-domid-sequentially-and-do-not-reuse-.patch` (`xen/common/domid.c:35-76`) allocates domids strictly sequentially without wraparound and refuses explicit non-0 domids, so `new_B` cannot reuse `old_B`'s domid during a boot.
- On Qubes defaults, only consequence 1 (overwriting `domain_tree_remove_sub()`'s removal of a dead domain's ACL entry, leaving a stale entry until the next `read_node`/`write_node_raw` marks it `XS_PERM_IGNORE`) is reachable; it has no cross-domain security impact while domids are not reused.
- On upstream Xen (without Patch 1011, where domids wrap at 32,751 or explicit domids are permitted), full cross-domain permission inheritance (consequence 2) is reachable whenever a peer/backend/toolstack commits an open transaction touching a node shared with `old_B` after `new_B` takes `old_B`'s domid.

### Decisive observation for a lab test
On unmodified upstream Xen (or a harness allowing domid reuse), hold an open transaction modifying a node shared with `old_B`, destroy `old_B`, create `new_B` with the same domid, commit the transaction, and observe `XS_TRANSACTION_END` succeeding (instead of `EAGAIN`) and `new_B` successfully reading/writing the node via `old_B`'s inherited permission entry.

### Duplicate search
- Newest upstream (`QubesOS/xen` `dev-qubes` on `aws`): `git log -L 1806,1836:tools/xenstored/domain.c` shows `42aeed3b53`, `9e70cc33d3`; `domain_tree_remove_sub` (`cdbcfd5d05`) and `finalize_transaction` remain unfixed.
- `xsa-history.tsv`: XSA-322 (`496306324d`), XSA-418, XSA-440 aimed to prevent stale permissions surviving domid reuse; this transaction-commit gap defeats that protection.
- Tracker grep (`/srv/qubes-lab/tracker`): zero hits for this transaction-commit generation bypass.

### Comparison with r43
Same code in `r43` (`tools/xenstored/domain.c:1358-1387`, `domain_tree_remove_sub` at `525-560`, `finalize_transaction` in `transaction.c`).

### Variants
- `xenidx.py similar r44:tools/xenstored/domain.c:domain_adjust_node_perms`:
  - `domain_tree_remove_sub` (`domain.c:568-618`): the direct partner of this defect (`write_node_raw` at `609` does not increment `node->hdr.generation`). Also note when `keep_orphans` is true (`588-596`), `perms[0].id` is reassigned to `priv_domid` without bumping `node->hdr.generation` either.
  - `manual_node_perms` (`core.c:2282-2302`): startup only, calls `write_node()` (which bumps generation).
  - `dump_state_node_perms` (`core.c:3003-3035`): live-update serialization only.
- `xenidx.py query --tree r44 "transaction commit updating node generation without checking stale domain permissions"`:
  - `finalize_transaction` (`transaction.c:358-432`): confirmed exact commit path updating `own->generation = ++generation` (`406`) and calling `db_write()` (`409`) without `domain_adjust_node_perms()`.
  - `write_node` (`core.c:865-883`): calls `write_node_raw` -> `domain_adjust_node_perms`, safe on non-transactional writes because `read_node_helper` already adjusted perms before `access_node` bumped generation.

### Optional features / parameters
- Domid reuse: **disabled by Qubes Patch 1011** (`xen/common/domid.c:35-76`, applied in both r43 and r44 `qubes-vmm-xen`); guest cannot change.
- `keep_orphans` (`-K`): default `false` (`launch-xenstore.in` / `sysconfig.xencommons.in`); guest cannot change.

### Ratings
- `defect: high` — Completely bypasses XSA-322/418/440 stale-permission generation enforcement on transaction commit when a domain dies and its domid is reused.
- `trigger under Qubes defaults: low` — Qubes Patch 1011 prevents domid reuse, reducing the Qubes-default effect to harmless stale-entry restoration until the next read; full security impact applies to upstream Xen without Patch 1011.

---

## LEAD X44-0253-04 | tools/xenstored/domain.c:1884 | Guest-triggerable `corrupt()` and double `check_store()` DoS loop via `XS_RM` inside a transaction on a cached node whose owner died

### Path from attacker
- Entry point: guest Xenstore ring requests `XS_TRANSACTION_START`, `XS_READ` (caching node `N` and its parent inside transaction `T`), and repeated `XS_RM` on `N` inside `T` after `N`'s owner domain `B` is destroyed.
- Call chain:
  1. `process_message()` (`core.c:2102`) -> `do_rm()` (`core.c:1758-1797`)
  2. `get_node()` (`core.c:1766`) reads `T/N` (transaction-local DB copy, `perms[0].id == B`, caller `A` holds `XS_PERM_WRITE`) -> `rm_node()` (`core.c:1721-1755`)
  3. `read_node(conn, ctx, parentname)` (`core.c:1731`) succeeds from `T/parent` (if also cached in `T`) or global parent (if owned by dom0/`A`)
  4. `walk_node_tree()` (`core.c:1735`) -> `delnode_sub()` (`core.c:1691-1719`)
  5. `domain_nbentry_dec(conn, get_node_owner(node))` (`core.c:1704` -> `domain.c:2010-2014`)
  6. `domain_acc_add(conn, B, ACC_NODES, -1, true)` (`domain.c:1874-1890`) -> `find_domain_struct(B)` returns `NULL` -> `corrupt(conn, "Missing domain %u\n", domid)` (`domain.c:1888`) -> `check_store()` (`core.c:2518`)
  7. `delnode_sub()` returns `WALK_TREE_ERROR_STOP` (`core.c:1705`) **before** `db_delete()` (`core.c:1708`)
  8. `rm_node()` catches `WALK_TREE_ERROR_STOP` and calls `corrupt(conn, "error when deleting sub-nodes of %s\n", name)` (`core.c:1744`) -> second `check_store()`, returning `EIO` without failing transaction `T`.

### What the attacker controls and what goes wrong
Quoted code (`tools/xenstored/domain.c:1882-1891` and `tools/xenstored/core.c:1700-1708, 1737-1747`):
```c
/* tools/xenstored/domain.c:1882-1891 */
	if (conn && domid == conn->id && conn->domain)
		d = conn->domain;
	else if (no_dom_alloc) {
		d = find_domain_struct(domid);
		if (!d) {
			errno = ENOENT;
			corrupt(conn, "Missing domain %u\n", domid);
			return -1;
		}
	}

/* tools/xenstored/core.c:1700-1708 (delnode_sub) */
	ret = access_node(conn, node, NODE_ACCESS_DELETE, &db_name);
	if (ret > 0)
		return WALK_TREE_SUCCESS_STOP;

	if (domain_nbentry_dec(conn, get_node_owner(node)))
		return WALK_TREE_ERROR_STOP;

	if (!ret)
		db_delete(conn, db_name, &node->acc);

/* tools/xenstored/core.c:1737-1747 (rm_node) */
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
```
Notice `core.c:1739` explicitly assumes an unprivileged guest cannot reach `WALK_TREE_ERROR_STOP` / `corrupt()`. Because `domain_nbentry_dec()` passes `no_dom_alloc = true` even for a transaction-local deletion whose cached node was owned by a since-destroyed domain `B`, `domain_acc_add()` hits `!d` and invokes `corrupt()`.

Consequences:
1. **`shown` — Repeated unthrottled double `check_store()` CPU DoS and dom0 syslog flood**: Every `XS_RM` request on `N` inside open transaction `T` triggers two `syslog(LOG_ERR)` log calls and two full `check_store()` passes (walking every node in `/`, `@introduceDomain`, `@releaseDomain`, all active transactions, and `domain_check_acc()`). Because `delnode_sub()` returns before `db_delete()`, `T/N` remains in `T`, and because `rm_node()` returns `EIO` without calling `fail_transaction()` and without committing `T`, WRL debit (`wrl_apply_debit_direct`/`trans_commit`) is never charged. Domain `A` can loop `XS_RM` indefinitely to saturate single-threaded dom0 `xenstored` and flood dom0 syslog.

### Preconditions under Qubes defaults
- Requires unprivileged domain `A` to have `XS_PERM_WRITE` on a node `N` owned by another unprivileged domain `B`, read `N` (and `N`'s parent if owned by `B`) inside an open transaction `T`, and then wait for `B` to be destroyed.
- Under Qubes OS defaults, `libxl_device.c:188-196` and `libxl_dm.c:2207-2210` only grant `XS_PERM_READ` (not `XS_PERM_WRITE`) to peer frontend/backend domains; and stub domains hold `talloc_reference(domain->conn, tdomain->conn)` (`domain.c:1236`), keeping their target domain in `domhash` until stubdom teardown. Therefore, triggering this on Qubes defaults requires either two cooperating compromised qubes (where `B` grants `w<A>` on a node under `/local/domain/<B>/data/` before `B` shuts down) or a custom/non-default cross-domain writable node.
- Works on default C `xenstored` with default quotas and XSM off (`keep_orphans = false`).

### Decisive observation for a lab test
With domain `B` granting `w<A>` on a node `N` (and its parent `P`) under `/local/domain/<B>/data/`, domain `A` opens a transaction `T`, reads `P` and `N`, domain `B` is destroyed (`qvm-shutdown`/`xl destroy`), and domain `A` repeatedly sends `XS_RM` on `N` inside `T`: observe `EIO` returned on every call while dom0 syslog records pairs of `"corruption detected by connection <A>: err No such file or directory: Missing domain <B>"` and `"error when deleting sub-nodes of <N>"` with two `"Checking store ..."` / `"Checking store complete."` walks per single `XS_RM` request.

### Duplicate search
- Newest upstream (`QubesOS/xen` `dev-qubes` on `aws`): `git log -L 1874,1931:tools/xenstored/domain.c` shows `de4b565fcf`, `948be0e94d`, `192e2f6a11`; unfixed.
- `xsa-history.tsv`: XSA-206 (WRL) and XSA-326 (accounting) did not address missing-domain `no_dom_alloc` lookups inside transactions.
- Tracker grep (`/srv/qubes-lab/tracker`): zero hits.

### Comparison with r43
Same code in `r43` (`tools/xenstored/domain.c:1435-1441`, `tools/xenstored/core.c:1704, 1744`).

### Variants
- `xenidx.py similar r44:tools/xenstored/domain.c:domain_acc_add` and `xenidx.py query --tree r44 "domain accounting lookup missing domain calling corrupt check_store"`:
  - `db_write()` (`core.c:611-621`) / `db_delete()` (`core.c:677-679`): call `get_acc_domid()` (`core.c:588-592`), which specifically maps transaction node keys (`name[0] != '/' && name[0] != '@'`) to `conn->id` instead of `node`'s owner! So `db_write`/`db_delete` avoid this bug; `delnode_sub()` (`core.c:1704`) forgot to handle dead owners of transaction-cached nodes.
  - `domain_outstanding_dec()` (`domain.c:2115-2118`): checked `destroy_conn` (`core.c:425-426`), which clears `req->on_ref_list` before domain destruction, preventing dead-domid lookups.
  - `domain_nbentry_fix()` (`domain.c:2016-2019`): called from `acc_fix_domains()` after `finalize_transaction()`, which fails with `EAGAIN` when a destroyed domain's global node was removed (`keep_orphans = false`).

### Optional features / parameters
- C `xenstored` with `keep_orphans = false`: Qubes default (`launch-xenstore.in`); guest cannot change.
- Cross-domain `XS_PERM_WRITE` on a node owned by another domain: NOT set by default `libxl` (`libxl_device.c:188-196` uses `XS_PERM_READ`); controllable by a second compromised qube calling `XS_SET_PERMS` on its own subtree.

### Ratings
- `defect: high` — Directly violates the explicit invariant at `core.c:1739` and enables an unthrottled single-threaded `xenstored` CPU and dom0 syslog DoS loop.
- `trigger under Qubes defaults: medium` — Runs on default Qubes R4.3/R4.4 C `xenstored` without config changes, but requires write permission on a node owned by another domain that is later destroyed (e.g., two cooperating compromised qubes).

---

## LEAD X44-0253-05 | tools/xenstored/domain.c:2004 | Multi-level non-transactional `XS_WRITE`/`XS_MKDIR` bypasses `ACC_NODES` hard quota by up to ~1022 nodes (r44 regression)

### Path from attacker
- Entry point: any guest Xenstore ring request `XS_WRITE` or `XS_MKDIR` (`tx_id == 0`) with a deeply nested relative path whose intermediate nodes do not yet exist.
- Call chain:
  1. `process_message()` (`core.c:2102`) -> `do_write()` / `do_mkdir()` -> `create_node()` (`core.c:1525-1570`)
  2. `construct_node()` (`core.c:1465-1495`) builds a chain of `levels` new `struct node`s (up to ~1022 levels within `ACC_PATHLEN = 2048` bytes, e.g. `a/a/a/.../a`)
  3. Bottom-up loop `for (i = node; i; i = i->parent)` (`core.c:1548-1568`):
     - `domain_quota_add_exceeds(conn->domain, ACC_NODES, 1)` (`core.c:1551` -> `domain.c:425-431`) checks **only** committed `d->acc_val[ACC_NODES] + 1 >= quota`
     - `write_node()` (`core.c:1556`) writes new node `i` into DB
     - `domain_nbentry_inc(conn, get_node_owner(i))` (`core.c:1563` -> `domain.c:2004-2008`) -> `domain_acc_add(conn, domid, ACC_NODES, 1, false)` (`domain.c:1900-1913`) stages `+1` in **`conn->acc_list`** (leaving `d->acc_val[ACC_NODES]` unchanged!) and `domain_nbentry_inc` discards the effective updated count returned by `domain_acc_add()`
  4. `send_ack()` -> `send_reply()` (`core.c:1084`) -> `acc_commit(conn)` (`domain.c:1943-1966`) commits the full staged `+levels` delta to `d->acc_val[ACC_NODES]` with no quota check.

### What the attacker controls and what goes wrong
Quoted code (`tools/xenstored/domain.c:1900-1913, 2004-2008` and `tools/xenstored/core.c:1548-1568`):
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

/* tools/xenstored/domain.c:1900-1913 (domain_acc_add) */
	if (conn && conn->in && what < ACC_REQ_N) {
		...
		ret += acc_add_changed_dom(conn->in, &conn->acc_list, what,
					   add, domid);
		return errno ? -1 : domain_acc_add_valid(d, what, ret);
	}

/* tools/xenstored/domain.c:2004-2008 */
int domain_nbentry_inc(struct connection *conn, unsigned int domid)
{
	return (domain_acc_add(conn, domid, ACC_NODES, 1, false) < 0)
	       ? errno : 0;
}
```
This is a direct regression introduced in Xen 4.22 (r44) by commit `70fcc2531c` (*"tools/xenstored: add central quota check functions"*), which deleted `domain_nbentry(conn)` (in r43 `domain.c:1578-1582`, which called `domain_acc_add(conn, conn->id, ACC_NODES, 0, true)` and therefore included both `conn->acc_list` and `trans->changed_domains`) and replaced `domain_nbentry(conn) >= hard_quotas[ACC_NODES].val` (`r43 core.c:1544`) with `domain_quota_add_exceeds(conn->domain, ACC_NODES, 1)`.

Consequences:
1. **`shown` — Permanent `ACC_NODES` hard-quota bypass (>2x quota)**: A guest at `d->acc_val[ACC_NODES] = 998` (default hard quota `1000`, `val >= 1000` limit) sending one non-transactional `XS_WRITE`/`XS_MKDIR` with ~1022 new nested path components passes `998 + 1 < 1000` on every loop iteration and permanently commits ~2020 nodes to Xenstore (subject only to `ACC_PATHLEN = 2048` and `ACC_MEM = 2.5 MB`).
2. **`shown` — Temporary transactional `ACC_NODES` bypass**: Inside open transactions, `create_node()` also ignores `trans->changed_domains`, allowing a guest to stage up to `ACC_TRANSNODES - 1` (`1023`) new nodes per transaction across `ACC_TRANS` (`10`) concurrent transactions before `acc_fix_domains()` rejects commit (still capped by `ACC_MEM = 2.5 MB`).

### Preconditions under Qubes defaults
- Any unprivileged PVH or HVM AppVM, DispVM, stub domain, or driver domain on Qubes OS R4.4 (Xen 4.22 C `xenstored`, default quotas `ACC_NODES = 1000`, `ACC_PATHLEN = 2048`, `ACC_MEM = 2.5 MB`). No special privileges or configuration required.
- Note: bounded by `ACC_PATHLEN` (~1022 extra nodes in a single request) and `ACC_MEM` (2.5 MB total per-domain memory quota), so it does not allow unbounded dom0 memory exhaustion on its own; it weakens the `ACC_NODES` hard quota by >2x (or >10x if dom0 lowers `ACC_NODES` per-domain).

### Decisive observation for a lab test
From an unprivileged qube on R4.4 `xenstored` with `ACC_NODES = 1000`, create nodes up to `998` (`ACC_NODES = 998`), then issue a single non-transactional `XS_MKDIR` for a relative path of 500 single-character components (`a/a/.../a`, length ~1000 < 2048): observe `XS_MKDIR` succeeding instead of returning `ENOSPC`, and `xenstore-control quota <domid>` reporting `nodes: 1498` (exceeding hard quota `1000`). On R4.3 `xenstored`, the identical request fails with `ENOSPC`.

### Duplicate search
- Newest upstream (`QubesOS/xen` `dev-qubes` on `aws`): `git log -L 1548,1568:tools/xenstored/core.c` confirms regression commit `70fcc2531c` (*"tools/xenstored: add central quota check functions"*) is still unfixed at HEAD.
- `xsa-history.tsv`: XSA-326 introduced per-domain quota accounting; no XSA covers this Xen 4.22 regression.
- Tracker grep (`/srv/qubes-lab/tracker`): zero hits.

### Comparison with r43
**Not present in `r43`** (Xen 4.19.6 `core.c:1544` calls `domain_nbentry(conn)`, which includes `conn->acc_list` and `trans->changed_domains`). R4.4 / Xen 4.22+ regression only.

### Variants
- `xenidx.py similar r44:tools/xenstored/domain.c:domain_nbentry_inc` and `xenidx.py query --tree r44 "node quota check ignoring staged per-request or per-transaction accounting increments"`:
  - Checked all other callers of `domain_quota_add_exceeds()` (`domain.c:425`):
    - `do_transaction_start` (`transaction.c:481`, `ACC_TRANS`), `do_watch` (`watch.c:259`, `ACC_WATCH`), `domain_can_read` (`domain.c:534, 536`, `ACC_OUTST`/`ACC_MEM`): all those `enum accitem` values are `>= ACC_REQ_N` (`1`), so they update `d->acc_val[]` immediately without staging in `conn->acc_list`.
    - `acc_fix_domains` (`domain.c:1004`, `ACC_NODES`): explicitly passes `cd->acc[ACC_NODES]` from `trans->changed_domains`, so transaction commit is unaffected.
  - `create_node()` (`core.c:1551`) + `domain_nbentry_inc()` (`domain.c:2004`) is the sole `ACC_NODES` (< `ACC_REQ_N`) caller broken by removing `domain_nbentry()`.

### Optional features / parameters
- Default `ACC_NODES = 1000`, `ACC_PATHLEN = 2048`, `ACC_MEM = 2.5 MB` (`domain.c:96-109`): Qubes defaults (`launch-xenstore.in` passes no `-E`/`-M`/`-Q` overrides); guest cannot change.

### Ratings
- `defect: high` — Clear functional and quota-enforcement regression introduced in Xen 4.22 commit `70fcc2531c`, bypassing the hard `ACC_NODES` quota by >2x in one request.
- `trigger under Qubes defaults: high` — Immediately triggerable by any default unprivileged qube on Qubes R4.4 (overall security severity is bounded because `ACC_MEM` = 2.5 MB still caps total per-domain Xenstore memory).

---

## LEAD X44-0253-06 | tools/xenstored/domain.c:2084 | `domain_memory_add()` checks `domid`'s `ACC_MEM` against `conn->domain`'s quota in `domain_chk_quota()` and wraps negative `ret + mem` to `unsigned int`

### Path from attacker
- Entry point: any guest or stub domain Xenstore write/delete/watch/reply modifying a node whose owner `domid` differs from `conn->id` (e.g., an HVM stub domain writing any node owned by its target HVM qube via `conn->target`, or any guest writing a node owned by another domain or dom0).
- Call chain:
  1. `process_message()` (`core.c:2102`) -> `do_write()` / `do_mkdir()` / `do_rm()` -> `write_node()` -> `write_node_raw()` -> `db_write()` (`core.c:594-629`)
  2. For non-transactional nodes (`db_name[0] == '/'`), `get_acc_domid()` (`core.c:591`) sets `new_domid = perms_from_node_hdr(hdr)->id` (the node's owner, which differs from `conn->id` whenever a stubdom writes its target HVM's node or a guest writes a peer/dom0-owned writable node)
  3. `db_write()` (`core.c:621`) calls `domain_memory_add(conn, new_domid, size + name_len, no_quota_check)` (`domain.c:2071-2098`)
  4. `domain_memory_add()` reads `ret = domain_acc_add(conn, domid, ACC_MEM, 0, true)` (`domain.c:2076`, **`domid`'s** `ACC_MEM`), then calls `domain_chk_quota(conn, ret + mem)` (`domain.c:2084` -> `domain.c:2021-2069`), which checks **`conn->domain`'s** hard/soft quota and mutates **`conn->domain`'s** `hard_quota_reported`/`soft_quota_reported` and logs `conn->domain->domid`!

### What the attacker controls and what goes wrong
Quoted code (`tools/xenstored/domain.c:2021-2042, 2071-2098`):
```c
/* tools/xenstored/domain.c:2021-2041 */
static bool domain_chk_quota(struct connection *conn, unsigned int mem)
{
	time_t now;
	struct domain *domain;

	if (!conn || !conn->domain || !domid_is_unprivileged(conn->id) ||
	    conn->is_ignored)
		return false;

	domain = conn->domain;
	now = time(NULL);

	if (domain_quota_val_exceeds(domain, ACC_MEM, mem)) {
		if (domain->hard_quota_reported)
			return true;
		syslog(LOG_ERR, "Domain %u exceeds hard memory quota, Xenstore interface to domain stalled\n",
		       domain->domid);
		domain->mem_last_msg = now;
		domain->hard_quota_reported = true;
		return true;
	}

/* tools/xenstored/domain.c:2071-2098 */
int domain_memory_add(struct connection *conn, unsigned int domid, int mem,
		      bool no_quota_check)
{
	int ret;

	ret = domain_acc_add(conn, domid, ACC_MEM, 0, true);
	if (ret < 0)
		return -ret;

	if (domain_chk_quota(conn, ret + mem) && !no_quota_check)
		return ENOMEM;

	domain_acc_add(conn, domid, ACC_MEM, mem, true);

	return 0;
}
```

Consequences:
1. **`shown` — Cross-domain quota mismatch and wrong-domain stall attribution (Qubes HVM stubdomains)**: When a stub domain (`conn->id = S`) modifies a node owned by its target HVM qube (`domid = T`, permitted via `conn->target` at `core.c:889`), `domain_memory_add()` checks `T`'s `ACC_MEM + mem` against **`S`'s** per-domain quota (not `T`'s) and sets `S->hard_quota_reported` / `S->soft_quota_reported` and logs `"Domain <S> exceeds hard/soft memory quota"`. If `S` has a higher custom `ACC_MEM` quota than `T` (new per-domain quotas in r44), `S` can push `T` over `T`'s hard memory quota, stalling `T`'s Xenstore interface (`domain_can_read()` at `domain.c:536`); conversely, if `T` is near 2.5 MB, `S` gets falsely logged as stalled.
2. **`shown` — Guest writes to dom0-owned writable nodes rejected with `ENOMEM` once dom0 `ACC_MEM >= 2.5 MB`**: If any unprivileged guest has `XS_PERM_WRITE` on a dom0-owned node (`domid == 0`), `domain_memory_add()` fetches dom0's unbounded `ACC_MEM` and compares it against the guest's 2.5 MB hard quota in `domain_chk_quota(conn, dom0_mem + mem)`, causing every write (even shrinking the node!) to fail with `ENOMEM` and emit spurious hard-quota warnings for the guest.
3. **`shown` — Signed-to-unsigned wrap of `ret + mem` in `domain_chk_quota(conn, ret + mem)`**: `domain_chk_quota()` runs even when `no_quota_check == true` (`domain_memory_add_nochk()` with negative `mem`, e.g. `db_write` `core.c:619`, `db_delete` `core.c:678`, `free_buffered_data` `core.c:214`). Because `mem` in `domain_chk_quota()` is `unsigned int`, any accounting underflow where `ret + mem < 0` wraps to `~UINT_MAX` (`~4 GB`) and spuriously sets `domain->hard_quota_reported = true` and logs `LOG_ERR`.
4. **`shown` — Incorrect error return (`-ret`) at `domain.c:2078`**: When `domain_acc_add()` fails (returning `-1` with `errno = ENOENT`), `domain_memory_add()` returns `-ret` (`1` = `EPERM`) instead of `errno` (`ENOENT`).

### Preconditions under Qubes defaults
- Consequence 1 (stubdom writing target HVM's nodes): reachable under default Qubes OS for every HVM qube with a Linux stubdomain (`libxl_dm.c:2205` calls `xs_set_target(dm_domid, guest_domid)`); quota bypass between stubdom and target additionally requires differing per-domain `memory` quotas configured via `XS_SET_QUOTA` (not set by Qubes defaults, where all unprivileged domains share 2.5 MB hard / 2.0 MB soft).
- Consequence 2 (dom0-owned guest-writable node): inspected `libxl_create.c:856-975` and `qubesvm.py:3297-3310`; under Qubes defaults, guest-writable paths under `/local/domain/<domid>/` are chowned to `<domid>` (`rwperm`), so dom0-owned guest-writable nodes are not created by default `libxl`/`qubes-core-admin`.
- Consequence 3 (negative wrap): requires `ACC_MEM` accounting drift (`ret + mem < 0`), not shown to be directly guest-inducible on a healthy store.

### Decisive observation for a lab test
With an HVM guest `T` near its 2.5 MB `ACC_MEM` quota (or with differing per-domain quotas on `T` and its stubdom `S`), have `S` write to a node owned by `T`: observe dom0 syslog reporting `"Domain <S> exceeds ... memory quota"` (attributing `T`'s memory to `S`), and when `S`'s per-domain `memory` quota is higher than `T`'s, observe `S`'s write pushing `T`'s `ACC_MEM` past `T`'s hard quota and stalling `T` in `domain_can_read()`.

### Duplicate search
- Newest upstream (`QubesOS/xen` `dev-qubes` on `aws`): `git log -L 2021,2069:tools/xenstored/domain.c` and `-L 2071,2098:tools/xenstored/domain.c` show `c777202d67`, `70fcc2531c`, `1b4e935f45`, `e180d3200a`; still unfixed.
- `xsa-history.tsv`: XSA-326 added memory accounting; upstream `1b4e935f45` fixed NULL `conn->domain` in `domain_chk_quota()` only, leaving cross-domain misattribution and negative-sum wrap unfixed.
- Tracker grep (`/srv/qubes-lab/tracker`): zero hits for these defects.

### Comparison with r43
Same cross-domain lookup/check mismatch, negative-sum unsigned wrap, and `-ret` error return exist in `r43` (`tools/xenstored/domain.c:1584-1660`); per-domain differing quotas that turn consequence 1 into a quota bypass are new in `r44`.

### Variants
- `xenidx.py similar r44:tools/xenstored/domain.c:domain_memory_add`, `similar domain_chk_quota`, and `query "memory quota checked against wrong domain"`:
  - `domain_can_read()` (`domain.c:526-541`): checks `domain_quota_add_exceeds(domain, ACC_MEM, 0)` where `domain == conn->domain` (same domain, safe).
  - `add_watch()` (`watch.c:213`), `send_reply()` (`core.c:1106`), `send_event()` (`core.c:1172`): all pass `domid == conn->id` (same domain, safe).
  - `db_write()` (`core.c:621`) is the only caller that passes `new_domid != conn->id` with `no_quota_check = false`.

### Optional features / parameters
- HVM stubdomains (`xs_set_target`): Qubes default for HVM qubes (`sys-net`, `sys-usb`, HVM AppVMs; `libxl_dm.c:2205`); guest cannot change.
- Per-domain custom `memory` quota (`XS_SET_QUOTA`): default uniform 2.5 MB hard / 2.0 MB soft across all unprivileged domains (`domain.c:99-102`); dom0-only, guest cannot change.

### Ratings
- `defect: medium` — Clear cross-domain quota/warning misattribution, signed-to-unsigned wrap on negative delta, and wrong `-ret` (`EPERM`) error return.
- `trigger under Qubes defaults: medium` — Stubdomains routinely write target-owned nodes under Qubes defaults (causing wrong-domain syslog warnings when target approaches 2.5 MB), while cross-domain quota bypass requires non-default differing per-domain quotas or a dom0-owned guest-writable node.
