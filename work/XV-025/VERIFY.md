VERDICT X44-0236-01: needs-lab
VERDICT X44-0236-02: needs-lab
VERDICT X44-0236-03: code-note
VERDICT X44-0237-01: duplicate X44-0236-02
VERDICT X44-0239-01: duplicate QubesOS/qubes-issues#6829 (fix built and proved by RESUBMIT-V3-core-admin-1029, queued as qubes-vmm-xen patch 0631)
VERDICT X44-0240-01: duplicate X44-0242-01
VERDICT X44-0240-02: needs-lab
VERDICT X44-0240-03: code-note
VERDICT X44-0240-04: refuted
VERDICT X44-0241-01: refuted
VERDICT X44-0241-02: code-note
VERDICT X44-0241-03: duplicate EXP-U67 finding-02 (EXP-U67/finding-02/report.md, confirmed by EXP-U67-ver)
VERDICT X44-0241-04: duplicate tracker patches/qubes-vmm-xen-r4.3.patch "[PATCH 07/13] libxl: fail IGD passthrough setup if the OpRegion" (advisory 08-LOW, item 6)
VERDICT X44-0241-05: code-note
VERDICT X44-0241-06: code-note
VERDICT X44-0241-07: code-note
VERDICT X44-0241-08: code-note
VERDICT X44-0241-09: code-note
VERDICT X44-0242-01: needs-lab
VERDICT X44-0242-02: code-note
VERDICT X44-0242-03: duplicate tracker C-03 (audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md)
VERDICT X44-0242-04: code-note
VERDICT X44-0242-05: code-note
VERDICT X44-0243-01: duplicate tracker advisory 31-MEDIUM item 7 (kit work/H2-public-fixes/kits/xen-libxl-qmp-early-reply)
VERDICT X44-0243-02: needs-lab
VERDICT X44-0243-03: duplicate X44-0236-01
VERDICT X44-0243-04: duplicate X44-0242-02

# XV-025: second review of the leads from X44-0235 to X44-0244

All 27 leads are in libxl, the toolstack library in dom0: `libxl_json.c`, `libxl_nic.c`, `libxl_pci.c` and `libxl_qmp.c` of tree r44 (Xen 4.22.0 with the qubes-vmm-xen `main` queue). XF44-0235, XF44-0238 and XF44-0244 noted no leads. Line numbers below are r44 unless marked. Reviewer: Claude Opus 5.5 (another family than the Gemini 4 Neon finders; see SUMMARY.md).

## Facts every verdict below relies on

1. Asserts are live. Only `tools/firmware/Rules.mk` defines `NDEBUG`, and the r44 build of `libxenlight.so.4.22.0` made by the setup lane imports `__assert_fail` and `abort` (`nm -D`). A failed `assert()` in libxl aborts the toolstack process.
2. JSON uses yajl. `xen.spec.in` builds with `yajl-devel`. In the r44 function list, `jso_visiter` and `libxl__json_object_to_json_object` (the json-c code) are `built=no`, and `libxl__json_object_to_yajl_gen` is `built=yes`.
3. libvirt shares one libxl context and runs libxl callbacks on its event loop. In the libvirt libxl driver source on aws2 (`/srv/lanes/RESUBMIT-V3-core-admin-1029/src/libvirt-files/`), one `libxl_ctx_alloc` serves all domains (`libxl_conf.c:1894`). The driver registers the osevent hooks (`libxl_driver.c:706`) and delivers fd events from libvirt's event loop through `libxl_osevent_occurred_fd` (`libxl_driver.c:147`). That function holds `CTX_LOCK` for the whole libxl callback (`libxl_event.c:1505-1519`). PCI attach and CD-ROM change are synchronous calls on that context (`libxl_driver.c:3115`, `2974`).
4. A stub domain controls every QMP byte libxl reads. qmp-proxy (`vchan-socket-proxy`) relays the stub domain's QMP vchan to `/var/run/xen/qmp-libxl-<domid>` (`libxl_dm.c:2393-2464`).
5. dom0 talks QMP to a running stub domain only on a user action. Under Qubes defaults, the only QMP exchanges with the stub domain of a running HVM are PCI hot-attach (`libxl_pci.c:1149`, `1184`) and CD-ROM change (`libxl_disk.c:1069-1503`).
   - Suspend and resume of a stub-domain HVM use only xenstore and Xen, with no QMP (`libxl_dom_suspend.c:170-180`, `618-670`). libvirt's PMWakeup calls `libxl_domain_resume` (`libxl_driver.c:1510`).
   - PCI detach stops early for stub-domain HVMs: the HVM's `backend/pci/<domid>` is never written (`libxl_pci.c:1457-1458`), so `do_pci_remove` returns "PCI device not attached to this domain" (`1881-1893`). EXP-U18 (U18-04) saw this live.
   - libvirt never calls `libxl_retrieve_domain_configuration`.
   - At domain creation the stub domain is freshly booted and its guest has not run yet.

   So every QMP lead below needs a compromised stub domain plus a dom0 user action on that running HVM.
