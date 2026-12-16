qrexec-client in dom0 can crash with SIGSEGV when it can't set up a vchan server. It should fail with "Failed to start data vchan server" instead. This happens when setting up the event channel or sharing the first ring page fails, for example when dom0 can't share more grant pages or has no event channel left. qvm-run and other dom0-to-qube qrexec calls go through qrexec-client.

libxenvchan_server_init() allocates its structure with malloc(), and on that error path libxenvchan_close() runs on the partly set structure. The ring orders are already set, so close() unshares ring buffers that were never set. It also frees xs_path, which only the last init step sets.

The new patch 0630 allocates the structure with calloc(), and close() now unshares a ring buffer only if it is set. calloc() alone isn't enough, because close() would then unmap the ring-size range at address 0, and a 1 MiB ring reaches above the lowest address a process can map. The client init needs no change, because it sets every field close() reads before its first failure exit.

This affects only dom0, through this package's xen-libs. As with 0602, I didn't add the patch to archlinux/PKGBUILD.in.

<details><summary><strong>Testing and verification</strong></summary>

I built the official xen-4.19.6-7.fc41 source RPM with this patch, and rebuilt it without the patch. Its vchan code is identical to the code in main's 4.22.0 stack. I installed each package set in turn in a Qubes OS 4.3.2 dom0 (a nested lab) and ran qrexec-client with /dev/xen/gntalloc or /dev/xen/evtchn made unusable for that process only. With MALLOC_PERTURB_=165, the shipped and the rebuilt unpatched libraries crashed in 12 of 12 runs each, and the patched library failed cleanly in 12 of 12. Normal qvm-run calls and a 5 MB transfer worked with every library. I forced the failure for one process rather than hitting a real grant or event-channel limit, and I built main (Xen 4.22.0 with 0630) but didn't install it.

Full traces, scripts and hashes: PROOF_URL

</details>

<details><summary>Decisive lines</summary>

The munmap lines come from an LD_PRELOAD logger I used only for this test.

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
