Common reach for X44-0247-01 to -07: libxl starts one `vchan-socket-proxy` in dom0 per HVM qube with a Linux stub domain, in client mode, with `--state-path=...`, `--reconnect-marker=1` and the vchan path `<dm dom_path>/device-model/<guest>/qmp-vchan` (libxl_dm.c:2424-2427). The vchan server and everything in the shared ring belong to the stub domain, which counts as untrusted here because a guest that compromises its QEMU controls it. The other end of the proxy is libxl's own QMP socket in dom0, which only libxl writes. Each qube has its own proxy, and libxl abandons a QMP command after `LIBXL_QMP_CMD_TIMEOUT` (10 s). A compromised stub domain is already the QMP server for its qube, so whatever it sends on that channel is under its control anyway.

## X44-0247-01 | tools/vchan/vchan-socket-proxy.c:286 | code-note

**Code.** After `data_loop()` sees the vchan closed (`srv_live` 0, which the stub domain writes), it closes libxl's socket and calls `discard_buffers()` (vchan-socket-proxy.c:328-338). That function reads and drops data for as long as `libxenvchan_data_ready()` is non-zero (286-291), with no limit. The ready count is `rd_prod - rd_cons` from the shared page, and the stub domain writes `rd_prod` (io.c `raw_get_data_ready()`). A stub domain that keeps moving `rd_prod` ahead keeps the proxy in that loop. If it makes the ready count 0 between the two calls, `libxenvchan_read()` finds no data on a closed vchan and returns -1 (io.c:333-339), and the proxy exits (289).

**Effect.** The proxy of that one qube stops serving libxl, either spinning at the pace the stub domain keeps feeding it or exiting. The stub domain has to keep running a loop of its own to keep dom0 busy, so there is no amplification, and a stub domain can already end the proxy through any failed vchan read or write (`exit(1)` at 111 and 374).

**Verdict.** An unbounded loop driven by the peer, with an effect limited to that qube's own QMP channel: code-note.

**Newer code and earlier reports.** Identical in r43 and dev-qubes; no XSA has touched the file. The r43 copy is X43-0082-01, which XV-035 also judged code-note. No tracker item covers the loop.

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
