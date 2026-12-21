# Bug-Class Checklist — Chunk X44-0258

Chunk: `X44-0258` (`r44` = Xen `4.22.0` + `qubes-vmm-xen` `main` `9b0525df4bcc`, 36 functions across `tools/xenstored/{control.c,lu.c,lu_daemon.c}`).
Applied items `a` to `l` of `XEN-FINDER.template.md` METHOD step 4 to all 8 functions moved to `G` class (`lu_get_connection`, `lu_is_pending`, `lu_read_data`, `lu_read_state`, `lu_check_lu_allowed`, `lu_reject_reason`, `lu_dump_state`, `do_lu_start`) as well as the remaining 28 `D0` functions for dom0-only memory-safety checks (`code-note`).

- **a. Sizes, counts, and indices (overflow, truncation, signedness, off-by-one, missing upper bound)**
  - Checked `control.c`: `1u << idx` (`control.c:72`, `idx < 5`); `quota_show_current`/`quota_set` bounded by `ACC_N` (`9`) and `Q_IDX_HARD`/`Q_IDX_SOFT` (`0`/`1`); `do_control` (`control.c:346-364`) verifies `get_string(in, 0) != 0` so `num >= 1`, caps `num` to `max_pars` (`7` for `live-update`), checks `talloc_array` NULL and `get_strings(in, vec, num) >= num`, and passes `vec + 1, num - 1` (`>= 0`). Minor non-memory-safety items: `quota_show_current:116` prints `unsigned int` with `%8d`, and `quota_set:138` uses `atoi()`.
  - Checked `lu.c`:
    - `lu_read_data` (`lu.c:132`): `state->offset + size > state->size` is 64-bit `size_t` + `unsigned int` on x86_64 LP64 (no wrap for real file sizes; note 32-bit `size_t` could wrap). At `lu.c:142`, `fread(state->buf, size, 1, state->fp) != 1` triggers `barf()` when `size == 0`.
    - `lu_read_state` (`lu.c:168-206`): **LEAD X44-0258-01** — does not check `(head.length & 7) == 0`, does not check minimum fixed struct sizes for each `head.type`, does not forward `head.length` to `read_state_*()`, and skips `XS_STATE_TYPE_TA` and unknown types by arbitrary `head.length`.
    - `lu_check_lu_allowed` (`lu.c:257`): `now - conn->ta_start_time >= lu_status->timeout` promotes `unsigned int` to signed 64-bit `time_t` (`long`) on LP64, safe against negative clock jumps. `ta_total`/`ta_long` bounded by connection count.
    - `lu_reject_reason` (`lu.c:279-284`): `unsigned long tdiff` formatted with `%ld` (minor signedness format mismatch only on backward clock step; `send_reply` caps total length at `XENSTORE_PAYLOAD_MAX`).
    - `lu_activate_binary` (`lu.c:360-396`): verified exact `argv` bounds mathematically — `cmdline` branch allocates `4 + count(isspace)` and writes at most index `N + 2 <= count(isspace) + 3`; `orig_argv` branch allocates `orig_argc + 2` and writes at most index `orig_argc + 1`. Minor signed-`char` pass to `isspace()` at `lu.c:363` (dom0-only).
    - `do_control_lu` (`lu.c:488-515`): `num < 1` check guards `num - 1` against underflow.

- **b. Guest-controlled array indices without `array_index_nospec()`**
  - Userspace dom0 daemon (`xenstored`); no guest-controlled array indices exist in `control.c`, `lu.c`, or `lu_daemon.c`.

- **c. Double fetch / unchecked guest handles**
  - Not applicable; `xenstored` copies guest messages from xenbus rings into private `struct buffered_data` buffers in `core.c:handle_input()` before any function in this chunk runs.

- **d. Locking, races, teardown, use-after-free**
  - Single-threaded `poll()` event loop (no threads/locks).
  - Checked `lu_activate_binary` (`lu.c:399-401`): **LEAD X44-0258-02 (`code-note`)** — calls `domain_deinit()` (`domain.c:1740-1746`), which frees `xm_handle` via `xenmanage_close()` (`tools/libs/manage/core.c:87`) without NULLing `xm_handle` and unbinds `virq_port`, before calling `lu_exec()`. If `execvp()` fails, `xenstored` continues running with a freed `xm_handle` pointer, causing heap use-after-free on subsequent `xenmanage_*` calls (including guest-reachable `XS_SET_PERMS` -> `domain_alloc_permrefs` at `domain.c:1791`) and double-free on a subsequent live-update attempt.
  - Checked `lu_status` teardown: `lu_status` is a talloc child of `conn` with destructor `lu_destroy` setting `lu_status = NULL`. Closing `conn` frees both `lu_status` and `in` (which undelays `req`), and `do_lu_start` (`lu.c:415`) handles asynchronous `lu_abort` (`lu_status == NULL`) cleanly.
  - Checked `do_control_logfile` (`control.c:213`): `main()` (`core.c:2810`) ensures startup `tracefile` is talloc-allocated before entering the main loop, so `talloc_free(tracefile)` is safe.

