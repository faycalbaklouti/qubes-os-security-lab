# Bug-Class Checklist: X43-0081 (`tools/libs/vchan/io.c:1-394`, tree `r43`)

Scope reviewed: all 394 lines (26 functions) of `tools/libs/vchan/io.c` in `/srv/lanes/xenwave/trees/r43/`.

## Reachability check against `scope.tsv`

`scope.tsv` lists `tools/libs/vchan/io.c` as class `G` with the note:
`libxenvchan and vchan-socket-proxy: libxl relays the stub domain's QMP socket through them; ring indexes and data live in memory the stub domain shares`.

Checking Qubes OS callers shows that `class G` is right, but the reachability note is too narrow:
- In Xen itself, `tools/vchan/vchan-socket-proxy.c` (spawned by `tools/libs/light/libxl_dm.c:2636-2707` in client mode for stubdomain QMP) calls `libxenvchan_fd_for_select`, `libxenvchan_wait`, `libxenvchan_is_open`, `libxenvchan_data_ready`, `libxenvchan_read`, `libxenvchan_write`, and `libxenvchan_close`.
- Outside Xen, Qubes OS's `qubes-core-vchan-xen` (`vchan/init.c` and `vchan/io.c`) is a thin wrapper over Xen's `libxenvchan.so` and calls all 10 exported functions in `tools/libs/vchan/io.c` (`libxenvchan_data_ready`, `libxenvchan_buffer_space`, `libxenvchan_wait`, `libxenvchan_send`, `libxenvchan_write`, `libxenvchan_recv`, `libxenvchan_read`, `libxenvchan_is_open`, `libxenvchan_fd_for_select`, `libxenvchan_close`).
- Therefore, under Qubes OS defaults, not only stub domains but also every PVH/HVM AppVM and driver domain (`sys-net`, `sys-usb`) shares `struct vchan_interface` memory with dom0 daemons running `tools/libs/vchan/io.c` in both server mode (`qubesdb-daemon`, `qrexec-client`) and client mode (`qrexec-daemon`, `qubes-guid`, `pacat-simple-vchan`, `vchan-socket-proxy`).

## Class-by-class checks

### a. Sizes, counts, and indices from a guest
- Checked `rd_prod` (`io.c:54-57`), `_rd_cons`/`rd_cons` (`io.c:59-63`), `_wr_prod`/`wr_prod` (`io.c:65-69`), and `wr_cons` (`io.c:71-74`): all read 32-bit unsigned indices (`uint32_t`) from `ctrl->read.shr` / `ctrl->write.shr` in the peer-writable shared page.
- Checked `wr_ring_size` (`io.c:86-89`) and `rd_ring_size` (`io.c:91-94`): compute `1 << ctrl->{write,read}.order`. Traced `order` setup in `tools/libs/vchan/init.c`: `libxenvchan_server_init` (`init.c:335, 347-361`) and `init_gnt_cli` (`init.c:151-160`) copy `order` into process-private `int` fields bounded to `[10, 20]` (`SMALL_RING_SHIFT` to `MAX_RING_SHIFT`), so `1 << order` stays in `[1024, 1048576]` without signed shift overflow.
- Checked `raw_get_data_ready` (`io.c:119-128`): computes `uint32_t ready = rd_prod(ctrl) - rd_cons(ctrl)` in unsigned 32-bit wraparound arithmetic and clamps `ready > rd_ring_size(ctrl)` to `0`, keeping the `int` return in `[0, 1048576]`.
- Checked `raw_get_buffer_space` (`io.c:161-170`): computes `uint32_t ready = wr_ring_size(ctrl) - (wr_prod(ctrl) - wr_cons(ctrl))`. For any `(uint32_t)(wr_prod - wr_cons) > wr_ring_size`, modulo-`2^32` subtraction yields `ready >= wr_ring_size + 1 > wr_ring_size`, which line 165 clamps to `0`, keeping the `int` return in `[0, 1048576]`.
- Checked `fast_get_data_ready` (`io.c:133-146`), `fast_get_buffer_space` (`io.c:175-188`), `libxenvchan_send` (`io.c:236-252`), `libxenvchan_recv` (`io.c:313-328`), and `libxenvchan_read` (`io.c:330-345`): signed `int` values returned by `raw_get_*` / `fast_get_*` are guaranteed non-negative (`<= 1 MiB`), so signed-to-unsigned promotions in `ready >= request`, `size <= avail`, and `size > avail` cannot turn negative values into large `size_t` values. All three callers (`libxenvchan_send:243`, `libxenvchan_recv:317`, `libxenvchan_read:334-337`) enforce `size <= ring_size` before calling `do_send`/`do_recv`.
- Checked `do_send` (`io.c:213-231`) and `do_recv` (`io.c:289-307`): `real_idx = idx & (ring_size - 1)` is bounded to `[0, ring_size - 1]`; `avail_contig = ring_size - real_idx` is in `[1, ring_size]`, clamped to `size` when `avail_contig > size`. Provided `size <= ring_size`, both `memcpy` calls stay within `[0, ring_size)`.
- Checked `libxenvchan_write` (`io.c:254-282`):
  - At `io.c:266`, `pos += do_send(ctrl, data + pos, avail);` adds signed `int` `-1` (returned by `do_send` when `send_notify` fails) directly to `size_t pos`, underflowing `pos` from `0` to `SIZE_MAX` (or decrementing `pos` by `1` when `pos > 0`). On the next loop iteration (`io.c:262-266`), `pos + avail > size` evaluates true even when `avail == 0` (`SIZE_MAX + 0 > size`), assigning `avail = size - pos` (`size + 1`, which can exceed `wr_ring_size(ctrl)`) and passing `data + SIZE_MAX` (`data - 1`) and `avail` to `do_send()`.
  - At `io.c:268`, `return pos;` truncates `size_t` to `int` if a local caller passes `size > INT_MAX` (caller-supplied, not guest-controlled).
