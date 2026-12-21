VERDICT X43-0079-01: duplicate X44-0242-01 (XV-025 needs-lab, with X44-0240-01 as its PCI consumer; the r43 consumer and QMP state machine are identical; my reading: needs-lab)
VERDICT X43-0079-02: duplicate X44-0240-03 (XV-025 code-note; the function is identical in r43, r44 and dev-qubes; my reading: code-note)
VERDICT X43-0079-03: code-note
VERDICT X43-0079-04: code-note
VERDICT X43-0079-05: duplicate X43-0079-04 (the same NULL `state` read in qemu_pci_add_xenstore; my reading: code-note)
VERDICT X43-0079-06: duplicate X44-0240-04 (XV-025 refuted; identical code in r43; my reading: refuted)
VERDICT X43-0080-01: duplicate X44-0240-02 (XV-025 needs-lab; r43 differs only in the IRQ mapping lines; my reading: needs-lab)
VERDICT X43-0080-02: refuted
VERDICT X43-0080-03: duplicate X44-0241-02 (XV-025 code-note; my reading: code-note)
VERDICT X43-0080-04: refuted
VERDICT X43-0080-05: duplicate tracker patches/qubes-vmm-xen-r4.3.patch "[PATCH 07/13] libxl: fail IGD passthrough setup if the OpRegion" (advisory 08-LOW item 6; r44 copy X44-0241-04 in XV-025; my reading: code-note)
VERDICT X43-0081-01: duplicate QubesOS/qubes-vmm-xen#224 (our open PR; tracker advisory 31 item 2; r44 copy X44-0246-01; my reading: the defect stands, and a guest-driven trigger through dom0 grant-table exhaustion is possible but unverified, see below)
VERDICT X43-0081-02: refuted
VERDICT X43-0081-03: code-note
VERDICT X43-0082-01: code-note
VERDICT X43-0082-02: code-note
VERDICT X43-0082-03: duplicate tracker advisory 31 item 3 (fix patches/verified/userspace-c/m2-04-xen-419-vchan-socket-proxy.patch; my reading: code-note)
VERDICT X43-0082-04: duplicate R/RESUBMIT-CODE-vmm-xen-w2/tracker-notes/libxenvchan-blocking-unset.md and tracker advisory 31 item 2 (my reading: code-note)
VERDICT X43-0082-05: duplicate tracker advisory 31 item 3 (m2-04 fix; the stub-domain copy is audit/phase2/stubdom-virt.md F3; my reading: code-note)
VERDICT X43-0082-06: code-note
VERDICT X43-0082-07: code-note
VERDICT X43-0082-08: code-note
VERDICT X44-0258-01: duplicate XSA-514 (upstream 6b30eca0e388, in dev-qubes, not in r44) and X44-0256-01 (XV-027; tracker advisory 60 item 2 and patch 08; my reading: code-note)
VERDICT X44-0258-02: code-note
VERDICT X44-0258-03: code-note
VERDICT X44-0259-01: duplicate X44-0190-02 (XV-020 needs-lab; my reading: needs-lab)
VERDICT X44-0259-02: code-note

# XV-035: second review of the leads in X43-0077 to X43-0082 and X44-0257 to X44-0260

The ten finder lanes ran on Gemini 4 Neon. This review ran on Claude Opus 5.5 (`claude-opus-5-5`, see SUMMARY.md for the transcript count). XF43-0077, XF43-0078, XF44-0257 and XF44-0260 noted no leads. The other six lanes noted 27: 11 in r43 `libxl_pci.c`, 3 in r43 `libxenvchan`, 8 in r43 `vchan-socket-proxy`, 3 in r44 `xenstored` live update and 2 in r44 `acpi/cpu_idle.c`.

I read every lead against its own tree, compared it with the other tree and with QubesOS/xen `dev-qubes` at `119f9b8f47` on the lab host, and searched `xsa-history.tsv`, the tracker (`/srv/qubes-lab/tracker`) and the earlier lane records under R. Line numbers are in the lead's own tree unless marked. The descriptions below are mine, written from the code.

## Facts several verdicts rely on

