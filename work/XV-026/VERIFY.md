VERDICT X44-0245-01: refuted
VERDICT X44-0245-02: duplicate X44-0214-01 (R/XV-022/VERIFY.md, judged code-note; I agree)
VERDICT X44-0246-01: duplicate QubesOS/qubes-vmm-xen#224 (open) and tracker advisories/02-outside-threat-model-worth-fixing/31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp.md item 2
VERDICT X44-0246-02: duplicate tracker note R/RESUBMIT-CODE-vmm-xen-w2/tracker-notes/libxenvchan-blocking-unset.md (also advisory 31 item 2)
VERDICT X44-0246-03: code-note
VERDICT X44-0246-04: refuted
VERDICT X44-0247-01: needs-lab
VERDICT X44-0247-02: code-note
VERDICT X44-0247-03: duplicate tracker advisories/02-outside-threat-model-worth-fixing/31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp.md item 3 (fix patches/verified/userspace-c/m2-04-xen-419-vchan-socket-proxy.patch)
VERDICT X44-0247-04: duplicate tracker note R/RESUBMIT-CODE-vmm-xen-w2/tracker-notes/libxenvchan-blocking-unset.md (same defect as X44-0246-02)
VERDICT X44-0247-05: duplicate tracker advisories/02-outside-threat-model-worth-fixing/31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp.md item 3 (fix m2-04; RFC kit tracker work/XK-e2e2/kits/xen-vchan-socket-proxy-eagain/)
VERDICT X44-0247-06: code-note
VERDICT X44-0247-07: code-note
VERDICT X44-0248-01: needs-lab
VERDICT X44-0249-01: duplicate X44-0248-01
VERDICT X44-0249-02: needs-lab
VERDICT X44-0249-03: refuted
VERDICT X44-0249-04: code-note
VERDICT X44-0249-05: code-note
VERDICT X44-0249-06: code-note
VERDICT X44-0250-01: duplicate X44-0249-06
VERDICT X44-0252-01: duplicate R/H1-xenstored/ part 03-a (tracker work/H1-xenstored/publish/xenstored-release-stubdom-reference.md; advisory 26)
VERDICT X44-0252-02: duplicate R/H1-xenstored/ part 03-b (tracker work/H1-xenstored/publish/xenstored-conn-reset-dangling-in.md)
VERDICT X44-0252-03: duplicate R/ENTRY-XEN-20261217/FINDINGS.md FINDING-02 (R/PRIORITY-ENTRY-XEN-F02-20261217/; also X44-0256-02 in R/XV-027/VERIFY.md)
VERDICT X44-0252-04: code-note
VERDICT X44-0252-05: code-note
VERDICT X44-0253-01: code-note
VERDICT X44-0253-02: duplicate R/ENTRY-XEN-20261217/FINDINGS.md FINDING-03 (tracker patches/verified/ecosystem-xenstored-20261211/07-xen-staging-xenstored-0005-domid-any-null-deref-v2.patch)
VERDICT X44-0253-03: duplicate tracker patches/verified/ecosystem-xenstored-20261211/06-xen-staging-xenstored-0004-prune-stale-domain-permissions.patch (also X44-0256-03 in R/XV-027/VERIFY.md)
VERDICT X44-0253-04: needs-lab
VERDICT X44-0253-05: duplicate X44-0249-04
VERDICT X44-0253-06: code-note
VERDICT X44-0254-01: needs-lab

# XV-026: second review of the leads from XF44-0245 to XF44-0254

Reviewers: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, second model family) verified and drafted the first 13 leads (`X44-0245-01` through `X44-0247-07`) and traced `X44-0248-01` through `X44-0254-01` before Anthropic cyber safeguards declined turn retries four times in a row. Refusal fallback Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, thinking `xhigh`) then completed independent source verification of `X44-0248-01` through `X44-0254-01`, the variant review, clean-row spot checks, ledger audits, and deliverable assembly. All ten finder lanes (`XF44-0245` to `XF44-0254`) ran 100% on `ai-gateway/gemini/gemini-4-neon`. See `SUMMARY.md` for the full model record and cross-family notice.

Source: r44 tree `/srv/lanes/xenwave/trees/r44` unless a line says r43. "dev-qubes" means `/srv/qubes-lab/repos/xen` at `119f9b8f47`, and "upstream staging" means `xen-project/xen` `staging` checked on 2026-12-21. Lane `XF44-0251` reported no leads.

Reach is judged under Qubes OS defaults: AppVMs are PVH, HVM qubes run with a PV64 Linux stub domain, XSM is off (dummy policy), C `xenstored` runs in dom0 (`xen.spec.in:710`, built without `-DNDEBUG`), Qubes patch 1011 disables domid reuse, and xenstored live-update is unused.

## X44-0245-01 | tools/libs/light/libxl_xshelp.c:68 | refuted

**Code.** `libxl__xs_writev_perms()` writes each key and then sets the permissions on that key only (libxl_xshelp.c:60-73). vdispl is the only device whose read-only frontend keys have a slash in them: `<i>/resolution` and `<i>/unique-id` (libxl_vdispl.c:75-80). When libxl writes `<frontend>/<i>/resolution`, xenstored creates the missing `<i>` node and copies the parent's permissions to it. A privileged writer doesn't take ownership (core.c:1476-1484), so `<i>` is owned by the guest, like the frontend directory (`frontend_perms`, libxl_device.c:188-191, 238-240).

