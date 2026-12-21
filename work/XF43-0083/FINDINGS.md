# Findings — Chunk X43-0083

Chunk: `X43-0083` (`r43` = Xen `4.19.6` + `qubes-vmm-xen` `release4.3` rel 9 `60777e871b5a`, class `D0`, `tools/xenstored/lu_daemon.c:1-130`, 8 functions, all `built=yes`).

Total leads: **1** (`0` security leads, `1` dom0-only `code-note` memory-safety lead).

---

## LEAD X43-0083-01 | tools/xenstored/lu_daemon.c:114 | [code-note] lu_binary() leaves lu_status active with NULL filename on talloc_strdup() OOM, causing NULL dereference in lu_exec() -> execvp()

- **Class**: `code-note` (memory-safety defect in `D0` code; not a security issue under the Qubes threat model because only trusted dom0 can send `XS_CONTROL live-update`).
- **Path**:
  1. Privileged dom0 sends `XS_CONTROL` `live-update -f <filename>` -> `core.c:process_message:2088` (`XS_FLAG_PRIV` checked at `core.c:2066-2070`) -> `control.c:do_control:362` (`domain_is_unprivileged()` checked at `control.c:341-342`) -> `lu.c:do_control_lu:398` -> `lu_daemon.c:lu_arch:125` -> `lu_daemon.c:lu_binary:96-119`.
  2. `lu_binary()` calls `lu_begin(conn)` (`lu_daemon.c:109` -> `lu.c:32-44`), allocating global `lu_status = talloc_zero(conn, struct live_update)` with `lu_status->conn = conn` and `lu_status->filename = NULL`.
  3. At `lu_daemon.c:113-115`, `talloc_strdup(lu_status, filename)` returns `NULL` on memory allocation failure and `lu_binary()` returns `"Allocation failure."` without freeing `lu_status`.
  4. If the same dom0 connection then sends `XS_CONTROL` `live-update -s` -> `lu.c:do_control_lu:393` -> `lu.c:lu_start:340-361` -> `lu.c:do_lu_start:322` -> `lu.c:lu_activate_binary:287` -> `lu_daemon.c:lu_exec:84-90`, `lu_exec()` sets `argv[0] = lu_status->filename` (`NULL`) and calls `execvp(NULL, argv)`.
- **What goes wrong (code defect)**:
  In `tools/xenstored/lu_daemon.c:84-90` and `109-118`:
  ```c
  char *lu_exec(const void *ctx, int argc, char **argv)
  {
  	argv[0] = lu_status->filename;
  	execvp(argv[0], argv);

  	return "Error activating new binary.";
  }
  ...
  	ret = lu_begin(conn);
  	if (ret)
  		return ret;

  	lu_status->filename = talloc_strdup(lu_status, filename);
  	if (!lu_status->filename)
  		return "Allocation failure.";
  ```
  - `control.c:292-296` documents that a client does not need to send `live-update -a` (abort) when the first live-update sub-operation (`-f <filename>`) fails. Because `lu_binary()` fails to call `talloc_free(lu_status)` (or allocate `filename` before activating `lu_status`) when `talloc_strdup()` returns `NULL`, global `lu_status` remains active with `lu_status->filename == NULL` for the lifetime of `conn`.
  - While `conn` remains open, `lu_is_pending()` (`lu.c:70`) stays `true`, delaying or stalling new `XS_TRANSACTION_START` requests from all domains (`core.c:2129-2139`) and rejecting retries of `-f` with `"live-update session already active."`.
  - `lu_start()` (`lu.c:345`) checks only `if (!lu_status || lu_status->conn != conn)` and never checks `lu_status->filename != NULL` (unlike the `#ifdef __MINIOS__` completeness check at `lu.c:349`), and `lu_exec()` (`lu_daemon.c:86-87`) unconditionally passes `lu_status->filename` as the first argument to `execvp()`. `execvp()` is declared `__nonnull((1, 2))` in `<unistd.h>`, and glibc's `execvpe` immediately reads `*(const char *)file` (`cmpb $0x0, (%rdi)`), causing a NULL-pointer dereference (`SIGSEGV`) in `xenstored`.
  - The standard `xenstore-control` CLI (`tools/xs-clients/xenstore_control.c:245-250,370`) exits and closes its Xenstore socket on `-f` failure, which frees `conn` and its talloc child `lu_status`; the NULL dereference requires a persistent dom0 connection that ignores the `-f` error and sends `-s`.