6. Support status. Xen's `SUPPORT.md:259-266` lists Linux device-model stub domains as "Supported, with caveats", and excludes only issues that affect the serviced guest or the stub domain itself. Effects on dom0's toolstack are therefore within Xen's security support. The Qubes threat model does not count availability-only effects as security issues.
7. Newer code is the same. In `QubesOS/xen` `dev-qubes` `119f9b8f47`, `libxl_qmp.c`, `libxl_json.c`, `libxl_pci.c`, `libxl_nic.c`, `libxl_internal.c`, `libxl_internal.h`, `libxl_event.c`, `libxl_disk.c` and `flexarray.c` are byte-identical to r44; `libxl_dm.c` differs in 3 lines that none of these leads uses. `xsa-history.tsv` lists no XSA for `libxl_json.c`. The XSAs that touched the other files (XSA-131 and 258 for `libxl_qmp.c`, XSA-57, 61, 302 and 476 for `libxl_pci.c`, XSA-403 for `libxl_nic.c`) do not cover the code below.
8. r43 is the same unless noted. The functions behind these leads have identical bodies in r43, with three exceptions that do not change the defects. `pci_add_dm_done` and `pci_remove_detached` differ only in the IRQ mapping code, the JSON functions differ only in json-c `#ifdef`s and `strncpy` against `memcpy`, and the stub-domain CD-ROM path (`cdrom_insert_stubdom_ejected`) exists only in r44.

## X44-0236-01: `libxl__json_parse` keeps every node on the long-lived AO gc, at quadratic cost (needs-lab)

Defect:
- Every node goes on the caller's gc. `libxl__json_parse` builds the tree with that gc (`yajl_ctx.gc = gc`, `libxl_json.c:1379`). For QMP the gc is the AO's (`STATE_AO_GC`, `libxl_qmp.c:1658`; parse at `1678`), so it is freed only when the whole operation completes.
- Entries per node: one for a scalar, three for an empty array or map (`libxl__json_object_alloc`, `libxl_json.c:729`, `734`, `flexarray_make` with `GCNEW` and `GCNEW_ARRAY`), plus copies of keys and strings.
- `libxl__ptr_add` scans `gc->alloc_ptrs` from slot 0 on every add (`libxl_internal.c:45-74`, loop at `56`), and slots are released only by `libxl__free_all`. Adding n entries to one gc therefore costs about n²/2 comparisons.
- Nothing bounds the node count except the 1 MiB message limit (`QMP_MAX_SIZE_RX_BUF`, `libxl_qmp.c:93`, `1612`). Event messages are dropped without being freed (`libxl_qmp.c:1837-1839`), so they accumulate for as long as the operation runs.

Reach: a compromised stub domain during any dom0-initiated QMP exchange (facts 4 and 5). One line of just under 1 MiB holding about 350,000 empty arrays makes about 1.05 million gc entries, which is about 5×10^11 comparisons inside a single `yajl_parse` call. That call runs on libvirt's event-loop thread with `CTX_LOCK` held (fact 3).

Effect: dom0's toolstack stalls for as long as the parse runs, and every libxl call for every qube blocks. The 10 s command timeouts cannot fire while the callback holds the thread. Events carrying one large string instead add about 1 MiB each to libvirtd's heap until the operation ends, ending in an OOM kill or the `abort()` in `libxl__alloc_failed` (`libxl_internal.c:20-43`). This is an availability effect on the host toolstack, beyond the stub domain's own guest. The missing NULL check on `libxl__yajl_alloc` (`1391`) only matters on malloc failure.

Newer code, r43 and earlier reports: same in dev-qubes and r43 (facts 7 and 8). I found no earlier report: the tracker's libxl QMP items are C-03 (the old synchronous client) and advisory 31 item 7 (an early reply), which is different code.

What a test should observe: give a stub-domain HVM a QMP responder under the test's control, then hot-attach a PCI device or change its CD-ROM.
- Before replying, the responder sends one event line `{"event":"X","data":[[],[],…]}` just under 1 MiB. The test should see libvirtd's event thread at 100% CPU inside `libxl__ptr_add` (perf or a gdb backtrace) for well over 10 s, and another qube's `virsh list` or start blocked for the same time.
- With repeated 1 MiB event lines that each carry one long string, libvirtd's RSS should grow by about 1 MiB per line and not drop until the operation ends.

## X44-0236-02: JSON pretty-printing of untrusted replies for error logs has no output bound (needs-lab)

