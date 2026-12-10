# Trace 50 Reproducer — QEMU `master` (`7223ad1c9ba3`) Compiled-Object ASan/UBSan Pre/Post Harness

Source-bound compiled-object ASan/UBSan test drivers supporting [`38-MEDIUM`](../../advisories/02-outside-threat-model-worth-fixing/38-MEDIUM-qemu-902-stubdom-xhci-rtl8139-ide-and-gui-grant-leak.md), [Trace 50](../../traces/50-qemu-master-xen-usb-hvm-mapcache-asan-ubsan.txt), and [`patches/verified/qemu-upstream-master/`](../../patches/verified/qemu-upstream-master/README.md).

Configure QEMU `master` (`7223ad1c9ba358d5ead37c5b536061dfe2b3257c`) with `--target-list=x86_64-softmmu --enable-xen --enable-xen-pci-passthrough --enable-libusb --enable-werror --enable-asan --enable-ubsan`, build `hw_usb_xen-usb.c.o`, `hw_i386_xen_xen-hvm.c.o`, `hw_xen_xen-mapcache.c.o`, and `libqemuutil.a`, and link `test-xen-usb.c`, `test-xen-hvm-dirty.c`, and `test-xen-mapcache.c` against the unpatched (`pre`) and patched (`post`) objects (`8/8` pre-fix FAIL -> `8/8` post-fix PASS).
