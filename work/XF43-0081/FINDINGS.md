# Findings: X43-0081 (`tools/libs/vchan/io.c:1-394`, tree `r43`)

## LEAD X43-0081-01 | tools/libs/vchan/io.c:364 | libxenvchan_close unmaps uninitialized ring buffers and frees uninitialized xs_path on server init failure

### Attacker-to-line path
1. An untrusted PVH/HVM AppVM, stub domain, or driver domain communicates over vchan with a dom0 vchan server daemon such as `qubesdb-daemon` (`qubes-core-qubesdb/daemon/db-daemon.c:515, 532, 547, 707-736`) or `qrexec-client` (`qubes-core-qrexec/daemon/qrexec-client.c:398-400`).
2. For `qubesdb-daemon`, closing the vchan or sending an invalid QubesDB frame causes dom0 `qubesdb-daemon` to call `init_vchan(d)` (`db-daemon.c:707`), which calls `libvchan_close(d->vchan)` (`db-daemon.c:710`) -> `libxenvchan_close(old_ctrl)` (`tools/libs/vchan/io.c:360`, freeing `old_ctrl->xs_path` and `old_ctrl` without zeroing `old_ctrl`), and then calls `libvchan_server_init(d->remote_domid, QUBESDB_VCHAN_PORT, 4096, 4096)` (`db-daemon.c:729`).
3. `libvchan_server_init()` (`qubes-core-vchan-xen/vchan/init.c:47-72`) allocates `ctrl->xs_path` via `asprintf(&ctrl->xs_path, "data/vchan/%d/%d", domain, port)` (line 54) and calls `libxenvchan_server_init(NULL, domain, ctrl->xs_path, read_min, write_min)` (line 56).
4. `libxenvchan_server_init()` (`tools/libs/vchan/init.c:329-380`) allocates `ctrl = malloc(sizeof(*ctrl))` (line 338), initializes `ctrl->ring = NULL`, `ctrl->event = NULL`, `ctrl->is_server = 1`, `ctrl->server_persist = 0` (lines 342-345), sets `ctrl->read.order` and `ctrl->write.order` via `min_order()` (lines 347-348, giving `12` for 4096-byte rings in `qubesdb-daemon` and `16` for 65536-byte rings in `qrexec-client`), and leaves `ctrl->read.buffer`, `ctrl->write.buffer`, and `ctrl->xs_path` uninitialized.
5. If `init_evt_srv(ctrl, domain, logger)` fails (`init.c:369`, e.g., `xenevtchn_bind_unbound_port` fails with `ESRCH` when the peer domain is dying/exiting) or `init_gnt_srv(ctrl, domain)` fails (`init.c:371`, specifically at `init.c:84-85` when `xengntshr_share_page_notify()` returns `NULL` on `gntalloc` `-ENOSPC` and jumps to `out:` skipping `out_ring:`'s order reset at line 135; or at `init.c:108`/`122` for `xs_path` only), `libxenvchan_server_init()` jumps to `out: libxenvchan_close(ctrl)` (`init.c:378`).
6. `libxenvchan_close()` (`tools/libs/vchan/io.c:360-394`) executes lines 364-369 before checking `ctrl->ring`, and executes `close_xs_srv(ctrl)` at lines 391-392 unconditionally.

### Attacker control, missing checks, and consequences
Quoted code (`tools/libs/vchan/io.c:360-394`):
```c
void libxenvchan_close(struct libxenvchan *ctrl)
{
	if (!ctrl)
		return;
	if (ctrl->read.order >= PAGE_SHIFT)
		xengntshr_unshare(ctrl->gntshr, ctrl->read.buffer,
				1 << (ctrl->read.order - PAGE_SHIFT));
	if (ctrl->write.order >= PAGE_SHIFT)
		xengntshr_unshare(ctrl->gntshr, ctrl->write.buffer,
				1 << (ctrl->write.order - PAGE_SHIFT));
	if (ctrl->ring) {
...
	}
...
	if (ctrl->is_server)
		close_xs_srv(ctrl);
	free(ctrl);
}
```
And `tools/libs/vchan/init.c:80-86, 131-136, 305-319`:
```c
	ring = xengntshr_share_page_notify(ctrl->gntshr, domain,
			&ring_ref, 1, offsetof(struct vchan_interface, srv_live),
			ctrl->event_port);

	if (!ring)
		goto out;
...
out_ring:
	xengntshr_unshare(ctrl->gntshr, ring, 1);
	ring_ref = -1;
	ctrl->ring = NULL;
	ctrl->write.order = ctrl->read.order = 0;
	goto out;
...
void close_xs_srv(struct libxenvchan *ctrl)
{
	struct xs_handle *xs;

	if (!ctrl->xs_path)
		return;

	xs = xs_open(0);
	if (xs) {
		xs_rm(xs, XBT_NULL, ctrl->xs_path);
		xs_close(xs);
	}

	free(ctrl->xs_path);
}
```

What the attacker controls:
- Any untrusted guest can trigger `qubesdb-daemon` reconnect loops in dom0 (`db-daemon.c:515, 532, 547`). While keeping dom0's previously granted pages mapped via its own `gntdev`, Linux dom0's `xen_gntalloc` cannot reclaim unshared pages (`drivers/xen/gntalloc.c:297-309`) and keeps counting them against the global `limit` (`1024` pages by default, `gntalloc.c:73`). Once `gref_size + op.count > limit`, `IOCTL_GNTALLOC_ALLOC_GREF` returns `-ENOSPC`, causing `xengntshr_share_page_notify()` at `init.c:80-84` (or `xengntshr_share_pages()` at `init.c:106, 120`) to return `NULL`.
- Alternatively, a guest shutting down or exiting concurrently with dom0 `libvchan_server_init()` causes `xenevtchn_bind_unbound_port()` (`init.c:223`) to fail.

Consequences:
- (`shown`) **Uninitialized-pointer `munmap()`**: `io.c:364-369` is not guarded by `if (ctrl->ring)` (nor by NULL-initialized `ctrl->{read,write}.buffer`). When `init_evt_srv()` (`init.c:369`) or `xengntshr_share_page_notify()` (`init.c:84`) fails with `left_min > 2048` or `right_min > 2048`, `libxenvchan_close()` passes uninitialized `ctrl->read.buffer` and `ctrl->write.buffer` to `xengntshr_unshare()` -> `munmap(uninit_ptr, 1 << order)` (`tools/libs/gnttab/linux.c:508-512`). If `malloc()` reused a freed `struct libxenvchan` whose old VMA address was reused for another mapping, `munmap()` unmaps live memory in the dom0 daemon.
- (`shown`) **Uninitialized-pointer dereference and double-free / invalid `free()`**: `io.c:391-392` calls `close_xs_srv(ctrl)` on every `libxenvchan_server_init()` failure before `init_xs_srv()`. Because `ctrl->xs_path` is uninitialized, `close_xs_srv()` (`init.c:309-318`) passes garbage or a stale heap pointer to `xs_rm()` (dereferencing it in `strlen()`, crashing with SIGSEGV if unmapped) and then `free(ctrl->xs_path)`.
- (`inferred`) **Deterministic double-free in dom0 `qubesdb-daemon`**: on reconnect in `init_vchan()` (`db-daemon.c:710, 729`), `libxenvchan_close()` frees `old_ctrl->xs_path` and `old_ctrl`; `libvchan_server_init()` (`qubes-core-vchan-xen/vchan/init.c:54`) immediately allocates the same-sized string `ctrl->xs_path` via `asprintf()`, reusing that tcache chunk, and `libxenvchan_server_init()` (`init.c:338`) reuses `old_ctrl` with stale `xctrl->xs_path` pointing to that chunk. When `init_gnt_srv()` fails, `close_xs_srv()` frees `ctrl->xs_path`, and `libvchan_server_init()` (`qubes-core-vchan-xen/vchan/init.c:68`) frees `ctrl->xs_path` a second time, aborting or corrupting the heap of dom0 `qubesdb-daemon` (note: exhausting dom0's global `xen_gntalloc` limit of 1024 pages also prevents any other dom0 `gntalloc` user from sharing pages until the offending guest unmaps its grants or is destroyed).

### Preconditions under Qubes defaults
- Domain type: any untrusted PVH or HVM AppVM, stub domain, or driver domain that has a dom0 `qubesdb-daemon` process (every VM has one by default) or invokes a dom0 `qrexec-client` vchan server.
- Config / XSM: default Qubes OS 4.3 configuration (XSM off; `xen-gntalloc` loaded in dom0 by `qubes-vmm-xen/xen.modules-load.conf:3`; Linux kernel default `xen_gntalloc.limit = 1024`).
- Could not establish from source alone: whether dom0's live `/sys/module/xen_gntalloc/parameters/limit` is overridden outside the checked Qubes repos (checked `qubes-vmm-xen`, `qubes-core-admin`, `qubes-core-agent-linux`, `qubes-gui-agent-linux`, `qubes-linux-utils`, `qubes-vmm-xen-stubdom-linux`: only AppVMs and Linux stubdoms write `1073741824` to `xen_gntalloc/parameters/limit`; no dom0 script in the checked repos raises it). Also could not establish without a runtime test whether glibc tcache layout in a specific dom0 build places `asprintf()`'s `ctrl->xs_path` identically onto `old_ctrl->xs_path` on every reconnect.

### Decisive observation for a lab test
In dom0 (or a test process linking `libxenvchan.so` and `libvchan-xen.so`), run a `libvchan_server_init(domid, port, 4096, 4096)` cycle where `libvchan_close()` is followed by a second `libvchan_server_init()` whose `xengntshr_share_page_notify()` fails with `ENOSPC` (e.g., `xen_gntalloc` limit reached while a peer retains earlier grants) or whose `xenevtchn_bind_unbound_port()` fails (`ESRCH`). Observe under ASan/Valgrind or glibc malloc checks: (1) `munmap()` invoked on stale/uninitialized `ctrl->read.buffer` and `ctrl->write.buffer` from `libxenvchan_close()` lines 365/368, and (2) `xs_rm()` / `free()` on stale/uninitialized `ctrl->xs_path` from `close_xs_srv()` line 314/318, triggering SIGSEGV or glibc double-free abort instead of a clean `NULL` return.

### Duplicate search
- `git log -L 360,394:tools/libs/vchan/io.c` in `/srv/qubes-lab/repos/xen` (HEAD `dev-qubes`): last commits touching `libxenvchan_close` are `7467ea439d` (Qubes patch `0602`) and `3ab6ea992b` (`tools: remove xenstore entries on vchan server closure`, 2022, which added `close_xs_srv(ctrl)`). **Still unfixed** in upstream Xen `dev-qubes`, `r43`, and `r44`.
- `xsa-history.tsv`: lists `XSA-86` and `XSA-155` for `tools/libs/vchan/io.c`; neither covers `libxenvchan_close`.
- `/srv/qubes-lab/tracker`: **DUPLICATE of open PR `QubesOS/qubes-vmm-xen#224`** ("Fix libxenvchan crash when server init fails", `docs/submissions.md:82`, patch at `work/L3-e2e-ipc/build/xen/0640-tools-libs-vchan-initialize-the-structure-before-err.patch`), which switches `malloc` to `calloc` in `libxenvchan_server_init` / `libxenvchan_client_init` and guards `io.c:364, 367` with `ctrl->read.buffer &&` / `ctrl->write.buffer &&`. (Note: the existing tracker note framed it as `bug:mid` without noting the dom0 `qubesdb-daemon` reconnect + guest-held-grants `gntalloc` exhaustion -> deterministic double-free path.)

### Comparison with `r44`
`diff -u /srv/lanes/xenwave/trees/r43/tools/libs/vchan/io.c /srv/lanes/xenwave/trees/r44/tools/libs/vchan/io.c` and `diff -u` on `init.c` are both empty: `r44` has the exact same code.

### Variants
- `xenidx.py similar r43:tools/libs/vchan/io.c:libxenvchan_close -k 10`:
  - `tools/libs/vchan/init.c:close_xs_srv` (0.8331): checks `if (!ctrl->xs_path) return;`, relies on caller initializing `xs_path` to `NULL` (part of this defect).
  - `tools/console/daemon/io.c:console_close_evtchn` (0.7496): checks `if (con->xce_handle != NULL)` and resets to `NULL` after close; clean.
  - `tools/libs/vchan/init.c:libxenvchan_client_init` (0.7318): explicitly sets `ctrl->ring = NULL; ctrl->event = NULL; ctrl->gnttab = NULL; ctrl->write.order = ctrl->read.order = 0; ctrl->is_server = 0;` (`init.c:425-429`) before any failure path, avoiding the `libxenvchan_close` uninitialized-unmap/free crash, though it still leaves `ctrl->blocking` and `ctrl->server_persist` uninitialized (tracked separately in `X44-0247-04`).
  - `tools/libs/vchan/init.c:libxenvchan_server_init` (0.7171): the caller where `malloc()` leaves `read.buffer`, `write.buffer`, `xs_path`, and `blocking` uninitialized.
- `xenidx.py query --tree r43 "close or cleanup function unmapping buffers or freeing path before checking allocation succeeded" -k 10`:
  - `tools/libs/vchan/io.c:libxenvchan_close` (rank 2, 0.7025) and `init.c:close_xs_srv` (rank 8, 0.6816): this defect.
  - `tools/libs/light/libxl_internal.c:libxl__file_reference_unmap` (rank 5, 0.6842): checks `if (!f->mapped) return 0;` and clears `mapped`/`data`/`size`; clean.
  - `tools/xenstored/posix.c:unmap_xenbus` (rank 3, 0.6963): single `munmap(interface, getpagesize())` called only on mapped xenbus interface; clean.

### Optional features / modes / parameters
- `xen-gntalloc` kernel module loaded in dom0: enabled by default in Qubes (`qubes-vmm-xen/xen.modules-load.conf:3`); guest cannot unload it.
- Dom0 `xen_gntalloc.limit`: Linux default `1024` (`drivers/xen/gntalloc.c:73`); Qubes sets `1073741824` inside AppVMs (`qubes-gui-agent-linux/appvm-scripts/usr/lib/qubes/qubes-gui-agent-pre.sh:31`) and Linux stubdom (`qubes-vmm-xen-stubdom-linux/rootfs/init:15`), not in dom0 in the checked repos (exact live dom0 runtime value `unknown` without querying a live dom0). Guest cannot change the parameter directly, but can consume slots toward the limit by holding foreign grant mappings across `qubesdb-daemon` reconnects.
- Ring size `>= 4096` (`order >= PAGE_SHIFT`): hardcoded in dom0 `qubesdb-daemon` (`4096, 4096`, `db-daemon.c:729`) and `qrexec-client` (`65536, 65536`, `qrexec-client.c:45, 399`); guest cannot change it (only the `xs_path` part triggers for `< 4096` rings, while both `munmap` and `xs_path` trigger for `>= 4096` rings).

### Ratings
- `defect: high` — Uninitialized pointer `munmap()`, `xs_rm()`, and `free()` (and double-free on reconnect) directly on the error path of `libxenvchan_server_init()` -> `libxenvchan_close()`.
- `trigger under Qubes defaults: high` — Any untrusted qube can drive dom0 `qubesdb-daemon` through reconnects (`db-daemon.c:515, 547`) while holding mapped grant pages until dom0 `gntalloc` returns `-ENOSPC` (or exit concurrently with `libvchan_server_init()` to make `init_evt_srv()` fail with `ESRCH`). Note: already has open PR `QubesOS/qubes-vmm-xen#224`.

---

## LEAD X43-0081-02 | tools/libs/vchan/io.c:365 | Qubes patch 0602 calls xengntshr_unshare instead of xengnttab_unmap on client multi-page rings in libxenvchan_close

### Attacker-to-line path
1. An untrusted PVH/HVM AppVM, stub domain, or driver domain runs a vchan server (e.g., `qrexec-agent` using 4096-byte rings, `qubes-gui-agent`, or a compromised stubdom QMP vchan server setting `left_order >= 12` or `right_order >= 12` in its shared `struct vchan_interface`).
2. A dom0 vchan client (`vchan-socket-proxy` at `tools/vchan/vchan-socket-proxy.c:258`, or `qrexec-daemon`, `qubes-guid`, `pacat-simple-vchan` via `qubes-core-vchan-xen/vchan/init.c:235`) calls `libxenvchan_client_init()` -> `init_gnt_cli()` (`tools/libs/vchan/init.c:139-212`).
3. `init_gnt_cli()` reads `ctrl->write.order = ctrl->ring->left_order` and `ctrl->read.order = ctrl->ring->right_order` (lines 151-152, accepting `10..20`), and for any `order >= 12` (`PAGE_SHIFT`) maps the multi-page ring via `xengnttab_map_domain_grant_refs(ctrl->gnttab, ...)` (`init.c:174, 192`).
4. When the connection closes (which the untrusted peer triggers at will by setting `srv_live = 0` and notifying the event channel), dom0 calls `libxenvchan_close(ctrl)` (`tools/libs/vchan/io.c:360-394`), reaching lines 364-369.

### Attacker control, missing checks, and consequences
Quoted code (`tools/libs/vchan/io.c:360-378`, lines 365-366 and 368-369 added by Qubes patch `0602-libvchan-use-xengntshr_unshare-instead-of-munmap-dir.patch`):
```c
void libxenvchan_close(struct libxenvchan *ctrl)
{
	if (!ctrl)
		return;
	if (ctrl->read.order >= PAGE_SHIFT)
		xengntshr_unshare(ctrl->gntshr, ctrl->read.buffer,
				1 << (ctrl->read.order - PAGE_SHIFT));
	if (ctrl->write.order >= PAGE_SHIFT)
		xengntshr_unshare(ctrl->gntshr, ctrl->write.buffer,
				1 << (ctrl->write.order - PAGE_SHIFT));
	if (ctrl->ring) {
		if (ctrl->is_server) {
			ctrl->ring->srv_live = 0;
			xengntshr_unshare(ctrl->gntshr, ctrl->ring, 1);
		} else {
			ctrl->ring->cli_live = 0;
			xengnttab_unmap(ctrl->gnttab, ctrl->ring, 1);
		}
	}
```
And `tools/include/libxenvchan.h:70-75`:
```c
struct libxenvchan {
	/* Mapping handle for shared ring page */
	union {
		xengntshr_handle *gntshr; /* for server */
		xengnttab_handle *gnttab; /* for client */
	};
```

What the attacker controls:
- In client mode (`ctrl->is_server == 0`), the untrusted vchan server chooses `left_order` and `right_order` (`12..20`), forcing `ctrl->read.order >= PAGE_SHIFT` and/or `ctrl->write.order >= PAGE_SHIFT`, and can trigger `libxenvchan_close()` by clearing `srv_live = 0`.

Consequences:
- (`shown`) **Union type confusion and wrong grant unmap API**: lines 364-369 do not check `ctrl->is_server` (unlike lines 371-377). When `ctrl->is_server == 0`, `ctrl->gntshr` actually holds the client's `xengnttab_handle *` (`ctrl->gnttab`), and `read.buffer`/`write.buffer` were mapped via `xengnttab_map_domain_grant_refs()`, yet `xengntshr_unshare()` is called instead of `xengnttab_unmap()`.
- (`shown`) **Behavior on Qubes Linux dom0**: in `tools/libs/gnttab/linux.c:508-512`, `osdep_gntshr_unshare()` ignores its `xgs` argument and runs only `munmap(start_address, count * XC_PAGE_SIZE)`, skipping `IOCTL_GNTDEV_GET_OFFSET_FOR_VADDR` and `IOCTL_GNTDEV_UNMAP_GRANT_REF` (`linux.c:191-231`). In Linux `drivers/xen/gntdev.c:511-521, 613-629`, `munmap()` triggers `gntdev_vma_close()` -> `gntdev_put_map()`, and the immediately following `xengnttab_close(ctrl->gnttab)` at `io.c:389` closes `/dev/xen/gntdev` (`gntdev_release()` drains `priv->maps`), so on Linux dom0 there is no crash and no permanent grant leak.
- (`shown`) **Behavior on non-Linux/stub platforms**: on backends built with `tools/libs/gnttab/gntshr_unimp.c:49-52` (where `gnttab` is supported without `gntshr`), `xengntshr_unshare()` unconditionally calls `abort()`, terminating the client process.

### Preconditions under Qubes defaults
- Domain type: any untrusted PVH/HVM AppVM, stub domain, or driver domain acting as vchan server to a dom0 client (`qrexec-daemon`, `qubes-guid`, `pacat-simple-vchan`, `vchan-socket-proxy`), with `left_order >= 12` or `right_order >= 12`.
- Config / XSM: default Qubes OS 4.3 Linux dom0 (XSM off). Qubes patch `0602` is applied in both `r43` and `r44`.
- Could not establish: none; Linux `osdep_gntshr_unshare`, `osdep_gnttab_unmap`, and `gntdev_release` were all verified directly in source.

### Decisive observation for a lab test
Attach `ltrace`/`strace` to a dom0 vchan client (such as `vchan-socket-proxy` connecting to a server with `left_order = 12` or `qrexec-daemon` closing a VM's control vchan) during `libxenvchan_close()`. Observe `xengntshr_unshare()` being called with the client's `xengnttab_handle *` (and no `IOCTL_GNTDEV_UNMAP_GRANT_REF` for `read.buffer`/`write.buffer`) followed by `xengnttab_unmap()` for `ctrl->ring` and `xengnttab_close()` cleaning up on fd close.

### Duplicate search
- `git log -L 360,394:tools/libs/vchan/io.c` in `/srv/qubes-lab/repos/xen`: commit `7467ea439d` (`libvchan: use xengntshr_unshare instead of munmap directly`, Qubes-only patch `0602`). Still present in `dev-qubes`, `r43`, and `r44`.
- `xsa-history.tsv`: no XSA covers this.
- `/srv/qubes-lab/tracker`: **DUPLICATE of tracker item `LXV-09(b)`** (`audit/tcb/linux-xen-vchan-qemu-tcb.md:37, 204`; `audit/tcb/README.md:87`). Not fixed by PR `QubesOS/qubes-vmm-xen#224` (`0640` patch only adds `ctrl->read.buffer &&` / `ctrl->write.buffer &&`, keeping `xengntshr_unshare` unconditionally).

### Comparison with `r44`
`diff -u` between `r43` and `r44` `tools/libs/vchan/io.c` is empty: `r44` carries the exact same Qubes patch `0602` (`io.c:364-369`).

### Variants
- `xenidx.py similar r43:tools/libs/vchan/io.c:libxenvchan_close -k 10` and `grep -rn xengntshr_unshare /srv/lanes/xenwave/trees/r43/tools/`:
  - `tools/libs/vchan/io.c:373`: properly guarded by `if (ctrl->is_server)`, using `xengnttab_unmap` in the `else` branch (line 376).
  - `tools/libs/vchan/init.c:130, 132`: inside `init_gnt_srv()` (server-only); clean.
  - `tools/libs/vchan/init.c:204, 207`: inside `init_gnt_cli()` (client-only), properly calls `xengnttab_unmap()`; clean.
- `xenidx.py query --tree r43 "unshare or unmap grant pages on server and client teardown" -k 8`: returned hypervisor `mem_sharing_*`, `xenoprof`, and `ioreq` helpers; no other tools-side `xengntshr_unshare` / `xengnttab_unmap` confusion found.

### Optional features / modes / parameters
- Qubes patch `0602-libvchan-use-xengntshr_unshare-instead-of-munmap-dir.patch`: applied by default in Qubes `xen.spec.in` (`r43` and `r44`); guest cannot change it.
- Ring order `>= 12`: chosen by the vchan server (`left_order`/`right_order` in `struct vchan_interface`); an untrusted peer server can always set it to `12..20`.

### Ratings
- `defect: medium` — Clear API/type confusion in Qubes patch `0602` calling `xengntshr_unshare()` with a `xengnttab_handle *` on client multi-page rings, though benign on Linux because `osdep_gntshr_unshare()` ignores `xgs` and `xengnttab_close()` cleans up `/dev/xen/gntdev` immediately after.
- `trigger under Qubes defaults: high` — Hit on every normal dom0 vchan client teardown for any multi-page ring (`order >= 12`), including standard Qubes `qrexec-agent` (`4096` bytes) and any peer server setting `order >= 12`, though with no demonstrated security impact on Linux dom0.

---

## LEAD X43-0081-03 | tools/libs/vchan/io.c:266 | libxenvchan_write adds unchecked -1 return from do_send to size_t pos, underflowing pos to SIZE_MAX

### Attacker-to-line path
1. A dom0 caller invokes `libxenvchan_write(ctrl, data, size)` with `ctrl->blocking == 1` — either via `qubes-core-vchan-xen/vchan/io.c:232` (when `!ctrl->death_xs`) or `249` (for each chunk), or via `tools/vchan/vchan-socket-proxy.c:108, 555` if uninitialized `ctrl->blocking` is `1` (as documented in `X44-0247-04`).
2. `libxenvchan_write()` (`tools/libs/vchan/io.c:254-282`) enters the `if (ctrl->blocking)` loop (lines 259-273), checks `avail = fast_get_buffer_space(ctrl, size - pos)` (line 262), clamps `avail`, and calls `do_send(ctrl, data + pos, avail)` (line 266).
3. `do_send()` (`tools/libs/vchan/io.c:213-231`) copies `avail` bytes into `wr_ring(ctrl)`, increments `wr_prod(ctrl)`, and calls `send_notify(ctrl, VCHAN_NOTIFY_WRITE)` (line 228).
4. If the peer set `VCHAN_NOTIFY_WRITE` in `srv_notify`/`cli_notify` (`io.c:108-110`) and `xenevtchn_notify(ctrl->event, ctrl->event_port)` returns non-zero (`-1`), `do_send()` returns `-1` (`io.c:229`).
5. `libxenvchan_write()` line 266 adds that `-1` directly to `size_t pos` without checking for `< 0`.

### Attacker control, missing checks, and consequences
Quoted code (`tools/libs/vchan/io.c:254-274` and `213-231`):
```c
int libxenvchan_write(struct libxenvchan *ctrl, const void *data, size_t size)
{
	int avail;
	if (!libxenvchan_is_open(ctrl))
		return -1;
	if (ctrl->blocking) {
		size_t pos = 0;
		while (1) {
			avail = fast_get_buffer_space(ctrl, size - pos);
			if (pos + avail > size)
				avail = size - pos;
			if (avail)
				pos += do_send(ctrl, data + pos, avail);
			if (pos == size)
				return pos;
			if (libxenvchan_wait(ctrl))
				return -1;
			if (!libxenvchan_is_open(ctrl))
				return -1;
		}
	} else {
...
```
```c
static int do_send(struct libxenvchan *ctrl, const void *data, size_t size)
{
...
	if (send_notify(ctrl, VCHAN_NOTIFY_WRITE))
		return -1;
	return size;
}
```

What the attacker controls:
- The peer controls `srv_notify`/`cli_notify` (`VCHAN_NOTIFY_WRITE` bit), `wr_cons`/`wr_prod` (to control `avail`), `cli_live`/`srv_live` (keeping `is_open` non-zero), and event-channel notifications (to unblock `libxenvchan_wait()` at line 269).
- However, on Linux (`tools/libs/evtchn/linux.c:69-77` and `drivers/xen/evtchn.c:837-852`), `xenevtchn_notify()` executes `ioctl(fd, IOCTL_EVTCHN_NOTIFY, &notify)`, which only returns an error if `copy_from_user` fails (`-EFAULT`), `fd` is invalid (`-EBADF`), or `find_evtchn(u, notify.port)` is NULL (`-ENOTCONN`, local port unbound). `notify_remote_via_evtchn()` returns `void`, and in Xen `xen/common/event_channel.c:856-858` `evtchn_send()` returns `0` even when the remote domain unbound the port (`ECS_UNBOUND`). Thus a remote peer cannot make `xenevtchn_notify()` return `-1` on a healthy Linux dom0 handle.

Consequences (if `do_send()` returns `-1` when `ctrl->blocking == 1`):
- (`shown`) **Unsigned underflow of `size_t pos`**: at `io.c:266`, adding `int` `-1` to `size_t pos = 0` sign-extends `-1` to `SIZE_MAX` (`0xffffffffffffffff` on x86_64; verified in GCC 13.3 `-O2` assembly: `cltq; addq %rax, %r13`). If `pos > 0`, `pos` moves backward by 1 byte.
- (`shown`) **Out-of-bounds read before `data` copied to peer-visible ring**: if `libxenvchan_wait()` returns `0` and `libxenvchan_is_open()` remains non-zero, on the next iteration `data + pos` evaluates to `data - 1` (`leaq (%r12,%r13), %rsi`), passing memory immediately preceding the caller's buffer to `do_send()`, which copies it into `wr_ring(ctrl)` readable by the peer.
- (`shown`) **Bypass of `do_send()` ring-size precondition (`XSA-86` class overflow in `wr_ring`)**: when `pos == SIZE_MAX`, even if `avail == 0`, `pos + avail > size` (`SIZE_MAX > size`) is true at `io.c:263`, so line 264 sets `avail = size - pos = size + 1` (verified in GCC `-O2` assembly at `.L98`/`.L77`). When `size >= wr_ring_size(ctrl)`, `avail` exceeds `wr_ring_size(ctrl)` and is passed to `do_send(ctrl, data - 1, avail)`, violating `do_send()`'s `size <= wr_ring_size(ctrl)` precondition and overflowing `wr_ring(ctrl)` in the second `memcpy()` at `io.c:224`.

### Preconditions under Qubes defaults
- Domain type: any untrusted peer talking to a dom0 process calling `libxenvchan_write()` with `ctrl->blocking == 1`.
- Additional precondition not met by a remote guest alone under Qubes Linux dom0 defaults: `xenevtchn_notify()` must fail (`-1`), which on Linux `drivers/xen/evtchn.c:837-852` requires a local event-channel fd/port failure (`-ENOTCONN`/`-EBADF`/`-EFAULT`) rather than remote peer state. (On Mini-OS, `tools/libs/evtchn/minios.c:167-175` propagates negative `notify_remote_via_evtchn()` hypercall errors, though Qubes dom0 runs Linux.)
- Could not establish: whether any non-standard dom0 caller concurrently closes or unbinds `ctrl->event` while another thread is inside `libxenvchan_write()` (Qubes daemons are single-threaded per vchan handle).

### Decisive observation for a lab test
Invoke `libxenvchan_write(ctrl, buf, size)` with `ctrl->blocking = 1` and a mocked/stubbed `xenevtchn_notify()` that returns `-1` once on the first call (`pos == 0`) while keeping `is_open` non-zero and `libxenvchan_wait()` returning `0`. Observe under ASan/UBSan or debugger that `pos` becomes `SIZE_MAX`, the next iteration computes `avail = size + 1` (even when `fast_get_buffer_space()` returned `0`), and `do_send()` reads `buf - 1` (ASan heap/stack-buffer-underflow) and overflows `wr_ring(ctrl)` when `size >= wr_ring_size(ctrl)`.

### Duplicate search
- `git log -L 254,282:tools/libs/vchan/io.c` in `/srv/qubes-lab/repos/xen` (HEAD `dev-qubes`): unchanged since the initial commit `1a16a3351f` (2011). **Still unfixed** in upstream Xen `dev-qubes`, `r43`, and `r44`.
- `xsa-history.tsv`: `XSA-86` (`2efcb0193bf3`) and `XSA-155` (`7d66a4ba695a`) touched `tools/libs/vchan/io.c` but did not touch `libxenvchan_write()`.
- `/srv/qubes-lab/tracker`: **DUPLICATE of tracker item `LXV-09(c)`** (`audit/tcb/linux-xen-vchan-qemu-tcb.md:37, 205`; `audit/tcb/README.md:87`, also cross-referenced in `work/XF44-0247/FINDINGS.md:247`).

### Comparison with `r44`
`diff -u` between `r43` and `r44` `tools/libs/vchan/io.c` is empty: `r44` has the exact same code at `io.c:265-266`.

### Variants
- `xenidx.py similar r43:tools/libs/vchan/io.c:libxenvchan_write -k 10`:
  - `tools/libs/vchan/io.c:libxenvchan_send` (0.9352), `libxenvchan_read` (0.8339), `libxenvchan_recv` (0.8042): return `do_send()` / `do_recv()` directly without accumulating into a `pos` counter; clean.
  - `tools/vchan/vchan-socket-proxy.c:vchan_wr` (0.8307): checks `if (ret < 0)` (`vchan-socket-proxy.c:109`) before subtracting `ret` from `insiz`; clean.
  - `tools/xenstored/domain.c:writechn` (0.7364): checks `check_indexes()` returning `-1`, ignores `xenevtchn_notify()` return and returns `len`; clean.
  - `tools/vchan/node.c:libxenvchan_write_all` (manual check of in-tree caller, `node.c:40-53`): checks `if (ret <= 0) exit(1);` before `written += ret;`; clean.
- `xenidx.py query --tree r43 "blocking ring buffer write loop sending chunks and accumulating bytes written" -k 8`:
  - Top hits were `io.c` functions (`wr_ring`, `libxenvchan_write`, `do_send`, `libxenvchan_send`, `wr_ring_size`), `tools/xenstored/domain.c:writechn`, `tools/vchan/vchan-socket-proxy.c:vchan_wr`, and `tools/console/daemon/io.c:buffer_append` (checked lines 309-350: single-chunk read from ring with `xen_mb()` before bounds check; clean). No other variant of the `pos += do_send(...)` bug found in `r43`.

### Optional features / modes / parameters
- `ctrl->blocking == 1`: set explicitly to `1` by default in `qubes-core-vchan-xen/vchan/init.c:59` (`libvchan_server_init`), set via caller argument in `libvchan_client_init_async_finish()` (`vchan/init.c:240`), and left uninitialized in `vchan-socket-proxy` (`X44-0247-04`). Note that `qubes-core-vchan-xen/vchan/io.c:231-254` (`libvchan_write`) invokes `libxenvchan_write()` in blocking mode directly when `!ctrl->death_xs`, and calls `libxenvchan_write(xenvchan, ..., space)` with `blocking == 1` even when `ctrl->death_xs` is set. Guest cannot force `xenevtchn_notify()` to fail on Linux dom0.

### Ratings
- `defect: high` — Unchecked `-1` error return from `do_send()` added to `size_t pos` causes integer underflow to `SIZE_MAX`, an out-of-bounds read at `data - 1` into the shared ring, and (when `size >= wr_ring_size`) a ring buffer overflow in `do_send()`'s second `memcpy()`.
- `trigger under Qubes defaults: low` — On Linux dom0, `IOCTL_EVTCHN_NOTIFY` (`drivers/xen/evtchn.c:837-852`) does not propagate hypervisor send errors and never fails due to remote peer actions on a locally bound event channel port.