Defect:
- `JSON(o)` (`libxl_internal.h:2272-2273`) calls `libxl__json_object_to_json` (`libxl_json.c:1529-1583`). That function writes the whole tree with yajl's beautify option on (`libxl_json.h:84-89`, indent four spaces per level) through the recursive `libxl__json_object_to_yajl_gen` (`991-1057`) and copies the result to the gc (`1577`). The log call then makes a third copy with `vasprintf` (`libxl__logv`, `libxl_internal.c:215`).
- The arguments are evaluated whatever the log level. Untrusted replies reach `JSON()` at ERROR level in five places: an unexpected id (`libxl_qmp.c:1803-1805`), an error during negotiation (`1812-1814`), an unexpected message (`1832`), an invalid message type (`1842-1843`), and an error reply without a description (`1893`). A sixth is the `query-pci` reply check (`libxl_pci.c:1287`).
- A scalar at depth d prints as about 4d+2 bytes. yajl parses up to depth 128, so a 1 MiB message of `0,` elements nested 126 deep prints as about 250 MB. The peak is three copies, roughly 750 MB, written out as one log line.

Reach: as for X44-0236-01. One invalid message per QMP exchange is enough; the exchange then ends with a protocol error.

Effect: a memory spike in libvirtd of several hundred MB per message and a log line of the same size. With Qubes' `dom0_mem=max:4096M` this can end in an OOM kill or a `libxl__alloc_failed` abort. That is an availability effect on the host toolstack and on dom0's log storage.

Newer code, r43 and earlier reports: same in dev-qubes and r43. No earlier report.

What a test should observe: the responder answers the first command with a top-level array nested 126 deep holding 50,000 to 100,000 `0` elements (100 to 200 KB). libxl should log "Unexpected message received: …" as one line of about 250 times the input size (25 to 50 MB), and libvirtd's peak RSS during that call should rise by about three times the line length.

## X44-0236-03: number parsing misreads exponents, negative overflow and stale `errno` (code-note)

Defect:
- `is_decimal` (`libxl_json.c:1096-1104`) looks only for `.`, so `1e5` goes to `strtoll` (`1124`), which stops at `e` and returns 1.
- The double overflow check (`1117`) compares only with `+HUGE_VAL`, so `-1e500` is stored as `-inf`, which `yajl_gen_double` later refuses to print.
- `errno` is not cleared before `strtod` and `strtoll` (`1115`, `1124`), so an `ERANGE` left over from an earlier token turns an exact `LLONG_MAX` or `LLONG_MIN` into a `JSON_NUMBER` string.

Reach and effect: numbers in QMP replies, which the stub domain writes and controls anyway, and libxl's own config JSON, which never contains exponent integers or those exact limits. Each case gives a wrong type or value inside one reply: a misread id becomes a protocol error, and `JSON()` prints `<invalid-json-object>`. No memory or state outside that reply is affected.

Newer code and r43: same in dev-qubes and r43.

## X44-0237-01: same as X44-0236-02 (duplicate)

This lead describes the same mechanism from the entry point, `libxl__json_object_to_json` with yajl beautify on (`libxl_json.c:1565-1580`). Its "abort on out-of-memory" part is `libxl__strndup` reaching `libxl__alloc_failed` (`libxl_internal.c:190-198`, `20-43`), which is the same effect. One test covers both.

## X44-0239-01: NIC hot-remove and hot-add skip the stub domain's copy of the NIC (duplicate)

The defect is real. `libxl_device_nic_remove` and `libxl_device_nic_destroy` come from `LIBXL_DEFINE_DEVICE_REMOVE(nic)` (`libxl_nic.c:551`) and act on the guest's domid only. `libxl__device_nic_add` (`271-276`) adds to the guest only. The stub domain's copy of each boot-time NIC, made at start (`libxl__dm_vifs_from_hvm_guest_config`, `libxl_dm.c`), is never touched again. An HVM that keeps its emulated NIC therefore keeps using the old net qube after a `netvm` change.

This is user-reported issue QubesOS/qubes-issues#6829 (security label). IF10 reproduced it live on 4.3.2. RESUBMIT-V3-core-admin-1029 built a libxl fix (qubes-vmm-xen patch 0631) and stub-domain changes, proved them on bare metal (fails on stock, passes with the fix, fails again with stock reinstalled), and queued both as `[sec:mid]` new-pr items (`JUDGE-QUEUE/items/RESUBMIT-V3-core-admin-1029-vmm-xen-pr.json` and `-stubdom-pr.json`). dev-qubes is unchanged.

## X44-0240-01: same chain as X44-0242-01 (duplicate)

This is the consumer side of X44-0242-01. On every error, `pci_add_qmp_device_add_cb` (`libxl_pci.c:1157-1190`) arms `pas->timeout_retries` again (`1170-1175`) without checking `libxl__ev_time_isregistered`. The second call comes from `qmp_ev_fd_callback`'s error path while the QMP connection is Connected (`libxl_qmp.c:1488-1498`). I count it once, under X44-0242-01. The fix can go in either place: dispose of the connection before arming the retry timer, as `pci_remove_qmp_query_cb` does (`1994`), or stop calling the callback from the Connected state.

