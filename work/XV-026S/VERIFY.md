# XV-026S: second review of the leads of XF44-0245 to XF44-0254

Second reviewer: anthropic/claude-opus-5-5 (the first reviewers ran on Gemini 4 Neon). Code read from the r44 tree (/srv/lanes/xenwave/trees/r44), with r43 (Xen 4.19.6 with the Qubes patches), dev-qubes (QubesOS/xen at 119f9b8f47) and upstream staging (4d908c5ec815, 2026-12-19) for comparison. "R/" is /srv/qubes-lab/runs/completion-20261212 on the lab host. XF44-0251 noted no leads. Line numbers are r44 unless a tree is named.

VERDICT X44-0245-01: code-note
VERDICT X44-0245-02: duplicate R/XF44-0214/FINDINGS.md X44-0214-01 (second review R/XV-022/VERIFY.md: code-note; my reading: code-note)
VERDICT X44-0246-01: duplicate QubesOS/qubes-vmm-xen#224 (our open PR; tracker advisory 31 item 2; my reading: code-note, the failing steps need dom0 out of event channels or grant entries)
VERDICT X44-0246-02: duplicate R/RESUBMIT-CODE-vmm-xen-w2/tracker-notes/libxenvchan-blocking-unset.md and tracker advisory 31 item 2 (my reading: code-note)
VERDICT X44-0246-03: duplicate tracker audit/tcb/linux-xen-vchan-qemu-tcb.md LXV-09 item 3 (my reading: code-note)
VERDICT X44-0246-04: refuted
VERDICT X44-0247-01: needs-lab
VERDICT X44-0247-02: code-note
VERDICT X44-0247-03: duplicate tracker advisory 31 item 3 (fix tracker patches/verified/userspace-c/m2-04-xen-419-vchan-socket-proxy.patch; my reading: code-note)
VERDICT X44-0247-04: duplicate R/RESUBMIT-CODE-vmm-xen-w2/tracker-notes/libxenvchan-blocking-unset.md and tracker advisory 31 item 2 (my reading: code-note)
VERDICT X44-0247-05: duplicate tracker advisory 31 item 3 (kit held as JUDGE-QUEUE XKe2e2-xen-xen-vchan-socket-proxy-eagain; my reading: code-note)
VERDICT X44-0247-06: code-note
VERDICT X44-0247-07: code-note
VERDICT X44-0248-01: needs-lab
VERDICT X44-0249-01: duplicate X44-0248-01 (same error path, handler side; my reading: needs-lab)
VERDICT X44-0249-02: needs-lab
VERDICT X44-0249-03: refuted
VERDICT X44-0249-04: code-note
VERDICT X44-0249-05: code-note
VERDICT X44-0249-06: code-note
VERDICT X44-0250-01: duplicate X44-0249-06 (caller of the same dump code; my reading: code-note)
VERDICT X44-0252-01: duplicate tracker patches/verified/ecosystem-xenstored-20261211/03-xen-staging-xenstored-0001-connection-reset-target-release.patch (tracker advisory 26; my reading: code-note)
VERDICT X44-0252-02: duplicate tracker patches/verified/ecosystem-xenstored-20261211/03-xen-staging-xenstored-0001-connection-reset-target-release.patch (tracker advisory 26; my reading: code-note)
VERDICT X44-0252-03: duplicate R/ENTRY-XEN-20261217/FINDINGS.md FINDING-02 (kind and route judged in R/PRIORITY-ENTRY-XEN-F02-20261217/SUMMARY.md)
VERDICT X44-0252-04: duplicate tracker patches/verified/ecosystem-xenstored-20261211/03-xen-staging-xenstored-0001-connection-reset-target-release.patch (my reading: code-note)
VERDICT X44-0252-05: code-note
VERDICT X44-0253-01: refuted
VERDICT X44-0253-02: duplicate tracker patches/verified/ecosystem-xenstored-20261211/07-xen-staging-xenstored-0005-domid-any-null-deref-v2.patch and R/ENTRY-XEN-20261217/FINDINGS.md FINDING-03 (my reading: code-note, dom0 sockets only)
VERDICT X44-0253-03: duplicate tracker patches/verified/ecosystem-xenstored-20261211/06-xen-staging-xenstored-0004-prune-stale-domain-permissions.patch (same as X44-0256-03 in R/XV-027; my reading: code-note, needs domid reuse, which Qubes patch 1011 rules out)
VERDICT X44-0253-04: needs-lab
VERDICT X44-0253-05: duplicate X44-0249-04 (my reading: code-note)
VERDICT X44-0253-06: code-note
VERDICT X44-0254-01: needs-lab

