# Bug-Class Checklist — Chunk X44-0256

Chunk: `X44-0256` (`r44`, class `G`, 1202 lines, 37 functions)
Files: `tools/xenstored/transaction.c:1-625`, `tools/xenstored/utils.c:1-81`, `tools/xenstored/utils.h:1-74`, `tools/xenstored/watch.c:1-422`.

## a. Sizes, counts and indices from a guest: overflow, truncation, signedness, off-by-one, missing upper bound

- Checked `transaction.c`:
  - `access_node` (`transaction.c:251`): `trans->nodes + 1` checked against `ACC_TRANSNODES` (1024 for guests) via `domain_max_chk()`; `unsigned int` cannot overflow for guests.
  - `access_node` (`transaction.c:262-271`): `node->hdr.num_perms` guarded by `node->hdr.generation != NO_GENERATION && node->hdr.num_perms`, allocated with overflow-checked `talloc_array()`.
  - `access_node` (`transaction.c:255-298`): `struct accessed_node` and `i->trans_name` (~2 KiB max) are not charged to `ACC_MEM` when `node->hdr.generation == NO_GENERATION` skips `write_node_raw()`, allowing 10 transactions x 1024 negative reads (~22-24 MiB) with `ACC_MEM == 0`.
  - `do_transaction_start` (`transaction.c:481, 497-500, 512`): `ACC_TRANS` (10) caps active transactions; `uint32_t next_transaction_id` wraps safely past `0`; `id_str[20]` holds max `uint32_t` (11 bytes).
- Checked `utils.c` and `utils.h`:
  - `dump_state_align` (`utils.c:71-79`): `ftell(fp) < 0` checked; `len &= 7` bounds `8 - len` to `1..7` inside `nul[8]`.
  - `strends` (`utils.h:21-24`): checks `strlen(a) < strlen(b)` before unsigned subtraction.
  - `ERR_PTR` / `PTR_ERR` / `IS_ERR` (`utils.h:48-61`): `(unsigned long)ptr > (unsigned long)-1000L` matches standard negative errno range and excludes `NULL`.
- Checked `watch.c`:
  - `is_child` (`watch.c:48-71`): `strncmp(child, parent, len)` ensures `strlen(child) >= len` before `child[len]` access; `depth < 0` handled at line 59 before `unsigned int sub_levels <= depth` at line 62; however, lines 50-56 equate `len == 1` with `"/"`, missing 1-char `"@"` accepted by `canonicalize(..., allow_special=true)`.
  - `get_watch_path` (`watch.c:73-76`): all match arms in `fire_watches` (`watch.c:154-175`), `do_watch` (`watch.c:273`), and `dump_state_watches` (`watch.c:332`) guarantee `strlen(name) >= strlen(watch->node) >= watch->prefix_len`.
  - `add_watch` (`watch.c:213`), `do_unwatch` (`watch.c:295-297`), `conn_delete_all_watches` (`watch.c:313-314`): `path` and `token` are bounded by `XENSTORE_PAYLOAD_MAX` (4096), so `strlen(path) + strlen(token)` and its negation convert cleanly to `int`.
  - `do_watch` (`watch.c:240-246`): `depth = atoi(vec[2])` only checks `depth < 0`; accepts non-numeric strings as `0`, invokes UB on signed `int` overflow, and lacks an upper bound against `UINT16_MAX` (`0xffff` sentinel in `xenstore-migration.md:344`).
  - `dump_state_watches` (`watch.c:336-363`) and `read_state_watch_ext` (`watch.c:406-412`): `fwrite(&swe, sizeof(sw), 1, fp)` writes 8 bytes instead of `sizeof(swe)` (12 bytes) while `head.length` uses `sizeof(swe)` (12 bytes); `struct xs_state_watch_ext` omits `uint16_t pad` (`sizeof(swe) == 12` vs `offsetof(swe, data) == 10`); `swe.depth = watch->depth` truncates `int` to `uint16_t`; `read_state_watch_ext` fails to map `0xffff` back to `-1`.