## X44-0240-02: a failed PCI hot-attach leaves the stub domain's iomem, ioport and IRQ grants in place (needs-lab)

Defect:
- A hot-attach to a running stub-domain HVM first runs `do_pci_add` for the stub domain (`libxl_pci.c:1652-1656`). The stub domain is PV, so this goes straight to `pci_add_dm_done`.
- `pci_add_dm_done` grants the stub domain each BAR's ioport or iomem range (`1352`, `1362`), maps and grants the legacy IRQ (`1397-1405`), and sets pciback's `allow_interrupt_control` (`1427`). Only then does it call `libxl__device_pci_add_xenstore` (`1458`).
- A step can fail after those grants: the backend wait in `libxl__device_pci_add_xenstore` (`165-169`), the stub domain's pcifront wait (`device_pci_add_stubdom_wait`, `1666-1690`), or the HVM-side `device_add`. When one does, `device_pci_add_done` (`1755-1783`) only deletes `/libxl/pci/<bdf>/domid` (`1778`) and returns the error. Nothing revokes the grants; `pci_remove_detached`, which would, is not called.

Reach:
- The stub domain can cause the failure itself. When it already has a PCI device, `libxl__device_pci_add_xenstore` waits up to 10 s for its pciback backend to be Connected (`165`; `libxl__wait_for_backend`, `libxl_device.c:1473-1497`).
- pciback's backend state follows the frontend's (Linux `drivers/xen/xen-pciback/xenbus.c:518-560`). A stub domain that moves its own pcifront to Reconfiguring or Closing therefore makes the attach fail after the grants.
- On this path no backend entry is written for the new device, so pciback never claims it, and libxl lists it as assignable again.

Effect:
- The stub domain keeps iomem, ioport and IRQ permissions for a device dom0 now treats as free.
- If the user then attaches that device to another HVM, the attach succeeds: `xc_test_assign_device` passes and no pciback instance owns it. Xen then points the device's DMA at the new qube while the old stub domain can still map the device's BARs (a PV domain may map any frame in its iomem permissions) and program it. That would give the old stub domain a way into the new owner's memory through the device.
- This is the same class of leftover BAR access that XSA-476 fixed for detach.

Preconditions: a compromised stub domain of a running HVM that already has a PCI device (`sys-net`, `sys-usb`), a user hot-attach of a second device to it, and a later attach of that device elsewhere while the first HVM still runs.

Newer code, r43 and earlier reports: same in dev-qubes; r43 differs only in the IRQ mapping code. No earlier report: XF44-0111, XF44-0146 and XV-016 cite `pci_add_dm_done` only as the place where a successful attach grants access.

What a test should observe: use a running HVM H1 whose stub domain S1 already has one PCI device, and a second device P2 bound to pciback and unassigned.
- Inside S1, write its own `device/pci/0/state` to 7. The backend should leave Connected.
- Hot-attach P2 to H1. It should fail after about 10 s with "Backend … not ready" and "libxl__device_pci_add failed" in the libxl log.
- `xl debug-keys q` and then `xl dmesg` should still list P2's BAR frame ranges (from P2's sysfs `resource`), its I/O ports and its IRQ under S1, while `/libxl/pci/<P2>/domid` is gone.
- Attach P2 to a second HVM H2. It should succeed, and S1's ranges should still list P2's frames while P2 is assigned to H2.

No MMIO or DMA access needs to be attempted.

## X44-0240-03: PCI xenstore removal trusts "backend Connected" as proof, and its failure is ignored (code-note)

Defect:
- `libxl__device_pci_remove_xenstore` (`libxl_pci.c:230-354`) asks pciback to drop device i by writing `state-i` Closing and the backend `state` Reconfiguring (`275-276`). It then takes backend state Connected (`282`) as proof that the device is gone.
- pciback removes devices only when the frontend moves to Reconfiguring, and moves the backend to Connected whenever the frontend writes Connected (xen-pciback `xenbus.c:530-539`). A frontend that writes Connected without passing through Reconfiguring therefore gets libxl to delete `dev-i` while pciback still exports the device.
- A frontend that never answers makes the waits at `251` and `282` fail. `pci_remove_done` ignores that return value (`2216`), so the detach still reports success and the domid marker is removed (`2307`).

Reach under Qubes defaults: this function runs for PV domains and stub domains only.
- A stub domain's devices go through it only when its HVM is destroyed, and the stub domain is destroyed right after.
- A detach on the HVM itself never gets here for stub-domain HVMs (fact 5, U18-04).
- Live detach from a PV domain needs non-default PV passthrough.
- Only a direct `xl pci-detach` on the stub domain, run by dom0, reaches the live case.