Counts: 5 needs-lab, 0 confirmed-source, 9 code-note, 16 duplicate, 3 refuted (33 leads).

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

**Verdict.** code-note. The hang stays on that qube's own QMP channel, and the spin costs the stub domain one event-channel notification per round, as any event channel does. That pacing is what X44-0247-01's drain loop lacks.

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

Common facts for the xenstored leads (X44-0248 to X44-0254). Qubes runs the C xenstored in dom0, started with no quota options (`XENSTORED_ARGS=` is empty), so the defaults in domain.c:95-110 apply: 1000 nodes, 2.5 MB of node memory (2.0 MB soft), 1024 nodes per transaction, 5 permission entries and 2048-byte nodes. assert() is compiled in. The tools build sets no NDEBUG, and the xenstored shipped in Qubes 4.3.2 (`xen-runtime-4.19.6-7.fc41`, checked on a bare-metal host) links `__assert_fail` and contains the string `conn->in == NULL`. Every guest has a xenstore ring, so every request type an unprivileged domain may send is reachable from a guest. ACC_NODES is the only accounting item kept per request (domain.h:28-29). The dev-qubes branch (`119f9b8f47`) and upstream staging (`4d908c5ec815`, 2026-12-19) have the same core.c, domain.c, transaction.c, hashtable.c, core.h and domain.h as r44; only watch.c differs (XSA-514). No XSA in xsa-history.tsv touches the lines below. The nearest precedent is XSA-481, where `canonicalize()` returned NULL with errno 0 and tripped the same assert. `log()` in xenstored writes to syslog at LOG_ERR (core.h:331-337), so the messages quoted below appear in dom0's journal.

## X44-0248-01 | tools/xenstored/core.c:628 | needs-lab

**Code.** When the memory quota check in `db_write()` fails, the function returns the ENOMEM from `domain_memory_add()` without setting errno (core.c:621-628, domain.c:2084-2085). `write_node_raw()` turns this into a plain EIO, again without setting errno (core.c:854-856), unlike its other error exits (831-832, 837-838). Two request handlers then `return errno`: `do_set_perms()` (core.c:1867-1868) and the branch of `do_write()` that modifies an existing node (core.c:1621-1622). In `do_set_perms()` errno was set to 0 just before: `domain_nbentry_dec()` and `domain_nbentry_inc()` (core.c:1861-1865) account the node count through `acc_add_changed_dom()`, which sets errno to 0 (domain.c:1057, reached from 1910). The only call on the failing path that may change errno again is the `syslog()` in `domain_chk_quota()` the first time the hard quota is hit (domain.c:2033-2040). Later attempts return at 2034-2035 without it. So the handler returns 0. `process_message()` sends an error only for a non-zero return (core.c:2102-2105), so no reply is queued, `conn->in` stays set, and `consider_message()` fails `assert(conn->in == NULL)` (core.c:2158).

**Reach.** Any unprivileged domain, on nodes it owns. Its accounted node memory has to be just under the 2.5 MB hard quota, so that its ring is still read (`domain_can_read()`, domain.c:536-537). Growing one node by a few bytes then crosses the quota, for example a longer value or one more permission entry within the limit of 5. With nodes of up to 2048 bytes plus their names, getting near the quota takes about 640 nodes, well within the 1000-node quota.

**Effect.** dom0's xenstored aborts, which stops xenstore service for every domain.

**Newer code and earlier reports.** The same code is in r43 (core.c:858 `return EIO`, domain.c:915 `errno = 0`), dev-qubes and staging. No tracker item covers it. The redo lane's X44-0249R-01 is the same chain.