- Leads produced: `X44-0256-01`, `X44-0256-04`, `X44-0256-05`, `X44-0256-06`.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`

- Checked all 4 files (`transaction.c`, `utils.c`, `utils.h`, `watch.c`):
  - Userspace dom0 daemon (`tools/xenstored/`); no Xen hypervisor `array_index_nospec()` or `evaluate_nospec()` helpers are used anywhere in `tools/xenstored/`.
  - Indexed accesses checked: `is_child` (`watch.c:56, 59, 63, 65`) indexes `child[len]` after `strncmp` / NUL termination; `do_watch` (`watch.c:239-248`) and `do_unwatch` (`watch.c:286-293`) index constant `vec[0..2]` after `get_strings` count check; `dump_state_align` (`utils.c:78`) uses fixed `nul[8]`.
- Leads produced: none.

## c. Guest memory read twice (double fetch), unchecked guest handles

- Checked all 4 files (`transaction.c`, `utils.c`, `utils.h`, `watch.c`):
  - Not hypervisor code; no `copy_from_guest` / `copy_to_guest` / `guest_handle_okay`.
  - Guest xenbus ring payloads are copied once into private talloc buffers (`in->buffer` in `core.c:handle_input` via `domain.c:readchn`) before `do_transaction_start`, `do_transaction_end`, `do_watch`, or `do_unwatch` execute.
  - Checked `in->buffer` string parsing in `do_transaction_end` (`onearg(in)` at `transaction.c:521`), `do_watch` (`get_strings` at `watch.c:239`), and `do_unwatch` (`get_strings` at `watch.c:286`).
- Leads produced: none.

## d. Locking, RCU, races with vCPU or domain teardown, use-after-free

- Checked `transaction.c` and `watch.c`:
  - `xenstored` is single-threaded with a poll event loop (`core.c:2820-2893`), so no concurrent thread/mutex locking races exist within `xenstored`.
  - Checked teardown ordering and talloc lifetimes:
    - `destroy_transaction` (`transaction.c:434-455`) runs as a talloc destructor on `trans` (child of `conn` via `talloc_steal` at `transaction.c:507`). `talloc` `_TLIST_ADD` inserts children LIFO, so all transactions are freed before `conn->domain` during `talloc_free(conn)`.
    - `conn_delete_all_transactions` (`transaction.c:574-583`) and `conn_delete_all_watches` (`watch.c:307-318`) unlink entries before `talloc_free` and clear `conn->transaction = NULL`.
    - `do_unwatch` (`watch.c:292-303`) returns immediately after `list_del` and `talloc_free`.
    - `fire_watches` (`watch.c:147-181`) iterates `connections` and `i->watches`; neither `watch_permitted` nor `send_event` mutates those lists.
  - Checked domain-teardown race with in-flight transactions:
    - In `finalize_transaction` (`transaction.c:402-425`), when another domain referenced in `own->perms[1..]` or `i->perms` is destroyed (and optionally its domid reused) while a transaction is open, `domain_tree_remove_sub()` (`domain.c:598-615`) strips the dead domain from main-DB nodes without incrementing `hdr->generation` and does not visit transaction DB entries. `finalize_transaction()` then bumps `own->generation = ++generation` and calls `db_write()` directly without running `domain_adjust_node_perms()`, resurrecting stale permissions against `chk_domain_generation()`, and passes unsanitized `i->perms` to `fire_watches()`. Under `-K` (`keep_orphans`), a dead owner in `own->perms[0]` causes `db_write()` -> `domain_memory_add()` to fail with `corrupt()` and leak `own`.
- Leads produced: `X44-0256-03`.

## e. Reference counts: leaks and underflows on every error path

- Checked talloc reference counting and watch/transaction quota counters:
  - `finalize_transaction` (`transaction.c:402-410`): `talloc_increase_ref_count(hdr)` increments `tc->null_refs` from 0 to 1; `db_delete(conn, i->trans_name, NULL)` frees the old hashtable entry whose `talloc_free_children` calls `talloc_free(hdr)`, decrementing `tc->null_refs` back to 0 and re-parenting `hdr` to `nodes`; `db_write` steals `own` onto the new hashtable entry (or frees `own` on hashtable error at `core.c:640`). However, if `db_write` fails early at `core.c:628` (`domain_memory_add` returning error for a missing owner domain under `-K`), `own` is not freed by `db_write` and remains leaked under `nodes`.
  - `do_transaction_start` (`transaction.c:506-510`) and `destroy_transaction` (`transaction.c:440, 449-450`): `wrl_ntransactions` and `domain_transaction_inc`/`dec` are paired with no intervening failure path.
  - `add_watch` (`watch.c:213-228`), `do_unwatch` (`watch.c:295-299`), and `conn_delete_all_watches` (`watch.c:313-316`): `domain_watch_inc`/`dec` and `domain_memory_add`/`nochk` are balanced on all success and error paths.
  - `fire_watches` (`watch.c:144, 178`): `req = domain_is_unprivileged(conn) ? conn->in : NULL` pairs with `send_event` (`req->pend.ref.event_cnt++`) and `free_buffered_data` (`event_cnt--`).
- Leads produced: `X44-0256-03` (early `db_write` error leak under `-K`).

## f. Error paths that leave state half-updated

- Checked `transaction.c`:
  - `access_node` (`transaction.c:250-324`): on `nomem`/`err` before linking `i`, frees `i` and sets `trans->fail = true`. When called from `write_node` (`core.c:870`), `access_node` sets `i->ta_node = true` before `write_node_raw`, and `core.c:879` calls `fail_transaction()` if `write_node_raw` fails so `do_transaction_end` (`transaction.c:541`) rejects commit with `ENOMEM` and `destroy_transaction` safely calls `db_delete` (no-op for absent key).
  - `finalize_transaction` (`transaction.c:366-385`): if loop 1 returns `EAGAIN` after deleting earlier unmodified `i` entries, those entries were already unlinked and freed, and `do_transaction_end` cleans up the remaining entries via `ctx` -> `destroy_transaction`.
  - `finalize_transaction` (`transaction.c:387-429`): loop 2 commits modified nodes one by one; if `db_write` fails mid-loop (e.g. OOM or dead owner under `-K`), `*is_corrupt` is set and `do_transaction_end` invokes `corrupt()` -> `check_store()`.
  - `do_transaction_end` (`transaction.c:533-558`): clears `conn->transaction = NULL` and steals `trans` onto `ctx` before quota/commit checks so all return paths clean up `trans`.
  - `check_transactions` (`transaction.c:594-614`): frees `tname` on both normal and `nomem` paths.
- Checked `watch.c`:
  - `add_watch` (`watch.c:205-228`): `nomem` runs before `domain_watch_inc`, `list_add_tail`, or successful `domain_memory_add`, freeing `watch` cleanly.
  - `do_watch` (`watch.c:262-276`): once `add_watch` succeeds, `send_ack` and `send_event` cannot return errors to undo `add_watch`.
  - `dump_state_watches` (`watch.c:353-371`): returns error string on failed `fwrite` or `dump_state_align`, leaving caller `lu_dump_state` to abort live update.
- Leads produced: `X44-0256-03` (partial commit / `corrupt()` on dead owner under `-K`).

## g. Hypercall continuations, preemption, unbounded work

- Checked `transaction.c`, `utils.c`, `utils.h`, `watch.c`:
  - Not hypervisor code; no hypercall continuations.
  - Checked loop bounds in `xenstored` event loop:
    - `find_accessed_node` (`transaction.c:182`), `finalize_transaction` (`transaction.c:366, 387`), `destroy_transaction` (`transaction.c:442`): bounded by `ACC_TRANSNODES` (1024 for guests).
    - `transaction_lookup` (`transaction.c:464`), `do_transaction_start` (`transaction.c:497-500`), `conn_delete_all_transactions` (`transaction.c:578`): bounded by `ACC_TRANS` (10 for guests).
    - `do_watch` (`watch.c:253`), `do_unwatch` (`watch.c:292`), `conn_delete_all_watches` (`watch.c:311`), `fire_watches` (`watch.c:147, 151`): per-connection watches bounded by `ACC_WATCH` (128 for guests); `is_child` (`watch.c:62`) bounded by `strlen(child)` (`<= ACC_PATHLEN`). (Note: `send_event`'s O(N^2) duplicate-scan stall lives in `core.c:1161`, outside this chunk.)
- Leads produced: none.

## h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`, `barf()` paths a guest can reach

