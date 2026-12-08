# Linux 6.18.65 Post-Saturation Verified 13-Patch Series (`p2-linux-618`)

Final, conflict-free 13-patch Linux `6.18.65` series (`P2-01`..`P2-13`). Both hostile reviews are complete: `gemini-4-carbon` ([`verify-carbon-p2.md`](../../../../verification/verified-patches/post-saturation/reviews/verify-carbon-p2.md): `13/13` PASS, `-Wall -Wextra -Wno-unused-parameter -Werror` Kbuild clean, `17/17` P2 + `3/3` extra ASan/UBSan/TSan tests PASS) and `claude-fable-5-2` ([`fable-5-2-p2-linux-618-review.md`](../../../../verification/verified-patches/post-saturation/reviews/fable-5-2-p2-linux-618-review.md), 6 December 2026: `13/13` PASS, no regression for normal `qvm-usb` traffic, no leak, `17/17` specs re-run plus 4 model tests of its own). All 13 findings are source-bound only (no live `dom0` or physical USB hardware execution) and are documented as non-QSB in [`48-MEDIUM`](../../../../advisories/02-outside-threat-model-worth-fixing/48-MEDIUM-linux-618-usbip-dma-flag-mismatch-pciback-aer-and-pv-frontends.md):

> **Kernel 6.18.66 (Qubes `stable-6.18` since 5 December 2026; checked 8 December):** these 13 patches target 6.18.65. On 6.18.66, `0006` no longer applies (`drivers/xen/gntdev.c`): 6.18.66 contains upstream's own fix for the same deadlock (`7620a997e4`: `gntdev_ioctl_map_grant_ref()` unlocks before `copy_to_user()` and looks the map up again on failure), so `0006` is not needed there. The other 12 still apply (apply-only check in the documented stack order with the three non-applying files skipped: `linux-kernel/11331c`, `saturation/s3-linux-kernel/0004` and this `0006`). Nothing was rebased or built on 6.18.66.

- `0001` (`URB_NO_TRANSFER_DMA_MAP`) and `0003` (`USBIP_URB_DMA_MAP_SG` on xHCI control pipes), `qvm-usb` client → `sys-usb`: the stub accepts the flag; in a source-bound sanitizer model the controller is given bus address 0; no security impact demonstrated on hardware (any DMA effect would stay inside `sys-usb` behind VT-d/AMD-Vi). `0001` also strips `URB_FREE_BUFFER`, which avoids an invalid `kfree()` of a scatter-list page on controllers without scatter-gather support (`mm/slub.c` warns once and does not free the page on 6.18.65).
- `0002` fixes a use-after-free read of one integer field (`priv->num_urbs`); with the Qubes kernel configuration and xHCI/EHCI/OHCI/UHCI the stale value is 0 or 1 and no memory corruption was shown.
- `0006` (`S3-06`) moves `xen-gntdev` `copy_to_user()` outside `priv->lock`: if `copy_to_user()` faults while another thread of the same process is inside `mmap()` or `munmap()` on the same `gntdev` file, holding `mmap_lock` and waiting for `priv->lock`, the two threads deadlock.
- `0007`–`0008` fix PV `xen-pciback` AER waitqueue/`aer_lock` handling. For default HVM PCI qubes (`sys-net`, `sys-usb`) the PV PCI frontend (`xen-pcifront`) runs in the Linux device-model stubdomain (`sys-net-dm`, `sys-usb-dm`, `CONFIG_XEN_PCIDEV_FRONTEND=y`), so reaching `0008` requires control of that stubdomain kernel plus a real PCIe AER hardware event.
- `0009`–`0010` fix backend → client `xen-blkfront` `BUG_ON` crashes (availability only).
- `0004`–`0005`, `0011`–`0013` harden `usbip`/`vhci`, `INVALID_GRANT_REF` initialisation, and `mmu_pv`.

## Exact Conflict-Free Application Order (from Upstream `v6.18.65`)

### Stack A — Full Qubes OS R4.3 `6.18.65` Kernel Stack (`55` patches total)

1. **Upstream tarball:** `linux-6.18.65.tar.xz` (`v6.18.65`).
2. **Qubes `stable-6.18` packaging patches (`18` patches from `qubes-linux-kernel` `kernel.spec.in`):**
   `Patch1` (`0002-mce-...`) through `Patch63` (`xen-pciback-pm-suspend.patch`) in spec order -> tree `bb397411e8df63659b56d43b0ebcd410ada103aa` (identical to `p2-linux` `ba4fc73ae^{tree}`).
