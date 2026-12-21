# Findings — Chunk X44-0258

Chunk: `X44-0258` (`r44` = Xen `4.22.0` + `qubes-vmm-xen` `main` `9b0525df4bcc`, initial class `D0`, 36 functions across `tools/xenstored/{control.c,lu.c,lu_daemon.c}`).

3 leads total: 1 G-class security lead (`X44-0258-01`) and 2 dom0-only memory-safety `code-note` leads (`X44-0258-02`, `X44-0258-03`).

---

## LEAD X44-0258-01 | tools/xenstored/lu.c:168 | lu_read_state() omits record alignment, minimum-size, and unknown-type checks, turning watch.c:357's stream desync into unvalidated parsing of guest bytes as live-update records

- **Class**: Security (`G` — moved from `D0` to `G`).
- **Path**:
  1. Any unprivileged guest (PVH, HVM, stubdom, or driver domain) writes Xenstore nodes (`XS_WRITE`) and registers watches with a `depth >= 0` parameter (`XS_WATCH`, accepted by default because `domain->features` includes `XENSTORE_SERVER_FEATURE_WATCHDEPTH` at `tools/xenstored/domain.c:47,884` and `tools/xenstored/watch.c:240-245`).
  2. When dom0 initiates live update (`xenstore-control live-update`), `control.c:do_control:364` -> `lu.c:do_control_lu:516` -> `lu.c:lu_start:476` -> `core.c:call_delayed:364` -> `lu.c:do_lu_start:433` -> `lu.c:lu_dump_state:333` serializes guest connections, watches (`domain.c:dump_state_connections:2182` -> `watch.c:dump_state_watches:320`), and nodes (`core.c:dump_state_nodes:3118`) into `/var/run/xenstored/state_dump`.
  3. On `-U` restart, `core.c:main:2817` -> `lu.c:lu_read_state:148-218` -> `lu.c:lu_read_data:129-146` reads each `struct xs_state_record_header` and record payload from `state_dump` and dispatches `state.buf` to `read_state_*()`.
- **What goes wrong (code defect)**:
  In `tools/xenstored/lu.c:168-206`:
  ```c
	for (;;) {
		lu_read_data(ctx, &state, sizeof(head));
		head = *(struct xs_state_record_header *)(state.buf);
		if (head.type == XS_STATE_TYPE_END)
			break;
		lu_read_data(ctx, &state, head.length);

		switch (head.type) {
		case XS_STATE_TYPE_GLOBAL:
			read_state_global(ctx, state.buf);
			break;
		case XS_STATE_TYPE_CONN:
			read_state_connection(ctx, state.buf);
			break;
		case XS_STATE_TYPE_WATCH:
			read_state_watch(ctx, state.buf);
			break;
		case XS_STATE_TYPE_WATCH_EXT:
			read_state_watch_ext(ctx, state.buf);
			break;
		case XS_STATE_TYPE_TA:
			xprintf("live-update: ignore transaction record\n");
			break;
		case XS_STATE_TYPE_NODE:
			read_state_node(ctx, state.buf);
			break;
		case XS_STATE_TYPE_DOMAIN:
			read_state_domain(ctx, state.buf, version);
			break;
		case XS_STATE_TYPE_GLB_QUOTA:
			read_state_glb_quota(ctx, state.buf);
			break;
		default:
			xprintf("live-update: unknown state record %08x\n",
				head.type);
			break;
		}
	}
  ```
  - `xenstore_state.h:49` specifies that all state records have a length that is a multiple of 8 bytes, yet `lu_read_state()` never validates `(head.length & 7) == 0`.
  - `lu_read_state()` never validates `head.length` against the minimum fixed struct size for `head.type` (`sizeof(struct xs_state_global) == 8`, `xs_state_connection == 24`, `xs_state_watch == 8`, `xs_state_watch_ext == 12`, `xs_state_node == 16`, `xs_state_domain == 8`, `xs_state_glb_quota == 4`), never passes `head.length` to any `read_state_*()` handler for inner variable-length bounds validation, and never zeroes unused trailing bytes of `state.buf` between records. As a result, any record shorter than its fixed struct or internal length fields causes `read_state_*()` to read stale bytes from previous records or past `state.buf`.
  - `lu_read_state()` handles `XS_STATE_TYPE_TA` (`lu.c:189-191`) and any unknown `head.type` (`lu.c:201-204`) by logging and advancing `state.offset` by the unvalidated (possibly unaligned) `head.length`, rather than aborting. Additionally, in `lu_read_data()` (`lu.c:142`), a non-END record with `head.length == 0` causes `fread(state->buf, 0, 1, state->fp)` to return `0 != 1` and call `barf("State read error")`.
  - In `r44`, `watch.c:dump_state_watches:357` (unpatched XSA-514, tracked in `X44-0256-01`) writes `sizeof(sw)` (8 bytes) instead of `sizeof(swe)` (12 bytes) while setting `head.length = ROUNDUP(sizeof(swe) + path_len + token_len, 8)`. Whenever `(path_len + token_len) % 8` is in `{5, 6, 7, 0}`, the record on disk is 8 bytes shorter than `head.length`, so `lu_read_data()` consumes the following record's 8-byte `xs_state_record_header`, and the next iteration of `lu_read_state()` interprets the following record's payload bytes directly as `head` (`head.type`, `head.length`).
  - Because `lu_read_state()` does not reject unaligned `head.length`, unknown `head.type`, or undersized records:
    - If the following record is a node (`sn.conn_id == 0`), `lu_read_state()` interprets `head.type == 0` as `XS_STATE_TYPE_END`, breaks out of the restore loop early, and discards all remaining Xenstore nodes and domain records without error.
    - If the following record is another watch (`sw.conn_id`, `sw.path_length`, `sw.token_length`), `head.type` becomes `conn_id` and `head.length` becomes `(token_length << 16) | path_length` (guest-controlled and potentially unaligned). If `conn_id` maps to a skipped type (`XS_STATE_TYPE_TA == 4` or any unknown type `>= 9`), `lu_read_state()` advances by that unaligned byte count into guest-written binary `XS_WRITE` node data and parses subsequent forged `XS_STATE_TYPE_*` records (nodes, connections, domains, global quotas); if `conn_id` maps directly to `XS_STATE_TYPE_CONN`/`NODE`/`GLB_QUOTA`/`DOMAIN`, it dispatches guest watch strings directly into the corresponding `read_state_*()` parser without length bounds.
