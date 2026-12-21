# Findings: X44-0248 (`tools/xenstored/core.c:1-1500`, tree `r44`)

## LEAD X44-0248-01 | tools/xenstored/core.c:628 | db_write() and write_node_raw() omit errno on ACC_MEM quota failure, aborting xenstored at assert(conn->in == NULL)

### Entry point and call chain
1. Guest writes an `XS_SET_PERMS` or `XS_WRITE` request onto its xenbus ring -> `main()` (`tools/xenstored/core.c:2868`) -> `handle_input()` (`tools/xenstored/core.c:2165-2230`) -> `consider_message()` (`tools/xenstored/core.c:2130-2158`) -> `process_message()` (`tools/xenstored/core.c:2063-2108`).
2. `process_message()` dispatches `wire_funcs[type].func(ctx, conn, in)` (`tools/xenstored/core.c:2102`):
   - Path A (`XS_SET_PERMS`): `do_set_perms()` (`tools/xenstored/core.c:1820-1874`):
     - `domain_nbentry_dec()` (`tools/xenstored/core.c:1861`) and `domain_nbentry_inc()` (`tools/xenstored/core.c:1864`) -> `domain_acc_add()` (`tools/xenstored/domain.c:1900-1911`) -> `acc_add_changed_dom()` (`tools/xenstored/domain.c:1057`), which explicitly sets `errno = 0;`.
     - `if (write_node(conn, node, NODE_MODIFY, false)) return errno;` (`tools/xenstored/core.c:1867-1868`).
   - Path B (`XS_WRITE` on an existing node): `do_write()` (`tools/xenstored/core.c:1594-1629`):
     - `if (write_node(conn, node, NODE_MODIFY, false)) return errno;` (`tools/xenstored/core.c:1621-1622`) whenever `errno` is `0` on entry (for example after any preceding `XS_SET_PERMS`, `XS_WATCH` at `tools/xenstored/watch.c:248`, or `XS_RM` child removal at `tools/xenstored/core.c:1681`).
3. `write_node()` (`tools/xenstored/core.c:865-883`) -> `write_node_raw()` (`tools/xenstored/core.c:815-859`) -> `db_write()` (`tools/xenstored/core.c:594-658`) -> `domain_memory_add()` (`tools/xenstored/domain.c:2071-2098`) -> `domain_chk_quota()` (`tools/xenstored/domain.c:2021-2069`) -> `domain_quota_val_exceeds()` (`tools/xenstored/domain.c:411-423`).
4. On return to `process_message()` (`tools/xenstored/core.c:2102-2105`), `ret == 0` skips `send_error()`, leaving `conn->in != NULL`; `consider_message()` then executes `assert(conn->in == NULL);` (`tools/xenstored/core.c:2158`).

### What the attacker controls and what goes wrong
An unprivileged guest controls the nodes, paths, data payloads, and permissions stored under its own `/local/domain/<domid>/...` subtree. Under default quotas (`tools/xenstored/domain.c:95-110`: `ACC_NODES = 1000`, `ACC_NODESZ = 2048`, `ACC_PATHLEN = 2048`, `ACC_NPERM = 5`, `ACC_MEM = 2 * 1024 * 1024 + 512 * 1024 = 2,621,440`), each node is billed `size + strlen(db_name)` (`tools/xenstored/core.c:621`), which can be up to `2047 + ~2063 = ~4110` bytes per node. About 638 nodes (well under `ACC_NODES = 1000`) bring the domain's `ACC_MEM` just below `2,621,440` bytes so `domain_can_read()` (`tools/xenstored/domain.c:536`) still accepts requests.

When the guest then modifies an existing node with `XS_SET_PERMS` (for example from 1 to 4 permissions, adding 24 bytes while staying under `ACC_NPERM = 5` and `ACC_NODESZ = 2048`) or `XS_WRITE` (growing `datalen` within `ACC_NODESZ = 2048`) such that `ret + size + name_len >= 2,621,440`:

In `tools/xenstored/domain.c:2071-2086`:
```c
int domain_memory_add(struct connection *conn, unsigned int domid, int mem,
		      bool no_quota_check)
{
	int ret;

	ret = domain_acc_add(conn, domid, ACC_MEM, 0, true);
	if (ret < 0)
		return -ret;

	if (domain_chk_quota(conn, ret + mem) && !no_quota_check)
		return ENOMEM;
```
`domain_memory_add()` returns `ENOMEM` without setting `errno`. (On the first hard-quota hit `domain_chk_quota()` sets `domain->hard_quota_reported = true` and calls `syslog()`; if `syslog()` happened to modify `errno`, a second identical `XS_SET_PERMS` hits `if (domain->hard_quota_reported) return true;` at `tools/xenstored/domain.c:2034-2035` without calling `syslog()`, leaving `errno` strictly `0`.)

In `tools/xenstored/core.c:621-629` (`db_write()`):
```c
	ret = domain_memory_add(conn, new_domid, size + name_len,
				no_quota_check);
	if (ret) {
		/* Error path, so no quota check. */
		if (old_acc.memory)
			domain_memory_add_nochk(conn, old_domid,
						old_acc.memory + name_len);
		return ret;
	}
```
Unlike the hashtable error path at `tools/xenstored/core.c:646-647` (`errno = ret; return errno;`), `db_write()` returns `ret` at line 628 without setting `errno`.

In `tools/xenstored/core.c:854-856` (`write_node_raw()`):
```c
	if (db_write(conn, db_name, data, size, &node->acc, mode,
		     no_quota_check))
		return EIO;
```
Unlike lines 831-832 and 837-838 in the same function, `write_node_raw()` returns `EIO` without setting `errno` (and discards `ENOMEM`). `write_node()` (`tools/xenstored/core.c:873-882`) propagates `ret` without setting `errno`.

In `tools/xenstored/core.c:1861-1868` (`do_set_perms()`):
```c
	if (domain_nbentry_dec(conn, get_node_owner(node)))
		return ENOMEM;
	node_perms_to_node(&perms, node);
	if (domain_nbentry_inc(conn, get_node_owner(node)))
		return ENOMEM;

	if (write_node(conn, node, NODE_MODIFY, false))
		return errno;
```
And in `tools/xenstored/core.c:1621-1622` (`do_write()`):
```c
		if (write_node(conn, node, NODE_MODIFY, false))
			return errno;
```
Both handlers return `errno` (`0`) without calling `send_ack()` or `send_reply()`.

In `tools/xenstored/core.c:2102-2107` (`process_message()`) and `tools/xenstored/core.c:2156-2158` (`consider_message()`):
```c
	ret = wire_funcs[type].func(ctx, conn, in);
	talloc_free(ctx);
	if (ret)
		send_error(conn, ret);
...
	process_message(conn, conn->in);

	assert(conn->in == NULL);
```

Consequences:
- **shown**: `do_set_perms()` (deterministically, because `acc_add_changed_dom()` sets `errno = 0` at `domain.c:1057` immediately prior) and `do_write()` (whenever `errno == 0` on entry) return `0` without queuing a reply or clearing `conn->in`, causing `consider_message()` (`core.c:2158`) to fail `assert(conn->in == NULL)` and abort `xenstored` with `SIGABRT` (tools builds do not define `NDEBUG`).
- **shown**: Because `xenstored` runs in dom0 as a critical single-process daemon (`RefuseManualStop=true` in `xenstored.service.in`, and its in-memory `nodes` DB is lost on crash), aborting `xenstored` breaks Xenstore for the entire host (host-wide Xenstore DoS).
- **inferred**: Even if `xenstored` were built with `-DNDEBUG`, skipping `send_error()` leaves `conn->in` populated with a completed message (`in->used == in->hdr.msg.len`, `in->inhdr == false`) and leaves `conn->acc_list` uncommitted (never calling `acc_commit()` or `acc_drop()`).

