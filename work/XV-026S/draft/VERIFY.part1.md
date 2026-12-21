## X44-0245-01 | tools/libs/light/libxl_xshelp.c:68 | code-note

**Code.** `libxl__xs_writev_perms()` writes each key with `xs_write()` and then sets the given permissions on that key's own path only (libxl_xshelp.c:60-73, the permission call at 68-69). When a key contains a `/`, dom0's write creates the missing middle node, and xenstored's `construct_node()` gives every node it creates a copy of its parent's permissions; only an unprivileged writer becomes the owner (core.c:1478-1484). For device frontends other than console 0 and vuart, the parent is the frontend directory, which `libxl__device_generic_add()` gives to the frontend domain (frontend_perms, libxl_device.c:188-191, 236-240). So the middle node is owned by the frontend, while only the leaf gets the read-only permissions.

The only caller that passes such keys is vdispl: `<i>/resolution` and `<i>/unique-id` (libxl_vdispl.c:75-79). The frontend can remove `<i>`, because XS_RM checks write permission only on the node it removes (core.c:1766) and `rm_node()` deletes the subtree without per-child checks (core.c:1691-1747). It can then create `<i>/...` again with its own values, since the frontend directory above it is its own. This is what the read-only keys exist to stop. For keys without a `/` the protection holds: the frontend can delete its whole frontend directory, but it cannot create it again, because `/local/domain/<domid>/device` is dom0-owned by default (`xend_suspend_evtchn_compat` false, libxl_create.c:89, 893-896).

**Reach under Qubes.** None. Qubes never creates vdispl devices: its libvirt template (`qubes-core-admin/templates/libvirt/xen.xml`) has none, and libvirt's libxl driver (`libxl_conf.c`, `libxl_domain.c`, `libxl_driver.c` on libvirt master) has no vdispl code at all. Every `ro_front` key that Qubes devices use (vif `mtu`, console `name`, `limit`, `type`, `output`, `tty`, `port`, `ring-ref`) has no `/`.

**Effect.** Where vdispl is used, the frontend can replace the connector id and resolution that the display backend and dom0's `libxl_device_vdispl_getinfo()` read (libxl_vdispl.c:111-118).

**Verdict.** A real gap in the helper that only a dom0 configuration Qubes never uses exposes, so code-note.

**Newer code and earlier reports.** libxl_xshelp.c is identical in r43 and dev-qubes (`119f9b8f47`). It was introduced by XSA-57 (`28d386fc4341`, xsa-history.tsv). XF44-0217's checklist (tracker work/XF44-0217/CHECKLIST.md:89) noted the nested vdispl keys in passing without a lead, and XV-022 refuted the NULL `unique-id` twin (V-022-03) for the same reason, no vdispl in Qubes. No tracker item covers it.

## X44-0245-02 | tools/libs/light/libxl_xshelp.c:62 | duplicate X44-0214-01

**Code.** `libxl__xs_writev_perms()` skips every entry whose value is NULL (libxl_xshelp.c:62), also when it was asked to set read-only permissions. A NULL read-only frontend entry therefore leaves no node, and for a frontend directory owned by the frontend (every device except console 0 and vuart, libxl_device.c:232-240) the frontend can create that node itself. The NULL values that reach this call with permissions set are the stub domain's console 2 `output` on a normal start (libxl_console.c:335 with libxl_dm.c:2342-2346) and a vdispl connector without `unique_id` (libxl_vdispl.c:78; xl always fills it, xl_parse.c:839).

**Reach under Qubes.** None. With no serial port in the HVM config, Qubes' patch makes `spawn_stub_launch_dm()` create console 0 only (`num_console = 1`, libxl_dm.c:2312), and the Qubes libvirt template has no serial device. Console 0 always has an `output` value. Qubes never creates vdispl devices (see X44-0245-01). And Qubes no longer forces a dom0 QEMU to serve stub-domain consoles (`need_qemu`, libxl_dm.c:2367), so nothing in dom0 would read a console 2 `output`.

**Verdict.** This is the callee side of the same gap that X44-0214-01 reported from the caller (XF44-0214/FINDINGS.md:3, second review XV-022: code-note). My reading of the code agrees: code-note.

**Newer code.** Identical in r43 and dev-qubes. The NULL skip predates XSA-57, which added the permission argument without changing it.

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

Common reach for X44-0247-01 to -07: libxl starts one `vchan-socket-proxy` in dom0 per HVM qube with a Linux stub domain, in client mode, with `--state-path=...`, `--reconnect-marker=1` and the vchan path `<dm dom_path>/device-model/<guest>/qmp-vchan` (libxl_dm.c:2424-2427). The vchan server and everything in the shared ring belong to the stub domain, which counts as untrusted here because a guest that compromises its QEMU controls it. The other end of the proxy is libxl's own QMP socket in dom0, which only libxl writes. Each qube has its own proxy, and libxl abandons a QMP command after `LIBXL_QMP_CMD_TIMEOUT` (10 s). A compromised stub domain is already the QMP server for its qube, so whatever it sends on that channel is under its control anyway.

