# Bug-Class Checklist — Chunk X44-0250 (`tools/xenstored/core.c:2930-3341`, tree `r44`)

Scope note cross-check against `scope.tsv`: `scope.tsv` describes `tools/xenstored/core.c` as class `G` ("C xenstored (what Qubes runs, OCaml tools are off): parses every qube's xenbus ring messages and keeps the per-domain nodes, watches, transactions and quotas"). That accurately covers `core.c` as a whole; specifically, lines 2930-3341 contain only the live-update state dump (`dump_state_*`) and restore (`read_state_*`) functions. They are compiled into the shipped Linux `xenstored` (`O_CLOEXEC` is defined, so `NO_LIVE_UPDATE` is unset) and iterate over every guest's buffered data and store nodes, but they only execute when dom0 runs `xenstore-control live-update` (gated by `domain_is_unprivileged(conn)` in `control.c:343`).

## a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)

- Checked `dump_state_buffered_data` (`core.c:2932-3001`):
  - Line 2956 passes `c->in` to `dump_input_buffered_data(fp, c->in, &len)` (`core.c:2913-2929`) without checking `!(c->in->inhdr && c->in->used == 0)`. When `c->in->inhdr == true` and `c->in->used == 0`, `hlen` is `0`, and `fwrite(&in->hdr, 0, 1, fp)` returns `0 != 1`, failing live-update with `"Dump read data error"`. Produced lead: `X44-0250-01`.
  - Line 2960 assigns `sc->data_in_len = len` (`uint16_t` truncation of `unsigned int`). Checked upper bound for unprivileged domains: `delay_request` (`core.c:380`) rejects a second delayed request (`ENOSPC`), and `handle_input` (`core.c:2200`) caps `msg.len <= XENSTORE_PAYLOAD_MAX` (4096), so unprivileged `len <= 2 * (16 + 4096) = 8224 <= 65535`. Privileged dom0 connections have no cap on `c->delayed` and lack a `UINT16_MAX` check here (dom0-only latent issue).
  - Lines 2966-2985 (`c->out_list`): checked `sizeof(out->hdr) - out->used` (under `out->inhdr`, `write_messages` at `core.c:316` keeps `out->used < 16`, so `>= 1`) and `out->hdr.msg.len - used` (guarded by `out->hdr.msg.len &&` when `inhdr` was true; when `!inhdr`, `write_messages` at `core.c:333` frees `out` once `out->used == out->hdr.msg.len`, so `>= 1`). Checked `sc->data_resp_len = len` (`uint16_t`): set only for the first partial `out` entry, max `15 + 4096 = 4111 <= 65535`. Checked `sc->data_out_len = len` (`uint32_t`): capped for unprivileged guests by `ACC_OUTST` (20) and `ACC_MEM` (2.5 MiB) in `domain_can_read` (`domain.c:534-536`) and `send_event` (`core.c:1172`).
- Checked `dump_state_node_perms` (`core.c:3003-3035`): `n_perms` comes from `node->hdr.num_perms` (`uint16_t`, capped at `ACC_NPERM = 5` for unprivileged guests in `do_set_perms` at `core.c:1833`). Line 3027 truncates `unsigned int perms[p].id` into `uint16_t sp.domid`; checked `domain_alloc_permrefs` (`domain.c:1791`) -> `xenmanage_get_domain_info` (`tools/libs/manage/core.c:159`), which rejects `domid >= DOMID_FIRST_RESERVED (0x7ff0)` and sets `XS_PERM_IGNORE`, so truncated values remain ignored.
- Checked `dump_state_node` (`core.c:3048-3093`): `pathlen = strlen(node->name) + 1` bounded by `canonicalize` (`core.c:1276`, `ACC_PATHLEN = 2048` + prefix) and `XENSTORE_PAYLOAD_MAX` (4096) << `uint16_t sn.path_len`; `sn.perm_n` and `sn.data_len` are `uint16_t` -> `uint16_t`; `head.length` <= ~270 KiB << `uint32_t`; `node->hdr.datalen` guarded non-zero at line 3084 before `fwrite`; `ROUNDUP(head.length, 8)` verified in `tools/include/xen-tools/common-macros.h:71` as 8-byte alignment matching `dump_state_align`.
- Checked `add_buffered_data` (`core.c:3147-3183`), `read_state_buffered_data` (`core.c:3185-3260`), and `read_state_node` (`core.c:3262-3331`): `read_state_buffered_data` loop 1 (`3193-3237`) clamps `bdata->used` with `min_t(unsigned int, len - sizeof(bdata->hdr), bdata->hdr.msg.len)` and guarantees forward progress (`>= 16` or exact remaining bytes); loop 2 (`3239-3259`) and `read_state_node` consume the root-only dom0 `state_dump` without checking record-internal lengths against `head.length`, but unprivileged guests cannot cause `dump_state_buffered_data` or `dump_state_node` to emit inconsistent lengths.
- Leads produced: `X44-0250-01`.