**What a test should observe.** Run a lab xenstored with default options. An unprivileged domain whose node memory is just under the hard quota sends an XS_SET_PERMS, or an XS_WRITE to an existing node, that makes one of its own nodes cross the quota. Expected result: the journal shows "Domain <id> exceeds hard memory quota", then xenstored aborts with the assertion message for `conn->in == NULL` in `consider_message`, instead of sending the domain an ENOMEM reply. A second attempt after the first message should give the same result without the syslog line in between.

## X44-0249-01 | tools/xenstored/core.c:1867 | duplicate X44-0248-01

This is the handler half of the X44-0248-01 error path: `do_set_perms()` and `do_write()` return errno after a `write_node()` failure that didn't set it (core.c:1621-1622, 1867-1868). In `do_set_perms()` errno is reliably 0 (see X44-0248-01). In `do_write()` it is whatever an earlier call left, because xenstored is single-threaded and keeps errno across requests, and a successful `get_node()` doesn't reset it. So the `do_write()` path depends on the request before it. My reading is the same as for X44-0248-01: needs-lab.

## X44-0249-02 | tools/xenstored/core.c:1737 | needs-lab

**Code.** `rm_node()` treats every WALK_TREE_ERROR_STOP from its subtree walk as store corruption and calls `corrupt()` (core.c:1735-1746), under a comment that says an unprivileged guest can't trigger it (1738-1742). Inside a transaction, reading a node the transaction hasn't touched adds it to the transaction. That read fails with ENOSPC once the transaction holds 1023 nodes (transaction.c:249-253 and 296; the limit is 1024 at domain.c:104, checked as `val >= quota` at domain.c:422). `read_node_can_propagate_errno()` documents ENOSPC as a quota error that callers pass on (core.c:803-812). But `walk_node_tree()` maps every read error except ENOENT to WALK_TREE_ERROR_STOP (core.c:1973-1987). So an XS_RM in such a transaction, on a node with a child the transaction hasn't read, ends in `corrupt()`. That function logs and runs `check_store()` (core.c:2502-2520), a walk of the whole tree plus a pass over every entry of the node table (core.c:2440-2444, 2460-2498).

**Reach.** Any unprivileged domain, on its own nodes. It can fill a transaction with reads, and reads of missing nodes count as well (core.c:708-714). The transaction is marked failed (transaction.c:321) but still accepts requests, because `transaction_lookup()` doesn't check `fail` (transaction.c:457-469). The failed child read leaves the count at 1023, so each further XS_RM of the same node in the same transaction runs `check_store()` again. None of these requests pays the write rate limit. `access_node()` debits only writes outside transactions (transaction.c:234-238), and a failed transaction never reaches the debit at commit (transaction.c:541-551).

**Effect.** Each such request costs one full store check in dom0's single-threaded xenstored, and other domains' requests wait meanwhile. On a consistent store the check changes nothing, but its cost grows with the store size. It grows faster when many nodes share one hash chain (X44-0254-01), because the check looks up every node.

**Newer code and earlier reports.** The same code is in r43 (the comment at core.c:1732, transaction.c:251), dev-qubes and staging. No tracker item covers it. The redo lane's X44-0249R-04 is the same finding. V-026S-01 in VARIANTS.md is a second guest-reachable `corrupt()` call of the same kind.

**What a test should observe.** For each such XS_RM, the journal shows "corruption detected by connection <id>: err No space left on device: error when deleting sub-nodes of <path>", followed by "Checking store ..." and "Checking store complete.", and the domain gets EIO. Repeating the request in the same transaction repeats the three lines. The test should record the time between the two check lines on a store of realistic size, and how long a request from another domain waits meanwhile.

## X44-0249-03 | tools/xenstored/core.c:1844 | refuted

**Code.** `do_set_perms()` calls `domain_alloc_permrefs()` (core.c:1844) before it looks up the node and checks ownership (1850-1858). For each domid in the new permission list that xenstored doesn't know, `domain_alloc_permrefs()` asks Xen. It marks entries for missing domains as ignored and adds a `struct domain` for existing ones (domain.c:1789-1796). A missing domid in the first entry makes the request fail with ENOENT (core.c:1846-1847) before any permission check, so the error code tells the sender whether that domid exists.

