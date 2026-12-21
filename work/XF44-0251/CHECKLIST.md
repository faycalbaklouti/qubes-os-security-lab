# Bug-Class Checklist — X44-0251 (`tools/xenstored/core.h:1-497`, tree `r44`)

Scope: full header review of `tools/xenstored/core.h` (lines 1-497), covering all 6 inline functions (`get_node_owner`, `node_to_node_perms`, `perm_for_conn_from_node`, `node_perms_to_node`, `domid_is_unprivileged`, `domain_is_unprivileged`), macros (`DEFAULT_BUFFER_SIZE`, `NO_GENERATION`, `log`, `trace_tdb`, `WALK_TREE_*`), and struct definitions (`buffered_data`, `delayed_request`, `interface_funcs`, `connection`, `node_hdr`, `node_perms`, `node_account_data`, `node`, `walk_funcs`).

## a. Sizes, counts and indices from a guest
- Checked `node_perms_to_node` (`core.h:283-288`), which narrows `unsigned int perms->num` into `uint16_t node->hdr.num_perms`. Traced its sole caller `do_set_perms` (`core.c:1828-1863`): incoming messages are capped at `XENSTORE_PAYLOAD_MAX` (4096 bytes, `core.c:2200`), bounding `perms.num` to at most 4095 (well below `UINT16_MAX`), `perms.num < 2` returns `EINVAL` before decrement (`core.c:1829-1832`) so `perms.num >= 1`, and unprivileged connections are further capped by `domain_max_chk(conn, ACC_NPERM, perms.num)` (default 5, `domain.c:105`).
- Checked `node_to_node_perms` (`core.h:265-270`), which widens `uint16_t node->hdr.num_perms` to `unsigned int perms->num`.
- Checked `get_node_owner` (`core.h:259-262`), which indexes `node->perms[0].id`. Traced all node construction, read, and permission-update paths (`manual_node_perms` `core.c:2309,2347`, `construct_node` `core.c:1477-1484`, `do_set_perms` `core.c:1829-1858`, `read_node`/`read_node_const` `core.c:764-791`, `domain_rm_node_perms`/`domain_adjust_node_perms` iterating from `i = 1` at `domain.c:598,1812`); all preserve `node->perms != NULL` and `node->hdr.num_perms >= 1`.
- Checked `domid_is_unprivileged` (`core.h:385-388`) signed/unsigned comparison `unsigned int domid != int priv_domid`. Verified `priv_domid` is initialized at startup before serving requests from dom0 CLI (`get_optval_uint`, `core.c:2777`) or `xenmanage_poll_changed_domain` (`domain.c:1624-1648`, domid 0 under Qubes defaults; `barf()` if undetermined), never negative.
- Checked `struct node_hdr` (`core.h:190-196`): `datalen` (`uint16_t`) is guarded by `BUILD_BUG_ON(XENSTORE_PAYLOAD_MAX >= (typeof(hdr->datalen))(-1))` (`core.c:841`); `childlen` (`uint32_t`) and `struct node_account_data.memory` (`int`, `core.h:205`) are bounded for unprivileged domains by `ACC_NODESZ` (2048), `ACC_NODES` (1000), and `ACC_MEM` (2.5 MB).
- Checked `DEFAULT_BUFFER_SIZE 16` (`core.h:55`, `struct buffered_data.default_buffer` `core.h:94`) against `xsd_errors[]` (`xs_wire.h:57-79`, longest string `"ENOTEMPTY"` = 10 bytes with NUL) and all copy guards (`core.c:1098,2208,3152,3210`).
- Leads: none

## b. Guest-controlled array indices without speculation hardening
- Checked all array accesses in `tools/xenstored/core.h:1-497`. `xenstored` is a dom0 userspace daemon and does not use Xen hypervisor `array_index_nospec()` / `evaluate_nospec()`. The only indexing in `core.h` is constant index `0` in `get_node_owner` (`node->perms[0].id`, `core.h:261`), which is not guest-controlled.
- Leads: none

## c. Guest memory double fetch / guest handle copies
- Checked all 6 inline functions (`core.h:259-288,385-393`) and macros (`core.h:331-344,362-366`). `xenstored` is userspace code that copies guest ring data into private `struct buffered_data` buffers in `domain.c:readchn()` prior to request handling; nothing in `core.h` accesses guest shared memory or hypervisor guest handles.
- Leads: none

