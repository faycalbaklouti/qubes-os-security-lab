# QSC-03 correctness spot check

Reviewed all 33 entries: 15 agree, 9 clean-with-note, 9 missed-defect. The defects affect error reporting, cleanup, or state tracking.

GPT 6.2 Sol reviewed the checked-in `r44` source against the Gemini 4 Neon clean verdicts. The batch includes functions, script entry points, and patch sections. This was a static review; no components were built or run.

`missed-defect` means the code departs from its expected behavior. It does not mean the defect was previously unknown. `clean-with-note` records a limited caveat without changing the clean verdict.

## Missed defects

### `usr1_handler` (Q44-G-0066)

qubes-linux-utils/qmemman/meminfo-writer.c:135: The handler writes a plain int declared at line 19 and read by the wait loop at line 207. It is not a volatile sig_atomic_t, so C does not guarantee this signal-handler assignment or delivery of the flag to the wait loop.

### `set_nonblock` (Q44-G-0067)

qubes-linux-utils/qrexec-lib/ioall.c:38-41: F_GETFL failure returns -1, which passes the O_NONBLOCK bit test; F_SETFL failure is also ignored. If the mode change fails on an otherwise valid descriptor, the mid-transfer result check can block instead of returning when no reply is ready.

### `udev-usb-add-change:<script-main>` (Q44-G-0071)

qubes-linux-utils/udev/udev-usb-add-change:32-39: The script ignores the status of the QubesDB metadata and watch-notification write. The following best-effort modprobe command makes the script return success even if that write failed.

### `usb-detach-all:<script-main>` (Q44-G-0078)

qubes-app-linux-usb-proxy/src/usb-detach-all:5-9: A detach write can fail, but the loop keeps only the last iteration status. A later successful detach or skipped entry can make the suspend hook return success.

### `wait_for_detached` (Q44-G-0078)

qubes-app-linux-usb-proxy/src/usb-import:105-107: After ! negates a grep failure, $? is 0 in the branch. The function cannot distinguish a read error from no match. Also, [[ is not available on all /bin/sh implementations. An unreadable status file can end the wait as though the device were detached.

### `qemu-ifup:<script-main>` (Q44-G-0086)

qubes-vmm-xen-stubdom-linux/rootfs/qemu-ifup:6-7: A failed brctl addif is followed by ip link set up. If the latter succeeds, the script returns success although the interface did not join br0.

### `create_dm_snapshot` (Q44-G-0088)

qubes-core-admin/linux/system-config/create-snapshot:44-47: Failure in the size query or dmsetup exits without releasing loop devices newly allocated by the caller at lines 57-59. If no mapper node was created, the later cleanup has no node from which to find them.

### `VMCollection.__delitem__` (Q44-G-0089)

qubes-core-admin/qubes/app.py:843-847: Deletion removes the VM from the collection even when libvirt undefine failed: qubes-core-admin/qubes/vm/qubesvm.py:2810 swallows non-NO_DOMAIN errors too. A raising domain-delete handler also skips recording the deleted disposable ID.

### `VMMConnection.xs` (Q44-G-0089)

qubes-core-admin/qubes/app.py:199-208 and qubes-core-admin/qubes/app.py:242-246: The libvirt connection is cached before the XenStore handle is opened. If opening XenStore raises, the next access skips initialization at line 190 and returns None in place of the handle.

## Clean with notes

### `Image.get_from_stream_async` (Q44-G-0064)

qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py:263-267: readexactly() raises IncompleteReadError on truncation, so the following ValueError branch is unreachable. The async test explicitly expects IncompleteReadError.

### `wait_for_result` (Q44-G-0067)

qubes-linux-utils/qrexec-lib/pack.c:81-84: A failed or partial extension read is treated like a legacy reply with no filename. This can lose the filename diagnostic; the base result and CRC checks still use the header already read.

### `process_events` (Q44-G-0073)

qubes-app-linux-input-proxy/src/input-proxy-receiver.c:436: The loop treats an interrupted poll() like a permanent error at lines 450-452. An EINTR return ends the session rather than resuming the wait.

### `usage` (Q44-G-0073)

qubes-app-linux-input-proxy/src/input-proxy-receiver.c:463-464: The help omits -v for vendor and -p for product, though parse_options() accepts both at line 492.

### `USBDeviceExtension.__init__` (Q44-G-0076)

qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:525-526: Constructing a second Qubes app in the same process reinitializes the shared USB extension and replaces its cache and lock map. Existing live instances then lose access to that state through these attributes.

### `usage` (Q44-G-0080)

qubes-vmm-xen-stubdom-linux/helpers/add-fd.c:15-17: Help promises to stop at the marker or EOF, but the implementation at lines 79-87 searches each read separately. A marker split across reads is missed.

### `0004-QubesGUI-display-options.patch:<patch-hunk-13>` (Q44-G-0083)

qubes-vmm-xen-stubdom-linux/qemu/patches/0004-QubesGUI-display-options.patch:178-181: The old path names ui/meson.build.orig, but the hunk targets ui/meson.build. This relies on patch path selection in the Quilt build; no packaged build failure was established.

### `0004-QubesGUI-display-options.patch:<patch-hunk-9>` (Q44-G-0083)

qubes-vmm-xen-stubdom-linux/qemu/patches/0004-QubesGUI-display-options.patch:114-123: The QAPI hunk headers go from old line 1520 back to 1488 within one file diff. The offsets are inconsistent with the listed hunk order, so the patch tool has to locate the changes by context.

### `VMCollection.__contains__` (Q44-G-0089)

qubes-core-admin/qubes/app.py:850: Membership checks the VM object itself, whereas indexing at lines 825-832 resolves a BaseVM by UUID. A distinct BaseVM object with the same UUID can resolve by indexing but test absent with in.

See `SPOTCHECK.tsv` for all 33 verdicts in batch order.