**Why this is no defect.** Domid existence isn't hidden from guests. Xen tells any domain: `EVTCHNOP_bind_interdomain` returns -ESRCH for a missing remote domain before its XSM check, and -EINVAL for an existing domain with a wrong port (xen/common/event_channel.c:395-396, 425-438). The extra work per request is at most four lookups, because the permission-count quota of 5 is checked first as `val >= quota` (core.c:1833). A `struct domain` added for an existing domain that isn't yet introduced is freed once Xen reports that domain gone (`do_check_domain()`, domain.c:704-707). So these entries can't outnumber the live domains.

**Newer code.** dev-qubes and staging match r44. r43 has the same order of checks (core.c:1839).

## X44-0249-04 | tools/xenstored/core.c:1551 | code-note

**Code.** `create_node()` checks the node quota once for each new path level with `domain_quota_add_exceeds(conn->domain, ACC_NODES, 1)` (core.c:1548-1554). That check reads only the committed count `d->acc_val[ACC_NODES]` (domain.c:425-431). The nodes created earlier in the same request are counted through `domain_nbentry_inc()` in the per-request list (domain.c:1900-1912), and reach `acc_val` only when the reply commits them (`acc_commit()` in `send_reply()`, core.c:1084). So one XS_WRITE or XS_MKDIR with many missing path levels passes the check at every level if the domain started below its quota. The lead's second part is about `domain_nbentry_inc()` failing (core.c:1563-1566). Then `create_node()` removes only the current node. It undoes neither the levels already written nor fails the transaction, unlike its `err:` path (1572-1590).

**Reach.** Any unprivileged domain. The path length limit (XENSTORE_REL_PATH_MAX, domain.c:106-108) allows about a thousand one-character levels, so a domain can end up with roughly twice its 1000-node quota, once. After that every create fails the check. `domain_nbentry_inc()` can fail only when memory allocation fails. The owner of a node an unprivileged domain creates is that domain (core.c:1483-1484), and its own `struct domain` is used directly (domain.c:1882-1883).

**Effect.** The node quota can be exceeded about twofold. Memory stays capped, because `db_write()` charges each node to the domain's memory account and checks the 2.5 MB quota at once (core.c:621-628). So the extra nodes stay within the domain's memory quota, and no other domain is affected. The missing rollback leaves stray nodes only after a failed allocation in dom0.

**Newer code and earlier reports.** r43 checks `domain_nbentry(conn) >= hard_quotas[ACC_NODES].val`, which counts the request's pending nodes, so the first part is new in r44. dev-qubes and staging match r44. The redo lane's X44-0249R-02 and X44-0249R-08 are the same two parts.

## X44-0249-05 | tools/xenstored/core.c:1915 | code-note

**Code.** core.h documents WALK_TREE_RM_CHILDENTRY as "Remove the child entry from its parent ... implies to not descend below the current node" (core.h:460-462). For an enter callback, `walk_call_func()` replaces that value with the result of `rm_from_parent()`, which is WALK_TREE_OK on success (core.c:1913-1915, 1900). The walk then descends into the children of the node whose entry it just removed (core.c:1942-1958, 1996-1997). The only enter callback that returns this value is `check_store_step()`, for a node name it has already seen, that is, a duplicated child entry (core.c:2384-2386). On this second visit every child of the duplicated node is already marked as seen too. So each child also returns WALK_TREE_RM_CHILDENTRY, and its entry is removed from the duplicated node (rm_from_parent() rewrites the parent, core.c:1662-1671), level by level. Instead of dropping one duplicate entry, the check unlinks the whole subtree below it, and the next check deletes those nodes as orphans.

**Reach.** Only with a duplicated child entry already in the store. I found no request sequence that creates one. `construct_node()` adds entries only for missing nodes (core.c:1441-1468), and a transaction whose parent node changed meanwhile fails at commit. `check_store()` runs at start-up, on dom0's XS_CONTROL check, and from `corrupt()`.

