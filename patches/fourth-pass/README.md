# Fourth-Pass Memory-Corruption Patches (Xen 4.19.6, QEMU Stubdom, Linux 6.18.64, Qubes Daemons)

All 25 minimal defensive patches below pass `patch --dry-run -p1` cleanly against their upstream source trees (see [`verification.log`](verification.log)) and are backed by ASan/UBSan/TSan regression tests in [`../../reproducers/fourth-pass/`](../../reproducers/fourth-pass/) and [`../../traces/`](../../traces/README.md).

| # | Patch File | Target Tree | Dry-Run Verification |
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
| 10 | [`10-xen-419-xenstored-domain-uaf-and-libxenvchan-init.patch`](10-xen-419-xenstored-domain-uaf-and-libxenvchan-init.patch) | `xen-4.19` | `PASS` |
| 11 | [`11-qemu-xen-hvm-dirty-bitmap-bounds.patch`](11-qemu-xen-hvm-dirty-bitmap-bounds.patch) | `qemu-xen` | `PASS` |
| 12 | [`12-qemu-xen-mapcache-vaddr-and-chain-invalidation.patch`](12-qemu-xen-mapcache-vaddr-and-chain-invalidation.patch) | `qemu-xen` | `PASS` |
| 13 | [`13-qemu-lsi53c895a-unplug-uaf-and-msgout.patch`](13-qemu-lsi53c895a-unplug-uaf-and-msgout.patch) | `qemu-11.1.3` | `PASS` |
| 14 | [`14-qemu-xen-pt-and-usb-libusb-hardening.patch`](14-qemu-xen-pt-and-usb-libusb-hardening.patch) | `qemu-11.1.3` | `PASS` |
| 15 | [`15-qubes-stubdom-double-buffer-fix.patch`](15-qubes-stubdom-double-buffer-fix.patch) | `qubes-gui-daemon` | `PASS` |
| 16 | [`16-linux-xen-netback-mcast-xdp-hash-fixes.patch`](16-linux-xen-netback-mcast-xdp-hash-fixes.patch) | `linux-full` | `PASS` |
| 17 | [`17-linux-xen-pciback-and-scsiback-fixes.patch`](17-linux-xen-pciback-and-scsiback-fixes.patch) | `linux-full` | `PASS` |
| 18 | [`18-linux-usbip-core-iso-and-actual-length.patch`](18-linux-usbip-core-iso-and-actual-length.patch) | `linux-full` | `PASS` |
| 19 | [`19-linux-usbip-vhci-tx-rx-dequeue-uaf.patch`](19-linux-usbip-vhci-tx-rx-dequeue-uaf.patch) | `linux-full` | `PASS` |
| 20 | [`20-linux-xen-netfront-rx-double-fetch-and-xdp.patch`](20-linux-xen-netfront-rx-double-fetch-and-xdp.patch) | `linux-full` | `PASS` |
| 21 | [`21-linux-xen-blkfront-free-ring-uaf-double-free.patch`](21-linux-xen-blkfront-free-ring-uaf-double-free.patch) | `linux-full` | `PASS` |
| 22 | [`22-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.patch`](22-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.patch) | `linux-full` | `PASS` |
| 23 | [`23-qubes-gui-daemon-setuid-prop-overflow-and-pacat.patch`](23-qubes-gui-daemon-setuid-prop-overflow-and-pacat.patch) | `qubes-gui-daemon` | `PASS` |
| 24 | [`24-qubes-gui-agent-linux-clipboard-and-window-flags.patch`](24-qubes-gui-agent-linux-clipboard-and-window-flags.patch) | `qubes-gui-agent-linux` | `PASS` |
| 25 | [`25-qubes-core-qrexec-daemon-oob-and-null-deref.patch`](25-qubes-core-qrexec-daemon-oob-and-null-deref.patch) | `qubes-core-qrexec` | `PASS` |