1. **Same code.** `tools/libs/vchan/io.c`, `tools/libs/vchan/init.c` and `tools/vchan/vchan-socket-proxy.c` are byte-identical in r43, r44 and dev-qubes, with the Qubes patches 0602 and 0609 (0607 on `main`) applied in all three. r44 `libxl_pci.c` and `lu.c` are byte-identical to dev-qubes. In r43 `libxl_pci.c`, the functions behind the duplicate verdicts (`libxl__device_pci_remove_xenstore`, `libxl__device_pci_assignable_remove`, `pci_add_qmp_device_add_cb`, `pci_add_qmp_query_pci_cb`, `libxl__device_pci_add`, `device_pci_add_stubdom_wait`, `device_pci_add_stubdom_done`, `device_pci_add_done`, `pci_remove_stubdom_done`, `pci_remove_done`, `libxl__device_pci_destroy_all`, `libxl__grant_igd_opregion_permission`) have bodies identical to r44. `pci_add_dm_done` and `pci_remove_detached` differ only in the IRQ code, and `do_pci_add` and `do_pci_remove` only in their qemu-traditional branch. The hashes are in NOTES.md.
2. **dom0's QMP proxy.** libxl starts one `vchan-socket-proxy` per HVM with a stub domain, in client mode, with `--reconnect-marker=1`. The proxy connects to the stub domain's vchan at `/local/domain/<stubdom>/device-model/<guest>/qmp-vchan` and listens on `qmp-libxl-<guest>` for libxl (r43 `libxl_dm.c:2636-2707`, arguments at 2666-2672). The stub domain is the vchan server. It writes both ring indexes, `srv_live` and the notify bytes in the shared page, and every byte the proxy reads. Only libxl connects to the proxy's socket.
3. **When dom0 talks QMP.** Under Qubes defaults, dom0 opens a QMP session to a running stub domain only on a user action (PCI hot-attach, CD-ROM change; XV-025 fact 5). The proxy's `data_loop()` runs only while libxl has a connection open.
4. **libxenvchan in dom0.** qubes-core-vchan-xen wraps libxenvchan (`vchan/init.c:56`, `235`) and sets `blocking` after each init (`59`, `240`). dom0 is the vchan server in qubesdb-daemon (`daemon/db-daemon.c:729`) and in `qrexec-client` for calls dom0 starts (`daemon/qrexec-client.c:398`), and the client in qrexec-daemon, the GUI daemon and pacat-simple-vchan.
5. **PCI state of an HVM with a stub domain.** `pci_add_dm_done()` writes the HVM's own PCI backend only when the HVM has no stub domain (r43 `libxl_pci.c:1552-1553`). So `do_pci_remove()` finds no device for such an HVM and stops with `ERROR_INVAL` (2014-2025), and `libxl__device_pci_destroy_all()` lists nothing for it (2584). EXP-U18 (U18-04) saw the detach stop live.
6. **qemu-traditional.** r43 libxl takes its xenstore-based PCI paths only when `/libxl/<domid>/dm-version` is qemu-xen-traditional (`do_pci_add` 1161, `do_pci_remove` 2032). Qubes' libvirt template uses the Linux stub domain with qemu-xen, and uses the MiniOS stub domain with qemu-traditional only when the qube's `linux-stubdom` feature is false (qubes-core-admin `templates/libvirt/xen.xml:196-202`). r44 and dev-qubes no longer have the qemu-traditional code.
7. **Availability-only effects of the proxy.** For the proxy leads I count an effect as staying with the attacking qube when it changes only the QMP channel of that qube's own HVM, which its stub domain already controls, plus at most CPU time in dom0 that matches the CPU the attacker spends. None of these leads touches memory, state or a channel of another qube.

## X43-0079-01 | libxl_pci.c:1279 | a QMP error arms `pas->timeout_retries` again while the connection can still call back (duplicate)

`pci_add_qmp_device_add_cb()` (1264-1297) answers any error for an HVM with a stub domain by registering `pas->timeout_retries` for one second (1279-1282). It doesn't check whether that timer is already registered, and the QMP connection stays open. `qmp_ev_fd_callback()` in `libxl_qmp.c` is identical in r43 and r44, so a garbage line or EOF from the stub domain within that second calls the callback again and registers the same `libxl__ev_time` a second time.

XV-025 traced this as X44-0242-01, the QMP state machine calling its user callback again from the Connected state (needs-lab), with X44-0240-01 as this PCI consumer. The reach (a compromised stub domain plus a user PCI hot-attach) and the effect (a self-linked timer list in libvirtd, then a timer callback read from freed memory once the operation completes) are the same in r43. My reading agrees: needs-lab, one root cause.

## X43-0079-02 | libxl_pci.c:246 | stub-domain PCI removal trusts a backend state the frontend drives, and its failure is ignored (duplicate)