- Checked `libxenvchan_is_open` (`io.c:347-353`): returns raw `uint8_t` `ctrl->ring->cli_live` or `ctrl->ring->srv_live` (`0..255`) without clamping to the `{0, 1, 2}` values documented in `tools/include/libxenvchan.h:172-177`. An untrusted server can write `srv_live = 2` (documented server-only) or `3..255`. Checked in-tree callers (`io.c:240,257,271,319,338`, `vchan-socket-proxy.c:329,515`) and `qubes-core-vchan-xen/vchan/io.c:469-489`: none indexes an array with the return value; in `qubes-core-vchan-xen`, `srv_live == 2` causes client `libvchan_is_open()` to return `VCHAN_WAITING` and skip `xc_evtchn_status()` while the peer domain remains alive (same stall effect a peer gets by keeping its port bound and sending nothing).
- Checked `libxenvchan_close` (`io.c:364-369`): shifts `1 << (ctrl->{read,write}.order - PAGE_SHIFT)` are guarded by `order >= PAGE_SHIFT`; for initialized orders in `[12, 20]`, shift counts are `0..8`.
- Leads produced: `X43-0081-03`.

### b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked all indexing operations in `io.c:1-394`. `io.c` is userspace library code (`libxenvchan.so`), not Xen hypervisor code, so Xen's `array_index_nospec()` / `evaluate_nospec()` macros are not present here.
- Checked pointer arithmetic using shared indices: `do_send` (`io.c:215, 220`) and `do_recv` (`io.c:291, 296`) mask `real_idx` with `(ring_size - 1)` (a power-of-two bitmask) before adding to `wr_ring(ctrl)` / `rd_ring(ctrl)`, constraining offsets to `[0, ring_size)` even speculatively.
- Leads produced: none.