**Effect.** When the store is already inconsistent, the repair loses the nodes below the duplicated entry.

**Newer code.** The same in r43 (`walk_call_func()` is identical), dev-qubes and staging.

## X44-0249-06 | tools/xenstored/core.c:2920 | code-note

**Code.** `handle_input()` allocates `conn->in` before it reads the header, and keeps it when the read returns less than a full header (core.c:2171-2191). `readchn()` reads the ring indexes again and copies what is there at that moment (domain.c:497-516). So a domain that moves its request index back after `domain_can_read()` saw data (domain.c:540) leaves a buffer with `inhdr` set and `used` 0. `dump_input_buffered_data()` then calls `fwrite(&in->hdr, 0, 1, fp)` with `hlen = used = 0`. fwrite() returns 0 for a zero size, so the function reports "Dump read data error" (core.c:2917-2921). The output side guards the same case (core.c:2977).

**Reach.** A guest can create the state. Only dom0 can start the live update that dumps it (`lu_dump_state()`, lu.c:308-352).

**Effect.** `do_lu_start()` sends the error string back to the dom0 requester and frees the live-update session, and xenstored keeps running the old binary (lu.c:433-451). Since the guest can keep the state as long as it writes nothing more, it can make dom0's live updates fail. Nothing else changes.

**Newer code and earlier reports.** The same in r43 (core.c:2881), dev-qubes and staging. The redo lane's X44-0249R-07 is the same.

## X44-0250-01 | tools/xenstored/core.c:2956 | duplicate X44-0249-06

`dump_state_buffered_data()` passes `c->in` to `dump_input_buffered_data()` (core.c:2956). That is the caller of the same zero-size fwrite() described under X44-0249-06, from the same buffer state. My reading: code-note.

## X44-0252-01 | tools/xenstored/domain.c:1275 | duplicate tracker patch 03

**Code.** `do_set_target()` makes the stub domain's connection hold a talloc reference to its target's connection, and stores the pointer in `conn->target` (domain.c:1236-1237). `destroy_conn()` drops that reference (core.c:428-429). `do_release()` calls `talloc_free()` on the released domain's connection (domain.c:1275). With a reference present, xenstored's talloc only removes the newest reference and returns (talloc.c:557-560). The target's connection stays, the stub domain's reference is gone, and the stub domain's `conn->target` now points to a connection it no longer holds. If that connection is freed later while the stub domain's connection still exists, `conn->target` dangles. It is read in permission checks (core.c:889) and in `destroy_conn()`.

**Reach.** XS_RELEASE is a dom0 request. libxl sends it only on soft reset (libxl_create.c:2386). Soft reset and normal destruction both destroy the stub domain before the guest (libxl_domain.c:1301-1303, before 1639), so the stub domain's connection is gone before the target's is freed. Under Qubes defaults nothing dangles.

**Verdict.** Already in tracker patch `patches/verified/ecosystem-xenstored-20261211/03-xen-staging-xenstored-0001-connection-reset-target-release.patch` (advisory 26, the H1-xenstored RFC series). Its message says `do_release()` "calls talloc_free(domain->conn) directly ... leaving conn->target dangling once the domain later exits". My reading: code-note, because the order is dom0's.

## X44-0252-02 | tools/xenstored/domain.c:1073 | duplicate tracker patch 03

**Code.** `domain_conn_reset()` frees `conn->in` without clearing it (domain.c:1073), and `do_introduce()` calls it on every XS_INTRODUCE (domain.c:1182-1186). If the domain's connection already existed and had a partly received request, the next `handle_input()` sees a non-NULL `conn->in` and writes into the freed buffer (core.c:2171-2177).

**Reach.** This needs dom0 to introduce a domain whose connection still exists. libxl introduces a domain again only after a soft reset, which releases it first (libxl_create.c:2386). For PVH that frees the connection, so the new introduce creates a fresh one. For HVM the reset stops before the new introduce. A Linux stub domain is suspended without a QMP save (libxl_dom_suspend.c:170-180), so the device-model save file that `domain_soft_reset_cb()` renames doesn't exist (libxl_create.c:2249-2257). Under Qubes defaults the freed `conn->in` is never used again.