`libxl__device_pci_remove_xenstore()` (226-350) asks pciback to drop the device and then takes backend state Connected as proof that it did (271-282). Its caller ignores the result (`pci_remove_done()`, 2373). The function is identical in r43 and r44, Qubes patch 0601's shortcut included: when the backend is already Closed, it skips the handshake and removes the same xenstore entries (246, 268-269). It changes nothing in XV-025's reading of X44-0240-03.

Only a stub domain's own devices go through this function under Qubes defaults. That happens at HVM destroy, after which the stub domain is destroyed too, or on a manual `xl pci-detach` of the stub domain. HVM-level detach stops earlier (fact 5). The BAR, I/O port and IRQ grants were revoked before, in `pci_remove_detached()` (2248-2318). What can remain is pciback config-space access for a stub domain that is about to go away. Code-note.

## X43-0079-03 | libxl_pci.c:910 | assignable-remove leaves quarantine before the pciback unbind and ignores the unbind result (code-note)

`libxl__device_pci_assignable_remove()` (895-952) moves the device out of quarantine (`xc_deassign_device(DOMID_IO)`, 910), unbinds it from pciback without checking the result (921), and then rebinds the saved dom0 driver if asked (927-946).

The order doesn't open anything. The device has to leave quarantine before a dom0 driver binds, or that driver's DMA faults, so the deassign must come before the rebind. Doing it before the pciback unbind only moves the moment the device enters dom0's IOMMU context, and dom0 is the next owner either way. A device that comes back from a guest is reset in `pci_remove_detached()` (2324-2326) before it is deassigned into quarantine (2328-2332). If the unbind fails, the function still returns 0 (when no driver is saved) and leaves a device that is out of quarantine but still bound to pciback. That's wrong bookkeeping for the dom0 caller, not a guest-visible effect.

Reach: only the dom0 API, `xl pci-assignable-remove` or a direct libxl call. libvirt's libxl driver detaches and reattaches host devices through its own host-device code and has no call to libxl's assignable API (no `assignable` in `libxl_driver.c` or `libxl_conf.c`), and no Qubes component calls it (qubes-core-admin, qubes-core-admin-client, qubes-core-admin-linux). r44 (899-956) and dev-qubes are identical. No earlier report found.

## X43-0079-04 | libxl_pci.c:1074 | qemu-traditional PCI add passes unchecked xenstore reads to sscanf, strlen and strcmp (code-note)

`qemu_pci_add_xenstore()` (1042-1081) reads `state` from `/local/domain/<dm>/device-model/<domid>/state` (1052-1053) and later `vdevfn` from `.../parameter` (1069-1070), without NULL checks. `sscanf(vdevfn, ...)` (1074) and `strlen(state)` (1078) dereference NULL when a node is missing. The saved `state` is also the expected value that `libxl__wait_for_device_model_deprecated()` (1067) hands to `pci_ins_check()`. The wait helper calls the check only with the node's current value when the node exists (`libxl_exec.c:160-235`), and the check then runs `strcmp(state, orig_state)` with `orig_state` NULL (1036).

The stub domain owns that directory: libxl creates it with the stub domain as owner and the guest as reader (`libxl_dm.c:2450-2460`). So a stub domain that deletes `state` before the add, and writes it afterwards, makes the libxl process fault.

Reach: only with qemu-traditional, which means the MiniOS stub domain that Qubes uses only when the qube's `linux-stubdom` feature is false (fact 6). It also needs a compromised stub domain and a user PCI hot-attach; at creation the stub domain is fresh. Effect: SIGSEGV in the libxl user (libvirtd), so dom0's toolstack stops until it restarts. There is no memory corruption. It's unreachable under Qubes defaults and real in a non-default configuration, so code-note, as this wave treats other non-default options. The code is r43 only, because r44 and dev-qubes removed qemu-traditional. No earlier report found.

## X43-0079-05 | libxl_pci.c:1036 | the insert check compares with a NULL saved state (duplicate of X43-0079-04)

This is the third use of the same NULL `state` from X43-0079-04 (read at 1053, passed on at 1067-1068, compared at 1036). Checking the two reads in `qemu_pci_add_xenstore()` fixes all three. Same reach, code-note.

## X43-0079-06 | libxl_pci.c:1378 | QEMU's `query-pci` slot and function go unchecked into `pci->vdevfn` (duplicate, refuted)