- Checked all 4 files for `assert()`, `barf()`, `barf_perror()`, `exit()`:
  - No `assert()` calls exist in `transaction.c`, `utils.c`, `utils.h`, or `watch.c`.
  - `utils.c:barf` (`utils.c:26-44`) and `utils.c:barf_perror` (`utils.c:46-64`) terminate `xenstored` via `exit(1)`.
  - `watch.c:process_state_watch` (`watch.c:386, 391, 394`) calls `barf()` on connection lookup, canonicalization, or watch-add failure during live-update restore; combined with `dump_state_watches` (`watch.c:357`, `sizeof(sw)` typo / missing `pad`), any guest registering a watch with depth causes `xenstored` to terminate via `barf()` (either in `process_state_watch` or `lu_read_data`) on the next live update.
- Leads produced: `X44-0256-01`.

## i. Data copied to a guest (or serialized) that was not fully initialised

- Checked all reply, event, and state serialization paths:
  - `do_transaction_start` (`transaction.c:512-513`): sends `id_str` up to `strlen(id_str) + 1`, fully initialized by `snprintf`.
  - `do_transaction_end` (`transaction.c:559`), `do_watch` (`watch.c:267`), `do_unwatch` (`watch.c:300`): send `"OK\0"` via `send_ack`.
  - `fire_watches` (`watch.c:178`), `do_watch` (`watch.c:273`): send NUL-terminated path and token strings via `send_event`.
  - `dump_state_align` (`utils.c:69`): uses zero-initialized `static char nul[8] = {}`.
  - `dump_state_watches` (`watch.c:325-327`): `struct xs_state_watch_ext swe;` is uninitialized on the stack; its 2-byte tail padding (bytes 10..11) is never zeroed (and is written to the live-update state file once XSA-514 changes `sizeof(sw)` to `sizeof(swe)` at line 357).
