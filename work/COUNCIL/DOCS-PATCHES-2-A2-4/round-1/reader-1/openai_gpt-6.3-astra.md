1. This README catalogs 14 Linux 6.18.65 driver patches for Qubes OS 4.3, their upstream status and the evidence that they work. It also explains which patches still apply to 6.18.66 and how to combine them with later patch sets.

2. A qube can trigger a use-after-free in dom0's disk backend or a race that crashes its network qube. The fixed kernels were still in testing on 18 December 2026. The impact of several other defects is less clear, and the earlier security claim about four frontend patches was retracted.

3. The patches address driver races, memory lifetime, bounds checking and resource cleanup. The README identifies which fixes reached upstream, which were submitted and which stayed in the audit repository.

4. The page explains why some patches weren't submitted and why others no longer apply. Why the individual fixes take their particular approaches is not stated.

5. I'd check three things before merging:
   - How do the 14, 20 and 13 patches listed here add up to the claimed 55? I count 47.
   - Do the linked live traces cover all 14 patches, including the revised `11331c`?
   - Does the opening claim about defects reachable from a qube apply to all 14? The table says two triggers stay within one domain and Qubes users don't encounter the vSCSI case.

6. I skimmed these sentences:

   > At a maintainer's request for separate issues, it was narrowed on 3 December 2026 to a `qrexec-daemon` bug and no longer tracks these kernel patches.

   > All passed a hostile kernel review: round-1 report, resolved round-1 PoC verification, full summary.

   > `../saturation/s3-linux-kernel/`, 20 patches: 10 in-tree `6.18.65` patches for `usbip-host`, `xen-pciback`, the `xen-netback` control ring and Toeplitz bounce-buffering, `gntdev-dmabuf`, `gntalloc`, `xenbus`, `xen-blkback` and `privcmd`, plus 10 out-of-tree and packaging patches for `v4l2loopback v0.15.3`, `dummy-psu` and `u2mfn` (`39-MEDIUM`).

   > They cover the DMA flags and URB lifecycle of `usbip` / `vhci`, `0006` (`xen-gntdev` calls `copy_to_user()` outside `priv->lock`), the AER wait queue and `aer_lock` of `xen-pciback`, the reconnect `BUG_ON` and `INVALID_GRANT_REF` of `xen-blkfront` / `xen-netfront`, and `alloc_discontig_frames()` in `mmu_pv` (`48-MEDIUM`).

   > Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.

   > Review by GPT 6.3 Astra.

   > Written with AI assistance.

7. There is no collapsed “Testing and verification” section. The testing summary is already visible. I'd open the per-patch Kbuild and sanitizer logs to check the blanket claim that every patch fails before and passes after, then follow the live traces to check what actually ran on Qubes.