`pci_add_qmp_query_pci_cb()` (1308-1397) is identical to r44, where XV-025 refuted X44-0240-04. For an HVM with a stub domain the value is never stored: `pci_add_dm_done()` skips the HVM's backend (fact 5), and `device_pci_add_done()` disposes `pas->pci` (1876). The stub domain's own backend entry was written earlier from libxl's own `vdevfn`. Detach and destroy of such an HVM don't use the HVM's list. A QEMU without a stub domain isn't a Qubes configuration. Refuted.

## X43-0080-01 | libxl_pci.c:1850 | a failed hot-attach keeps the stub domain's I/O memory, I/O port and IRQ grants (duplicate)

For a running HVM with a stub domain, `libxl__device_pci_add()` first adds the device to the stub domain (1747-1752). `pci_add_dm_done()` for the stub domain grants the BAR ranges (1452-1482), maps and grants the legacy IRQ (1493-1506) and sets pciback's `allow_interrupt_control` (1522). Only then does it write the stub domain's backend through `libxl__device_pci_add_xenstore()` (1553), which waits for the backend to be Connected (166-170). When that wait, the stub domain's pcifront wait (1761-1785) or the HVM's `device_add` fails, `device_pci_add_done()` (1850-1878) only removes the domid marker (1873). Nothing revokes the grants.

These functions are identical in r43 and r44 apart from the IRQ mapping code, so this is XV-025's X44-0240-02 (needs-lab, with a test plan). My reading agrees.

## X43-0080-02 | libxl_pci.c:1958 | qemu-traditional PCI remove writes back a `state` that may be NULL (refuted)

`qemu_pci_remove_xenstore()` (1927-1961) reads `state` (1937-1938) and writes it back with `strlen(state)` (1957-1958), without a NULL check.

No Qubes configuration gets there. The function runs only from `pci_remove_qemu_trad_watch_state_cb()`, which `do_pci_remove()` starts after finding the device in the HVM's own backend list (2014-2040). With any stub domain, MiniOS or Linux, that list is empty (fact 5). Detach then stops with `ERROR_INVAL` (2025), and destroy lists nothing for the HVM (2584). qemu-traditional without a stub domain, as a QEMU process in dom0, is not a Qubes configuration. Refuted.

## X43-0080-03 | libxl_pci.c:2362 | stub-domain and xenstore detach errors are reported as success (duplicate)

`pci_remove_stubdom_done()` passes 0 instead of the nested removal's result (2362). `pci_remove_done()` ignores the result of `libxl__device_pci_remove_xenstore()` (2373). Both are identical in r44 (2200-2219), where XV-025 rated X44-0241-02 code-note for the same reach as X43-0079-02. My reading agrees.

## X43-0080-04 | libxl_pci.c:2584 | destroying an HVM with a stub domain never deassigns its PCI devices in libxl (refuted)

The observation is right. `libxl__device_pci_destroy_all()` lists the HVM's devices from its own backend (2584), which is empty when the HVM has a stub domain (fact 5), so libxl never calls `xc_deassign_device()` for that HVM (2328-2332 runs once per listed device).

It isn't a defect, because Xen releases the devices itself, before anything the device could reach is freed. `domain_kill()` calls `domain_relinquish_resources()`, whose first step is `pci_release_devices()` (r43 `xen/arch/x86/domain.c:2416-2418`). That function (`xen/drivers/passthrough/pci.c:971` onwards) calls `deassign_device()` for every device of the dying domain, which moves it to quarantine or to dom0. Only then are the IOMMU page tables (`PROG_iommu_pagetables`) and the domain's memory released. The stub domain's own teardown removes its device list in libxl, which revokes its permissions and resets the device (2248-2326). So no device keeps an IOMMU context that maps freed memory. r44 and dev-qubes are the same. Refuted.

## X43-0080-05 | libxl_pci.c:2685 | IGD OpRegion setup checks `fread()`'s `size_t` result with `< 0` (duplicate)

`libxl__grant_igd_opregion_permission()` (2665-2711) is identical to r44, where XV-025 found X44-0241-04 to be the tracker's patch 07/13 (advisory 08-LOW item 6). Reach: IGD passthrough only (`gfx_passthru`), set by dom0. The value comes from dom0's sysfs view of 00:02.0's config space. Code-note reading.

## X43-0081-01 | vchan/io.c:364 | a failed server init unmaps and frees fields that `malloc()` left uninitialised (duplicate)