- Leads produced: `X44-0256-01`.

## j. 32-bit compat translation; PV / HVM / PVH differences; state of other vCPUs

- Checked all 4 files:
  - `xenstored` is a 64-bit dom0 userspace daemon communicating over the architecture-neutral XenStore wire protocol (`struct xsd_sockmsg` with `uint32_t` fields and NUL-terminated ASCII strings); there is no 32-bit hypercall compat translation or PV/HVM/PVH/vCPU divergence in `transaction.c`, `utils.c`, `utils.h`, or `watch.c`.
  - Checked `struct xs_state_watch_ext` ABI layout on 64-bit x86_64: `sizeof(struct xs_state_watch_ext) == 12` while `offsetof(struct xs_state_watch_ext, data) == 10`.
- Leads produced: `X44-0256-01`.

## k. XSM / privilege checks reachable by a stub domain, driver domain, or unprivileged qube

- Checked privilege and permission gates across `transaction.c` and `watch.c`:
  - `do_transaction_start`, `do_transaction_end`, `do_watch`, `do_unwatch`: intentionally callable by all domains; privilege checks rely on `domain_is_unprivileged(conn)` (`core.h:390`) and `perm_for_conn()` (`core.c:895`, which also grants a stub domain access to its `conn->target`).
  - `watch_permitted` (`watch.c:84-121`): checks old `perms`, node perms, and parent perms via `perm_for_conn()`.
  - `fire_watches` (`watch.c:148, 164-169`) and `do_watch` (`watch.c:240-250`): no privilege check restricts unprivileged guests from registering `XS_WATCH("@releaseDomain", token, "1")` (with default-on `XENSTORE_SERVER_FEATURE_WATCHDEPTH`) or `XS_WATCH("@releaseDomain/<domid>", token)`. Because `core.c:2331-2348` grants `DOMID_ANY: XS_PERM_READ` on `@releaseDomain`, `watch_permitted()` returns true for every unprivileged qube and `MATCH_DEPTH` delivers `"@releaseDomain/<domid>"` on every unrelated domain's shutdown and destruction.