- **Preconditions (with Qubes defaults)**:
  - Guest type: any unprivileged qube (PVH, HVM, PV64 stubdom, or driver domain).
  - `XENSTORE_SERVER_FEATURE_WATCHDEPTH`: default **on** for all domains in `r44` (`domain.c:47,884`).
  - `xenstored` live update (`xenstore-control live-update`): dom0-only administrative operation, **off / unused** in Qubes OS defaults (`qubes-vmm-xen/xen.spec.in` does not invoke live update during normal operation; `r44` = Xen `4.22.0-1` is unreleased). XSM is off under Qubes defaults.
  - Triggering the desync from a guest requires the `watch.c:357` write-size mismatch present in `r44` (fixed upstream in XSA-514 commit `6b30eca0e388`, though `lu_read_state()`'s own missing alignment/length/type validation remains unfixed upstream).
- **Duplicate search**:
  - Newest upstream Xen (`aws:/srv/qubes-lab/repos/xen`, branch `dev-qubes` HEAD `119f9b8f47`): `git log -L 148,218:tools/xenstored/lu.c` confirms `lu_read_state()` is identical to `r44` and still omits alignment, minimum-size, `head.length`-forwarding, and unknown-record-rejection checks (**unfixed**). Upstream `watch.c:357` has `6b30eca0e388` (`sizeof(swe)`), fixing the 8-byte stream desync there.
  - `xsa-history.tsv`: no XSA recorded for `tools/xenstored/lu.c` (`XSA-514:6b30eca0e388` covers `tools/xenstored/watch.c:357`).
  - Tracker (`/srv/qubes-lab/tracker`): `X44-0256-01` and `advisories/02-outside-threat-model-worth-fixing/60-MEDIUM-xenstored-send-event-stall-xsa514-pad-and-xenconsoled-log-cap.md` report the `watch.c:357` write-size and `xs_state_watch_ext` pad mismatch as a `barf()` DoS, but do **not** report `lu_read_state()`'s missing record-alignment/length/type validation or the resulting early-`XS_STATE_TYPE_END` truncation / forged-record parsing impact.
- **Comparison with `r43`**:
  - `r43` (`tools/xenstored/lu.c:73-127`) uses `mmap()` and likewise omits `(head->length & 7) == 0`, minimum-size, `head->length`-forwarding, and unknown-type checks (and does not check `head + 1` or `head->length` against `state.size` before calling `read_state_*()`). However, `r43` lacks `XS_STATE_TYPE_WATCH_EXT` / `watch.c:357`, so the guest desync trigger is not present in `r43`.
- **Variants checked**:
  - `xenidx.py similar r44:tools/xenstored/lu.c:lu_read_state` and `query --tree r44 "read state dump record length without checking struct size or alignment"`: checked `lu_get_dump_state`, `lu_read_data`, `lu_dump_state`, `read_state_global`, `read_state_connection`, `read_state_watch`, `read_state_watch_ext`, `read_state_node`, `read_state_domain`, `read_state_glb_quota`. None of the `read_state_*()` functions accept a buffer-length parameter from `lu_read_state()`.
- **Ratings**:
  - `defect: high` — missing alignment, per-record minimum-length, bounds-forwarding, and unknown-type checks in `lu_read_state()` amplify `watch.c:357`'s desync in `r44` from a crash into silent Xenstore truncation (`XS_STATE_TYPE_END`) or arbitrary forged state-record parsing from guest-controlled bytes, and expose all `read_state_*()` handlers to OOB reads on short records.
  - `trigger under Qubes defaults: low` — requires dom0 to run `xenstored` live update (unused by default in Qubes OS) and depends on the `watch.c:357` desync present in unreleased `r44` (patched in upstream `dev-qubes` via XSA-514 `6b30eca0e388`).

---

## LEAD X44-0258-02 | tools/xenstored/lu.c:399 | [code-note] lu_activate_binary() frees xm_handle via domain_deinit() before lu_exec(), causing heap use-after-free and double-free if execvp() fails

- **Class**: `code-note` (memory-safety defect in `D0` code; not a security issue under the Qubes threat model because only trusted dom0 can invoke `XS_CONTROL live-update` and supply the binary path).
- **Path**:
  1. Privileged dom0 runs `xenstore-control live-update <binary>` -> `control.c:do_control:364` -> `lu.c:do_control_lu:516,521` -> `lu_daemon.c:lu_arch:54` -> `lu_daemon.c:lu_binary:25-48` -> `lu.c:lu_start:476` -> `core.c:call_delayed:364` -> `lu.c:do_lu_start:436` -> `lu.c:lu_activate_binary:399-401`.
  2. `lu_activate_binary()` calls `domain_deinit()` (`domain.c:1740-1746`) before `lu_exec()` (`lu_daemon.c:17-23`).
  3. After `execvp()` fails and `do_lu_start()` returns an error while keeping `xenstored` running, any subsequent call using static `xm_handle` (`domain.c:50`) dereferences freed heap memory — including `domain.c:domain_alloc_permrefs:1791` (reachable by any guest sending `XS_SET_PERMS` with an uncached domid), `domain.c:check_domain:740`, `domain.c:do_check_domains:773`, `domain.c:find_or_alloc_existing_domain:919`, or a second `domain_deinit()` call (`domain.c:1745`).
- **What goes wrong (code defect)**:
  In `tools/xenstored/lu.c:399-401`, `tools/xenstored/domain.c:1740-1746`, `tools/xenstored/lu_daemon.c:17-36`, and `tools/libs/manage/core.c:80-89`:
  ```c
  /* tools/xenstored/lu.c:399-401 */
	domain_deinit();

	return lu_exec(ctx, argc, argv);

  /* tools/xenstored/domain.c:1740-1746 */
  void domain_deinit(void)
  {
	if (virq_port)
		xenevtchn_unbind(xce_handle, virq_port);

	xenmanage_close(xm_handle);
  }

  /* tools/libs/manage/core.c:80-89 */
  int xenmanage_close(xenmanage_handle *hdl)
  {
	if ( !hdl )
		return 0;

	xencall_close(hdl->xcall);
	xtl_logger_destroy(hdl->logger_tofree);
	free(hdl);
	return 0;
  }
  ```
  - `domain_deinit()` unbinds `virq_port` without clearing `virq_port = 0`, and calls `xenmanage_close(xm_handle)`, which closes `hdl->xcall`, destroys the logger, and executes `free(hdl)` without clearing static `xm_handle = NULL`.
  - Next, `lu_exec()` calls `execvp(lu_status->filename, argv)`. If `execvp()` fails — which is straightforward to hit because `lu_binary()` (`lu_daemon.c:32-36`) checks only `stat()` and `statbuf.st_mode & (S_IXOTH | S_IXGRP | S_IXUSR)` without `S_ISREG(statbuf.st_mode)` (so any directory such as `/tmp` passes `-f` and fails `execvp()` with `EACCES`), or on `ENOEXEC`, `ENOENT` if the target file was removed between `-f` and `-s`, or `ENOMEM` — `lu_exec()` returns `"Error activating new binary."`.
  - `lu_activate_binary()` returns this error without reopening `xm_handle` or rebinding `VIRQ_DOM_EXC` (and without unlinking `/var/run/xenstored/state_dump`). `do_lu_start()` (`lu.c:445-451`) sends the error reply to dom0, frees `lu_status`, and returns `true`, leaving `xenstored` alive with a dangling freed `xm_handle` pointer and an unbound `VIRQ_DOM_EXC`.
  - The next `xenmanage_get_domain_info(xm_handle, ...)` or `xenmanage_poll_changed_domain(xm_handle, ...)` call passes the freed `xm_handle` to `xencall_alloc_buffer(hdl->xcall, ...)` (`tools/libs/manage/core.c:102`), causing a deterministic heap use-after-free; a second failed `live-update` calls `xenmanage_close(xm_handle)` again, causing a double-free.
  - Note: a related dom0-only error-handling flaw in `lu_daemon.c:lu_binary:38-45` does not free `lu_status` if `talloc_strdup(lu_status, filename)` fails on OOM after `lu_begin(conn)` succeeded, leaving `lu_status->filename == NULL` until the dom0 connection closes or `-a` is sent.
- **Preconditions (with Qubes defaults)**:
  - Caller: privileged dom0 only (`XS_FLAG_PRIV` at `core.c:2014,2080` and `control.c:343`).
  - `xenstored` live update (`xenstore-control live-update`): dom0-only administrative operation, **off / unused** in Qubes OS defaults (`qubes-vmm-xen/xen.spec.in`); `r44` = Xen `4.22.0-1` is unreleased.
  - Requires `execvp()` to fail after `lu_binary()` succeeded (e.g. a directory path, non-ELF executable, or unlinked binary).
- **Duplicate search**:
  - Newest upstream Xen (`aws:/srv/qubes-lab/repos/xen`, branch `dev-qubes` HEAD `119f9b8f47`): `git log -L 354,402:tools/xenstored/lu.c` and `git log -L 1740,1746:tools/xenstored/domain.c` confirm `domain_deinit()` gained `xenmanage_close(xm_handle)` in commit `42630ceddf` while `lu_activate_binary()` was not updated; **unfixed** in newest upstream.
  - `xsa-history.tsv`: no XSA for `lu.c` or `domain_deinit()`.
  - Tracker (`/srv/qubes-lab/tracker`): **not previously reported** (`0` hits in `advisories/`, `patches/`, and `proofs/`; `XF44-0253` marked `domain_deinit()` `unreachable` without analyzing `lu_activate_binary()`'s error path).
- **Comparison with `r43`**:
  - `r43` (`tools/xenstored/domain.c:1305-1309`) only unbinds `virq_port` in `domain_deinit()` (it does not use `libxenmanage` / `xm_handle`), so the `xm_handle` use-after-free and double-free are a regression introduced in `r44` (`4.22.0`). The missing `VIRQ_DOM_EXC` rebind on failed `execvp()` also affects `r43`.
- **Variants checked**:
  - `xenidx.py similar r44:tools/xenstored/lu.c:lu_activate_binary` and `query --tree r44 "close or deinit handle before exec failure use after free"`: checked `domain_deinit`, `close_xgt_handle`, `lu_exec`, `lu_binary`, `do_lu_start`, `do_control_lu`. No other teardown helper is called before `lu_exec()`.
- **Ratings**:
  - `defect: high` — deterministic heap use-after-free and double-free of `xm_handle` (plus silently dropped `VIRQ_DOM_EXC` notifications) whenever `execvp()` fails during live update; once triggered, even an ordinary guest `XS_SET_PERMS` dereferences the freed handle.
  - `trigger under Qubes defaults: low` — dom0-only (`code-note`); requires dom0 to invoke `xenstored` live update (unused by default in Qubes OS) with a target path that fails `execvp()`.

---

## LEAD X44-0258-03 | tools/xenstored/lu.c:110 | [code-note] lu_get_dump_state() omits NULL check on fdopen(fd, "r"), causing NULL-pointer dereference in lu_read_data() on OOM

- **Class**: `code-note` (memory-safety defect in `D0` code; dom0-only startup path on OOM).
- **Path**:
  1. Privileged dom0 live-update execs the new `xenstored` binary with `-U` -> `core.c:main:2817` -> `lu.c:lu_read_state:157` -> `lu.c:lu_get_dump_state:85-111`.
  2. Immediately after `lu_get_dump_state()` returns, `lu_read_state()` (`lu.c:161`) calls `lu_read_data(ctx, &state, sizeof(*pre))` -> `fread(state->buf, size, 1, state->fp)` (`lu.c:142`).
- **What goes wrong (code defect)**:
  In `tools/xenstored/lu.c:103-111`:
  ```c
	/* Start with a 4k buffer. If needed we'll reallocate a larger one. */
	state->buf_size = 4096;
	state->buf = talloc_size(ctx, state->buf_size);
	if (!state->buf)
		barf("Allocation failure");

	state->fp = fdopen(fd, "r");
  }
  ```
  - `fdopen(fd, "r")` allocates a `FILE` object and returns `NULL` on memory allocation failure (or invalid `fd`). Unlike every preceding failure path in `lu_get_dump_state()` (`talloc_asprintf`, `open`, `fstat`, `talloc_size`), `state->fp` is never checked for `NULL`.
  - `lu_read_state()` (`lu.c:161`) immediately calls `lu_read_data()`, which passes `state->fp == NULL` to `fread()` (`lu.c:142`), dereferencing a NULL pointer (`SIGSEGV`) instead of logging and exiting cleanly via `barf_perror()`.
- **Preconditions (with Qubes defaults)**:
  - Caller: dom0 `-U` live-update startup only (`xenstore-control live-update`, unused by default in Qubes OS; `r44` = Xen `4.22.0-1` is unreleased).
  - Requires `fdopen()` failure (e.g. dom0 OOM) immediately after `open()`/`talloc_size()` succeeded.
- **Duplicate search**:
  - Newest upstream Xen (`aws:/srv/qubes-lab/repos/xen`, branch `dev-qubes` HEAD `119f9b8f47`): `git log -L 85,111:tools/xenstored/lu.c` confirms `state->fp = fdopen(fd, "r")` was introduced in commit `b29e3a26c2` ("xenstored: use fread() instead of mmap() for reading live update state") and remains **unfixed** in newest upstream.
  - `xsa-history.tsv`: no XSA for `tools/xenstored/lu.c`.
  - Tracker (`/srv/qubes-lab/tracker`): **duplicate** of existing tracker patch `patches/verified/final-completion-20261212/20-xen-xenstored-live-update-fdopen-check.diff`.
- **Comparison with `r43`**:
  - `r43` (`tools/xenstored/lu_daemon.c:18-48`) uses `mmap()` instead of `fdopen()`/`fread()` and checks `MAP_FAILED`; `r43` is unaffected.
- **Variants checked**:
  - Checked all other `fdopen()` calls in this chunk: `control.c:do_control_memreport:244` checks `!fp` (and closes `fd`); `lu.c:lu_dump_open:305` returns `fdopen(fd, "w")` to `lu_dump_state:316` which checks `if (!fp)` (though `lu_dump_open` leaks `fd` if `fdopen` fails).
- **Ratings**:
  - `defect: low` — genuine missing NULL check causing a NULL-pointer dereference on OOM during startup where the intended behavior is `barf_perror()` (`exit(1)`).
  - `trigger under Qubes defaults: low` — dom0-only (`code-note`); requires dom0 `xenstored` live update (unused by default) plus OOM at `fdopen()`.