Effect: libxl reports a device as free while pciback still serves it to the old domain. That domain's iomem, ioport and IRQ grants were revoked earlier, in `pci_remove_detached`. What remains is pciback config-space access, and pciback refuses to export the device to a second domain, so a later attach elsewhere fails.

Newer code and r43: identical.

## X44-0240-04: forged QMP `function` value skips the detach-time reset (refuted)

`pci_add_qmp_query_pci_cb` stores `PCI_DEVFN(slot, function)` from QEMU's reply in `pci->vdevfn` (`libxl_pci.c:1258-1271`), and `pci_remove_detached` skips the reset when `vdevfn & 7` is not 0 (`2167`). For an HVM with a stub domain, though, `pci_add_dm_done` never writes the HVM's backend entry (`1457`), the forged value is disposed with `pas->pci` (`1780`), and detach on such HVMs stops early (U18-04). Under Qubes defaults the QMP value never reaches `pci_remove_detached`.

Without a stub domain, which is not a Qubes configuration, every later attach still resets the device first (`libxl__device_pci_reset`, `1650`). Only an admin rebind to a dom0 driver skips both resets.

## X44-0241-01: a non-array `query-pci` reply finishes a detach with rc=0 (refuted)

`pci_remove_qmp_query_cb` treats a `query-pci` return that is not an array as an empty list (`libxl_pci.c:2003`), so the detach completes. Under Qubes defaults this is unreachable: `do_pci_remove` stops before any QMP for stub-domain HVMs (`1881-1893`, U18-04).

Where it is reached, a lying QEMU gets the same result by returning `[]`. The result is the normal end of a detach: libxl revokes the domain's permissions, resets the device and deassigns it. Nothing outside QEMU's own guest is affected. MSI-X entries left behind after a deassign with vectors still bound are a hypervisor matter, already recorded (EXP-U55 finding-09).

## X44-0241-02: nested and xenstore detach failures are reported as success (code-note)

Defect: `pci_remove_stubdom_done` passes 0 instead of the nested removal's rc (`libxl_pci.c:2200-2206`), and `pci_remove_done` ignores the result of `libxl__device_pci_remove_xenstore` (`2216`). `device_pci_remove_common_next` then removes the domid marker (`2307`) and reports success.

Reach and effect: the same as X44-0240-03, with which it shares the ignored return. Under Qubes defaults the HVM-level detach does not get here (U18-04), and at destroy the stub domain goes away right after. The result is a bookkeeping mismatch and a device that pciback still holds. There is no cross-domain access, because the BAR and IRQ grants were revoked earlier.

## X44-0241-03: swallowed `xc_deassign_device` error (duplicate)

`pci_remove_detached` logs a failed `xc_deassign_device` and then sets rc to 0 (`libxl_pci.c:2172-2175`, `2195`). This is EXP-U67 finding-02 (r43 `2328-2352`). EXP-U67-ver confirmed it and noted that no guest can make deassign fail in a default install.

The lead's other two parts:
- The HVM is reset and deassigned before the stub domain's device is removed (`2164-2191`). Only an HVM-level detach reaches this, which never happens for stub-domain HVMs under Qubes (U18-04). During that window the stub domain keeps only the access it already had.
- `pci_s->name` is copied by `libxl_device_pci_copy` (`2184`) and never disposed. That is a small dom0 leak, and only for named devices, which Qubes does not use.

## X44-0241-04: IGD OpRegion setup checks an unsigned `fread` result for `< 0` (duplicate)

Defect: Qubes patch 1017's `libxl__grant_igd_opregion_permission` compares `fread`'s `size_t` result with `< 0` (`libxl_pci.c:2528-2532`). A short read therefore leaves `igd_host_opregion` uninitialised, and 3 pages starting there are still granted to the stub domain and the guest (`2534-2546`). `stubdom_domid` is not checked for 0.

Reach: IGD passthrough only, which is opt-in. The value comes from dom0's sysfs config space of 00:02.0.

The tracker already carries the fix: `patches/qubes-vmm-xen-r4.3.patch` line 1742, "[PATCH 07/13] libxl: fail IGD passthrough setup if the OpRegion …", listed in `advisories/02-outside-threat-model-worth-fixing/08-LOW-xen-hypervisor-and-toolstack-fixes.md` (item 6, "Not in the report"). The code is unchanged in r44 and dev-qubes.

## X44-0241-05: a failed name lookup disposes uninitialised state (code-note)

Defect: `libxl__device_pci_remove_common` jumps to `out` when `name2bdf` fails (`libxl_pci.c:2239-2242`). That happens before `prs->xswait` and `prs->qmp` are initialised (`2245-2246`), and `device_pci_remove_common_next` then disposes them (`2302-2305`). `GCNEW` zeroed them, so `efd.fd == 0` counts as registered (`libxl_internal.h:1171-1172`). `libxl__ev_fd_deregister` then dereferences a NULL `nexus` or the zeroed list entry, and `libxl__xswait_stop` treats watch slot 0 as its own.