## b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`

- Checked all 11 functions (`core.c:2930-3341`). This chunk is userspace C `xenstored` (not the Xen hypervisor, where `array_index_nospec()` / `evaluate_nospec()` apply), and no function indexes an array with a guest-controlled index (only sequential loops `0..n_perms-1` in `dump_state_node_perms:3008` and `read_state_node:3287`).
- Leads produced: none.

## c. Guest memory read twice (double fetch) or used after check without private copy; `copy_*_guest`

- Checked all data sources reaching lines 2930-3341. Userspace `xenstored` does not use hypervisor `copy_from_guest`/`copy_to_guest` helpers; all structures read inside `core.c:2930-3341` live in dom0 private heap (`struct buffered_data`, DB `struct node`, and `state.buf` read from `state_dump`).
- Traced the upstream shared-ring ingress path feeding `c->in` into `dump_state_buffered_data:2956`: `conn_can_read` -> `domain_can_read` (`domain.c:540`) reads `intf->req_prod` from the guest-shared xenbus ring page, and then `handle_input` (`core.c:2183`) -> `readchn` (`domain.c:498`) re-reads `intf->req_prod` from the same shared page. Modifying `intf->req_prod` back to `intf->req_cons` between those two reads causes `readchn` to return `0` after `handle_input:2172` has allocated `conn->in` (`inhdr = true, used = 0`), directly reaching the zero-length `fwrite` failure in `dump_state_buffered_data:2956` -> `dump_input_buffered_data:2920`.
- Leads produced: `X44-0250-01`.

## d. Locking, races, RCU, teardown, and use-after-free

- `xenstored` is single-threaded (`core.c:2828` `poll()` event loop); there are no locks or RCU critical sections.
- Checked talloc lifetimes across all 11 functions:
  - `dump_state_special_node:3108-3113`: `read_node_const` allocates a fresh wrapper under `ctx` whose `perms` points into the DB record; `talloc_free(node)` frees only the wrapper.
  - `add_buffered_data:3155-3169` and `read_state_buffered_data:3194-3258`: `bdata` is allocated under `conn`, `bdata->buffer` under `bdata`, and `delayed_request` under `bdata`; all freed cleanly by `destroy_conn` / `free_buffered_data`.
  - `read_state_node:3271-3330`: `write_node_raw` (`core.c:835`) allocates DB value `data` under `node`, and `db_write` -> `hashtable_add`/`hashtable_replace` (`hashtable.c:189,219`) calls `talloc_steal(e, v)` before `read_state_node:3330` calls `talloc_free(node)`, preventing use-after-free.
  - Checked stubdomain `target` teardown (`domain.c:720-728`): `talloc_reference(S->conn, T->conn)` keeps `T->conn` in `&connections` until `S` closes, so `T` is still dumped in `dump_state_connections` before `dump_state_nodes`.
- Leads produced: none.

## e. Reference counts and resource accounting (leaks and underflows on every error path)

- Checked `add_buffered_data:3175-3182` against `free_buffered_data` (`core.c:214-240`):
  - `domain_outstanding_inc(conn)` runs iff `bdata->hdr.msg.type != XS_WATCH_EVENT`, matching `free_buffered_data:217,239` (including partial responses restored with `type = XS_INVALID` at `core.c:3248`, which increment on restore and decrement on drain).
  - `domain_memory_add_nochk(conn, conn->id, len + sizeof(bdata->hdr))` matches `free_buffered_data:214-215` (`-out->hdr.msg.len - sizeof(out->hdr)`).