**What the guest can do with it.** `XS_RM` checks write permission on the named node only (core.c:1766), and `delnode_sub()` removes every child without a check of its own (core.c:1691-1719). The guest can therefore remove `<i>` with both read-only leaves and write new `<i>/resolution` and `<i>/unique-id` values, because it owns the frontend directory. Flat read-only keys (for example vif's `mtu`, libxl_nic.c:255-256) don't have this gap: the guest can't write or remove the leaf. It can remove the whole frontend directory but not recreate it, because `/local/domain/<domid>/device` is owned by dom0 with read access for the guest (libxl_create.c:893-900) and a missing node takes its permission from the nearest existing parent (core.c:970-1000). So the gap is real upstream, but only for nested keys.

**Reach under Qubes.** None. Qubes never creates vdispl devices (its libvirt template has none; XV-022 checked the same for V-022-03), and no other device type has nested read-only frontend keys.

**Verdict.** Refuted for Qubes: the values can't reach this code. Upstream note only: setting the read-only permissions on the intermediate node too would close the gap for vdispl.

**Newer code.** libxl_xshelp.c, libxl_vdispl.c and libxl_device.c in r44 are identical to dev-qubes 119f9b8f47 (same sha256). r43 has the same libxl_xshelp.c and libxl_vdispl.c.

**Earlier reports.** XV-022 V-022-03 is the neighbouring vdispl item (a NULL `unique-id` skipped), also refuted for Qubes.

## X44-0245-02 | tools/libs/light/libxl_xshelp.c:62 | duplicate

**Code.** `libxl__xs_writev_perms()` skips a key whose value is NULL (libxl_xshelp.c:62), so neither the node nor its read-only permission is created. `libxl__device_console_add()` always passes `output` with `console->output` (libxl_console.c:335-336). For stub-domain console 2 on a normal start, `spawn_stub_launch_dm()` leaves `output` NULL (libxl_dm.c:2342-2346), and consoles other than 0 live in a frontend directory the stub domain owns (libxl_device.c:232-241). The stub domain could then create `output` itself.

**Same defect as X44-0214-01.** XV-022 reviewed exactly this chain (the NULL `output` of console 2 meeting the skip at libxl_xshelp.c:60-73) and judged it code-note: under Qubes only console 0 exists when the HVM has no serial port (the "Qubes hack", libxl_dm.c:2311-2313), Qubes' libvirt template sets none, and console 0 always has `output` (libxl_dm.c:2332). I read the same lines in r44 and agree. This lead describes the same gap from the helper's side.

**Newer code.** The four libxl files involved are identical in dev-qubes 119f9b8f47; r43 has the same libxl_xshelp.c.

## X44-0246-01 | tools/libs/vchan/init.c:338 | duplicate

**Code.** `libxenvchan_server_init()` allocates the control structure with `malloc()` (init.c:338) and sets `ring`, `event`, `is_server`, `server_persist` and both ring orders (342-361), but not `xs_path` or the two buffer pointers. Every failure after `xengntshr_open()` goes to `libxenvchan_close()` (377-379). That function unshares `read.buffer` and `write.buffer` whenever their order is at least a page (io.c:364-369) and frees `xs_path` through `close_xs_srv()` when it isn't NULL (init.c:309-318). Only `init_xs_srv()`, the last step, sets `xs_path`. A failure in `init_evt_srv()` or `init_gnt_srv()` therefore passes uninitialized heap values to `munmap()` and `free()` in the calling process.

**Earlier reports.** This is exactly the bug that our open PR QubesOS/qubes-vmm-xen#224 fixes ("Fix libxenvchan crash when server init fails [bug:mid]", open in the GitHub snapshot of 21 Dec 06:37 UTC; decision record R/RESUBMIT-V3-vmm-xen/PR-224/DECISION.md), and advisory 31 describes it as item 2. The effect is a crash of the process that tried to set up the server; no other domain is affected.

**Newer code.** init.c and io.c in r44 are identical to dev-qubes 119f9b8f47, and r43 has the same files.

## X44-0246-02 | tools/libs/vchan/init.c:416 | duplicate

**Code.** `struct libxenvchan` has a one-bit `blocking` field (tools/include/libxenvchan.h:86) that decides whether read, write, send and receive wait (io.c:245, 259, 321, 340). Neither init function sets it, and both allocate with `malloc()` (init.c:338, 416), so the mode comes from whatever the heap held, unless the caller sets it afterwards.

**Earlier reports.** The tracker note named above describes exactly this, with the same callers: Qubes' libvchan wrapper and tools/vchan/node.c set the field after init, while vchan-socket-proxy and node-select don't. Advisory 31 item 2 mentions it too. The vchan-socket-proxy side is lead X44-0247-04 below.

**Newer code.** Unchanged in dev-qubes 119f9b8f47 and r43.

## X44-0246-03 | tools/libs/vchan/io.c:266 | code-note

**Code.** In blocking mode, `libxenvchan_write()` adds the return value of `do_send()` to the `size_t` position counter without checking it (io.c:265-266). `do_send()` returns -1 only when `send_notify()` fails (io.c:228-229), after it has already copied the data and advanced the producer index (220-227). The counter then goes back by one; from 0 it wraps to `SIZE_MAX`. The next pass computes the remaining length from the wrapped counter (262-264) and calls `do_send()` with `data + pos`, which starts outside the caller's buffer (one byte before it when `pos` was 0) and sends bytes the ring already holds again. The non-blocking branch returns the -1 as it should (280).

**Reach.** `send_notify()` fails only if `xenevtchn_notify()` fails (io.c:103-113). The peer controls whether a notification is requested, not whether it fails: the Linux evtchn driver returns `-ENOTCONN` only when the port isn't bound by this file (drivers/xen/evtchn.c:845-850, linux-next 3d13cb0c61f3), and Xen drops a send on a port whose remote end has closed without an error (`ECS_UNBOUND`, xen/common/event_channel.c:892-894). So only a local failure in the calling process reaches the wrap; no other domain can cause it.

**Effect.** A corrupted stream and a one-byte read outside the caller's buffer, both inside the calling process.

**Verdict.** A real defect that only the calling process's own event-channel state can trigger, so code-note. A fix checks the return value before adding it, as the non-blocking branch does.

**Newer code.** io.c is the same in dev-qubes 119f9b8f47 and r43.

**Earlier reports.** None found: advisory 31 and the PR-224 records cover init and close only.

## X44-0246-04 | tools/libs/vchan/io.c:365 | refuted

**Code.** Qubes patch 0602 (2013, "libvchan: use xengntshr_unshare instead of munmap directly") changed `libxenvchan_close()` to release separate ring buffers with `xengntshr_unshare(ctrl->gntshr, ...)` (io.c:364-369) on both sides. A client keeps its grant-mapping handle in the same union, so the call gets a `xengnttab_handle` typed as a `xengntshr_handle`.

**Why there is no defect in effect.** On Linux and FreeBSD `xengntshr_unshare()` is only `munmap()` of the range and never reads the handle (tools/libs/gnttab/gntshr_core.c:88-91, linux.c:508-512, freebsd.c:304-308). That is exactly the `munmap(buffer, 1 << order)` that upstream used for both sides before the patch. Unmapping a gntdev mapping releases its grants, and `libxenvchan_close()` closes the gnttab handle a few lines later (io.c:387-389), which frees the remaining gntdev slots. Qubes runs libxenvchan on Linux only (dom0, qubes and Linux stub domains).

**Verdict.** Refuted. Calling `xengnttab_unmap()` for the client would be cleaner, but it changes nothing on the platforms that use this code.

**Newer code.** dev-qubes 119f9b8f47 carries the same patch (io.c identical), and so does r43.

## X44-0247-01 | tools/vchan/vchan-socket-proxy.c:286 | needs-lab

**Code.** When the vchan peer has gone (`!libxenvchan_is_open()`, vchan-socket-proxy.c:329), `data_loop()` calls `discard_buffers()` (338), which reads and throws away data `while (libxenvchan_data_ready(ctrl))` (286-291). `raw_get_data_ready()` caps each answer at the ring size (io.c:119-128) but nothing caps the number of passes: the count is the peer's producer index minus our consumer index. Each pass copies up to 8192 bytes (BUFSIZE, proxy.c:89) and calls `send_notify()`, which makes a hypercall only if the peer asked for one (io.c:103-113). The loop never waits on the event channel and never checks the live flag again.

**Reach.** In Qubes, libxl starts this proxy in dom0 for every HVM with a Linux stub domain, in client mode (no `--mode`), with `--reconnect-marker=1`, the stub domain's `qmp-vchan` path and libxl's QMP socket path (libxl_dm.c:2421-2429; the marker argument comes from Qubes patch 0608, the marker code from 0607). The vchan server, and so the peer that controls the shared ring indexes, the live flag and the notification bits, is the stub domain. For a client, `libxenvchan_is_open()` returns the server's `srv_live` (io.c:347-353). So the stub domain alone can clear `srv_live`, send one event, and then keep advancing its producer index with plain memory writes, without requesting notifications. Nothing else is needed on either side.

**Effect.** The dom0 proxy process for that qube runs without pause for as long as the stub domain keeps doing this, which pins one dom0 vCPU. It also stops serving that qube's QMP socket, because the next `accept()` (proxy.c:537) only comes after `data_loop()` returns. Availability only: no memory is read or written outside the ring and the 8 KiB buffer.

**What a test should show.** With a stub domain that clears its live flag, sends one event and then keeps moving its producer index without asking for notifications, the dom0 `vchan-socket-proxy` for that qube should stay at about one full dom0 vCPU (top or pidstat) while the stub domain's own vCPU is busy, and stop when the stub domain stops or is destroyed. libxl's next QMP connection to that qube should get no greeting in that time. Compare dom0 CPU with a stub domain that only clears the flag. A priority judge should rate it; I expect low, since only dom0 CPU time and the qube's own QMP channel are affected.

**Newer code.** proxy.c in r44 is identical to dev-qubes 119f9b8f47 and to r43, where the R4.3 lane XF43-0082 noted the same loop (X43-0082-01, not yet verified by an XV lane).

**Earlier reports.** None: advisory 31 item 3 and patch m2-04 cover the EAGAIN counter and the reconnect marker, not this loop.

## X44-0247-02 | tools/vchan/vchan-socket-proxy.c:353 | code-note

**Code.** On EOF from the local socket (libxl closed its QMP connection), `data_loop()` flushes the pending input with `while (insiz) { vchan_wr(); libxenvchan_wait(); }` (proxy.c:353-356). `libxenvchan_wait()` blocks on the event channel until the peer notifies. It runs after every `vchan_wr()`, including the one that emptied the buffer, so the proxy always waits for one more event before it closes the socket and returns.

**Reach.** In Qubes, libxl starts this proxy in dom0 for every HVM with a Linux stub domain, in client mode (no `--mode`), with `--reconnect-marker=1`, the stub domain's `qmp-vchan` path and libxl's QMP socket path (libxl_dm.c:2421-2429; the marker argument comes from Qubes patch 0608, the marker code from 0607). The vchan server, and so the peer that controls the shared ring indexes, the live flag and the notification bits, is the stub domain. The stub domain decides whether it consumes the data and sends an event. If it doesn't, the proxy waits in `libxenvchan_wait()` until libxl kills it when the stub domain is torn down (libxl_domain.c:1330-1335). Each further pass needs a new event from the stub domain, so it can't turn the wait into a spin without paying one event send per pass.

**Effect.** That qube's QMP channel stops, because the proxy doesn't accept a new connection while it waits. The stub domain is the QMP server and can stall the same channel by not answering, so this gives it nothing new; other qubes' proxies are separate processes.

**Verdict.** A real defect whose effect stays in the qube's own management channel, so code-note. A fix waits only while data is left and checks the live flag.

**Newer code and earlier reports.** Identical in dev-qubes and r43 (XF43-0082 noted it as X43-0082-02). No tracker record covers it.

## X44-0247-03 | tools/vchan/vchan-socket-proxy.c:377 | duplicate

**Code.** The reconnect-marker check (Qubes patch 0607, proxy.c:377-399) runs in both modes. In dom0's client mode a marker byte from the stub domain makes `data_loop()` keep the bytes after the marker in `outbuf` (386-392), close the accepted socket twice (`input_fd` and `output_fd` are the same descriptor, 394-397, set at 537) and return 0. `main()` then accepts the next libxl connection (537), sends a new marker and enters `data_loop()` with the old bytes still in `outbuf` and `insiz` unchanged.

**Earlier reports.** Advisory 31 item 3 describes exactly this (marker parsed in dom0 client mode, double close with `EBADF`, old output carried into the next QMP session, no memory corruption), and patch m2-04 restricts marker parsing to server mode and clears the counters. The effect stays in the qube's own QMP channel, whose server is the same stub domain.

**Newer code.** Identical in dev-qubes and r43 (X43-0082-03 is the same lead).

## X44-0247-04 | tools/vchan/vchan-socket-proxy.c:546 | duplicate

**Code.** `connect_vchan()` gets its control structure from `libxenvchan_client_init()` (proxy.c:258), which never sets `blocking` (X44-0246-02), and the proxy never sets it either. With the bit set, `vchan_wr()` (108) and the marker write (555) wait for ring space, so the proxy waits on the stub domain in more places. `libxenvchan_read()` is only called when data is ready (286, 370), so it doesn't block.

**Earlier reports.** The tracker note names vchan-socket-proxy as one of the two callers that never set the bit and says a reused heap chunk could flip it. The reviewer's claim that the freed `watch_ret` block (257) sets the bit every time depends on the allocator; I didn't check it, and it doesn't change the verdict. Either way the effect is a wait on the stub domain in the qube's own QMP channel, as in X44-0247-02.

**Newer code.** Identical in dev-qubes and r43 (X43-0082-04).

## X44-0247-05 | tools/vchan/vchan-socket-proxy.c:364 | duplicate

**Code.** `read()` on the local socket may fail with `EAGAIN` (proxy.c:345-347), and then `if (ret) insiz += ret;` (364-365) lowers the counter by one; from 0 it becomes -1, which `vchan_wr()` passes to `libxenvchan_write()` and `memmove()` as a huge size (108-117).

**Reach.** The local socket's only peer is libxl in dom0. `read()` returns `EAGAIN` right after `select()` reported data only if another reader took the data, and nothing else reads that socket. The stub domain can't cause it.

**Earlier reports.** Advisory 31 item 3 has exactly this, shown with ASan on the local socket only, and patch m2-04 and the EAGAIN RFC kit fix it by adding only positive counts.

**Newer code.** Identical in dev-qubes and r43 (X43-0082-05).

## X44-0247-06 | tools/vchan/vchan-socket-proxy.c:127 | code-note

**Code.** `socket_wr()` writes the stub domain's output to libxl's socket and calls `exit(1)` on any error but `EAGAIN` (proxy.c:126-128). libxl starts the proxy with `SIGPIPE` at its default action (libxl_exec.c:89), so a write after libxl has closed its end ends the process by signal before `exit(1)` is reached. In the disconnect path, `while (outsiz) socket_wr()` (332-333) retries without waiting, so a full socket buffer makes it spin until libxl reads or closes.

**Reach.** In Qubes, libxl starts this proxy in dom0 for every HVM with a Linux stub domain, in client mode (no `--mode`), with `--reconnect-marker=1`, the stub domain's `qmp-vchan` path and libxl's QMP socket path (libxl_dm.c:2421-2429; the marker argument comes from Qubes patch 0608, the marker code from 0607). The vchan server, and so the peer that controls the shared ring indexes, the live flag and the notification bits, is the stub domain. The stub domain decides what output is pending and when it disconnects; libxl decides when it reads and closes. The spin needs libxl's receive queue to be full of unread stub-domain output at the moment the stub domain disconnects, and it ends as soon as libxl reads or closes (then the write fails and the process exits).

**Effect.** The proxy for this qube exits, or spins briefly, so that qube's QMP channel stops until the qube is restarted. The stub domain can stop the same channel by not answering, so other qubes and Xen are not affected.

**Verdict.** Real defects whose effect stays in the qube's own management channel, so code-note. A fix ignores `SIGPIPE` (or uses `send()` with `MSG_NOSIGNAL`), keeps the proxy running after a client error, and waits for the socket to be writable in the drain loop.

**Newer code and earlier reports.** Identical in dev-qubes and r43 (X43-0082-06). Advisory 38's patches 02 and 02b change the stub domain's own copy of the proxy (helpers/vchan-socket-proxy.c in qubes-vmm-xen-stubdom-linux), not this dom0 copy, and advisory 31 covers only the read side.

## X44-0247-07 | tools/vchan/vchan-socket-proxy.c:555 | code-note

**Code.** After each new libxl connection, client mode sends the one-byte reconnect marker (proxy.c:552-560, Qubes patch 0607). If `libxenvchan_write()` doesn't return 1, the code breaks out of the main loop with `ret` still 0 (510, 558), closes the listening socket (578-579) and exits with status 0.

**Reach.** In Qubes, libxl starts this proxy in dom0 for every HVM with a Linux stub domain, in client mode (no `--mode`), with `--reconnect-marker=1`, the stub domain's `qmp-vchan` path and libxl's QMP socket path (libxl_dm.c:2421-2429; the marker argument comes from Qubes patch 0608, the marker code from 0607). The vchan server, and so the peer that controls the shared ring indexes, the live flag and the notification bits, is the stub domain. The write fails or returns 0 when the stub domain has cleared its live flag or keeps the ring full (io.c:257-258, 274-279), so the stub domain can end the proxy at the next connection.

**Effect.** libxl's later QMP connections for this qube fail, and the exit status doesn't show an error. That is the qube's own QMP channel, which the stub domain can stop anyway by not answering; other qubes have their own proxies.

**Verdict.** Code-note. A fix sets `ret = 1` there, or drops just this connection and goes back to `accept()`.

**Newer code and earlier reports.** Identical in dev-qubes and r43 (X43-0082-07). No tracker record covers it.

## X44-0248-01 | tools/xenstored/core.c:628 | needs-lab

**Code.** `domain_memory_add()` (domain.c:2071-2098) returns `ENOMEM` when `domain_chk_quota(conn, ret + mem)` reports that the domain's memory would reach or exceed `ACC_MEM` (default hard quota 2.5 MiB = 2,621,440 bytes, domain.c:99-102, 422), without setting `errno`. In `db_write()` (core.c:621-629), a non-zero return from `domain_memory_add()` rolls back `old_acc.memory` via `domain_memory_add_nochk()` and returns `ret` directly without setting `errno` (contrast lines 646-647, which assign `errno = ret` on hashtable failure). `write_node_raw()` (core.c:854-856) maps a non-zero `db_write()` result to `return EIO;` without setting `errno`, and `write_node()` (core.c:873-882) returns that `EIO` without setting `errno`. Both `do_write()` on an existing node (core.c:1621-1622) and `do_set_perms()` (core.c:1867-1868) call `if (write_node(conn, node, NODE_MODIFY, false)) return errno;`, discarding the non-zero return value and returning `errno`. In `do_set_perms()`, lines 1861 and 1864 just called `domain_nbentry_dec()` and `domain_nbentry_inc()`, which for `ACC_NODES < ACC_REQ_N` call `acc_add_changed_dom()` (domain.c:1057), which unconditionally executes `errno = 0`. In `do_write()`, `errno` is likewise `0` whenever the preceding request ran `acc_add_changed_dom()` (for instance creating a node) and no syscall failed in between. On the first hard-quota hit `domain_chk_quota()` logs via `syslog()` and sets `domain->hard_quota_reported = true` (domain.c:2033-2041); on any retry line 2034 returns `true` immediately without calling `syslog()`, so `errno` stays `0`. Returning `0` from the handler without calling `send_ack()` makes `process_message()` (core.c:2102-2105) skip `send_error()`, leaving `conn->in` non-NULL (`send_reply()` at core.c:1113 is the only place that clears it). `consider_message()` (core.c:2158) then executes `assert(conn->in == NULL);`.

**Reach.** Any single unprivileged qube (PVH, HVM, or stub domain) under Qubes defaults. Qubes ships and enables C `xenstored` (`xen.spec.in:710`, `%define build_ocaml 0`), built without `-DNDEBUG`. With default quotas (`ACC_NODES = 1000`, `ACC_NODESZ = 2048`, `ACC_PATHLEN = 2048`, `ACC_TRANS = 10`, `ACC_TRANSNODES = 1024`, `ACC_NPERM = 5`), a guest can bring `acc_val[ACC_MEM]` just under 2,621,440 bytes (so `domain_can_read()` at domain.c:536 still returns `true`) using ~700 nodes with long paths/values or transaction copies, then send one `XS_SET_PERMS` growing an existing node from 1 to 5 permissions (+32 bytes) or one `XS_WRITE` growing an existing node past 2,621,440 bytes.

**Effect.** `assert(conn->in == NULL)` aborts `xenstored` with `SIGABRT`. `xenstored.service` has no `Restart=` and the in-memory XenStore database is lost, breaking XenStore access, qrexec setup, and device management for dom0 and every qube on the host. (Even if `NDEBUG` were set, `conn->in` would stay populated with `used == hdr.msg.len`, re-running `consider_message()` in an endless loop.)

**What a test should observe.** From one unprivileged test qube on a throwaway Qubes lab, create nodes/transaction copies to raise that qube's XenStore `ACC_MEM` just below 2.5 MiB (verify via `xenstore-control quota-get <domid>` in dom0 if available, or by growing payload size until `XS_WRITE` create stops), then issue `XS_SET_PERMS` adding 4 valid permissions on an existing node owned by the qube (up to twice if `syslog()` alters `errno` on the first hit). Observe `xenstored` terminating with `SIGABRT` and an assertion message naming `conn->in == NULL` at `core.c:2158`, and `xenstore-read` in dom0 failing afterwards.

**Newer code.** `core.c` and `domain.c` in r44 are byte-identical to dev-qubes `119f9b8f47` and upstream Xen `staging` (`4d908c5ec8`, 2026-12-18). r43 has the exact same bug (`core.c:623-631, 856-858, 1614-1615, 1860-1861, 2144` and `domain.c:1633-1660`).

**Earlier reports.** None found in the tracker, earlier lanes, or `xsa-history.tsv`. XSA-481 (CVE-2026-23555, Feb 2026) fixed a different path hitting the same `assert(conn->in == NULL)` (`canonicalize()` returning `NULL` with `errno == 0`); r44 already carries that fix (`core.c:1255, 1283-1285`), while this `db_write()`/`write_node_raw()` path remains unfixed.

## X44-0249-01 | tools/xenstored/core.c:1867 | duplicate

**Code.** `do_set_perms()` (core.c:1867-1868) and `do_write()` (core.c:1621-1622) discard the non-zero return value of `write_node()` and return `errno` instead. When `db_write()` fails on `ACC_MEM` without setting `errno` (and `do_set_perms()` just reset `errno = 0` via `domain_nbentry_dec()` / `domain_nbentry_inc()` -> `acc_add_changed_dom()` at domain.c:1057), the handler returns `0` without replying, hitting `assert(conn->in == NULL)` in `consider_message()` (core.c:2158).

**Relation to X44-0248-01.** This is the caller half of the exact same defect chain as `X44-0248-01`; one lab run and one fix (`ret = write_node(...); if (ret) return ret;` plus setting `errno` in `db_write()`/`write_node_raw()`) settle both.

**Newer code.** Identical in dev-qubes `119f9b8f47`, upstream `staging`, and r43 (`core.c:1614-1615, 1860-1861`).

## X44-0249-02 | tools/xenstored/core.c:1737 | needs-lab

**Code.** `rm_node()` (core.c:1735-1749) calls `walk_node_tree()` with `{ .exit = delnode_sub }`. When `walk_node_tree()` returns `WALK_TREE_ERROR_STOP`, `rm_node()` calls `corrupt(conn, "error when deleting sub-nodes of %s\n", name)` (core.c:1744), assuming in its comment (1738-1743) that an unprivileged guest cannot reach this branch. `corrupt()` logs to syslog and runs `check_store()` (core.c:2502-2521), which synchronously walks the entire XenStore database of all domains from `"/"`, builds two hashtables, checks all transactions, and iterates every entry in `nodes` inside single-threaded `xenstored`.

An unprivileged guest reaches `WALK_TREE_ERROR_STOP` inside `walk_node_tree()` in two ways:
1. **Via `ACC_TRANSNODES` (the reviewer's path):** Inside one open transaction, the guest accesses 1,021 distinct paths (even non-existent paths via `XS_READ`, which still increment `trans->nodes` in `access_node()` via `read_node_alloc()`, core.c:710-714, transaction.c:296), then sends `XS_RM` on a directory it owns that has at least two children. `do_rm()` -> `get_node()` (1,022) and `rm_node()` -> `read_node(parent)` (1,023) succeed; `walk_node_tree()` -> `read_node(child)` (core.c:1973) hits `domain_max_chk(conn, ACC_TRANSNODES, trans->nodes + 1)` (transaction.c:251, default 1,024), fails with `errno = ENOSPC`, sets `trans->fail = true`, and returns `NULL`. Because `errno != ENOENT` (and `rm_node` sets no `.enoent` callback anyway), `walk_node_tree()` sets `ret = WALK_TREE_ERROR_STOP` (core.c:1977-1981).
2. **Simpler 2-node path:** Inside a transaction, read `/local/domain/<id>/parent` (which has child `c`, caching `parent` in the transaction); outside the transaction, `XS_RM` `parent/c`; inside the transaction, send `XS_RM` on `parent`. `walk_node_tree()` reads the transaction's cached `parent`, looks up `parent/c` in the global DB, gets `ENOENT`, and returns `WALK_TREE_ERROR_STOP` because `rm_node` provides no `.enoent` handler.

Because `transaction_lookup()` (transaction.c:457-469) never rejects a transaction with `trans->fail == true`, and `access_node()` skips `wrl_apply_debit_direct()` whenever `conn->transaction != NULL` (transaction.c:236), the guest can repeat `XS_RM` inside the same transaction at full ring speed with zero write-rate limiting.

**Reach and effect.** Any single unprivileged qube under Qubes defaults. Repeated full-database `check_store()` scans and syslog writes tie up single-threaded dom0 `xenstored`, degrading or stalling XenStore operations for dom0 and all other qubes (availability only; further amplified to `O(N^2)` by `V-026-02` / `X44-0254-01`).

**What a test should observe.** From one unprivileged test qube, open a transaction, access 1,021 distinct paths (or use the 2-node parent/child sequence), and loop `XS_RM` on the guest's own directory inside that transaction. Observe repeated `"corruption detected by connection <id>: ... error when deleting sub-nodes of ..."` and `"Checking store ..."` entries in dom0 logs, rising `xenstored` CPU utilization, and elevated latency for `xenstore-read` from dom0 or another qube compared against baseline.

**Newer code.** Identical in dev-qubes `119f9b8f47`, upstream `staging`, and r43 (`core.c:1728-1742`, `transaction.c:251`).

**Earlier reports.** None found in the tracker or earlier lanes.

## X44-0249-03 | tools/xenstored/core.c:1844 | refuted

**Code.** `do_set_perms()` (core.c:1844-1847) calls `domain_alloc_permrefs(conn, &perms)` and checks `if (perms.p[0].perms & XS_PERM_IGNORE) return ENOENT;` before `get_node()` (1850) and the owner check (1856-1858). Passing a non-existent `domid` in `perms.p[0]` returns `ENOENT`, while a live `domid` proceeds and returns `EPERM` (or `EACCES`).

**Why the oracle claim is refuted.** Every unprivileged domain in Xen under Qubes defaults (dummy XSM policy) can already probe whether any `domid` exists directly through the hypervisor with zero dom0 involvement: `evtchn_bind_interdomain()` (xen/common/event_channel.c:395-438) checks `rcu_lock_domain_by_any_id(rdom)` first and returns `-ESRCH` when `rdom` does not exist and `-EINVAL` when it does, before `xsm_evtchn_interdomain()` is called at line 438. Thus `do_set_perms()` does not grant a new cross-domain existence oracle. The separate side effects of calling `domain_alloc_permrefs()` before permission checks (up to `ACC_NPERM = 5` `xenmanage_get_domain_info()` calls per request and pre-allocating unintroduced `struct domain` entries) are reviewed under `X44-0253-01` (code-note).

**Newer code.** Identical in dev-qubes `119f9b8f47`, upstream `staging`, and r43 (`core.c:1837-1840`).

## X44-0249-04 | tools/xenstored/core.c:1551 | code-note

**Code.** There are two real defects in `create_node()` (core.c:1525-1591):
1. **Staged accounting ignored in `ACC_NODES` check (r44 regression):** In the bottom-up creation loop (1548-1568), line 1551 checks `domain_quota_add_exceeds(conn->domain, ACC_NODES, 1)`, which compares only committed `d->acc_val[ACC_NODES] + 1 >= quota` (domain.c:425-431). Inside a request (`conn->in != NULL`), `domain_nbentry_inc()` (core.c:1563 -> domain.c:1900-1913) stages `+1` in `conn->acc_list` and does not update `d->acc_val[ACC_NODES]` until `send_reply()` -> `acc_commit()` (core.c:1084). A single `XS_WRITE` or `XS_MKDIR` with a deep relative path up to `XENSTORE_REL_PATH_MAX` (2,048 bytes, ~1,023 single-character components) starting from `acc_val[ACC_NODES] == 998` passes the check on every level and creates all ~1,023 nodes in one request, bringing the domain to ~2,021 nodes against a quota of 1,000. In r43, `core.c:1544` called `domain_nbentry(conn)` -> `domain_acc_add(..., ACC_NODES, 0, true)` (`r43/domain.c:1581`), which included `conn->acc_list` and did not have this overshoot.
2. **Incomplete error rollback on `domain_nbentry_inc()` failure (1563-1566):** If `domain_nbentry_inc()` returns non-zero (possible only on host OOM allocating `changed_domain` or an unrelated domain struct), `create_node()` calls `destroy_node_rm(conn, i)` and returns `NULL` directly instead of jumping to `err:` (1572-1590), leaving already-written child nodes `node..i` orphaned in the `nodes` hashtable and failing to call `fail_transaction()` if in a transaction.

**Reach and effect.** Any unprivileged qube can trigger (1) once per domain on r44, but once `acc_commit()` updates `acc_val[ACC_NODES]` above 1,000, subsequent creates fail immediately, and `db_write()` still enforces `ACC_MEM` (2.5 MiB) on every node. The overshoot is bounded to ~1,023 small nodes (~100-200 KiB inside the guest's existing 2.5 MiB memory cap) and affects no other domain. Defect (2) needs host OOM. Both are real defects with bounded/local effect -> code-note. (See also `X44-0253-05`, the callee side of defect 1.)

**Newer code.** Identical in dev-qubes `119f9b8f47` and upstream `staging`. r43 has defect (2) (`core.c:1556-1559`) but not defect (1).

**Earlier reports.** None found.

## X44-0249-05 | tools/xenstored/core.c:1915 | code-note

**Code.** The contract in `core.h:460-462` states that `WALK_TREE_RM_CHILDENTRY` removes the child entry from its parent and "implies to not descend below the current node, but to continue the walk". In `walk_call_func()` (core.c:1903-1918), when `func()` returns `WALK_TREE_RM_CHILDENTRY`, line 1915 replaces `ret` with `rm_from_parent(conn, parent, node->name)`, which returns `WALK_TREE_OK` (`0`, core.c:1900) on success. When `walk_node_tree()` calls `walk_call_func()` for `funcs->enter` (core.c:1996), the next iteration checks `if (ret || node->childoff >= node->hdr.childlen)` (1946). Because `ret` became `WALK_TREE_OK` instead of `WALK_TREE_SKIP_CHILDREN` (`1`), `walk_node_tree()` descends into `node`'s children anyway.

The only `enter` callback in `tools/xenstored/` that returns `WALK_TREE_RM_CHILDENTRY` is `check_store_step()` (core.c:2384-2386), when a node's name is already in `data->reachable` (a corrupted duplicate child entry in `parent->children`). Descending into that already-visited node visits each of its valid children a second time, finds every child already in `data->reachable`, and strips all valid child entries from the live node.

**Reach and effect.** Real recovery defect in `check_store()`, but no guest command can create a duplicate child entry in `parent->children` (`construct_node()` only calls `add_child()` after `read_node()` confirmed the child was missing). Only pre-existing store corruption can reach it -> code-note.

**Newer code.** Identical in dev-qubes `119f9b8f47`, upstream `staging`, and r43 (`core.c:1907-1908`).

**Earlier reports.** None found.

## X44-0249-06 | tools/xenstored/core.c:2920 | code-note

**Code.** `dump_input_buffered_data()` (core.c:2913-2929) computes `hlen = in->inhdr ? in->used : sizeof(in->hdr)` and then runs `if (fp && fwrite(&in->hdr, hlen, 1, fp) != 1) return "Dump read data error";` (line 2920). Under C99/C11 and POSIX, `fwrite(ptr, 0, 1, fp)` returns `0`, which triggers `!= 1` and fails the live-update state dump.

A guest can leave `conn->in` allocated with `inhdr == true` and `used == 0` via a shared-ring TOCTOU: `domain_can_read()` observes `intf->req_cons != intf->req_prod` (domain.c:540), `handle_input()` allocates `conn->in = new_buffer(conn)` (`inhdr = true, used = 0`, core.c:2171-2177), and the guest concurrently moves `intf->req_prod` back to `req_cons` before `readchn()` reads it (domain.c:497-516), so `readchn()` returns `0` and `handle_input()` returns at line 2191 with `in->used == 0`.

**Reach and effect.** `dump_input_buffered_data()` runs only during `XS_CONTROL` live-update (`do_lu_start()` -> `lu_dump_state()`, lu.c:308-352, 433-451), which is privileged (`XS_FLAG_PRIV`, dom0-only) and unused under Qubes OS. Even if dom0 invoked live-update, `do_lu_start()` aborts the live-update cleanly and replies with the error string without crashing `xenstored`. Real defect, dom0 live-update only -> code-note. (See `X44-0250-01` for the caller side.)

**Newer code.** Identical in dev-qubes `119f9b8f47`, upstream `staging`, and r43 (`core.c:2881-2885`).

**Earlier reports.** None found.

## X44-0250-01 | tools/xenstored/core.c:2956 | duplicate

**Code.** `dump_state_buffered_data()` (core.c:2956) invokes `dump_input_buffered_data(fp, c->in, &len)` whenever `c->in` is non-NULL. When a guest leaves `c->in` with `inhdr == true` and `used == 0` via the ring-index TOCTOU in `handle_input()` / `readchn()`, `dump_input_buffered_data()` passes `hlen = 0` to `fwrite(&in->hdr, 0, 1, fp) != 1` (core.c:2920), failing dom0 live-update cleanly.

**Relation to X44-0249-06.** Exact same defect seen from the caller line (`core.c:2956` instead of `core.c:2920`), judged `code-note` because live-update is dom0-only and unused under Qubes OS.

**Newer code.** Identical in dev-qubes `119f9b8f47`, upstream `staging`, and r43 (`core.c:2920`).

## X44-0252-01 | tools/xenstored/domain.c:1275 | duplicate

**Code.** `do_release()` (domain.c:1275) calls `talloc_free(domain->conn)` on a guest whose device-model stub domain holds a `talloc_reference(stub_conn, guest_conn)` from `do_set_target()` (domain.c:1236). Because the stub domain's reference exists, `talloc_free()` does not destroy the guest's `conn`, leaving it introduced and later dangling in `stub_conn->target` once freed.

**Earlier reports.** Fully analyzed and fixed by `R/H1-xenstored/` part `03-a` (`kits/01-xenstored-release-stubdom-uaf/0001-tools-xenstored-drop-device-model-references-in-do_r.patch`, tracker `work/H1-xenstored/publish/xenstored-release-stubdom-reference.md`, and advisory `advisories/02-outside-threat-model-worth-fixing/26-HIGH-UPSTREAM-xen-c-xenstored-heap-uaf.md`). As `H1-xenstored` noted, Qubes libxl aborts HVM soft reset before `XS_INTRODUCE`.

**Newer code.** Identical in dev-qubes `119f9b8f47`, upstream `staging`, and r43.

## X44-0252-02 | tools/xenstored/domain.c:1073 | duplicate

**Code.** `domain_conn_reset()` (domain.c:1073) calls `talloc_free(conn->in)` without setting `conn->in = NULL`, so a subsequent `handle_input()` on the re-introduced connection writes ring bytes into freed heap memory.

**Earlier reports.** Fully analyzed and fixed by `R/H1-xenstored/` part `03-b` (`kits/01-xenstored-release-stubdom-uaf/0002-tools-xenstored-clear-conn-in-in-domain_conn_reset.patch` and tracker `work/H1-xenstored/publish/xenstored-conn-reset-dangling-in.md`). Alone it is dom0-only (`XS_INTRODUCE` on an already introduced domain); combined with `X44-0252-01` it gives the upstream soft-reset UAF chain.

**Newer code.** Identical in dev-qubes `119f9b8f47`, upstream `staging`, and r43.

## X44-0252-03 | tools/xenstored/domain.c:652 | duplicate

**Code.** In r44, `setup_structure()` (core.c:2330-2351) creates `@releaseDomain` with `{DOMID_ANY, XS_PERM_READ}`, `XENSTORE_FEATURES` enables `XENSTORE_SERVER_FEATURE_WATCHDEPTH` by default (domain.c:46-48), and `fire_special_watches()` (domain.c:652-659) fires `@releaseDomain/<domid>` with `MATCH_DEPTH` on domain shutdown (`do_check_domain()`, domain.c:713) and destruction (`destroy_domain()`, domain.c:685). Any unprivileged qube watching `@releaseDomain` with depth `1` (or `@releaseDomain/<domid>`) receives push notifications with the numeric domid and exact shutdown/destruction timestamps of every other domain.

**Earlier reports.** Already reported and tested in `R/ENTRY-XEN-20261217/FINDINGS.md` (`FINDING-02`), judged in `R/PRIORITY-ENTRY-XEN-F02-20261217/SUMMARY.md`, and independently verified from source on Claude Opus 5.5 in `R/XV-027/VERIFY.md` (`X44-0256-02`).

**Newer code.** Identical in dev-qubes `119f9b8f47` and upstream `staging`. Not present in r43, where `@releaseDomain` is restricted to `priv_domid`.

## X44-0252-04 | tools/xenstored/domain.c:723 | code-note

**Code.** When a guest dies while its stub domain is still alive (holding a `talloc_reference` on the guest's `conn` from `do_set_target()`), `do_check_domain()` (domain.c:720-729) sets `domain->conn = NULL`, calls `talloc_unlink(talloc_autofree_context(), conn)`, and clears `*notify = false` on the assumption that `destroy_domain()` just ran and fired `@releaseDomain`. Because the stub domain's reference keeps `conn` (and its child `domain`) alive, `destroy_domain()` does not run until the stub domain exits. This has two consequences: (1) if the guest died without first passing through the shutdown branch (lines 710-716), the non-domid `@releaseDomain` watch is suppressed until stubdom teardown; and (2) `domain` stays in `domhash` with `domain->introduced == true` and `domain->conn == NULL`, so if dom0 ever re-introduced that `domid` via `XS_INTRODUCE`, `domain_conn_reset()` (domain.c:1067) would dereference `NULL` (`conn`).

**Reach and effect.** `H1-xenstored` part `03-c` tested guest-dies-before-stubdom in harness mode 5 and confirmed no memory corruption or leak in normal teardown. Under Qubes defaults, patch 1011 prevents domid reuse and libxl never re-introduces a dead domid while its stubdom lives. Delayed `@releaseDomain` / dom0-only re-introduce crash -> code-note.

**Newer code.** Identical in dev-qubes `119f9b8f47`, upstream `staging`, and r43.

## X44-0252-05 | tools/xenstored/domain.c:318 | code-note

**Code.** `wrl_check_timeout()` (domain.c:318) computes `num = (uint64_t)(-domain->wrl_credit * 1000) * wrl_ndomains;`, where `domain->wrl_credit` has signed 32-bit type `wrl_creditt` (`int32_t`, domain.c:115). The multiplication by `1000` happens in 32-bit signed arithmetic before casting to `uint64_t`. The comment (316-317) assumes credit cannot go more negative than one transaction, but a non-transactional `XS_RM` of a subtree debits `wrl_config_writecost = 1000` twice per deleted node (`access_node(..., NODE_ACCESS_DELETE)` in `delnode_sub()`, core.c:1700, plus `rm_from_parent()` -> `remove_child_entry()` -> `write_node()`, core.c:1670, 1893) whenever `wrl_ntransactions > 0`.

**Reach and effect.** Overflowing `INT32_MAX` (2,147,483,647) requires `-domain->wrl_credit >= 2,147,484`, i.e., >= 2,148 debits (>= 1,074 deleted nodes in one `XS_RM`). On r44, one guest can reach ~2,021 nodes in a subtree via `X44-0249-04` (~4,042 debits -> `-4,042,000`, so `4,042,000,000` wraps in signed 32-bit to a negative value, sign-extends to `uint64_t`, and clamps `wakeup` to `INT_MAX`). That only delays that domain's own WRL wakeup timer if no other event wakes `poll()`; any other event updates its credit normally via 64-bit math in `wrl_credit_update()` (domain.c:269-276). Even if 2–3 cooperating guests build a >= 2,148-node subtree so `-wrl_credit * 1000` wraps past `2^32` to a small positive value giving `wakeup == 0`, `wrl_credit_update()` increases `wrl_credit` at `200,000 / wrl_ndomains` per second, so `-wrl_credit` drops below `4,294,968` within a few milliseconds and jumps to `INT_MAX`, preventing any sustained spin. Real signed-overflow UB, effect stays local to the calling domain's wakeup timer -> code-note.

**Newer code.** Identical in dev-qubes `119f9b8f47`, upstream `staging`, and r43.

## X44-0253-01 | tools/xenstored/domain.c:1789 | code-note

**Code.** `domain_alloc_permrefs()` (domain.c:1774-1800) is called by `do_set_perms()` (core.c:1844) before `get_node()` and owner checks. For each permission entry whose `domid` is not in `domhash` (up to `ACC_NPERM = 5` per request), it calls `xenmanage_get_domain_info()` (domain.c:1791) and, if the domain exists in Xen but has not yet been `XS_INTRODUCE`d, allocates an unintroduced `struct domain` in `domhash` via `alloc_domain(NULL, domid, unique_id)` (1794).

**Reach and effect.**
- **Live-domid oracle:** Refuted as in `X44-0249-03` (`EVTCHNOP_bind_interdomain` at xen/common/event_channel.c:395-438 already exposes live domids directly to any guest before XSM).
- **Domctl amplification:** Up to 5 `XEN_DOMCTL_getdomaininfo` hypercalls per failed `XS_SET_PERMS` request without WRL debit; minor cost relative to normal XenStore RPC traffic.
- **Unintroduced domain pre-allocation:** If a domain exists in Xen without being introduced to XenStore, `alloc_domain()` puts it in `domhash` with `introduced == false`. `do_check_domain()` frees it when it dies (domain.c:704-707), and `find_or_alloc_domain()` reuses it if later introduced. During a dom0 live-update, however, `dump_state_domains()` (domain.c:2337-2345) dumps every `domhash` entry while `dump_state_connections()` (2140) dumps only introduced connections, causing `read_state_domain()` (2354-2356) to `barf("referenced domain not found")` on restore. Qubes OS does not use xenstored live-update.

Real design/code defects (calling `domain_alloc_permrefs()` before access checks and dumping unintroduced domains on live-update), but no security or host-wide impact under Qubes defaults -> code-note.

**Newer code.** Identical in dev-qubes `119f9b8f47` and upstream `staging`. r43 has the same `domain_alloc_permrefs()` order (`domain.c:1340-1357`).

**Earlier reports.** None found.

## X44-0253-02 | tools/xenstored/domain.c:1784 | duplicate

**Code.** `domain_alloc_permrefs()` (domain.c:1783-1786) checks `conn->domain->features & XENSTORE_SERVER_FEATURE_DOMID_ANY` without checking `conn->domain != NULL` (unlike `feature_available()` at domain.c:395-401). For a dom0 Unix-socket client (`conn->domain == NULL`), any `XS_SET_PERMS` containing `DOMID_ANY` dereferences NULL and crashes `xenstored`.

**Earlier reports.** Exact duplicate of `R/ENTRY-XEN-20261217/FINDINGS.md` (`FINDING-03`) and tracker patch `patches/verified/ecosystem-xenstored-20261211/07-xen-staging-xenstored-0005-domid-any-null-deref-v2.patch` (dom0-only; r44 only, absent in r43).

**Newer code.** Identical in dev-qubes `119f9b8f47` and upstream `staging`; absent in r43 (no `DOMID_ANY` support).

## X44-0253-03 | tools/xenstored/domain.c:1806 | duplicate

**Code.** `domain_tree_remove_sub()` strips a dead domain's permissions from global nodes only, not from in-flight transaction copies. When a transaction commits, `finalize_transaction()` (transaction.c:405-410) updates `own->generation = ++generation` directly on the raw database header and writes it via `db_write()` without calling `domain_adjust_node_perms()` (domain.c:1806). If a new domain reuses the dead domain's `domid` before commit, its `d->generation` is now `<= own->generation`, so `chk_domain_generation()` (domain.c:1757-1764) treats the stale permission entry as granting access to the new domain.

**Earlier reports and Qubes reach.** Exact duplicate of tracker patch `patches/verified/ecosystem-xenstored-20261211/06-xen-staging-xenstored-0004-prune-stale-domain-permissions.patch` and `X44-0256-03` (`R/XV-027/VERIFY.md`). Under Qubes defaults, this is additionally unreachable because Qubes patch 1011 (`1011-Always-allocate-domid-sequentially-and-do-not-reuse-.patch`, present in both r44 and r43) allocates domids sequentially without reuse.

**Newer code.** Identical in dev-qubes `119f9b8f47`, upstream `staging`, and r43.

## X44-0253-04 | tools/xenstored/domain.c:1884 | needs-lab

**Code.** `domain_acc_add()` (domain.c:1884-1890), called with `no_dom_alloc = true` from `domain_nbentry_dec()` (domain.c:2010-2014), looks up `domid` via `find_domain_struct(domid)`. If absent, it sets `errno = ENOENT`, calls `corrupt(conn, "Missing domain %u\n", domid)` (triggering a full `check_store()`), and returns `-1`.

When Guest A grants Guest B write permission on `/local/domain/A/dir` (`XS_SET_PERMS`), Guest B creates `/local/domain/A/dir/node` (owned by B, `core.c:1483-1484`), Guest A opens a transaction `T` and reads both `dir` and `dir/node` inside `T` (copying `dir/node` with owner `B` into `T`'s private DB entries, `transaction.c:289`), and Guest B then exits/is destroyed:
- `destroy_domain(B)` (`domain.c:670-672`) removes B's global nodes and deletes `B` from `domhash`, but does not touch `T`'s private copy `gen/local/domain/A/dir/node`.
- Guest A sends `XS_RM("/local/domain/A/dir")` inside `T`. `delnode_sub()` (`core.c:1700-1708`) calls `access_node(..., NODE_ACCESS_DELETE)` first (setting `i->ta_node = false` at `transaction.c:312`), then calls `domain_nbentry_dec(conn, B)`.
- `domain_acc_add()` finds `B` missing from `domhash` and calls `corrupt()` -> **first full `check_store()`**. Inside `check_store()`, `check_transactions()` (`transaction.c:600`) skips `i` because `i->ta_node` is now `false`, so `clean_store()` deletes `gen/local/domain/A/dir/node` from `nodes`.
- `delnode_sub()` returns `WALK_TREE_ERROR_STOP` without calling `db_delete()` or returning `WALK_TREE_RM_CHILDENTRY` (leaving `node` listed in `gen/local/domain/A/dir`'s `children`), and `rm_node()` (`core.c:1744`) calls `corrupt()` -> **second full `check_store()`**.
- On every subsequent `XS_RM("/local/domain/A/dir")` inside `T`, `walk_node_tree()` reads `gen/.../dir`, sees `node` in `children`, resolves `transaction_prepend()` to `gen/.../node` (deleted by `clean_store()`), gets `ENOENT` with `funcs->enoent == NULL`, returns `WALK_TREE_ERROR_STOP`, and triggers another `corrupt()` + `check_store()` forever without WRL debit.

**Reach and effect.** Two cooperating unprivileged qubes (e.g., an AppVM and a disposable or second AppVM that exits) under Qubes defaults (`canonicalize()` permits cross-domain absolute paths once write permission is granted). Triggers unthrottled full-database `check_store()` scans and syslog floods in single-threaded dom0 `xenstored` (availability only; single-qube variant is `X44-0249-02`).

**What a test should observe.** With two test qubes A and B, have A grant `wB` on `/local/domain/A/dir`, B create `dir/node`, A start a transaction and read `dir` and `dir/node`, then shut down B. Have A send `XS_RM` on `dir` inside that transaction repeatedly. Observe `"corruption detected by connection <A>: err No such file or directory: Missing domain <B>"` followed by `"error when deleting sub-nodes of ..."` on the first call (two `check_store()` runs), and repeated `"error when deleting sub-nodes of ..."` + `"Checking store ..."` on each subsequent `XS_RM` in the same transaction.

**Newer code.** Identical in dev-qubes `119f9b8f47`, upstream `staging`, and r43 (`domain.c:1436-1441`, `core.c:1704, 1737`).

**Earlier reports.** None found.

## X44-0253-05 | tools/xenstored/domain.c:2004 | duplicate

**Code.** `domain_nbentry_inc()` (domain.c:2004-2008) stages per-request `ACC_NODES` increments in `conn->acc_list` (domain.c:1900-1913) rather than updating `d->acc_val[ACC_NODES]` immediately, while `create_node()` (core.c:1551) checks `domain_quota_add_exceeds(conn->domain, ACC_NODES, 1)` against committed `d->acc_val[ACC_NODES]` only, allowing a single deep `XS_WRITE`/`XS_MKDIR` to overshoot the 1,000-node quota by ~1,022 nodes once per domain (r44 regression).

**Relation to X44-0249-04.** Exact same defect seen from `domain.c:2004` rather than `core.c:1551`, judged `code-note` because `ACC_MEM` still caps memory at 2.5 MiB and the overshoot cannot be repeated after `acc_commit()`.

**Newer code.** Identical in dev-qubes `119f9b8f47` and upstream `staging`; absent in r43 (which used `domain_nbentry(conn)`).

## X44-0253-06 | tools/xenstored/domain.c:2084 | code-note

**Code.** `domain_memory_add(conn, domid, mem, no_quota_check)` (domain.c:2071-2098) fetches `ret = domain_acc_add(conn, domid, ACC_MEM, 0, true)` (the `ACC_MEM` of `domid`) and then calls `domain_chk_quota(conn, ret + mem)` (2084) before checking `!no_quota_check`. Two defects result:
1. **Domain mismatch:** `domain_chk_quota()` compares `domid`'s memory (`ret + mem`) against `conn->domain`'s hard/soft quota and sets `conn->domain->hard_quota_reported` / logs `conn->domain->domid` even when `domid != conn->id` (e.g., when a guest modifies an existing node owned by another domain that granted it write permission).
2. **Signed-to-unsigned wrap on negative `ret + mem`:** When `mem < 0` (`domain_memory_add_nochk()`), `domain_chk_quota()` still runs because the comment at lines 2080-2083 deliberately tests `!no_quota_check` second. If accounting drift ever left `ret + mem < 0`, passing it as `unsigned int` wraps to ~4 GiB (`>= quota`), logging a spurious hard-quota error and setting `hard_quota_reported = true`.

**Reach and effect.** Defect (1) only produces wrong-domain quota logging (or uses the wrong per-domain limit if custom quotas were configured); `construct_node()` always makes newly created guest nodes owned by `conn->id` (core.c:1483-1484), and `ACC_NODESZ` caps any existing modified node at 2,048 bytes. (If `domain_memory_add()` returns `ENOMEM`, any crash comes from `X44-0248-01`, which a guest already triggers on its own nodes.) Defect (2) never returns `ENOMEM` because `no_quota_check` is `true`, `domain_acc_add_valid()` clamps `acc_val` to `0` (domain.c:1865), and `domain_can_read()` checks `acc_val` directly rather than `hard_quota_reported`. Real accounting bugs with no independent cross-domain impact -> code-note.

**Newer code.** Identical in dev-qubes `119f9b8f47`, upstream `staging`, and r43 (`domain.c:1633-1659`).

**Earlier reports.** None found.

## X44-0254-01 | tools/xenstored/hashtable.c:89 | needs-lab

**Code.** `hashtable.c:89-99` (`hash()`) feeds `h->hashfn(k)` through a fixed, unkeyed bijective 32-bit mixer (Java 1.4). The global `nodes` hashtable (`core.c:2336`) uses `hash_from_key_fn()` (`core.c:2312-2322`), which is unkeyed deterministic DJB2 (`hash = hash * 33 + c`). Because DJB2 is linear over bytes and `hash()` is a bijection, colliding strings over the valid XenStore path alphabet (`[a-zA-Z0-9-_/@]`) are trivially constructed offline: for example, ASCII `'a'*33 + 'N' == 'b'*33 + '-' == 3279`, so any 10 independent `{"aN", "b-"}` pairs after a common prefix yield `2^10 = 1,024` distinct valid paths with the exact same 32-bit `hashvalue`. Every colliding entry lands in the exact same bucket regardless of table growth (`primes[]`), and `hashtable_search_entry()` (`hashtable.c:157`) evaluates `hashvalue == e->h` as `true` for every entry in the chain, forcing full `strcmp()` comparisons down the entire bucket.

**Reach and effect.** Any single unprivileged qube under Qubes defaults. Within default quotas (`ACC_NODES = 1000`, `ACC_PATHLEN = 2048`, `ACC_MEM = 2.5 MiB`), one qube can insert ~1,000 colliding ~2 KiB paths sharing a ~1,980-byte identical prefix into the global `nodes` hashtable (~2.05 MiB total), then flood unthrottled `XS_READ` requests for a non-existent colliding 2 KiB path (write rate limiting does not apply to `XS_READ`). Each `XS_READ` walks all ~1,000 entries and runs ~2 MiB of `strcmp()` inside single-threaded dom0 `xenstored`. (Combined with `V-026-02`, `check_store()` also degrades to `O(N^2)`.) Availability only; only a live benchmark can measure the real dom0 latency and CPU impact.

**What a test should observe.** From one unprivileged test qube, create ~1,000 nodes under `/local/domain/<id>/` using a ~1,980-byte common prefix plus 10 `{"aN", "b-"}` colliding pairs, then issue a loop of `XS_READ` calls for an unused colliding path of the same length. Compare `xenstored` CPU usage and dom0 `xenstore-read` latency against a control run with ~1,000 random non-colliding 2 KiB paths.

**Newer code.** Identical in dev-qubes `119f9b8f47`, upstream `staging`, and r43 (`hashtable.c` is byte-identical across all four trees).

**Earlier reports.** None found.