### c. Guest memory read twice (double fetch) or used after a check without a private copy
- Checked every access to `ctrl->ring`, `ctrl->read.shr`, and `ctrl->write.shr` across `io.c:54-394`, and inspected generated x86_64 assembly (`gcc 13.3.0`, `-fPIC` at `-O0`, `-O1`, `-O2`, `-O3`, `-Os`):
  - `raw_get_data_ready` (`io.c:121-127`) and `raw_get_buffer_space` (`io.c:163-169`): read `prod` and `cons` once and execute `xen_mb()` (`lock addl $0, -32(%rsp)` with `"memory"` clobber in `tools/include/xenctrl.h:75`) immediately before comparing `ready > ring_size`. Verified single load per field in `-O2` assembly.
  - `do_send` (`io.c:215-225`) and `do_recv` (`io.c:291-301`): `wr_prod(ctrl)` and `rd_cons(ctrl)` are plain non-`volatile` loads from shared memory without `READ_ONCE`/`ACCESS_ONCE`, and `xen_mb()` (`io.c:219`) / `xen_rmb()` (`io.c:295`) sit after the `avail_contig` calculation rather than immediately after loading the index. Verified across `-O0`, `-O1`, `-O2`, `-O3`, and `-Os` that GCC emits a single memory load of `4(%rax)` (`wr_prod`) in `do_send` and `(%rax)` (`rd_cons`) in `do_recv` and derives `avail_contig` from that register, and the `"memory"` clobber in `xen_mb()`/`xen_rmb()` prevents reloads across `memcpy`.
  - Between `fast_get_buffer_space`/`fast_get_data_ready` and `do_send`/`do_recv`, `wr_prod`/`rd_cons` are loaded again at `io.c:215, 227` and `io.c:291, 303`. Because `do_send`/`do_recv` re-mask `real_idx` to `[0, ring_size - 1]` and `size <= ring_size`, concurrent peer mutation of `wr_prod`/`rd_cons` only redirects accesses within the peer-shared ring itself.
  - `request_notify` (`io.c:99`) and `send_notify` (`io.c:108`) perform atomic RMW (`__sync_or_and_fetch` / `__sync_fetch_and_and`) on single bytes with `xen_mb()`.
  - `libxenvchan_is_open` (`io.c:350, 352`) performs a single 1-byte load of `cli_live`/`srv_live`; loop callers in `io.c` cross `xen_mb()` and external `libxenvchan_wait()` calls each iteration.
- Leads produced: none.

### d. Locking, concurrency, races with teardown, and use after free
- Checked thread-safety and peer concurrency assumptions across `io.c:1-394`: `libxenvchan.h:112` explicitly documents that `libxenvchan` performs no internal locking and callers must serialize access to a given `ctrl`. Cross-domain synchronization on the SPSC shared ring uses `xen_mb()`/`xen_rmb()`/`xen_wmb()` and atomic byte RMW ops on `cli_notify`/`srv_notify`.
- Checked `libxenvchan_close` (`io.c:360-394`) when invoked from `libxenvchan_server_init` error paths (`init.c:369-378`):
  - `libxenvchan_close` (`io.c:364-369`) unshares `ctrl->read.buffer` and `ctrl->write.buffer` outside `if (ctrl->ring)` without checking whether the buffers were allocated, and `io.c:391-392` calls `close_xs_srv(ctrl)` (`init.c:305-319`) unconditionally when `ctrl->is_server` is set.
  - Because `libxenvchan_server_init` allocates `ctrl` with `malloc()` (`init.c:338`), does not zero `read.buffer`, `write.buffer`, or `xs_path`, sets `read.order`/`write.order` (`init.c:347-361`) before `init_evt_srv`/`init_gnt_srv`, and `init_gnt_srv` skips resetting `order` when `xengntshr_share_page_notify` returns `NULL` (`init.c:84-85`), a reused `struct libxenvchan` chunk (for example across `qubesdb-daemon` reconnects in `qubes-core-qubesdb/daemon/db-daemon.c:707-736`) retains stale `read.buffer`, `write.buffer`, and `xs_path` pointers from the closed vchan.
  - `libxenvchan_close` then passes stale `read.buffer`/`write.buffer` to `xengntshr_unshare()` (`munmap`) and passes stale `xs_path` to `close_xs_srv()` -> `xs_rm()` + `free()`, causing use-after-free / double-free (in `qubes-core-vchan-xen/vchan/init.c:54-68`, `asprintf(&ctrl->xs_path, ...)` reallocates the freed `xs_path` chunk, `close_xs_srv` frees it, and `libvchan_server_init` frees it a second time).
- Leads produced: `X43-0081-01`.

