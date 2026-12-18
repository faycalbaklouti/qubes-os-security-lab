# Xen backend fixes for upstream QEMU `master` (reference diffs, 10 December 2026)

These three diffs fix bugs in the Xen backends of upstream QEMU. They bound the USB address and port in `xen-usb`, fix the dirty bitmap of `xen-hvm`, and fix the search of chained entries in the Xen map cache. These unsigned `CC0-1.0` diffs target QEMU `master` `7223ad1c9ba358d5ead37c5b536061dfe2b3257c`.

## The diffs

| Diff | What it changes |
|---|---|
| [01-xen-usb-port-and-addr-bounds.diff](01-xen-usb-port-and-addr-bounds.diff) | Bounds `SET_ADDRESS` to `wValue < USB_DEV_ADDR_SIZE` (`128`) and the port to `1 <= port <= usbif->num_ports`. Target: `hw/usb/xen-usb.c` (`Fixes: 816ac92ef769`). |
| [02-xen-hvm-dirty-bitmap-subsections.diff](02-xen-hvm-dirty-bitmap-subsections.diff) | Grows `dirty_bitmap` when a later sub-section of a physmap entry is larger, zeroes the last word's trailing bits when `npages % 64 != 0`, skips sub-page calls with `npages == 0`, and applies offsets relative to the physmap. Target: `hw/i386/xen/xen-hvm.c` (`Fixes: 34fbbc164fde`, `Fixes: b4dd7802cac7`). |
| [03-xen-mapcache-chained-address-match.diff](03-xen-mapcache-chained-address-match.diff) | Matches chained map-cache entries by `[vaddr_base, vaddr_base + size)` (`uintptr_t`), walks bucket chains on full cache invalidation, and sets `entry->flags = 0` on bucket head reset. Target: `hw/xen/xen-mapcache.c` (`Fixes: 432d268c0552`). |

## Where they were sent

`01` was reported to `security@xenproject.org` on 10 December 2026 ([`38-MEDIUM`](../../../advisories/02-outside-threat-model-worth-fixing/38-MEDIUM-qemu-902-stubdom-xhci-rtl8139-ide-and-gui-grant-leak.md)). As of 17 December 2026, there was no reply or new `xen-usb` commit in QEMU.

`02` and `03` were not sent. QEMU's `docs/devel/llm-usage.rst` and confidential GitLab work item policy require a human to rewrite and file direct submissions. See the [policy notes](../../../verification/verified-patches/qemu-upstream-master-2026-12-10.md).

## How they were tested

QEMU `master` was built with `--enable-xen --enable-xen-pci-passthrough --enable-libusb --enable-werror --enable-asan --enable-ubsan`. The unit suite passed (`105/105` OK). C test drivers linked against `master`'s `.o` files ([Trace 50](../../../traces/50-qemu-master-xen-usb-hvm-mapcache-asan-ubsan.txt)).

Using `.diff` avoids counting Qubes R4.3 `.patch` files twice.

## Checksums

Run `sha256sum -c SHA256SUMS.txt`.

Written with AI assistance: Claude Opus 5.5 rewrote this page from its earlier version, GPT 6.3 Astra reviewed the text and suggested cuts, and no person checked it by hand.