Reach and effect: `pci->name` comes from the dom0 caller (`xl pci-detach` by name), and Qubes passes BDFs. The calling toolstack process crashes. dom0 only.

## X44-0241-06: `/proc/cmdline` is opened before the cached answer is returned (code-note)

Defect: Qubes patch 1014's `libxl__is_insecure_pv_passthrough_enabled` opens `/proc/cmdline` (`libxl_pci.c:1506`) before returning its cached answer (`1511-1512`), so every call after the first leaks one FILE. `strtok` (`1527`, `1533`) is not thread-safe.

Reach and effect: it is called only for PV domains with PCI devices on hosts without an IOMMU, or when `xc_assign_device` returns `EOPNOTSUPP` (`libxl_create.c:1221-1226`; `libxl_pci.c:1448-1450`). That configuration is non-default and dom0-only. The effect is a file-descriptor leak in libvirtd.

## X44-0241-07: legacy VGA grants do not check for "no stub domain" (code-note)

Defect: Qubes patch 1017's `libxl__grant_legacy_vga_permissions` (`libxl_pci.c:2444-2506`) uses `libxl_get_stubdom_id` without checking for 0. Without a stub domain it grants to domain 0, and `xc_domain_memory_mapping` on dom0 fails, so domain creation fails. The error messages also add a page count shifted to bytes to a frame number (`2462`, `2471`).

Reach and effect: only `gfx_passthru` with a VGA device and no stub domain, a dom0 configuration that Qubes does not use. Creation fails; no guest input is involved.

## X44-0241-08: PCI backend entries are parsed without NULL checks (code-note)

Defect: `libxl__device_pci_from_xs_be` (`libxl_pci.c:2347-2394`) passes `dev-%d` to `sscanf` without a NULL check (`2357-2358`) and dereferences `strtok_r` results unchecked (`2373-2390`).

Reach and effect: the backend directory is dom0-owned and the guest may only read it (`be_perms`, `111-114`). A NULL comes only from a dom0-side race or a malformed dom0 write. The toolstack process crashes. dom0 only.

## X44-0241-09: a failed attach clears another domain's ownership marker (code-note)

Defect: `device_pci_add_done` removes `/libxl/pci/<bdf>/domid` on any error (`libxl_pci.c:1764-1779`), including failures that happen before `libxl__device_pci_add` wrote it (`xc_test_assign_device` at `1612-1620`, `libxl_pci_assignable` at `1639-1645`). A failed attach of a device in use by another domain therefore clears that domain's marker.

Reach and effect: only a dom0 request to attach a device already in use; guests cannot cause it. The device is then listed as assignable. A later attach to an HVM still fails at `xc_test_assign_device`, but an attach to a PV domain or a stub domain, which skip that check, would reset the device under its owner.

## X44-0242-01: `libxl__ev_qmp` calls its user callback again from the Connected state (needs-lab)

Defect:
- The contract (`libxl_internal.h:433-482`) says the callback runs once per send, and that a Connected ev only holds resources.
- The implementation keeps POLLIN armed in every state (`qmp_ev_ensure_reading_writing`, `libxl_qmp.c:1229-1245`). `qmp_ev_fd_callback` treats EOF, POLLHUP, a parse error or any unexpected message as an error and calls `ev->callback` (`1488-1498`), also when the ev is Connected and its last callback has already run.
- `libxl__ev_qmp_dispose` keeps `ev->callback` (`1970-1980`; `libxl__ev_qmp_init`, `1901-1926`, does not reset it).
- Related, seen while spot-checking `qmp_ev_parse_error_messages`: an error reply whose class is missing or unknown yields a code outside `ERROR_QMP_*` (`1853-1895`), yet `qmp_ev_handle_message` still marks the ev Connected (`1828`), against the contract's "otherwise: … ev is now Idle".

Consumers that keep the connection open while waiting for something else receive this second call:
1. PCI hot-attach to a stub-domain HVM.
   - `pci_add_qmp_device_add_cb` (`libxl_pci.c:1157-1190`) answers any `device_add` error by arming `pas->timeout_retries` for 1 s (`1170-1175`) with the connection still open. A garbage line or EOF within that second calls it again with `ERROR_PROTOCOL_ERROR_QMP`, and it registers the same `libxl__ev_time` a second time.
   - `libxl__ev_time_register_rel` does not check for that (`libxl_event.c:568-602`). The abortable is linked at the list head again (`2360`; a self-loop if it was already the head). `time_register_finite` inserts ev into `CTX->etimes` in front of itself (`489-490`, through `libxl_internal.h:4581`), leaving `ev->next == ev`. With libvirt's hooks it also allocates a second nexus while the first still points at ev (`483`); `time_deregister` clears only the current nexus (`503`).
   - When libvirt's first timer fires, `XEN_TAILQ_REMOVE` on the self-looped node leaves it linked (`1536`), and the retry runs. When the operation later completes, `pas` is freed while ev is still on `CTX->etimes` and the second nexus still points at it. The next timer insertion then walks freed memory or spins, and the second timer calls a function pointer read from freed memory (`libxl_event.c:1522-1539`, `time_occurs`).