### e. Reference counts and grant map counts (leaks and underflows on error paths)
- Checked grant sharing/unsharing and grant mapping/unmapping in `libxenvchan_close` (`io.c:360-394`) against `init_gnt_srv` (`init.c:73-137`), `init_gnt_cli` (`init.c:139-212`), and `tools/libs/gnttab/linux.c:191-231, 508-512`:
  - At `io.c:364-369` (introduced by Qubes patch `0602-libvchan-use-xengntshr_unshare-instead-of-munmap-dir.patch`), `libxenvchan_close` calls `xengntshr_unshare(ctrl->gntshr, ...)` on `ctrl->read.buffer` and `ctrl->write.buffer` without branching on `ctrl->is_server` (unlike `io.c:371-377`, which calls `xengntshr_unshare` for server and `xengnttab_unmap` for client).
  - In client mode (`ctrl->is_server == 0`), `ctrl->gntshr` aliases `ctrl->gnttab` in the `struct libxenvchan` union (`libxenvchan.h:72-75`), and the multi-page ring buffers (`order >= 12`) were mapped via `xengnttab_map_domain_grant_refs()`. Calling `xengntshr_unshare()` skips `IOCTL_GNTDEV_UNMAP_GRANT_REF` on Linux (`osdep_gntshr_unshare` calls only `munmap()`), leaving the `gntdev` kernel mapping descriptors in `priv->maps` until `xengnttab_close(ctrl->gnttab)` (`io.c:389`) runs `gntdev_release()`. On backends without `gntshr` (`tools/libs/gnttab/gntshr_unimp.c:49-52`), `xengntshr_unshare` calls `abort()`.
  - Checked `xenevtchn_close` (`io.c:382`), `xengntshr_close` (`io.c:386`), and `xengnttab_close` (`io.c:389`): all guarded by non-NULL handle checks.
- Leads produced: `X43-0081-01`, `X43-0081-02`.

### f. Error paths that leave state half-updated
- Checked all error paths in `io.c:1-394`:
  - `libxenvchan_close` (`io.c:364-369, 391-392`): runs `xengntshr_unshare` on uninitialized `read.buffer`/`write.buffer` and `close_xs_srv` on uninitialized `xs_path` when called from `libxenvchan_server_init` error paths (`init.c:369, 372, 375`).
  - `libxenvchan_write` (`io.c:265-266`): ignores `-1` error return from `do_send()`, adding `-1` to `size_t pos` instead of returning `-1` and continuing the loop with corrupted `pos`.
  - `do_send` (`io.c:227-229`) and `do_recv` (`io.c:303-305`): advance `wr_prod`/`rd_cons` before `send_notify()`, then return `-1` if `send_notify()` fails.
  - `libxenvchan_wait` (`io.c:201-205`): ignores the return value of `xenevtchn_unmask(ctrl->event, ret)` at line 204.
  - Cross-file observation (root cause outside chunk `X43-0081`, in `tools/libs/vchan/init.c:338, 416` and `tools/vchan/vchan-socket-proxy.c:546`, already recorded in `X44-0247-04`): `ctrl->blocking` is never initialized by `libxenvchan_server_init` or `libxenvchan_client_init` (`malloc`) and is read at `io.c:245, 259, 321, 340`. `qubes-core-vchan-xen` sets `blocking` explicitly, whereas `vchan-socket-proxy` does not.
- Leads produced: `X43-0081-01`, `X43-0081-03`.

### g. Hypercall continuations and preemption / unbounded work
- `tools/libs/vchan/io.c` is userspace library code; no hypercall continuations exist in this chunk.
- Checked blocking loops in `libxenvchan_send` (`io.c:239-251`), `libxenvchan_write` (`io.c:261-273`), `libxenvchan_recv` (`io.c:315-327`), and `libxenvchan_read` (`io.c:332-344`): each checks `libxenvchan_is_open()` and blocks in `libxenvchan_wait()`. A peer can keep a blocking caller waiting on its own channel by withholding data/space or spamming event-channel notifications, affecting only that connection; `libxenvchan_send:247` and `libxenvchan_recv:323` reject `size > ring_size` to avoid impossible waits. Note `libxenvchan_read` (`io.c:330-345`) does not short-circuit `size == 0` when `avail == 0` and `blocking == 1` (caller-supplied `size`).
- Leads produced: none.

### h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- Checked all 394 lines of `io.c`: none of `assert`, `ASSERT`, `BUG`, `BUG_ON`, `domain_crash`, `panic`, or `abort` appear in `tools/libs/vchan/io.c`.
- Checked direct callees: on non-Linux platforms built with `gntshr_unimp.c:49-52`, `xengntshr_unshare` called from `io.c:365, 368` calls `abort()`; Linux dom0 builds `tools/libs/gnttab/linux.c` instead.
- Leads produced: none (platform-dependent `abort()` via `gntshr_unimp.c` noted under `X43-0081-02`).