- Leads produced: `X44-0256-02`.

## l. The chunk's own XSA history: recurring bug classes and completeness of fixes

- Checked every XSA recorded in `xsa-history.tsv` for `transaction.c` and `watch.c`:
  - **XSA-115** (`705c7d89565f`, `d3f8c086d23d` — watch permission leak & quota deletion): `watch_permitted()` (`watch.c:84-121`) still checks permissions properly on normal nodes, **but** R4.4's combination of `DOMID_ANY: XS_PERM_READ` on `@releaseDomain` (`core.c:2333`), default `WATCHDEPTH` (`domain.c:47`), and `MATCH_DEPTH` (`watch.c:164-169`) reintroduces cross-domain `<domid>` lifecycle disclosure (narrower than full XSA-115; see `X44-0256-02`).
  - **XSA-206** (`083996c46b2d` — write rate limit): `wrl_apply_debit_direct` (`transaction.c:237`), `wrl_apply_debit_trans_commit` (`transaction.c:551`), and `wrl_ntransactions` (`transaction.c:440, 510`) remain intact and balanced.
  - **XSA-322** (`496306324d8d` — revoke access rights for removed domains via `generation`): **incomplete** in `finalize_transaction` (`transaction.c:406, 425`), which bumps `own->generation = ++generation` without running `domain_adjust_node_perms()` against the pre-commit generation and passes unsanitized `i->perms` to `fire_watches()` (see `X44-0256-03`).
  - **XSA-324** (`5a3f7a05a368` — drop watch events > `XENSTORE_PAYLOAD_MAX`): check moved into `core.c:send_event` (`len > XENSTORE_PAYLOAD_MAX`); no regression in `watch.c`.
  - **XSA-326** (`1da16d5990b5` — quota enforcement / watch event accounting): `ACC_TRANS`, `ACC_TRANSNODES`, `ACC_WATCH`, and `req->pend.ref.event_cnt` are present in `transaction.c` and `watch.c`, **but** `access_node` (`transaction.c:255-298`) still leaves negative-read `accessed_node` + `trans_name` allocations unaccounted in `ACC_MEM` (see `X44-0256-04`).
  - **XSA-415** (`5d71766bd1a4` — fail transaction on `create_node` error): `fail_transaction` (`transaction.c:569-572`) and `if (trans->fail) return ENOMEM;` (`transaction.c:541`) remain intact.
  - **XSA-416** (`2a587de219cc` — avoid `conn->in` as temporary talloc context): `transaction.c` and `watch.c` use `ctx` or `trans` for temporary allocations; no `conn->in` misuse found.
  - **XSA-421** (`2dd823ca7237` — harden `finalize_transaction` against errors): loop 1/loop 2 separation and `is_corrupt` handling are present; dead-owner `-K` failure path noted under `X44-0256-03`.
  - **XSA-484** (`e88031d1fe5f` — idempotent `conn_delete_all_transactions`): present in `r44` (`transaction.c:434-455, 574-583`); clean.
  - **XSA-514** (`6b30eca0e388` — `fwrite(&swe, sizeof(sw), ...)` in `dump_state_watches`): **unpatched in `r44` (`4.22.0-1`)**, and even the upstream XSA-514 fix (`sizeof(sw)` -> `sizeof(swe)`) is **incomplete** because `struct xs_state_watch_ext` omits `uint16_t pad` (`sizeof(swe) == 12 != offsetof(swe, data) == 10`), leaves 2 stack bytes uninitialized, truncates `watch->depth` to `uint16_t`, and `read_state_watch_ext` fails to decode `0xffff` as `-1` (see `X44-0256-01`, `X44-0256-05`).
- Leads produced: `X44-0256-01`, `X44-0256-02`, `X44-0256-03`, `X44-0256-04`, `X44-0256-05`.