`libxenvchan_server_init()` (`init.c:329-380`) allocates the control structure with `malloc()` (338). It sets `ring`, `event`, `is_server`, `server_persist`, the two ring orders (342-361) and `gntshr` (363), but not the buffer pointers or `xs_path`. If `init_evt_srv()` (369) or the first share in `init_gnt_srv()` (80-85, which returns before the code that resets the orders at 131-136) fails, `libxenvchan_close()` unshares `read.buffer` and `write.buffer` whenever their order is at least a page (`io.c:364-369`). It also calls `close_xs_srv()` (392), which passes the garbage `xs_path` to `xs_rm()` and `free()` (`init.c:305-319`).

This is tracked. It's tracker advisory 31 item 2 and our open PR QubesOS/qubes-vmm-xen#224, which zeroes the structure. Its proof (`work/L3-e2e-ipc/proof/QubesOS__qubes-vmm-xen__224/`) shows the SIGSEGV in `qrexec-client` when grant sharing fails. The r44 copy is X44-0246-01, whose verifier XV-026 hasn't finished. The code is identical in r43, r44 and dev-qubes.

On reach, the finder writes that a qube can fill gntalloc's 1,024-grant limit by keeping dom0's old pages mapped across qubesdb-daemon reconnects. That part doesn't hold. Linux's `__del_gref()` lowers `gref_size` whenever dom0 drops a page, also while the peer still maps it, and hands the page to `gnttab_end_foreign_access()`, which defers its release (linux-next `drivers/xen/gntalloc.c:176-201`). What a lingering mapping keeps in use is a dom0 grant-table entry. A qube that keeps reconnecting and mapping could therefore fill dom0's grant table (Xen's default `max_grant_frames` is 64, r43 `grant_table.c:108`). Then every dom0 vchan server init would fail and reach this code. I didn't verify that chain. It belongs to item #224 as a question for its lab test, not to a new finding.

## X43-0081-02 | vchan/io.c:365 | patch 0602 unmaps a client's data rings through the `gntshr` member of the handle union (refuted)

Qubes patch 0602 replaced `munmap(buffer, 1 << order)` with `xengntshr_unshare(ctrl->gntshr, buffer, pages)` for both roles (`io.c:364-369`). For a client the union holds the `gnttab` handle (`libxenvchan.h:72-75`).

On Linux, `xengntshr_unshare()` calls `osdep_gntshr_unshare()`, which ignores the handle and unmaps `count * 4096` bytes (`tools/libs/gnttab/gntshr_core.c:88-91`, `linux.c:508-512`). That's the same call the code made before the patch. The client's gntdev grant mappings are released when `xengnttab_close()` closes the device a few lines later (`io.c:389`). dom0 and the Linux stub domains run Linux. Only the MiniOS backend uses the handle, and Qubes' default stub domain isn't MiniOS. There's no change in behaviour. Refuted.

## X43-0081-03 | vchan/io.c:266 | a blocking write adds `do_send()`'s -1 to the `size_t` position (code-note)

In `libxenvchan_write()`'s blocking loop, `pos += do_send(ctrl, data + pos, avail)` (266) doesn't check the result. `do_send()` returns -1 when `send_notify()` fails (228-229), after it has already copied the data and moved the producer index (215-227). The position then drops by one, wrapping from 0 to `SIZE_MAX`. The next round sends from `data + pos` with a length computed from the wrapped value: it repeats data and reads a byte in front of the caller's buffer.

The peer can't cause the failure. `send_notify()` fails only when `xenevtchn_notify()` does. On Linux that is `IOCTL_EVTCHN_NOTIFY`, which returns `ENOTCONN` only when the port isn't bound in this process's evtchn file. A peer that closes its end or dies leaves our port unbound in Xen, but the driver keeps it in its table and the notify still returns 0. Only callers that set `blocking` reach this loop (fact 4). Code-note. It's the same in all three trees. The Windows libxenvchan has the same line in another repository (EXP-U33 U33-F07b).

## X43-0082-01 | vchan-socket-proxy.c:286 | after the stub domain marks the vchan closed, the drain loop runs as long as the peer keeps data ready (code-note)

When the vchan event fires and `libxenvchan_is_open()` is false, `data_loop()` flushes `outbuf` to libxl (332-333), closes the socket (334-337) and calls `discard_buffers()` (338). For a client, `is_open` is the `srv_live` byte the stub domain writes. `discard_buffers()` loops while `libxenvchan_data_ready()` is non-zero (286-291). The stub domain writes the producer index. It can keep `0 < prod - cons <= ring size` after every read and so keep the loop going. If it lets `data_ready` report data that the following read no longer finds, `libxenvchan_read()` returns -1 because the vchan is closed, and the proxy exits (287-289).

