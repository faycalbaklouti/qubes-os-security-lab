# Trace 50 reproducer: QEMU `master` (`7223ad1c9ba3`) Xen code under ASan and UBSan

These test drivers run three Xen-related parts of QEMU, compiled by QEMU's own build, once unpatched and once patched.  They back advisory [`38-MEDIUM`](../../advisories/02-outside-threat-model-worth-fixing/38-MEDIUM-qemu-902-stubdom-xhci-rtl8139-ide-and-gui-grant-leak.md), [Trace 50](../../traces/50-qemu-master-xen-usb-hvm-mapcache-asan-ubsan.txt) and the patches in [`patches/verified/qemu-upstream-master/`](../../patches/verified/qemu-upstream-master/README.md).

| Objects linked | Result |
|---|---|
| Unpatched (`pre`) | `8/8` FAIL |
| Patched (`post`) | `8/8` PASS |

## Steps

1. Configure QEMU `master` at `7223ad1c9ba358d5ead37c5b536061dfe2b3257c` with:

   ```text
   --target-list=x86_64-softmmu --enable-xen --enable-xen-pci-passthrough --enable-libusb --enable-werror --enable-asan --enable-ubsan
   ```

2. Build `hw_usb_xen-usb.c.o`, `hw_i386_xen_xen-hvm.c.o`, `hw_xen_xen-mapcache.c.o` and `libqemuutil.a`.
3. Link `test-xen-usb.c`, `test-xen-hvm-dirty.c` and `test-xen-mapcache.c` against both unpatched and patched objects.

`run-all.sh` links and runs every test against both build trees. It writes one log per run to `logs/`, with a summary.

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