**Verdict.** Tracker patch 03 (above) fixes it: "domain_conn_reset() frees conn->in without setting conn->in = NULL". My reading: code-note.

## X44-0252-03 | tools/xenstored/domain.c:652 | duplicate R/ENTRY-XEN-20261217/FINDINGS.md FINDING-02

`fire_special_watches()` also fires `@releaseDomain/<domid>` with MATCH_DEPTH (domain.c:652-658), so watchers that use a watch depth see other domains' domids and the times they shut down. This is FINDING-02 of ENTRY-XEN-20261217, which XV-027 also matched for X44-0256-02. The domid form exists only in r44; r43 has no WATCH_DOM.

## X44-0252-04 | tools/xenstored/domain.c:723 | duplicate tracker patch 03

**Code.** When a dead domain still has a connection, `do_check_domain()` clears `domain->conn`, unlinks the connection from the autofree context and sets `*notify = false`, expecting `destroy_domain()` to fire `@releaseDomain` (domain.c:720-728). If a stub domain still holds a reference to that connection (domain.c:1236), neither the connection nor its talloc child `struct domain` is freed. The domain then stays in `domhash` without a connection, and no `@releaseDomain` fires for now. The cleared flag also drops a generic event that an earlier domain in the same scan asked for, because `check_domains()` uses one flag for the whole scan (domain.c:749-757). The events come later, when the stub domain's connection is freed.

**Reach.** The target has to be dead while its stub domain lives. libxl destroys the stub domain first (libxl_domain.c:1301-1303, 1639), and a guest can't make itself dead before that.

**Verdict.** Tracker patch 03 covers it: "do_check_domain() unlinks conn without detaching and freeing struct domain". My reading: code-note.

## X44-0252-05 | tools/xenstored/domain.c:318 | code-note

**Code.** `wrl_check_timeout()` computes `(uint64_t)(-domain->wrl_credit * 1000)` in int arithmetic, with `wrl_credit` an int32_t (domain.c:115, 318), under a comment that the credit can't go below one transaction's cost (316-317). That isn't true. One request can pay many debits, one per node it writes or deletes outside a transaction (`access_node()`, transaction.c:234-238; `wrl_apply_debit_actual()`, domain.c:344). The product overflows once the credit is below about -2,147,483. That takes more than 2,147 debits of 1000 each (domain.c:188) in one request.

**Reach.** One domain alone can't get there under the default quotas. A request debits only for the nodes it writes or removes, and a domain owns at most about 2,000 nodes (1000 plus the X44-0249-04 overshoot), which keeps the product near 2.0e9, under INT_MAX. A domain with negative credit can't send another request until its credit is back at zero or above (domain.c:531-533). Cooperating domains can get there. A node's owner may give another domain write access to it (core.c:1849-1858). That domain's new nodes below it are its own and count against its own quota (core.c:1483-1484), and the owner's XS_RM then removes the whole subtree with one debit per node, charged to the owner (core.c:1700, transaction.c:234-238). Two or three domains together can therefore put more than 2,147 nodes under one node.

**Effect.** The int product overflows, which is undefined behaviour and in practice wraps. The wakeup time is then wrong in one of two ways. Usually the wrapped value turns into a huge unsigned one, the wakeup is capped at INT_MAX (domain.c:321), and the requester is unblocked only on the next unrelated event. For some credit values the wrapped product is small, and xenstored wakes earlier than needed, rechecks and sleeps again, until the credit recovers. Either way the cost is the requester's own delay or a few extra wakeups of xenstored, and the code shows both bounds.

**Newer code.** The same in r43 (domain.c:307), dev-qubes and staging.

## X44-0253-01 | tools/xenstored/domain.c:1789 | refuted

This is the code of X44-0249-03, seen from `domain_alloc_permrefs()`. The lead adds that the function asks Xen once for each domid it doesn't know and allocates a `struct domain` for an existing one (domain.c:1789-1796). Neither is a defect. A request carries at most four entries, because `do_set_perms()` checks the entry count against the quota of 5 first, as `val >= quota` (core.c:1833, domain.c:422). A `struct domain` added this way for a domain that was never introduced is freed once Xen reports that domain gone (`do_check_domain()`, domain.c:704-707), so such entries can't outnumber the live domains. Whether a domid exists is no secret either: Xen's `EVTCHNOP_bind_interdomain` returns -ESRCH for a missing remote domain before its XSM check (xen/common/event_channel.c:395-396, 438).