Reach: a compromised stub domain during a QMP session dom0 opened (fact 3). Effect: the proxy for that one HVM spins on one dom0 vCPU while the stub domain keeps one of its own vCPUs busy feeding it, and that HVM's QMP stops working. Or the proxy exits. Reads stay bounded by `BUFSIZE` into `inbuf`, and nothing outside the HVM's own QMP channel changes (fact 7). Code-note. It's the same in r44 (X44-0247-01, XV-026 pending) and dev-qubes. No tracker item covers it.

## X43-0082-02 | vchan-socket-proxy.c:355 | on socket EOF the proxy waits for the stub domain's event with no timeout (code-note)

When libxl closes its end while `inbuf` still holds data, `data_loop()` runs `while (insiz) { vchan_wr(); libxenvchan_wait(); }` (353-356). `libxenvchan_wait()` blocks in `xenevtchn_pending()` until the stub domain sends an event, even when `vchan_wr()` has just written everything. A stub domain that never consumes or never notifies keeps the proxy blocked for good. Later QMP connects for that HVM then time out in libxl. No CPU is used and no other qube is affected. The stub domain could stall its own QMP just as well by not answering (fact 7). Code-note. Same in all three trees.

## X43-0082-03 | vchan-socket-proxy.c:377 | client mode scans the server's data for the reconnect marker and carries buffers into the next session (duplicate)

Patch 0609 scans data from the vchan for the marker in both modes (377-399), although the option says the client sends the marker and the server expects it. In dom0's client mode, a 0x01 byte from the stub domain ends the session: the proxy closes libxl's socket and returns from `data_loop()` (393-398). It sets `outsiz` to the bytes after the marker (391-392) and leaves `insiz` as it was. So the next libxl session first receives the stub domain's leftover bytes, and the stub domain receives libxl's unsent commands.

This is tracker advisory 31 item 3. Its patch m2-04 limits the scan to server mode and clears both buffers, and the advisory records "Not sent: no impact" because every byte involved is the stub domain's own, or libxl's commands to that stub domain. I agree.

## X43-0082-04 | vchan-socket-proxy.c:546 | the proxy never sets `ctrl->blocking`, which `libxenvchan_client_init()` leaves uninitialised (duplicate)

`libxenvchan_client_init()` allocates with `malloc()` (`init.c:416`) and sets `ring`, `event`, `gnttab`, both orders and `is_server` (425-429), but not `blocking`. The proxy never assigns it. This is recorded in R/RESUBMIT-CODE-vmm-xen-w2/tracker-notes/libxenvchan-blocking-unset.md and in tracker advisory 31 item 2.

The finder's heap-reuse detail holds. `connect_vchan()` frees the watch block right before the init's `malloc(88)` (257-258). `xs_read_watch()` sizes that block as two pointers plus the event's path and token (`tools/libs/store/xs.c`, `malloc(sizeof(char*) * num_strings + msg->hdr.len)`). For a child-path event such as `.../qmp-vchan/event-channel` this is 77 bytes or more, the same 96-byte glibc class as the structure, so the structure gets that block back. Offset 28, which holds the bitfields, then contains byte 12 of `/local/domain/`, the letter `n`. Bit 2 of 0x6e is set, so `blocking` is 1. For the base-path event the block is in the 80-byte class, and the value comes from whatever the last 96-byte chunk held.

With `blocking` at 1, `vchan_wr()` waits until the stub domain consumes, the same stall as X43-0082-02. With 0, writes may be partial, and the proxy handles that. Either way only the HVM's own QMP is affected. Code-note reading.

## X43-0082-05 | vchan-socket-proxy.c:364 | a `read()` that returns -1 with `EAGAIN` lowers `insiz` (duplicate)

`if (ret) insiz += ret;` (364-365) follows a `read()` that may return -1 with `EAGAIN` (345-347). `insiz` then becomes -1, `vchan_wr()` passes it to `libxenvchan_write()` as `SIZE_MAX` (108), and `do_send()` copies up to the free ring space from `inbuf`, past its 8 KiB. This is tracker advisory 31 item 3, with the m2-04 fix. The stub domain's own copy of the proxy is audit/phase2/stubdom-virt.md F3.

Reach: `read()` would have to return `EAGAIN` right after `select()` reported libxl's AF_UNIX socket readable. The proxy is that socket's only reader, so neither the stub domain nor libxl's normal use produces it. Code-note reading.

