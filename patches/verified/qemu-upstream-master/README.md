# Upstream QEMU (`master` `7223ad1c9ba3`) Xen Backend Reference Diffs (10 December 2026)

Unsigned `CC0-1.0` reference diffs against upstream QEMU `master` (`7223ad1c9ba358d5ead37c5b536061dfe2b3257c`), verified by building QEMU `master` with `--enable-xen --enable-xen-pci-passthrough --enable-libusb --enable-werror --enable-asan --enable-ubsan`, running QEMU's unit suite (`105/105` OK), and linking C test drivers against the compiled `master` `.o` objects ([Trace 50](../../../traces/50-qemu-master-xen-usb-hvm-mapcache-asan-ubsan.txt)):

| Reference Diff | Target File & `Fixes:` | Verification & Upstream Status |
|---|---|---|
| [`01-xen-usb-port-and-addr-bounds.diff`](01-xen-usb-port-and-addr-bounds.diff) | `hw/usb/xen-usb.c` (`Fixes: 816ac92ef769`) | Bounds `SET_ADDRESS` `wValue < USB_DEV_ADDR_SIZE` (`128`) and `1 <= port <= usbif->num_ports`. Reported to `security@xenproject.org` on 10 December 2026 ([`38-MEDIUM`](../../../advisories/02-outside-threat-model-worth-fixing/38-MEDIUM-qemu-902-stubdom-xhci-rtl8139-ide-and-gui-grant-leak.md), [Trace 50](../../../traces/50-qemu-master-xen-usb-hvm-mapcache-asan-ubsan.txt)). |
| [`02-xen-hvm-dirty-bitmap-subsections.diff`](02-xen-hvm-dirty-bitmap-subsections.diff) | `hw/i386/xen/xen-hvm.c` (`Fixes: 34fbbc164fde`, `Fixes: b4dd7802cac7`) | Grows `dirty_bitmap` when a later sub-section of a physmap entry is larger, zeroes trailing word bits when `npages % 64 != 0`, skips sub-page `npages == 0` calls, and applies physmap-relative offsets ([Trace 50](../../../traces/50-qemu-master-xen-usb-hvm-mapcache-asan-ubsan.txt)). |
| [`03-xen-mapcache-chained-address-match.diff`](03-xen-mapcache-chained-address-match.diff) | `hw/xen/xen-mapcache.c` (`Fixes: 432d268c0552`) | Matches chained mapcache entries by `[vaddr_base, vaddr_base + size)` (`uintptr_t`), walks bucket chains on full cache invalidation, and clears `entry->flags = 0` on bucket-head reset ([Trace 50](../../../traces/50-qemu-master-xen-usb-hvm-mapcache-asan-ubsan.txt)). |

See [`../../../verification/verified-patches/qemu-upstream-master-2026-12-10.md`](../../../verification/verified-patches/qemu-upstream-master-2026-12-10.md) for QEMU's `docs/devel/llm-usage.rst` and confidential GitLab work-item policy notes (human rewrite and human filing required before submitting directly to QEMU).

*(Uses `.diff` extensions so Qubes R4.3 `.patch` counts are not double-counted.)*