## X44-0247-01 | tools/vchan/vchan-socket-proxy.c:286 | needs-lab

**Code.** When `data_loop()` finds the vchan closed after an event (`libxenvchan_is_open()` reads `srv_live`, which the stub domain writes), it flushes `outbuf`, closes libxl's socket and calls `discard_buffers()` (vchan-socket-proxy.c:327-339). That function loops `while (libxenvchan_data_ready(ctrl))` and reads up to 8192 bytes per round (286-291, BUFSIZE at 89). Nothing in the loop waits or checks for progress. The ready count is `rd_prod - rd_cons` from the shared ring page (io.c:119-128), and the stub domain can write both indexes. On a closed vchan `libxenvchan_read()` still copies whatever the count allows (io.c:330-337), and `do_recv()` sends a notification only if the peer asked for one (io.c:302-305). So the loop runs for as long as the stub domain keeps the count between 1 and the ring size. It needs no event-channel notification, only stores to the shared page. The client accepts a read ring of up to 1 MiB (`MAX_RING_SHIFT` 20, init.c:70 and 157), and the stub domain picks the size as vchan server. One store that sets the count to a full 1 MiB ring makes dom0 copy 1 MiB in 128 rounds. When the count drops to 0 the loop ends and the proxy waits for the next libxl connection (vchan-socket-proxy.c:561-568). If the count drops to 0 between the two calls, `libxenvchan_read()` returns -1 and the proxy exits (289).

**Reach.** The stub domain of any HVM qube with a Linux stub domain. It can mark the vchan closed at any time and controls both ring indexes.

**Effect.** One dom0 process per such qube spins on a dom0 vCPU for as long as its stub domain keeps the count above 0. That CPU time is dom0's, so caps or weights set for the qube don't limit it. How much CPU the stub domain must spend to keep the loop going depends on the ring size and on timing: each refill is one store, while dom0's copy of a full ring takes much longer. The code doesn't show whether the stub domain can keep dom0 busy at a small fraction of its own CPU, so only a test can size the effect.

**Why this differs from XV-035's code-note on the r43 copy (X43-0082-01).** That verdict, and this lane's first draft, looked only at the qube's own QMP channel. The drain loop is the one place in the proxy where the stub domain sets dom0's CPU use through memory stores alone. Every other loop is paced by libxl's socket or by one event-channel notification per round, the same as any event channel (see X44-0247-02).

**Newer code and earlier reports.** Identical in r43 and dev-qubes. Upstream staging matches r44 except for Qubes patch 0607. No XSA has touched the file, and no tracker item covers the loop.