- **e. Reference counts and resource leaks on error paths**
  - Checked `lu_get_dump_state` (`lu.c:110`): **LEAD X44-0258-03 (`code-note`)** — `state->fp = fdopen(fd, "r")` is never checked for `NULL`, causing an immediate NULL-pointer dereference in `lu_read_data()` -> `fread(..., state->fp)` on OOM.
  - Checked `lu_dump_open` (`lu.c:301-305`): minor dom0 OOM fd leak if `fdopen(fd, "w")` returns `NULL` (`close(fd)` not called).
  - Checked `do_control_memreport` (`control.c:242-246`): properly closes `dup(tracefd)` when `fdopen()` returns `NULL`.
  - Checked `lu_dump_close` (`lu.c:115`): ignores `fclose(fp)` return value (write flush error on `ENOSPC`/`EIO` is not detected in `lu_dump_state`).

- **f. Error paths leaving state half-updated**
  - `lu_activate_binary` (`lu.c:399-401`): leaves `xm_handle` freed/dangling and `VIRQ_DOM_EXC` unbound on `lu_exec()` failure (**LEAD X44-0258-02**), and leaves `/var/run/xenstored/state_dump` on disk.
  - `lu_binary` (`lu_daemon.c:38-45`): calls `lu_begin(conn)` before `talloc_strdup(lu_status, filename)`; on OOM leaves global `lu_status` active with `lu_status->filename == NULL` until `conn` closes or `-a` is sent (dom0-only; normal `xenstore-control` exits immediately on error, closing `conn`).
  - `do_control_logfile` (`control.c:212-215`): closes log and frees `tracefile` before `absolute_filename()` succeeds; on OOM leaves `tracefile == NULL` and returns ACK (safe, no memory corruption).
  - `lu_start` (`lu.c:470-477`): updates `lu_status` fields before `delay_request()` succeeds (if `delay_request` fails with `ENOMEM`, `do_lu_start` is not queued, so stale `lu_status->in` is not dereferenced).

- **g. Continuations, preemption, unbounded work**
  - `do_lu_start` uses `delay_request()` checked once per second (`core.c:502`) until transactions finish or `lu_status->timeout` expires; no spin loop.
  - `lu_reject_reason` (`lu.c:282`) rebuilds `ret` with `talloc_asprintf(ctx, "%s\n...", ...)` per stalled domain (O(N^2) temporary allocations attached to `req`, bounded by domain count and freed when reply flushes).

- **h. `ASSERT()` / `assert()` / `BUG()` / `barf()` reachable by guests**
  - `xenstored` is built without `-DNDEBUG`, so `assert()` is active.
  - `lu_write_response:67` (`assert(lu_status)`), `lu_close_dump_state:120` (`assert(state->filename != NULL)`), `do_lu_start:420` (`assert(lu_status->conn == conn)`): invariants hold on all reachable paths.
  - `do_lu_start:431` (`assert(req->in == lu_status->in)`): only violable if a custom dom0 client pipelines two concurrent `live-update -s` requests on the same connection across a 1-second boundary (not guest-reachable).
  - `lu_read_data:133,138,143` and `lu_read_state:160,167`: `barf()` calls reachable on corrupt `state_dump`; under `r44`'s `watch.c:357` desync, a guest depth watch can trigger `barf()` or bypass it into forged-record parsing (**LEAD X44-0258-01**).

- **i. Uninitialized data copied to a guest**
  - None of the 36 functions send replies to unprivileged guests (`send_reply`/`send_ack` target only the privileged dom0 `XS_CONTROL` connection).
  - `lu_write_response` (`lu.c:69-75`) and `lu_dump_state` (`lu.c:319-346`) fully initialize `struct xsd_sockmsg`, `struct xs_state_preamble`, and `struct xs_state_record_header` (none have padding).

- **j. 32-bit compat / PV vs HVM vs PVH**
  - 64-bit x86_64 dom0 daemon; guest domain type (PVH, HVM, PV64 stubdom, driver domain) takes the exact same xenbus ring path. `lu_minios.c` is `NB`.

- **k. XSM and privilege checks**
  - `wire_funcs[XS_CONTROL]` has `XS_FLAG_PRIV` (`core.c:2014`), enforced at `core.c:2080-2084` (`domain_is_unprivileged(conn)`) and rechecked at `control.c:343`.
  - `domain_is_unprivileged()` checks only `conn->id != priv_domid` (`core.h:385-393`); stub domains (`conn->target`) and driver domains (`domid != 0`) cannot bypass it.
  - Unix socket `/var/run/xenstored/socket` is `chmod 0600` (`posix.c:319`), and `state_dump` is created `0600` (`lu.c:301`).

- **l. Chunk's own XSA history (`XSA-326`, `XSA-416`)**
  - `XSA-326` (`9c484bef8349`): verified all 6 quota control functions in `control.c:103-204` remain gated by `XS_FLAG_PRIV` / `domain_is_unprivileged()` and bounded by `ACC_N`.
  - `XSA-416` (`2a587de219cc`): verified all `control.c` temporary allocations use the per-message `ctx` (freed at `core.c:2103`) rather than `conn->in`; `lu_read_state` allocates and frees its own `ctx` (`lu.c:152,210`); `do_lu_start` uses `req`/`req->in` only for the privileged dom0 live-update request.