### Preconditions under Qubes defaults
- Any unprivileged domain with a Xenstore ring connection: PVH AppVM, HVM qube, PV64 Linux stub domain, or driver domain (`sys-net`, `sys-usb`).
- Default Qubes OS Xenstore configuration: C `xenstored` (`OCAML_TOOLS=n` in `qubes-vmm-xen/xen.spec.in`, `xenstored.service` enabled in `qubes-core-admin-linux/system-config/75-qubes-dom0.preset:33`), default per-domain quotas (`domain.c:95-110`), no XSM involvement (`xenstored` does not use XSM).
- What could not be established from source alone: whether dom0 runtime `/etc/sysconfig/xencommons` on an installed Qubes OS system passes custom `--quota` flags overriding `ACC_MEM` or `ACC_NODES` (none appear in `qubes-vmm-xen` or `qubes-core-admin-linux`, so default Xen quotas apply unless overridden locally).

### Decisive observation for a lab test
Run an unprivileged qube (PVH or HVM) under stock Qubes OS dom0 `xenstored` (`pidof xenstored` recorded before). Have the qube create nodes under its own `/local/domain/<domid>/` subtree until its `ACC_MEM` usage is within ~16 bytes of the 2,621,440-byte hard quota (observable via `xenstore-control quota <domid>` in dom0), then issue `XS_SET_PERMS` on an existing small owned node adding 3 permissions (+24 bytes, total 4 permissions < `ACC_NPERM` 5; repeat once if the first call logged the initial hard-quota warning). Observe `xenstored` terminating immediately with `SIGABRT` (`Assertion 'conn->in == NULL' failed` in journal/stderr, `xenstored` PID gone) and subsequent `xenstore-read` in dom0 failing.