**Newer code.** dev-qubes and staging match r44; r43 has the same order of checks.

## X44-0253-02 | tools/xenstored/domain.c:1784 | duplicate tracker patch 07

`domain_alloc_permrefs()` reads `conn->domain->features` for a DOMID_ANY entry (domain.c:1783-1786). `conn->domain` is NULL only for Unix-socket connections, which are dom0 processes. This is ENTRY-XEN-20261217 FINDING-03, fixed by tracker patch `patches/verified/ecosystem-xenstored-20261211/07-xen-staging-xenstored-0005-domid-any-null-deref-v2.patch`. The lead itself says it is dom0-only. My reading: code-note.

## X44-0253-03 | tools/xenstored/domain.c:1806 | duplicate tracker patch 06

This is the same defect as X44-0256-03, which XV-027 matched to tracker patch `patches/verified/ecosystem-xenstored-20261211/06-xen-staging-xenstored-0004-prune-stale-domain-permissions.patch`. A transaction commit writes a cached node with a new generation, so a permission entry for a dead domid becomes valid for a later domain with the same domid. Qubes never reuses a domid (qubes-vmm-xen patch `1011-Always-allocate-domid-sequentially-and-do-not-reuse-`), so this can't happen under Qubes defaults. My reading: code-note.

## X44-0253-04 | tools/xenstored/domain.c:1884 | needs-lab

**Code.** A transaction keeps its own copies of the nodes it has read. When a domain dies, `domain_tree_remove()` walks only the global tree (`walk_node_tree()` with conn NULL, domain.c:620-630). So a copy held by another domain's transaction still names the dead domain as owner (`get_node_owner()` returns `perms[0].id`, core.h:259-262). An XS_RM of that node inside the transaction reaches `delnode_sub()`. Its `domain_nbentry_dec()` call (core.c:1704) passes `no_dom_alloc` to `domain_acc_add()` (domain.c:2010-2013). The owner has no `struct domain` any more, so `domain_acc_add()` calls `corrupt("Missing domain")` and fails (domain.c:1884-1889). `delnode_sub()` returns WALK_TREE_ERROR_STOP (core.c:1705), and `rm_node()` calls `corrupt()` a second time (core.c:1744). That is two full store checks for one request. This path doesn't mark the transaction failed, and the deletion was never done (core.c:1707-1708). `check_store()` also keeps the copies of live transactions, because `clean_store_()` cuts transaction keys down to the transaction id (core.c:2420-2424). So repeating the XS_RM in the same transaction repeats both checks.

**Reach.** It takes two unprivileged domains. The owner of a node grants a second domain write access to it; an unprivileged owner may change the permissions but not the owner (core.c:1855-1858). The second domain reads the node inside a transaction, and the owner then shuts down and is destroyed. Under Qubes defaults no two qubes share writable nodes, so this needs two cooperating domains, for example two compromised qubes. It is a second trigger of the X44-0249-02 effect: harder to set up, with twice the cost per request.

**Effect.** The same as X44-0249-02, with two `check_store()` runs per XS_RM.

**Newer code and earlier reports.** The same in r43 (the "Missing domain" `corrupt()` at domain.c:1439), dev-qubes and staging. The redo lane's X44-0249R-05 is the same chain seen from `delnode_sub()`. Tracker patch 06 names the same root, that `domain_tree_remove_sub()` doesn't visit in-flight transaction copies, but it only marks stale non-owner entries at commit, so this path is unchanged by it. Under default options the dead owner's global nodes are deleted (domain.c:575-586), which doesn't help here, because the XS_RM works on the transaction's own copies.