3. **Prior verified kernel patches ([`../../linux-kernel/`](../../linux-kernel/README.md), `14` patches, `git am --whitespace=error`):**
   *(Note: there is no `11331a` in `linux-kernel/`; `11331a` is `qubes-core-qrexec-daemon-safety` in [`../../userspace-c/`](../../userspace-c/README.md).)*
   1. `11315-linux-xen-blkback-events-uaf.patch`
   2. `11328a-linux-xen-netback-mcast-locking.patch`
   3. `11328b-linux-xen-netback-xdp-headroom-bounds.patch`
   4. `11328c-linux-xen-netback-hash-safety.patch`
   5. `11329a-linux-xen-netfront-rx-single-fetch.patch`
   6. `11329b-linux-xen-blkfront-ring-cleanup.patch`
   7. `11329c-linux-usbip-core-bounds.patch`
   8. `11329d-linux-usbip-vhci-rootport-race.patch`
   9. `11331b-linux-xen-gntalloc.patch`
   10. `11331c-linux-xen-gntdev.patch`
   11. `11331d-linux-xen-evtchn.patch`
   12. `11331e-linux-xen-privcmd.patch`
   13. `11331f-linux-xen-pciback.patch`
   14. `11331g-linux-xen-scsiback.patch`
4. **Full-saturation in-tree kernel patches ([`../../saturation/s3-linux-kernel/`](../../saturation/s3-linux-kernel/), `10` in-tree patches, `git am --whitespace=error`):**
   *(Remaining files in `s3-linux-kernel/` target out-of-tree `u2mfn`, `dummy_psu`, `v4l2loopback`, and `qubes-linux-kernel` packaging.)*
   15. `S3-01-K1-usbip-stub_rx-do-not-touch-stub_priv-after-dropping-.patch`
   16. `S3-02-K2-xen-pciback-reject-config-space-offsets-outside-0.40.patch`
   17. `S3-05-K3-xen-pciback-handle-missing-driver-data-in-Qubes-susp.patch` *(Qubes-only; patches `xen-pciback-pm-suspend.patch`)*
   18. `0001-xen-netback-validate-control-ring-producer-index-and.patch`
   19. `0002-xen-netback-bounce-buffer-Toeplitz-hash-mappings-and.patch`
   20. `0003-xen-privcmd-forbid-full-VMA-mremap-relocation-and-re.patch`
   21. `0004-xen-gntdev-validate-imported-dma-buf-SG-alignment-an.patch`
   22. `0005-xen-gntalloc-fix-page-leak-and-gref_size-underflow-o.patch`
   23. `0006-xen-xenbus-reject-invalid-duplicate-XS_TRANSACTION_E.patch`
   24. `0007-xen-blkback-mark-rings-active-only-after-setup-and-c.patch`
   -> tree `d33b9664b8de7c614808afeac9db57029e1137e4` (bit-for-bit identical to `p2-linux` `21155a585d04^{tree}`).
5. **This 13-patch post-saturation series (`0001..0013*.patch`, `git am --whitespace=error`):**
   - `0001`–`0005`: `usbip` (`stub_rx`, `usbip_common`, `vhci_hcd`)
   - `0006`: `xen/gntdev` (`P2-06`, implementing open item `S3-06` — `copy_to_user()` outside `priv->lock`, rebased onto `11331c`)
   - `0007`–`0008`: `xen-pciback` AER waitqueue & `aer_lock`
   - `0009`–`0012`: `xen-blkfront` & `xen-netfront` reconnect/error-state `BUG_ON` and `INVALID_GRANT_REF` initialization
   - `0013`: `arch/x86/xen/mmu_pv.c` `alloc_discontig_frames()` order fix
   -> tree `55840c6c94b512ae2376251e289fd82c82ca3831` (bit-for-bit identical to `p2-linux` `80b953ee4c9a^{tree}`).

### Note on `s3-linux-kernel/0006` vs `P2-06` (`0006`)

There is **zero conflict or overlap** between `s3-linux-kernel/0006` and `p2-linux-618/0006`:
- `s3-linux-kernel/0006-xen-xenbus-reject-invalid-duplicate-XS_TRANSACTION_E.patch` fixes `drivers/xen/xenbus/xenbus_dev_frontend.c` and applies unchanged.
- Open saturation item `S3-06` (`xen/gntdev` holding `priv->lock` across `copy_to_user()`, fixed upstream in Linux 6.18.66 commit `7620a997e4`) had **no** shipped patch file in `s3-linux-kernel/`. It is delivered cleanly here as `0006-xen-gntdev-do-not-hold-priv-lock-across-copy_to_user.patch` rebased onto `11331c` (`reapable_maps` + `gntdev_find_map_index()`). No replacement patch inside `s3-linux-kernel/` is needed.

### Stack B — Pristine Upstream `v6.18.65` (without Qubes `stable-6.18` patches)

Skipping only the Qubes-specific `S3-05-K3`, all `14` [`../../linux-kernel/`](../../linux-kernel/README.md) patches + `9` remaining in-tree [`../../saturation/s3-linux-kernel/`](../../saturation/s3-linux-kernel/) patches + all `13` `P2` `0001..0013*.patch` apply cleanly (`36/36`) onto pristine upstream `v6.18.65` with `git am --whitespace=error`.

## Checksums

Verify with `sha256sum -c SHA256SUMS.txt` (`13/13 OK`).