### Duplicate search
- **Newest upstream (`ssh aws /srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, 4.23-unstable)**: `git log -L :db_write:tools/xenstored/core.c` (last touched by `45ce0cb38f`) and `git log -L :write_node_raw:tools/xenstored/core.c` (last touched by `1a4b7008e9`) confirm lines 621-629 (`return ret;` without `errno = ret`) and lines 854-856 (`return EIO;` without setting `errno`) are still present and unfixed in upstream HEAD.
- **`xsa-history.tsv`**: Not listed. The defect was introduced in `XSA-326` (`00e9e32d02`, *"tools/xenstore: add memory accounting for nodes"*), and it is an unfixed instance of the exact same bug class fixed in `canonicalize()` by `XSA-481` / `CVE-2026-23555` (`4c61822b04`, *"tools/xenstored: fix canonicalize() error testing"*, which noted *"return NULL with errno being 0. This can result in triggering the assert(conn->in == NULL) in consider_message()"*).
- **Tracker (`/srv/qubes-lab/tracker` on `aws`) and earlier lanes (`ENTRY-XEN-20261217`)**: Grep for `write_node_raw`, `db_write(`, `do_set_perms`, `assert(conn->in == NULL)`, and `xenstored/core.c` found no matching issue, advisory, or PR (only `qubesdb_write()` in `qubes-core-qubesdb`, `@releaseDomain` watch leak in `ENTRY-XEN-20261217`, and dom0-only `domain_alloc_permrefs()` NULL deref in `ENTRY-XEN-20261217`).

### Comparison with `r43`
Yes, `/srv/lanes/xenwave/trees/r43/tools/xenstored/core.c` has the exact same vulnerable code:
- `db_write()` (`r43/tools/xenstored/core.c:623-631`): returns `ret` without setting `errno`.
- `write_node_raw()` (`r43/tools/xenstored/core.c:856-858`): returns `EIO` without setting `errno`.
- `do_write()` (`r43/tools/xenstored/core.c:1614-1615`) and `do_set_perms()` (`r43/tools/xenstored/core.c:1860-1861`): return `errno`.
- `acc_add_changed_dom()` (`r43/tools/xenstored/domain.c:915`): explicitly sets `errno = 0`.
- `consider_message()` (`r43/tools/xenstored/core.c:2144`): `assert(conn->in == NULL);`.

### Variants checked
- `xenidx.py similar r44:tools/xenstored/core.c:write_node_raw -k 15`: checked `write_node` (`core.c:865-883`, propagates `ret` without setting `errno` while callers `do_write`/`do_set_perms` return `errno`), `db_write` (`core.c:594-658`, root cause line 628), `do_write` (`core.c:1594-1629`, affected caller line 1622), `create_node` (`core.c:1525-1591`, safe because line 1588 sets `errno = ret`), `access_node` (`transaction.c:226-324`, safe because line 322 sets `errno = ret`), `read_node`/`read_node_helper`/`read_node_alloc` (safe; all failure paths set non-zero `errno`).
- `xenidx.py similar r44:tools/xenstored/core.c:db_write -k 15`: checked `domain_memory_add` (`domain.c:2071-2098`, returns `ENOMEM` without setting `errno`), `do_mkdir` (`core.c:1631-1654`, calls `create_node` which sets `errno = ret`), `domain_nbentry_inc` (`domain.c:2004-2008`, returns `errno` when `domain_acc_add < 0`, safe because `domain_acc_add` sets `ENOENT`/`ENOMEM`).
- `xenidx.py query --tree r44 "xenstored memory quota check failure returns error without setting errno" -k 15` and direct grep of all `domain_memory_add` / `domain_memory_add_chk` and `return errno` sites across `tools/xenstored/`:
  - `add_watch()` (`watch.c:213-228`): safe (`goto nomem;` sets `errno = ENOMEM`).
  - `send_reply()` (`core.c:1106-1108`): safe (calls `send_error(conn, ENOMEM)` directly).
  - `send_event()` (`core.c:1172-1174`): safe (`void`, frees `bdata`).
  - `write_node_raw()` (`core.c:824-825`): `if (domain_adjust_node_perms(node)) return errno;` relies on glibc `malloc` setting `errno = ENOMEM` when `talloc_memdup` fails inside `domain_adjust_node_perms` (`domain.c:1824-1827`).
  - `rm_node()` (`core.c:1721-1755`) and `do_rm()` (`core.c:1758-1797`): safe (`delete_child` sets `errno = EIO` on `remove_child_entry` failure, and `rm_node` returns `errno` only on non-zero errors).

### Optional features, modes, and parameters
- **C `xenstored` vs `oxenstored`**: Qubes default is C `xenstored` (`qubes-vmm-xen/xen.spec.in:622,706-710` removes/disables `oxenstored.service` in dom0 and enables `xenstored.service`; `qubes-core-admin-linux/system-config/75-qubes-dom0.preset:33` enables `xenstored.service`). Guest cannot change it.
- **`NDEBUG` compile flag**: Not defined for `tools/xenstored` in Xen build rules (`tools/xenstored/Makefile*` and `tools/Rules.mk`; only `tools/firmware/Rules.mk` defines `-DNDEBUG`), so `assert()` is active in shipped Qubes binaries. Guest cannot change it.
- **Per-domain quotas (`ACC_MEM = 2.5 MiB`, `ACC_NODES = 1000`, `ACC_NODESZ = 2048`, `ACC_PATHLEN = 2048`, `ACC_NPERM = 5`)**: Xen C `xenstored` defaults in `tools/xenstored/domain.c:95-110`. No overrides found in `qubes-vmm-xen` or `qubes-core-admin-linux` (runtime `/etc/sysconfig/xencommons` on a live host: `unknown` from source alone, expected default). Guest cannot change quotas, and the default values allow any guest to reach `ACC_MEM` cleanly using ~638 nodes.

### Ratings
- `defect: high` — Unambiguous error-handling bug in `db_write()` (`core.c:628`) and `write_node_raw()` (`core.c:856`) combined with `do_set_perms()` (`core.c:1868`) / `do_write()` (`core.c:1622`) returning `errno == 0` on failure, directly hitting `assert(conn->in == NULL)` in `consider_message()` (`core.c:2158`), the exact bug class of `XSA-481` / `CVE-2026-23555`.
- `trigger under Qubes defaults: high` — Reachable by any unprivileged qube (PVH, HVM, stubdom, or driver domain) over its default xenbus ring using ordinary `XS_WRITE` and `XS_SET_PERMS` requests under default Qubes C `xenstored` quotas and build flags, with deterministic `errno = 0` via `acc_add_changed_dom()` (`domain.c:1057`) in `do_set_perms()`.