**What a test should observe.** Domain B is destroyed while domain A has B's node open in a transaction. Each XS_RM of that node from A in the transaction then logs "corruption detected by connection <A>: ... Missing domain <B>" and "... error when deleting sub-nodes of <path>". Each message is followed by a store check ("Checking store ..." / "Checking store complete."), and A gets EIO. Repeating the request repeats both.

## X44-0253-05 | tools/xenstored/domain.c:2004 | duplicate X44-0249-04

This is the node-quota overshoot of X44-0249-04, seen from `domain_nbentry_inc()` (domain.c:2004-2008), which only queues the increment for the request. My reading: code-note.

## X44-0253-06 | tools/xenstored/domain.c:2084 | code-note

**Code.** `domain_memory_add()` reads the accounted memory of `domid`, the node's owner (domain.c:2076). `domain_chk_quota()` then compares that value with the quota of `conn->domain`, the writer, and records and logs the result for the writer (domain.c:2021-2041, 2084). The two differ when a domain writes a node that another domain owns. That happens when a stub domain writes its target's nodes, or when a domain was given write access by another domain. Decreases pass `no_quota_check` (`domain_memory_add_nochk()`, domain.h:145-149), so the unsigned wrap of a negative `ret + mem` that the lead mentions can only set the writer's report flags or log a line. It can't change a result.

**Reach and effect.** Under the default quotas every unprivileged domain has the same limits, so the decision matches a check against the owner's quota. Only the log line and the writer's `hard_quota_reported` flag go to the wrong domain. A per-domain quota, which dom0 would have to set, or a guest-writable node whose owner holds more node memory than the writer's quota (dom0 on a busy system, for example) would make the writer's own write fail with ENOMEM. Either way the effect stays with the writer's requests.

**Newer code.** The same in r43 (domain.c:1584-1646), dev-qubes and staging.

## X44-0254-01 | tools/xenstored/hashtable.c:89 | needs-lab

**Code.** The nodes of all domains live in one hash table keyed by the full path (`nodes`, core.c:2336; lookups at 546 and 634-636). The key hash is DJB2 from a fixed seed (`hash_from_key_fn()`, core.c:2312-2322), followed by a fixed mixing step (hashtable.c:89-98). Nothing in it is secret, and DJB2 collisions are easy to build. Two-character blocks with equal value, such as "Ez" and "FY", can be swapped anywhere in a name, and a few chosen characters steer the hash to any wanted value. A lookup walks its whole bucket and calls strcmp() for every entry whose stored 32-bit hash is equal (hashtable.c:144-162). Names with one full hash share one bucket whatever the table size, and `hashtable_add()` searches that bucket before each insert (hashtable.c:169-170).

**Reach.** Any unprivileged domain chooses the names of its own nodes, up to its node quota (1000, about 2000 with X44-0249-04) and its memory quota, which counts the name length too (`db_write()`, core.c:601 and 621). It can give all of them one full hash, and that can be the hash of a chosen path of another domain.

**Effect.** A lookup of a name with that hash does up to about a thousand strcmp() calls and the walk of the chain, instead of one or two. That slows the domain's own requests, every lookup of the targeted path by its owner or by dom0's tools, and every pass over the whole store. `check_store()` looks up each node it visits in a second table that uses the same hash function (core.c:2384-2389, 2470), so its cost grows with the square of the chain length, and X44-0249-02 and X44-0253-04 let a guest start `check_store()` again and again. xenstored is single-threaded, so the time is taken from every domain's requests. The code doesn't show how large the slowdown is next to normal request costs, so only a test can size it. The first draft of this lane called this a code-note because other names in the bucket compare only the stored hash; that overlooked that the colliding hash can be the target path's own.

**Newer code and earlier reports.** The same hash and table code in r43, dev-qubes and upstream staging. No XSA in xsa-history.tsv touches it, and no tracker item covers it.

**What a test should observe.** On a lab xenstored with default options, let one unprivileged domain create about 1000 nodes with long names that share one full hash, and in a second run the same number of nodes with names of the same length that don't collide. In both runs, measure (a) how long another domain's loop of XS_READs of one of its own paths takes, with the colliding names aimed at that path's hash, and (b) the time between "Checking store ..." and "Checking store complete." in dom0's journal for one store check.