- Checked `read_state_buffered_data:3194-3236`: `bdata->pend.ref.domid` is left `0` (from `talloc_zero`) rather than `conn->id`; verified `free_buffered_data:224` only reads `pend.ref.domid` when `pend.ref.event_cnt > 0`, whereas C `xenstored` only delays `XS_TRANSACTION_START` (`consider_message:2144`), which never fires watches, and incomplete `conn->in` gets `in->pend.ref.domid = conn->id` in `handle_input:2178` before execution.
- Checked `read_state_node:3275,3323-3328`: setting `node->acc.memory = 0` on `"/"` (`NODE_MODIFY`) skips subtracting the initial `manual_node("/", NULL)` memory (~24 bytes) from `priv_domid` in `db_write:618` (dom0-only minor drift; `priv_domid` is not quota-enforced).
- Leads produced: none.

## f. Error paths leaving state half-updated

- Checked all 7 `dump_state_*` functions (`core.c:2932-3135`): every error returns a static error string (directly or via `dump_state_node_err` -> `WALK_TREE_ERROR_STOP`), causing `lu_dump_state` (`lu.c:348-351`) to close `state_dump` and `do_lu_start` (`lu.c:445-449`) to reply with the error and free `lu_status` without modifying live store state.
- Checked `read_state_global`, `add_buffered_data`, `read_state_buffered_data`, `read_state_node`: errors call `barf()` and terminate the new process during `-U` startup.
- Noted dom0-only defect in `read_state_node:3323-3328`: `write_node_raw(NULL, name, node, ..., true)` calls `db_write` -> `domain_memory_add` -> `domain_acc_add(..., no_dom_alloc = true)` BEFORE `domain_nbentry_inc(&conn, get_node_owner(node))` (which uses `no_dom_alloc = false` -> `find_or_alloc_existing_domain`). If dom0 owns or creates a node attributed to an existing non-introduced domain (`!domain->introduced`), line 3323 logs `corrupt()` and calls `barf("write node error restoring node")`. Unprivileged guests cannot assign node ownership (`do_set_perms:1856`) and `destroy_domain:670` reassigns released/dead domains' nodes to `priv_domid`.
- Noted minor non-security defects: `read_state_node:3307-3325` runs redundant `get_parent`/`read_node`/`add_child("/")`/`write_node_raw` for `name == "/"` before overwriting `"/"` at line 3323; `add_buffered_data:3160-3165` does not set `bdata->watch_event = true` on restored `XS_WATCH_EVENT` buffers (affecting only duplicate watch suppression in `send_event:1162`); `read_state_buffered_data:3234` restores multiple delayed requests via `delay_request` -> `list_add` (LIFO reversal).
- Leads produced: none.

## g. Hypercall continuations, preemption, and unbounded work

- Userspace daemon; no hypercall continuations.
- Checked all loops in lines 2930-3341: `dump_state_buffered_data` iterates `c->delayed` (<= 1 for unpriv) and `c->out_list` (bounded by `ACC_OUTST` / `ACC_MEM`); `dump_state_node_perms` iterates `0..n_perms-1` (`<= 5` for unpriv); `dump_state_nodes` calls iterative `walk_node_tree` (`core.c:1942`, bounded by `ACC_NODES` / `ACC_MEM`, no recursion); `read_state_buffered_data` advances `data` strictly on every iteration (`>= 16` or remaining bytes in loop 1; `data_resp_len > 0` or `sizeof(hdr) + len >= 16` in loop 2); `read_state_node` iterates `0..node->hdr.num_perms-1`.
- Leads produced: none.

## h. `ASSERT()` / `assert()`, `BUG()`, `domain_crash()`, or `barf()` paths a guest can reach

- `core.c:2951` (`assert(!req->in->inhdr)` in `dump_state_buffered_data`): checked all callers registering `process_delayed_message` (`consider_message:2148`, `read_state_buffered_data:3234`); both require a complete message with `inhdr == false`.
- `core.c:3232` (`assert(conn->in == NULL)` in `read_state_buffered_data`): proved that whenever `bdata->inhdr || bdata->used != bdata->hdr.msg.len` holds, `len` equals all remaining bytes in `sc->data_in_len`, terminating the loop on that iteration; `conn->in` can only be set once.
- Checked every `barf()` in `add_buffered_data:3157`, `read_state_buffered_data:3196,3216,3236,3244`, and `read_state_node:3273,3286,3310,3313,3316,3319,3325,3328`: all are OOM, corrupted dom0 `state_dump`, or the dom0-only non-introduced-domain owner ordering bug at line 3323. `delay_request` at line 3234 passes `no_quota_check = true`, preventing guest-induced `ENOSPC`.
- Leads produced: none.