### i. Data copied to a guest that was not fully initialized
- Checked every write to shared memory in `io.c`:
  - `request_notify` (`io.c:99`) and `send_notify` (`io.c:108`): modify single 1-byte bitmasks (`cli_notify`/`srv_notify`).
  - `do_send` (`io.c:220, 224, 227`): copies caller-supplied `data[0..size)` into `wr_ring(ctrl)` and updates `uint32_t wr_prod`.
  - `do_recv` (`io.c:303`): updates `uint32_t rd_cons`.
  - `libxenvchan_close` (`io.c:372, 375`): writes `0` to `srv_live`/`cli_live`.
  - No uninitialized stack or struct padding is copied on normal paths. On the `libxenvchan_write:266` underflow path (`pos` wraps to `SIZE_MAX`), `do_send(ctrl, data + SIZE_MAX, avail)` copies out-of-bounds process memory starting at `data - 1` into the peer-readable shared ring.
- Leads produced: `X43-0081-03`.

### j. 32-bit compat translation, PV/HVM/PVH differences, and other vCPUs
- Checked shared-memory ABI in `xen/include/public/io/libxenvchan.h:35-84`: `struct ring_shared` (`uint32_t cons, prod`) and `struct vchan_interface` (`left`, `right`, `uint16_t left_order, right_order`, `uint8_t cli_live, srv_live, cli_notify, srv_notify`, `uint32_t grants[0]`) use fixed-width, naturally aligned fields with identical layout across 32-bit and 64-bit x86.
- Checked domain-type differences: PVH AppVMs, HVM AppVMs, PV64 Linux stubdoms, and PCI driver domains all communicate over the same grant-table + event-channel vchan ring protocol; `io.c` has no PV/HVM/PVH-specific branches.
- Checked `size_t` / `int` width assumptions in `io.c`: `libxenvchan_write:266` underflows `size_t pos` to `SIZE_MAX` on both 32-bit (`UINT32_MAX`) and 64-bit (`UINT64_MAX`) builds.
- Leads produced: `X43-0081-03`.

### k. XSM checks
- `tools/libs/vchan/io.c` is userspace dom0/guest library code with no `xsm_*` calls; access control on grant mappings and event channels is enforced in Xen hypercalls and XenStore permissions (set in `init_xs_srv` in `init.c`, outside this chunk).
- Leads produced: none.

### l. Chunk XSA history (`XSA-86`, `XSA-155`)
- Checked `xsa-history.tsv` and git commits in `/srv/qubes-lab/repos/xen`:
  - **XSA-86 (`2efcb0193bf3`, 2014; follow-up `821096dd8a`)**: introduced `raw_get_data_ready` (`io.c:119-128`) and `raw_get_buffer_space` (`io.c:161-170`) with unsigned arithmetic and `> ring_size` clamping so hostile shared indices cannot produce negative or oversized counts leading to second-`memcpy` overflows in `do_send`/`do_recv`. Verified the clamping math is intact in `raw_get_data_ready` and `raw_get_buffer_space`, and all callers preserve `size <= ring_size` on normal paths. However, if `do_send()` returns `-1` in `libxenvchan_write:266`, `pos` underflowing to `SIZE_MAX` causes `io.c:263-264` to set `avail = size - pos = size + 1`, which bypasses the `avail <= wr_ring_size(ctrl)` invariant and can re-trigger the exact XSA-86 second-`memcpy` overflow in `do_send:224`.
  - **XSA-155 (`7d66a4ba695a`, 2015)**: added `xen_mb()` in `raw_get_data_ready:122` and `raw_get_buffer_space:164` to prevent compiler double-fetch of `prod`/`cons`. Verified both sites emit single loads with GCC 13.3 `-O2`. Checked `do_send:215-219` and `do_recv:291-295` for the same bug class: `wr_prod(ctrl)` and `rd_cons(ctrl)` lack `READ_ONCE`/`volatile` and have their `xen_mb()`/`xen_rmb()` placed after computing `avail_contig` rather than immediately after the load (unlike `tools/xenstored/domain.c:418-420`). Inspected GCC 13.3 assembly at `-O0`, `-O1`, `-O2`, `-O3`, and `-Os`: a single load is emitted in all cases, so no double-fetch occurs in the built binary, though the C source relies on compiler CSE rather than an explicit single-read barrier.
- Leads produced: `X43-0081-03`.
