qrexec-client in dom0 can crash with SIGSEGV if vchan server setup fails. It should report "Failed to start data vchan server" instead. Event channel setup or sharing the first ring page can fail if dom0 runs out of event channels or grant pages. qvm-run and other dom0-to-qube qrexec calls go through qrexec-client.

libxenvchan_server_init() uses malloc(). On failure, libxenvchan_close() runs on the partly initialized structure. The ring orders are set, so close() unshares uninitialized ring buffers. It also frees xs_path, which only the last init step sets.

Patch 0630 uses calloc() and makes close() unshare only initialized ring buffers. With calloc() alone, close() would still unmap the ring size from address 0, reaching past the lowest mappable address for a 1 MiB ring. 

Only dom0 is affected through this package's xen-libs. Like 0602, 0630 is absent from archlinux/PKGBUILD.in.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the builds and tests, with no step checked by hand.
