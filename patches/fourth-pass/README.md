# Fourth-Pass Patches — strict withdrawal and validation status

> **STOP:** Fourth-pass patches **10, 16, 17, 22, 24 and 25** are [WITHDRAWN](../WITHDRAWN.md) as unsafe or incomplete. Their original URLs now contain a warning **with no applicable diff**. In particular, 25 has a fail-open qrexec authorization regression; 10 can write through a freed XenStore domain. Do **not** use the old [verification.log](verification.log), [26-diff application log](../../verification/maintainer-triage/series-check-2026-12-02.txt) or [25-diff application log](../../verification/maintainer-triage/series-check-after-withdrawal-2026-12-02.txt) as fix evidence: they accepted dangerous diffs without building them.

The [20 remaining fourth-pass proposed changes](../../verification/maintainer-triage/series-check-active-2026-12-02.txt) apply sequentially to copied source snapshots. **Application is not compilation, integration, or a live fix**; each change still needs a focused commit and real-code regression. Patch 26 separately passed `git am` on upstream `qubes-gui-daemon` and a real-parser sanitizer [before/after](../../traces/24-real-source-setuid-gui-cardinal-overflow.txt), but a [GCC 13 component build](../../verification/maintainer-triage/gui-component-build-attempt-2026-12-02.txt) failed on the same upstream `strncpy` warning before and after. No installed setuid/RPM or live Qubes post-fix test is claimed.