## i. Data copied to a guest or serialized without full initialization (padding, partial structures)

- Checked `struct xs_state_connection`, `struct xs_state_record_header`, `struct xs_state_node`, and `struct xs_state_node_perm` in `tools/xenstored/xenstore_state.h`: none have internal padding bytes, and all fields are initialized before `fwrite` (in `dump_state_buffered_data`, `dump_state_node_perms`, `dump_state_node`); output goes only to root-only `0600` `state_dump`, never to a guest.
- Noted uninitialized field in `read_state_node:3271-3275`: `node = talloc(ctx, struct node)` initializes `node->acc.memory = 0` but leaves `node->acc.domid` uninitialized; `db_write:608-611` copies `*acc` and passes `old_acc.domid` into `get_acc_domid` (latent C UB; value is unused because `old_acc.memory == 0`). Also `node->children = NULL` with `childlen = 0` reaches `memcpy(p, NULL, 0)` in `write_node_raw:852` (outside chunk). Neither exposes data to any guest.
- Leads produced: none.

## j. 32-bit compat translation; PV vs HVM vs PVH differences; other vCPUs

- Userspace 64-bit `xenstored` uses the same xenbus ring ABI (`struct xenstore_domain_interface` + `domain_funcs`) for PVH AppVMs, HVM qubes, PV stub domains, and driver domains (`sys-net`, `sys-usb`), so there are no compat or PV/HVM/PVH translation paths in this chunk.
- Every domain type using `domain_funcs` (PVH, HVM, PV stubdom, driver domain) shares the `domain_can_read`/`readchn` xenbus ring path that feeds `X44-0250-01`.
- Leads produced: `X44-0250-01`.

## k. XSM / privilege checks (stub domain or driver domain reaching privileged operations)

- `xenstored` enforces privilege via `domain_is_unprivileged(conn)` (`conn->id != priv_domid`, `core.h:385-393`), not hypervisor XSM.
- Live-update (`XS_CONTROL` `live-update`) is restricted to privileged connections in `do_control` (`control.c:343`). Stub domains (`conn->target != NULL`) and driver domains have `conn->id != priv_domid`, so they cannot start live-update or bypass `delay_request` / `do_set_perms` checks.
- Checked `read_state_connection` (`domain.c:2213-2228`) + `read_state_buffered_data` when a guest revokes its xenstore grant before live-update: `ignore_connection(conn, XENSTORE_ERROR_COMM)` sets `conn->is_ignored = true`; `conn_can_read`/`conn_can_write` block dereferencing `NULL` `domain->interface`, and a delayed `XS_TRANSACTION_START` processed via `call_delayed` does not dereference `domain->interface`.
- Leads produced: none.

## l. The chunk's own XSA history

- Checked all 16 XSAs touching `tools/xenstored/core.c` in `xsa-history.tsv` (XSA-72, 115, 206, 322, 324, 325, 326, 414, 415, 416, 417, 418, 419, 421, 425, 481) plus XSA-514 (`watch.c` live-update record sizing):
  - XSA-72 / XSA-324 (message size caps): verified `dump_state_buffered_data`, `add_buffered_data`, and `read_state_buffered_data` handle `<= XENSTORE_PAYLOAD_MAX` and partial responses `<= 4111` cleanly.
  - XSA-322 (revoked domain permissions / `XS_PERM_IGNORE`): verified `dump_state_node_perms` and `read_state_node` preserve `XS_PERM_IGNORE` across live-update.
  - XSA-325 (ignored clients preserved until destruction): verified `ignore_connection` frees `conn->in` and `out_list` before live-update, and grant-revoked restored connections stay safely ignored after `read_state_buffered_data`.
  - XSA-326 (memory & outstanding accounting): verified `add_buffered_data` matches `free_buffered_data`; noted the dom0-only `write_node_raw` / `domain_nbentry_inc` ordering bug in `read_state_node:3323,3327`.
  - XSA-115, 206, 414-419, 421, 425, 481 (treewalk, quotas, transactions, talloc ctx, canonicalize): verified `dump_state_nodes` uses iterative `walk_node_tree`, all `dump_state_*` and `read_state_*` allocations use bounded sizes and proper talloc parents, and `r44`'s `dump_state_node:3070` uses `ROUNDUP(head.length, 8)` consistently with `dump_state_align`.
- Leads produced: none.