## X43-0082-06 | vchan-socket-proxy.c:127 | SIGPIPE, `exit(1)` on socket or vchan errors, and an `EAGAIN` spin when the vchan closes (code-note)

`socket_wr()` exits on any write error except `EAGAIN` (126-128). The proxy keeps SIGPIPE at its default, which `libxl__exec()` resets before the exec (`libxl_exec.c:89`), so a write after libxl closed its socket kills the process. `vchan_wr()` exits when `libxenvchan_write()` fails (108-111), which it does as soon as the stub domain marks the vchan closed. The `while (outsiz) socket_wr()` loop (332-333) spins on `EAGAIN` until libxl reads or closes its end.

Effect: the proxy exits or spins briefly, and libxl's QMP for that HVM fails afterwards. XV-023 rated the follow-on, libxl sending SIGHUP at stub-domain teardown to a proxy pid that may have been reused, as code-note (X44-0223-01). The stub domain can't aim it, and only the HVM's own channel is affected (fact 7). Code-note. Same in all three trees.

## X43-0082-07 | vchan-socket-proxy.c:557 | a failed write of the reconnect marker ends the proxy for good (code-note)

After each accepted connection and `connect_vchan()`, the client writes the one-byte marker (552-559). If `libxenvchan_write()` doesn't return 1, it logs an error and breaks out of the main loop (557-558), and the proxy exits with status 0. The stub domain controls both outcomes. It can mark the vchan closed, and the write returns -1. With `blocking` at 0, it can also report the ring as full through the consumer index, and the write returns 0. QMP for that HVM is then gone until the HVM restarts, plus X44-0223-01's stale pid. Only the HVM's own channel is affected. Code-note. Same code from patch 0609 (r43) and 0607 (r44).

## X43-0082-08 | vchan-socket-proxy.c:255 | `connect_vchan()` waits for the stub domain's vchan with no timeout and retries on every watch event (code-note)

`connect_vchan()` (226-277) watches the stub domain's `qmp-vchan` path and `@releaseDomain`, and calls `libxenvchan_client_init()` on every event (255-269). It stops only on success or when the domain is gone or dying, and it doesn't watch the accepted libxl socket. The path is under `/local/domain/<stubdom>/`, which the stub domain can write. Each of its writes there costs the proxy one xenstore connection with two reads, and one domain-info call. If the stub domain never offers the vchan, the proxy stays here and libxl's QMP for that HVM times out. The extra dom0 work per guest xenstore write is a small constant. Code-note. Same in all three trees.

## X44-0258-01 | xenstored/lu.c:168 | the live-update reader takes record lengths and types from the stream as they are (duplicate)

`lu_read_state()` (148-218) reads each record header, then `head.length` bytes, and dispatches on `head.type` (170-207). It checks only that the read stays inside the file (`lu_read_data()`, 129-146). It doesn't check that the length is a multiple of 8 or at least the size of the record structure, and it skips unknown types. A writer that frames a record wrongly therefore makes the reader take a header from inside the next record.