**What a test should observe.** Run the proxy in dom0 against a test vchan server in a lab domain that offers a 1 MiB read ring, marks the vchan closed, and then keeps `rd_prod - rd_cons` above 0 with plain stores at several refill rates. Over the same interval, record the proxy's CPU time and the server domain's CPU time (for example with `xentop` and the proxy's `/proc/<pid>/stat`). Also check that the proxy leaves the loop once the count stays at 0.

## X44-0247-02 | tools/vchan/vchan-socket-proxy.c:353 | code-note

**Code.** When libxl's socket reaches EOF with bytes still in `inbuf`, `data_loop()` runs `while (insiz) { vchan_wr(); libxenvchan_wait(); }` (vchan-socket-proxy.c:350-356). `libxenvchan_wait()` blocks until the peer signals the event channel (io.c:199-206). It is called even when the write just emptied `inbuf`, so the proxy then waits for a notification it may never get. A stub domain that keeps the ring full holds the proxy there forever, or, by signalling without consuming, keeps it going round the loop.

**Effect.** That qube's proxy stops accepting new libxl connections, so its QMP commands time out after 10 s each until the qube is destroyed (libxl kills the proxy then). Spinning needs one notification from the stub domain per round.

**Verdict.** code-note, for the same reasons as X44-0247-01.

**Newer code and earlier reports.** Identical in r43 and dev-qubes. The r43 copy is X43-0082-02 (XV-035: code-note). No tracker item.

## X44-0247-03 | tools/vchan/vchan-socket-proxy.c:377 | duplicate tracker advisory 31 item 3

**Code.** The reconnect marker is meant for the server end: the dom0 client sends it once after connecting (vchan-socket-proxy.c:550-557) so the stub-side proxy knows a new session started. But `data_loop()` scans incoming data for the marker in both modes (377-400). In dom0 a `0x01` byte from the stub domain makes the proxy close libxl's socket twice (`input_fd` and `output_fd` are the same accepted descriptor, 395-398) and keep the bytes after the marker in `outbuf`. `main()` never clears `insiz` or `outsiz` between sessions (558-569), so those bytes, and anything left over when libxl closed its socket (350-362), go to the next libxl connection.

**Effect.** The stub domain can cut a libxl QMP session short or put bytes at the start of the next one. It is the QMP server for that qube anyway, so it can already send libxl anything on that channel. The second `close()` gets EBADF because the proxy has no other thread that could reuse the number in between.

**Verdict.** Already documented as advisory 31 item 3, with the fix `patches/verified/userspace-c/m2-04-xen-419-vchan-socket-proxy.patch`; the advisory records it as not sent because it has no impact. My reading agrees: code-note.

**Newer code.** The marker comes from Qubes patch 0607 (0609 on r43); the code is identical in r43 and dev-qubes.

## X44-0247-04 | tools/vchan/vchan-socket-proxy.c:546 | duplicate R/RESUBMIT-CODE-vmm-xen-w2/tracker-notes/libxenvchan-blocking-unset.md

**Code.** The proxy never sets `ctrl->blocking`, and `libxenvchan_client_init()` leaves it as `malloc()` found it (X44-0246-02). The lead adds where the value comes from. `connect_vchan()` frees the watch event right before `libxenvchan_client_init()` allocates the structure (vchan-socket-proxy.c:257-258). The structure is 88 bytes with `blocking` as bit 2 of byte 28 (libxenvchan.h:70-94). A watch event is one block of 16 bytes of pointers followed by the path and token (xs.c:1194-1202). For the child nodes the stub domain writes (`.../qmp-vchan/ring-ref` or `/event-channel`, with two-digit domids or more), that block falls in the same 96-byte glibc bin as the structure, and its byte 28 is the `n` of `/local/domain`, which has bit 2 set. So the proxy probably runs in blocking mode on its first connection, and a reused structure keeps that value on later ones. I did not run it; this is from the layout only.

**Effect.** In blocking mode `libxenvchan_write()` waits for ring space instead of returning to `select()` (io.c:259-273), so a stub domain that stops consuming holds the proxy inside a write. That is the same stall as X44-0247-02, for the same qube only. The `do_send()` error path it would open (X44-0246-03) is not reachable from a peer.

**Verdict.** The unset flag is already in the tracker note and advisory 31 item 2. The heap-reuse detail makes it likelier in practice but does not change the effect: code-note.

**Newer code.** Identical in r43 and dev-qubes. The r43 copy is X43-0082-04 (XV-035: duplicate of the same note).

## X44-0247-05 | tools/vchan/vchan-socket-proxy.c:364 | duplicate tracker advisory 31 item 3

**Code.** `read()` on libxl's non-blocking socket can return -1 with EAGAIN; the code then skips the exit (346) and runs `if (ret) insiz += ret;` (364-365), which takes `insiz` from 0 to -1. `vchan_wr()` then passes `(size_t)-1` to `libxenvchan_write()`, which sends up to a ring's worth of bytes from `inbuf` and beyond, and the following `memmove()` gets a negative length (106-118).

**Reach.** Not from the stub domain. The socket is an accepted AF_UNIX stream from libxl in dom0 with a single reader, and nothing a domain controls makes `read()` return EAGAIN after `select()` reported it readable.

**Verdict.** Already documented as advisory 31 item 3 (ASan-shown with a second local reader), with a kit held as JUDGE-QUEUE `XKe2e2-xen-xen-vchan-socket-proxy-eagain`. My reading: a real defect only a dom0-local condition can trigger, code-note.

**Newer code.** Identical in r43 and dev-qubes.

## X44-0247-06 | tools/vchan/vchan-socket-proxy.c:127 | code-note

**Code.** The proxy never ignores SIGPIPE, and `socket_wr()` uses `write()` (vchan-socket-proxy.c:121-133); libxl starts it with SIGPIPE at its default (`libxl__exec`). So when the stub domain sends data after libxl has closed its socket, for example after a QMP timeout, the write kills the proxy. On vchan close, `while (outsiz) socket_wr(...)` (332-333) spins on EAGAIN while libxl's socket buffer is full. Every failed vchan read or write also ends the process with `exit(1)` (111, 374).

**Effect.** The qube's proxy ends and its later QMP connections fail. The spin lasts only while libxl keeps its socket open without reading, which libxl does not do while it waits for a reply. No effect beyond that qube's own QMP channel, which the stub domain already serves.

**Verdict.** code-note.

**Newer code and earlier reports.** Identical in r43 and dev-qubes. The r43 copy is X43-0082-06 (XV-035: code-note).

## X44-0247-07 | tools/vchan/vchan-socket-proxy.c:555 | code-note

**Code.** If writing the one-byte reconnect marker does not return 1 (vchan closed, or no ring space in non-blocking mode, both set by the stub domain), `main()` leaves its loop with `break` while `ret` is still 0 (vchan-socket-proxy.c:550-557, 498, 581), so the proxy exits with status 0.

**Effect.** The proxy for that qube ends, which the stub domain can also cause in the ways listed under X44-0247-06. The exit status only changes what a log shows.

**Verdict.** code-note.

**Newer code and earlier reports.** The marker code is Qubes patch 0607 (0609 on r43); identical in r43 and dev-qubes. The r43 copy is X43-0082-07 (XV-035: code-note).