| # | Patch File | Target Tree | What was actually verified |
|---|---|---|---|
| 01 | [`01-xen-419-ioreq-p2m-uaf.patch`](01-xen-419-ioreq-p2m-uaf.patch) | `xen-4.19` | `PASS` |
| 02 | [`02-xen-419-hvm-grant-replace-p2m-type.patch`](02-xen-419-hvm-grant-replace-p2m-type.patch) | `xen-4.19` | `PASS` |
| 03 | [`03-xen-419-vcpu-time-area-uaf.patch`](03-xen-419-vcpu-time-area-uaf.patch) | `xen-4.19` | `PASS` |
| 04 | [`04-xen-419-compat-memory-increase-reservation-xlat.patch`](04-xen-419-compat-memory-increase-reservation-xlat.patch) | `xen-4.19` | `PASS` |
| 05 | [`05-xen-419-soft-reset-shared-info-refcount.patch`](05-xen-419-soft-reset-shared-info-refcount.patch) | `xen-4.19` | `PASS` |
| 06 | [`06-xen-419-pv-sw-interrupt-addr-size.patch`](06-xen-419-pv-sw-interrupt-addr-size.patch) | `xen-4.19` | `PASS` |
| 07 | [`07-xen-419-x86-emul-vcvtps2ph-get-fpu.patch`](07-xen-419-x86-emul-vcvtps2ph-get-fpu.patch) | `xen-4.19` | `PASS` |
| 08 | [`08-xen-419-ioreq-require-mapped-page.patch`](08-xen-419-ioreq-require-mapped-page.patch) | `xen-4.19` | `PASS` |
| 09 | [`09-xen-419-p2m-pod-ioreq-superpage-and-gnttab-ro.patch`](09-xen-419-p2m-pod-ioreq-superpage-and-gnttab-ro.patch) | `xen-4.19` | `PASS` |
| 10 | [WITHDRAWN — DO NOT APPLY](10-xen-419-xenstored-domain-uaf-and-libxenvchan-init.patch) | `xenstored + libxenvchan` | **FAIL:** unsafe freed-domain write; archived ([original](withdrawn/10-UNSAFE-xen-419-xenstored-domain-uaf-and-libxenvchan-init.patch)) |
| 11 | [`11-qemu-xen-hvm-dirty-bitmap-bounds.patch`](11-qemu-xen-hvm-dirty-bitmap-bounds.patch) | `qemu-xen` | `PASS` |
| 12 | [`12-qemu-xen-mapcache-vaddr-and-chain-invalidation.patch`](12-qemu-xen-mapcache-vaddr-and-chain-invalidation.patch) | `qemu-xen` | `PASS` |
| 13 | [`13-qemu-lsi53c895a-unplug-uaf-and-msgout.patch`](13-qemu-lsi53c895a-unplug-uaf-and-msgout.patch) | `qemu-11.1.3` | `PASS` |
| 14 | [`14-qemu-xen-pt-and-usb-libusb-hardening.patch`](14-qemu-xen-pt-and-usb-libusb-hardening.patch) | `qemu-11.1.3` | `PASS` |
| 15 | [`15-qubes-stubdom-double-buffer-fix.patch`](15-qubes-stubdom-double-buffer-fix.patch) | `qubes-gui-daemon` | `PASS` |
| 16 | [WITHDRAWN — unsafe netback patch, **do not apply**](16-linux-xen-netback-mcast-xdp-hash-fixes.patch) | `linux-full` | **FAIL quality bar:** deletes `common.h`, deadlocks a reader, fails reported headroom guard; [original archived](withdrawn/16-UNSAFE-linux-xen-netback-mcast-xdp-hash-fixes.patch) |
| 17 | [WITHDRAWN — DO NOT APPLY](17-linux-xen-pciback-and-scsiback-fixes.patch) | `PCI/SCSI backends` | **FAIL:** invalid C and duplicate IRQ unbind; archived ([original](withdrawn/17-UNSAFE-linux-xen-pciback-and-scsiback-fixes.patch)) |
| 18 | [`18-linux-usbip-core-iso-and-actual-length.patch`](18-linux-usbip-core-iso-and-actual-length.patch) | `linux-full` | `PASS` |
| 19 | [`19-linux-usbip-vhci-tx-rx-dequeue-uaf.patch`](19-linux-usbip-vhci-tx-rx-dequeue-uaf.patch) | `linux-full` | `PASS` |
| 20 | [`20-linux-xen-netfront-rx-double-fetch-and-xdp.patch`](20-linux-xen-netfront-rx-double-fetch-and-xdp.patch) | `linux-full` | `PASS` |
| 21 | [`21-linux-xen-blkfront-free-ring-uaf-double-free.patch`](21-linux-xen-blkfront-free-ring-uaf-double-free.patch) | `linux-full` | `PASS` |
| 22 | [WITHDRAWN — DO NOT APPLY](22-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.patch) | `Linux dom0 Xen drivers` | **FAIL:** unbuilt, potential deadlock; archived ([original](withdrawn/22-UNSAFE-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.patch)) |
| 23 | [`23-qubes-gui-daemon-setuid-prop-overflow-and-pacat.patch`](23-qubes-gui-daemon-setuid-prop-overflow-and-pacat.patch) | `qubes-gui-daemon`: **`pulse/pacat-simple-vchan.c` only** | Dry-run PASS; **does not fix M2-01 or W2-5-05** |
| 24 | [WITHDRAWN — DO NOT APPLY](24-qubes-gui-agent-linux-clipboard-and-window-flags.patch) | `Qubes GUI agent` | **FAIL:** incomplete bounds/type checks; archived ([original](withdrawn/24-INCOMPLETE-qubes-gui-agent-linux-clipboard-and-window-flags.patch)) |
| 25 | [WITHDRAWN — DO NOT APPLY](25-qubes-core-qrexec-daemon-oob-and-null-deref.patch) | `Qubes qrexec daemon` | **FAIL:** policy fail-open and compile error; archived ([original](withdrawn/25-UNSAFE-qubes-core-qrexec-daemon-oob-and-null-deref.patch)) |
| 26 | [`26-qubes-gui-daemon-cardinal-overflow.patch`](26-qubes-gui-daemon-cardinal-overflow.patch) | `qubes-gui-daemon`: **`gui-daemon/xside.c` cardinal heap overflow** | `git am` PASS; real-parser ASan/UBSan PRE FAIL → POST PASS ([Trace 24](../../traces/24-real-source-setuid-gui-cardinal-overflow.txt)) |
