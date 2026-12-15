# GX-privcmd-fix2 (12 Dec 2026)

- Patch v2 (`send-mmap-resource.patch`, `out/0001-*.patch`): only the VMA check in privcmd_ioctl_mmap_resource()
  (vm_private_data / vm_start / INT_MAX / page-count), 3+/1-. Rollback hunk and xen_remap_vma_range length hunk dropped.
- git am clean: torvalds master c7e6e95444f8, xen/tip for-linus-7.5 292ac9b693fa, xen/tip linux-next 1c440400250c,
  and stacked after GX-privcmd-send/send-mremap.patch. checkpatch: missing Signed-off-by (intended) + shallow-clone Fixes warning.
- Live test on perf3bm (bare-metal Qubes 4.3.2, Xen 4.19.6, KSM off), not perf2bm (GX-net's gxnk qubes run there):
  StandaloneVM e2e-gxpriv2-sa, PVH, kernel 7.4.0-rc6-gxnkstock (copied from perf2bm, sha256 verified), stock vs patched
  xen-privcmd.ko built on aws3 against that kernel's build tree, loaded at boot via modprobe.d install rule, build-id checked.
  stock: GPF xen_free_unpopulated_pages via privcmd_close (num=1); BUG at privcmd.c:462 (2nd call).
  patched: EINVAL/EINVAL/munmap 0; call1 ESRCH, call2 EINVAL, munmap 0; well-formed + size query + hypercall unchanged; 0 bug lines.
  Cleanup: qube removed, copied vm-kernels dir removed on perf3bm (logs/cleanup-verify.txt).
- Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/95f0da3146abfc15c4bb5204d9c3c858b338644e/proofs/linux__xen-privcmd__mmap-resource-v2/README.md
- Judge queue: JUDGE-QUEUE/items/GX-privcmd-mmap-resource-rfc.json, JUDGE-QUEUE/items/GX-privcmd-mremap-rfc.json (not_before 21:00Z).
- Nothing mailed or posted.
