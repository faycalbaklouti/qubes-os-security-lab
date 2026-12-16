qrexec-client in dom0 can crash with SIGSEGV if vchan server setup fails. It should report "Failed to start data vchan server" instead. Event channel setup or sharing the first ring page can fail if dom0 runs out of event channels or grant pages. qvm-run and other dom0-to-qube qrexec calls go through qrexec-client.

libxenvchan_server_init() uses malloc(). On failure, libxenvchan_close() runs on the partly initialized structure. The ring orders are set, so close() unshares uninitialized ring buffers. It also frees xs_path, which only the last init step sets.

Patch 0630 uses calloc() and makes close() unshare only initialized ring buffers. With calloc() alone, close() would still unmap the ring size from address 0, reaching past the lowest mappable address for a 1 MiB ring.

Only dom0 is affected through this package's xen-libs. Like 0602, 0630 is absent from archlinux/PKGBUILD.in.

<details><summary><strong>Testing and verification</strong></summary>

I built the official xen-4.19.6-7.fc41 source RPM with and without this patch. Its vchan code is identical to the code in main's 4.22.0 stack. I installed each package set in turn in a Qubes OS 4.3.2 dom0 running in a virtual machine and ran qrexec-client with /dev/xen/gntalloc or /dev/xen/evtchn made unusable for that process only. With MALLOC_PERTURB_=165, the shipped and the rebuilt unpatched libraries crashed in all 6 runs each (3 per device), and the patched library failed cleanly in all 6. Normal qvm-run calls and a 5 MB transfer worked with every library. No real grant or event-channel limit was reached. I built main (Xen 4.22.0 with 0630) but didn't install it.

Full traces, scripts and hashes: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f9fb09541693f57f166ac9d10efecb26b33e73de/proofs/QubesOS__qubes-vmm-xen__224/README.md

</details>

<details><summary>Decisive lines</summary>

The munmap lines come from a test-only LD_PRELOAD logger.

```
$ unshare -m sh -c 'mount --bind /dev/null /dev/xen/gntalloc && MALLOC_PERTURB_=165 /usr/lib/qubes/qrexec-client -d work user:true'
-- xen-libs-4.19.6-7.fc41.x86_64
   /dev/xen/gntalloc unusable, env 'MALLOC_PERTURB_=165', 3 runs, exit codes: 139 139 139  (125 = clean failure, 139 = SIGSEGV)
      munmap(0x5a5a5a5a5a5a5a5a, 65536)
      munmap(0x5a5a5a5a5a5a5a5a, 65536)
-- xen-libs-4.19.6-7.fc41.rv3b224.x86_64 (this patch)
   /dev/xen/gntalloc unusable, env 'MALLOC_PERTURB_=165', 3 runs, exit codes: 125 125 125  (125 = clean failure, 139 = SIGSEGV)
      2026-12-16 05:23:23.348 qrexec-client[1815169]: qrexec-client.c:401:main: Failed to start data vchan server
```

</details>

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the builds and tests, with no step checked by hand.