In r44 that framing error is XSA-514 (CVE-2026-79607). For a watch with a depth, `dump_state_watches()` counts `sizeof(swe)` bytes in the header but writes `sizeof(sw)` (`watch.c:336-358`). The reader then takes the start of the next record as a header (a connection id and a guest's path and token lengths), and possibly the guest's own watch path and token bytes as a record. Upstream fixed the writer in 6b30eca0e388, which dev-qubes carries and r44's queue doesn't. The remaining pad mismatch is tracker advisory 60 item 2 with patch 08. XV-027 filed X44-0256-01 as their duplicate.

The reader trusts a file its predecessor wrote (`state_dump` in xenstored's run directory, created 0600, `lu.c:291-306`). Its missing checks matter only together with such a writer bug. Reach: only a live update that dom0 starts (`do_control()` refuses unprivileged connections, `control.c:343-344`), and Qubes doesn't support live update (advisory 60, marmarek on qubes-vmm-xen#229). r43 has no depth watch record. My reading: code-note.

## X44-0258-02 | xenstored/lu.c:399 | a failed exec of the new binary leaves xenstored running with a closed xenmanage handle and without the domain-exception VIRQ (code-note)

`lu_activate_binary()` calls `domain_deinit()` (399) before `lu_exec()` (401). `domain_deinit()` unbinds `VIRQ_DOM_EXC` and calls `xenmanage_close(xm_handle)` without clearing the pointer (`domain.c:1740-1746`). If `execvp()` fails, `lu_exec()` returns an error (`lu_daemon.c:17-23`), `do_lu_start()` sends it and frees `lu_status` (`lu.c:440-449`), and xenstored keeps running. Later domain checks then call xenmanage with the freed handle (`domain.c:740`, `773`, `919`, `1607`, `1791`), and a second live-update attempt closes it again.

Reach: a privileged XS_CONTROL live-update plus an exec failure, so dom0 only. Code-note. r43's `domain_deinit()` only unbinds the VIRQ (r43 `domain.c:1305-1309`): after a failed exec, r43 xenstored stops getting domain-death notifications but has no freed handle. dev-qubes is identical to r44.

## X44-0258-03 | xenstored/lu.c:110 | `fdopen()`'s result isn't checked before the dump file is read (code-note)

`lu_get_dump_state()` stores `fdopen(fd, "r")` without a check (110), and `lu_read_data()` then calls `fread()` on it (142). `fdopen()` fails only on an allocation or mode error, so this needs an allocation failure at the start of a dom0-started live update in the new xenstored, which then crashes instead of exiting with a message. Code-note. r43 maps the dump with `mmap()` (r43 `lu_daemon.c:20-45`) and has no such call. dev-qubes is identical to r44.

## X44-0259-01 | acpi/cpu_idle.c:743 | the ACPI idle driver runs softirqs and the waking interrupt while the CPU is left out of RCU grace periods (duplicate)

`acpi_processor_idle()` calls `rcu_idle_enter()` (743) and then `process_pending_softirqs()` (745). After the C-state it enables interrupts (794, 871, 880) before `rcu_idle_exit()` (881, 889), so the interrupt that woke the CPU is handled while the CPU is in `idle_cpumask`, which `rcu_start_batch()` leaves out of every grace period (`rcupdate.c:368`). The guest IRQ path does lockless radix-tree lookups of pirq data in that window. Radix-tree nodes and pirq structures are freed with `call_rcu()` (`radix-tree.c:70-75`, `common/domain.c:2425-2429`), so a grace period can end while such a lookup is under way on the idle-marked CPU.

This is the window XV-020 judged as X44-0190-02 (needs-lab), which names both idle drivers. My reading agrees. It's the same in r43 and dev-qubes.

## X44-0259-02 | acpi/cpu_idle.c:1382 | with `mwait-idle-acpi`, the Cx upload for CPU 0 runs init-only code and writes read-only data after boot (code-note)

Qubes patch 0625 (r44) makes `set_cx_pminfo()` call `mwait_idle_init(&cpu_nfb, true)` when no idle driver is active yet (1378-1394). That reaches `mwait_idle_probe(true)` (`cpu/mwait-idle.c:2015-2042`, `1828-1891`). There, `mwait_idle_state_table_from_acpi()` writes `idle_cpu_acpi.state_table` (1817), but `idle_cpu_acpi` is `__initdata` (1305). Next, `icpu = idle_cpu_acpi` (1847) writes `icpu`, which is `__ro_after_init` (111), and the probe then calls `cmdline_table_adjust()` (1891), which is `__init` (1646). By then `init_done()` has destroyed the init mappings and mapped `.rodata` and `ro_after_init` read-only (`setup.c:853-875`), so the first write is a fatal page fault in Xen.

Reach: the opt-in Xen option `mwait-idle-acpi` (default false, `mwait-idle.c:85-86`), and an Intel family-6 CPU with MONITOR that the built-in table doesn't cover, so the boot-time `mwait_idle_init(false)` failed and `pm_idle_save` is still NULL. Then comes dom0's `XENPF_set_processor_pminfo` for CPU 0, which dom0's `xen-acpi-processor` driver sends at every boot. dom0 only, so code-note.

For anyone who sets that option on such a CPU, R4.4's Xen would crash at every boot, so it's worth a tracker note on the Qubes patch. r43's version of the patch (0627) keeps `idle_cpu_acpi` `__read_mostly`, keeps `icpu` as a plain pointer (r43 `mwait-idle.c:1326`, `114`, `1695`) and has no `cmdline_table_adjust()`. It writes `__ro_after_init` data (`preferred_states_mask`, 88) only if `preferred-cstates=` is also given (1740-1758). dev-qubes `b80d15b058` has the r44 code (`__initdata idle_cpu_acpi` at 1305, the `cmdline_table_adjust()` call at 1891).