2. CD-ROM change on a stub-domain HVM (r44 only). While the stub domain's PV disk is removed and added again through `cis->aodev`, `cis->qmp` stays Connected (`libxl_disk.c:1181-1251`). A second call goes to `cdrom_insert_done` (`1611-1624`), which completes the operation without stopping the aodev, whose watches and timers then point into freed state. This consumer is also lead X44-0220-01 (its Trigger A), which XV-023 is verifying.

Reach: a compromised stub domain, plus a user hot-attach or CD-ROM change on that running HVM (fact 5). libvirt makes both calls synchronously on its one shared context (fact 3).

Effect: list corruption and a use-after-free inside libvirtd, which runs as root in dom0. At best this is an abort or a hang of the whole toolstack. Because the freed memory holds a function pointer that is later called, I cannot rule out from the source alone that the outcome is worse than a crash.

Newer code, r43 and earlier reports: identical in dev-qubes. The QMP state machine and the PCI consumer are identical in r43; the stub-domain CD-ROM path exists only in r44. The CD-ROM consumer is X44-0220-01, from the same wave. For the PCI consumer and the root cause in `libxl_qmp.c` I found no earlier report; the tracker's QMP items (C-03, advisory 31 item 7) cover different code.

What a test should observe: in the stub domain of a running HVM, make the QMP responder answer `device_add` with `{"error":{"class":"GenericError","desc":"x"},"id":<id>}` and, within 1 s, send one invalid line (`X\r\n`) or close the connection. Then hot-attach a PCI device from dom0.
- The libxl log should show "Retrying PCI add 1", then "Error happened with the QMP connection to QEMU" and "Retrying PCI add 2" less than 1 s later, that is, before the first retry is due.
- Afterwards libvirtd (or `xl`) should crash or hang when the second timer fires or the next timer is inserted. Under valgrind or an ASan build of libxenlight, an invalid read of the freed `pci_add_state` should appear in `libxl_osevent_occurred_timeout`.
- The r44 CD-ROM variant: send a garbage QMP line while the stub domain's PV disk swap is in progress. `libxl_cdrom_insert` should return an error before the swap completes, followed later by `assert(!ao->complete)` or a use-after-free from the aodev callbacks.

## X44-0242-02: a queued lock-error callback cannot be cancelled by dispose (code-note)

Defect: when `connect()` fails in `qmp_ev_lock_aquired`, the error is delivered through `ev->ei` on the current egc (`libxl_qmp.c:1402-1411`). `libxl__ev_immediate` has no cancel operation, and `libxl__ev_qmp_dispose` neither removes `ei` nor keeps `rc` (`libxl__ev_qmp_init` sets `rc = 0`, `1925`). If the ev is disposed, or its operation freed, before the egc runs its immediates (`libxl_event.c:1579-1586`), `lock_error_callback` (`1414-1427`) runs on a disposed or freed ev and calls the user callback with rc 0.

Reach:
- The stub domain can make `connect()` fail only by making qmp-proxy stop listening.
- The dispose in the same egc needs a second failure that the guest does not control. That is either `qmp_prepare_cmd` failing (dom0 out of memory, `libxl_qmp.c:1952-1958`), or `libxl__spawn_spawn` failing after a send on the dom0-QEMU start path (`libxl_dm.c:2762-2767`, `3011-3017`; Qubes runs no dom0 QEMU), or a contended QMP lock whose holder exits in the same poll pass as the operation's timeout.
- Under libvirt each fd and timer callback runs in its own egc (`libxl_event.c:1505-1539`). That leaves only libxl's internal poll loop during synchronous calls, so there is no deterministic guest trigger.

Effect if hit: a second completion (an assert) or a use-after-free in the toolstack. This is a latent lifecycle defect.

## X44-0242-03: heap overflow in the old synchronous QMP reader (duplicate)

Defect: `qmp_next` (`libxl_qmp.c:396-482`) sizes its first copy with `strndup` (`449`) but records `rd` as the length (`450-452`). After an embedded NUL, the next `strncat` starts past the copy's string end and scans uninitialised bytes (`442-444`), so it writes past the allocation. `FD_SET` has no `FD_SETSIZE` check (`415`).

Reach: only the old synchronous client uses this, and only COLO and Remus call it. `qmp_run_command` (`792-807`) is reached from `libxl__qmp_restore`, `resume`, `hmp` and the nbd and replication helpers; `libxl__domain_resume_deprecated` and `libxl__domain_unpause_deprecated` are called only from `libxl_colo_*.c` and `libxl_remus.c`. Qubes never starts COLO or Remus.