- **Preconditions (with Qubes defaults)**:
  - Caller: privileged dom0 connection only (`XS_FLAG_PRIV` at `core.c:2006-2007,2066-2070` and `domain_is_unprivileged()` at `control.c:341-342`). Unprivileged PVH/HVM qubes, PV64 stub domains, and driver domains are rejected with `EACCES`.
  - `xenstored` live update (`NO_LIVE_UPDATE` unset in the Linux daemon build, `O_CLOEXEC` defined): compiled in by default, but live update (`xenstore-control live-update`) is **unused under Qubes OS defaults**.
  - Memory allocation failure in `talloc_strdup(lu_status, filename)` immediately after `talloc_zero(conn, struct live_update)` succeeded, followed by a persistent dom0 client sending `live-update -s` on the same open connection despite the `"Allocation failure."` response from `-f`.
- **Duplicate search**:
  - Newest upstream Xen (`aws:/srv/qubes-lab/repos/xen`, branch `dev-qubes` HEAD `119f9b8f47`): `git log -L 17,48:tools/xenstored/lu_daemon.c` confirms `lu_exec()` (`lu_daemon.c:17-23`) and `lu_binary()` (`lu_daemon.c:25-48`) are unchanged since `1a7fafdc744f` and still omit `talloc_free(lu_status)` on `talloc_strdup()` failure and omit any `lu_status->filename != NULL` check (**unfixed**).
  - `xsa-history.tsv`: no XSA recorded for `tools/xenstored/lu_daemon.c` or `tools/xenstored/lu.c`.
  - Tracker (`/srv/qubes-lab/tracker`): `work/XF44-0258` (`LEDGER.tsv` row 36 and `X44-0258-02`) noted in passing that OOM leaves `lu_status` allocated with `filename == NULL`, but did not trace the `lu_start() -> lu_exec() -> execvp(NULL, argv)` NULL-pointer dereference or file a lead for it. No advisory, patch, or proof covers it.
  - Other tree (`r44`): identical code in `r44/tools/xenstored/lu_daemon.c:17-48` (`lu_exec` and `lu_binary`).
- **Variants checked**:
  - `xenidx.py similar r43:tools/xenstored/lu_daemon.c:lu_binary` and `xenidx.py query --tree r43 "live update allocation failure leaves lu_status active without freeing"`: checked `lu_begin`, `lu_abort`, `lu_cmdline`, `lu_start`, `do_lu_start`, `lu_activate_binary`, `lu_exec`, `lu_dump_open`, `lu_get_dump_state`.
  - `lu_minios.c:lu_binary_alloc:76-85` (not built for Linux x86, `NB`) has the same missing `talloc_free(lu_status)` after `lu_begin()` when `talloc_size()` fails, leaving `kernel == NULL` with `kernel_size == kernel_off == 0`.
  - `lu.c:lu_cmdline:150-152` leaves `lu_status->cmdline == NULL` on OOM, which `lu_activate_binary:246` handles safely by falling back to `orig_argv`.
- **Ratings**:
  - `defect: low` — genuine missing error-path cleanup in `lu_binary()` violating `control.c:292-296` that leaves `lu_status->filename == NULL` and causes a deterministic NULL-pointer dereference in `lu_exec() -> execvp(NULL, argv)` if `-s` follows on the same connection (plus stuck `lu_is_pending()` state while `conn` stays open).
  - `trigger under Qubes defaults: low` — dom0-only `code-note`; `xenstored` live update is unused under Qubes defaults, requires OOM specifically at `talloc_strdup()`, and requires a persistent dom0 client to send `-s` after receiving `"Allocation failure."` from `-f` (unlike `xenstore-control`, which closes the connection).