## d. Locking, races, teardown, and use after free
- Checked concurrency model and pointer lifetimes across `core.h:1-497`. C `xenstored` runs a single-threaded `poll()` loop (`core.c`), with no locks or RCU.
- Audited shallow pointer assignments in `node_to_node_perms` (`core.h:269`) and `node_perms_to_node` (`core.h:287`):
  - In `do_set_perms` (`core.c:1860-1870`), `old_perms.p` points to the original `node->perms` talloc child of `node` (under request `ctx`), which stays allocated after `node_perms_to_node` overwrites `node->perms` with the new `ctx`-allocated `perms.p`; both remain valid through `write_node` and `fire_watches` until `ctx` is freed.
  - In `perm_for_conn_from_node` (`core.h:272-280`), `struct node_perms perms` is stack-local and consumed synchronously by `perm_for_conn`.
- Leads: none

## e. Reference counts
- Checked all functions and structs in `core.h:1-497`. Hypervisor page/domain/grant refcount APIs do not exist in userspace `xenstored`. `struct buffered_data.pend.ref.event_cnt` (`core.h:78`) is declared here but only read/updated outside this chunk (`core.c`, `watch.c`).
- Leads: none

## f. Error paths leaving state half-updated
- Checked all 6 inline functions (`core.h:259-288,385-393`) and macros (`log` `core.h:331-344`, `trace_tdb` `core.h:362-366`). None of the inline functions have error branches or partial multi-step state transitions. `log(...)` saves and restores `errno` via `_saved_errno`, checks `if (s)` before `trace`/`syslog`/`talloc_free`, and passes `"%s\n", s` (no format-string expansion on formatted output). All `log(...)` call sites in `tools/xenstored/` pass literal format strings.
- Leads: none

## g. Hypercall continuations and preemption
- Checked `core.h:1-497`. Userspace daemon header; no hypercall continuations, loops, or unbounded iterative work exist in this chunk.
- Leads: none

## h. ASSERT-only checks, BUG/BUG_ON, domain_crash, or panic paths
- Checked `core.h:1-497` for `assert`, `ASSERT`, `BUG`, `BUG_ON`, `barf`, and `corrupt`. None are invoked in `core.h` (only the prototype of `corrupt` at `core.h:314`).
- Leads: none

## i. Uninitialised data copied to a guest
- Checked `core.h:1-497` structs and inline functions. No function in `core.h` copies data to a guest. Verified `struct xsd_sockmsg` (`xs_wire.h:82-90`), embedded in `struct buffered_data.hdr` (`core.h:85-88`), contains four contiguous `uint32_t` fields with no padding.
- Leads: none

## j. 32-bit compat translation; PV/HVM/PVH differences; other vCPUs
- Checked `core.h:1-497`. `xenstored` speaks the fixed-width `xs_wire.h` xenbus ring protocol identically to PVH AppVMs, HVM guests, PV64 stub domains, and driver domains; there is no 32-bit compat translation or vCPU-specific handling in `core.h`.
- Leads: none

## k. XSM / privilege checks (stub domain and driver domain boundaries)
- Audited `domid_is_unprivileged` (`core.h:385-388`) and `domain_is_unprivileged` (`core.h:390-393`) and all callers (`core.c:380,902,1177,1483,1856,2081,3161`; `control.c:343`; `domain.c:337,419,531,1371,1846,2026`; `transaction.c:535`; `watch.c:144`).
- Under Qubes OS defaults, C `xenstored` runs in dom0 with `priv_domid == store_domid == 0`. HVM/PVH AppVMs, PV64 stub domains (non-zero `conn->id`, non-zero `conn->target`), and driver domains (`sys-net`, `sys-usb`) all have `domid != priv_domid` and are classified as unprivileged.
- Verified `domain_is_unprivileged(NULL) == false` is only reached on internal daemon operations (`manual_node`, special watches, orphan reassignment), never with a guest-triggered `conn == NULL`; dom0 Unix socket connections (`posix.c:283,319`) bind a `chmod 0600` socket inside dom0.
- Leads: none

## l. Chunk XSA history
- Checked all 8 XSAs listed in `xsa-history.tsv` for `tools/xenstored/core.h`: XSA-115 (`705c7d89565f`), XSA-206 (`083996c46b2d`), XSA-322 / XSA-419 (`755d3f9debf8`), XSA-325 (`d2fa370d3ef9`), XSA-326 (`1da16d5990b5`), XSA-415 (`5d71766bd1a4`), and XSA-418 (`0d7c5d19bc27`).
- Every one of these XSA fixes only added declarations, flags/fields (`is_ignored`, `childoff`, `db_name`/`key`, `keep_orphans`), or constants (`WALK_TREE_*`) to `core.h`; the executable fix logic resides in `core.c`, `domain.c`, `transaction.c`, and `watch.c`. Checked all 6 inline functions and macros in `core.h` against those bug classes (quota enforcement, stale node ownership/permissions, stubdom connection lifetime, treewalk/transaction state) and found no defects or incomplete fixes in `core.h`.
- Leads: none
