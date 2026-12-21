## X44-0246-01 | tools/libs/vchan/init.c:338 | duplicate QubesOS/qubes-vmm-xen#224

**Code.** `libxenvchan_server_init()` allocates its structure with `malloc()` (init.c:338) and sets `ring`, `event`, `is_server`, `server_persist`, both ring orders and `gntshr` (342-363), but not `read.buffer`, `write.buffer` or `xs_path`. Three error exits reach `libxenvchan_close()` with those fields unset: `init_evt_srv()` failing (369), and the first page share in `init_gnt_srv()` failing (80-85), which jumps to `out` before the order reset at 131-136. `libxenvchan_close()` then unshares the two buffer pointers when an order is a page or more (io.c:364-369, the case for Qubes' 4096-byte rings) and calls `close_xs_srv()` (io.c:391-392), which passes the unset `xs_path` to `xs_rm()` and `free()` (init.c:305-318). `init_xs_srv()` sets `xs_path` as its first step (init.c:253), so only the earlier exits are affected.

**Reach.** dom0 daemons that act as vchan server towards a qube, through Qubes' libvchan wrapper: `qrexec-client` for dom0-to-qube calls and `qubesdb-daemon`. The failing steps are local to dom0: `xenevtchn_bind_unbound_port()` allocates a dom0 port and Xen does not look up the remote domain there (event_channel.c:319-362), so a qube that dies during setup does not make it fail. What makes it fail is dom0 running out of event channels or of grant entries. Whether a qube can drive dom0 to that point is not shown here.

**Effect.** The dom0 process that was setting up the server frees or unmaps a stale heap value. PR #224's proof shows a SIGSEGV in `qrexec-client` when grant sharing is made to fail.

**Verdict.** Already reported and fixed in our open PR QubesOS/qubes-vmm-xen#224 (patch 0630: `calloc()` plus unsharing only buffers that were set up), tracker advisory 31 item 2. My reading of the code agrees with it: a real defect whose trigger is dom0 resource exhaustion.

**Newer code.** Identical in r43 and dev-qubes; no XSA has touched init.c (xsa-history.tsv).

## X44-0246-02 | tools/libs/vchan/init.c:416 | duplicate R/RESUBMIT-CODE-vmm-xen-w2/tracker-notes/libxenvchan-blocking-unset.md

**Code.** Neither init function sets the one-bit `blocking` field of the `malloc()`ed structure (init.c:338-346 and 416-429). `libxenvchan_send()`, `_write()`, `_recv()` and `_read()` all branch on it (io.c:245, 259, 321, 340), so a stale 1 bit turns a non-blocking caller into a blocking one.

**Reach.** Qubes' libvchan wrapper sets `blocking` after init, so qrexec and QubesDB are not affected. The dom0 caller that never sets it is `vchan-socket-proxy`, which libxl starts for every Linux stub domain's QMP socket (libxl_dm.c `spawn_qmp_proxy`). Which value it gets depends on what the allocator returns for the structure; X44-0247-04 looks at that.

**Effect.** With the bit set, the proxy blocks in `libxenvchan_wait()` inside a read or write instead of returning to its `select()` loop, and a stub domain that stops consuming can hold it there. That stalls QMP for that one domain only; libxl gives up on a QMP command after 10 s (`LIBXL_QMP_CMD_TIMEOUT`).

**Verdict.** Already in the tracker as a non-security note, which also says #224's revision zeroes only the server side. My reading: code-note.

**Newer code.** Identical in r43 and dev-qubes.

## X44-0246-03 | tools/libs/vchan/io.c:266 | duplicate tracker audit/tcb/linux-xen-vchan-qemu-tcb.md LXV-09 item 3

**Code.** In the blocking branch of `libxenvchan_write()`, `pos += do_send(ctrl, data + pos, avail)` (io.c:266) adds the result without checking it. `do_send()` returns -1 when `send_notify()` fails (io.c:228-229), after it has already copied the data and advanced the producer index (218-227). `pos` then drops by one, from 0 to `SIZE_MAX`, and the next round sends from `data + pos`, which repeats data and reads one byte in front of the caller's buffer.

**Reach.** None from a peer. `send_notify()` fails only when `xenevtchn_notify()` does (io.c:103-113). On Linux that is `IOCTL_EVTCHN_NOTIFY` (tools/libs/evtchn/linux.c:69-77), which returns `-ENOTCONN` only for a port that is not bound in this process's evtchn file and ignores the hypercall's result (Linux drivers/xen/evtchn.c:562-577, include/xen/events.h:79-83). A peer that closes its end leaves the local port in that table, so the notify still returns 0. The loop also needs `blocking` set.

**Verdict.** A latent missing check that no domain can trigger, so code-note. The tracker already lists it with the one-line fix (LXV-09 item 3).

**Newer code.** Identical in r43 and dev-qubes. XSA-86 and XSA-155 touched io.c but not this line.

## X44-0246-04 | tools/libs/vchan/io.c:365 | refuted

**Code.** Qubes patch 0602 changed the data-ring release in `libxenvchan_close()` from `munmap()` to `xengntshr_unshare(ctrl->gntshr, ...)` for both roles (io.c:364-369). For a client the handle union holds the `gnttab` member (libxenvchan.h:72-75), so a client passes a grant-table handle where a grant-share handle is expected.

**Why there is no defect in Qubes' builds.** On Linux, `osdep_gntshr_unshare()` ignores the handle and is a plain `munmap(start, count * 4096)` (tools/libs/gnttab/linux.c:508-512), which is exactly what the code did before the patch. The client's gntdev mappings are released when `xengnttab_close()` closes the per-connection gntdev handle a few lines later (io.c:386-389). dom0 and Qubes' stub domains run Linux; only a MiniOS build, which Qubes does not use for libxenvchan clients, would take the handle seriously. The tracker lists the cleanup as LXV-09 item 2.

**Newer code.** The same in r43 (patch 0602) and dev-qubes.