This is tracker C-03 (`audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md`, lines 34 and 181-187; advisory 08-LOW). The `FD_SET` part is new, but it has the same reach and needs more than 1023 open descriptors in the process.

## X44-0242-04: the old synchronous client has no overall timeout and no receive limit (code-note)

Defect:
- `qmp_next` restarts its 5 s `select` timeout on every read (`libxl_qmp.c:406-427`) and never limits `incomplete` (`442-453`).
- `qmp_synchronous_send` ignores `ask_timeout` and loops until the reply id arrives (`635-664`), and `libxl__qmp_initialize` loops until connected (`751-756`). A peer that sends one byte at a time or streams events keeps these loops, and their gc, going indefinitely.
- `qmp_synchronous_send` also returns without `GC_FREE` when `qmp_send` fails (`646-648`).

Reach: COLO and Remus only, as for X44-0242-03. dom0 has to start them, and Qubes does not. The missing receive limit is already part of C-03.

## X44-0242-05: the old synchronous client accepts repeated greetings (code-note)

Defect: `qmp_handle_response` sends a new `qmp_capabilities` command and allocates a `callback_id_pair` for every greeting (`libxl_qmp.c:241-256`, `578-605`), with no state check; the asynchronous client has one (`1730`).

Reach and effect: COLO and Remus only. The list grows without bound in the calling process.

## X44-0243-01: replies to commands not yet sent are accepted (duplicate)

Defect:
- `qmp_ev_handle_message` accepts a reply whose id matches `ev->id` without checking that the command was written (`libxl_qmp.c:1800-1834`).
- The ids are predictable. `next_id` starts at 0x786c7100 (`1906`); the user's command takes 0x786c7100 (`1951`) and `qmp_capabilities` takes 0x786c7101 (`1759`).
- A greeting followed, in the same read, by a reply with id 0x786c7101 moves the state to `waiting_reply` while `tx_buf` still holds `qmp_capabilities`. The next POLLOUT hits `assert(!ev->tx_buf)` (`1514`), and with asserts live (fact 1) libvirtd aborts.
- In `waiting_reply`, a reply carrying a stale id is taken as the answer to the user's command, which has not been sent.

This is tracker advisory `02-outside-threat-model-worth-fixing/31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp.md` item 7 (line 91), with an RFC patch kit in `work/H2-public-fixes/kits/xen-libxl-qmp-early-reply/` (and `work/XK-e2e*/kits/`), upstream status "Pending as low priority". The code is still the same in dev-qubes and r43.

## X44-0243-02: the QMP read loop never yields while the peer keeps sending (needs-lab)

Defect: `qmp_ev_callback_readable` (`libxl_qmp.c:1569-1646`) handles every complete message in its buffer, reads again, and returns only on EAGAIN, after a user callback, or on an error. Events are dropped and the loop goes on (`1837-1839`). Nothing limits the messages, bytes or time spent in one call. After each message the rest of the buffer is moved to the front (`1685-1686`).

Reach: during any dom0-initiated QMP exchange, a compromised stub domain can keep its end of the socket non-empty with small event lines. Each event also adds gc entries (X44-0236-01), so libxl slows down the longer the loop runs, and the peer needs little bandwidth to stay ahead.

Effect: libvirt's event-loop thread never leaves the callback, and `CTX_LOCK` stays held throughout (`libxl_event.c:1505-1519`). The operation's own timeout (for example `pci_add_timeout`, 10 s) cannot fire, and every other libxl call in libvirtd blocks. The whole toolstack hangs until the stream stops, the stub domain is destroyed some other way, or libvirtd is killed. The `memmove` cost is minor, since it is bounded by the buffer size per read.

Newer code, r43 and earlier reports: same in dev-qubes and r43. No earlier report.

What a test should observe: the responder never answers the command and keeps sending `{"event":"X"}\r\n` lines.
- The 10 s command timeout should never fire, and libvirtd's event thread should stay inside `qmp_ev_callback_readable` (gdb backtrace).
- `virsh list`, and qubesd calls on unrelated qubes, should hang until the stream stops; libxl should then resume.
- libvirtd's RSS should grow steadily while the stream runs.

## X44-0243-03: same as X44-0236-01 (duplicate)

`qmp_ev_get_next_msg` parses every message on the AO gc (`libxl_qmp.c:1658`, `1678`), with `libxl__ptr_add`'s linear scan and ignored events never freed. This is the same mechanism as X44-0236-01, seen from the caller.

## X44-0243-04: same as X44-0242-02 (duplicate)

This is the same uncancelled `ev->ei` with `rc` reset to 0, seen from `libxl__ev_qmp_dispose` (`libxl_qmp.c:1970-1980`).
