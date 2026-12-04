# Linux `6.18.65` & out-of-tree module fixes: `usbip-host` UAF, `xen-pciback` negative offset, `xen-netback` control ring, `gntdev-dmabuf`, `v4l2loopback`, and `dummy-psu`/`u2mfn` (non-QSB)

> **Non-QSB scope & verification summary:** Across all 33 Xen kernel driver files (`26,707` lines read line-by-line in `Lane S3b`), `usbip`, and Qubes's out-of-tree kernel modules (`v4l2loopback`, `dummy-psu`, `u2mfn`) audited **on top of** our 14 earlier verified kernel patches, **0** new findings cross a default-install Qubes boundary at the QSB bar (`03-gemini`, `04-opus`, `05-gemini`, `09-opus`). `S3-01` (`usbip-host` URB unlink/completion UAF) is credited to `djnn.sh`'s 2026-05-22 public report and remains unfixed in Linux `6.18.65` and mainline `v7.4-rc5`. Earlier `Lane S3b` v1 claims of DMA corruption on `S3b-02` (`Xen` returns `GNTST_bad_page`) and Qubes PV-stubdomain reachability on `S3b-03` were **refuted** by `04-opus` and visibly retracted.

In plain English: this patch set fixes a USB-cancellation use-after-free in `sys-usb`'s `usbip-host` driver, a negative config-space offset filter bypass in permissive `xen-pciback`, a guest-triggerable NetVM CPU spin in `xen-netback`'s control ring, `gntdev-dmabuf` / `gntalloc` / `xenbus` / `xen-blkback` driver bugs, a `HARDENED_USERCOPY` kernel `BUG` in `v4l2loopback v0.15.3`, locking/permission bugs in `dummy-psu`, and removes obsolete `u2mfn.ko` from `stable-6.18`.

| | |
|---|---|
| **Classification** | **Outside QSB bar (`02-outside-threat-model-worth-fixing`, MEDIUM availability / permissive-PCI / intra-VM kernel memory safety)** |
| **Sources tested** | Qubes `kernel-6.18.65-1.qubes.fc41` (`ba4fc73ae` + 14 verified tracker patches), `v4l2loopback v0.15.3` (`a7e4a4de`), `qubes-dummy-psu` (`49475d8` & `4602afb`), `u2mfn` (`97271bab`) |
| **Verification** | Strict Kbuild `KCFLAGS="-Wall -Wextra -Wno-unused-parameter -Werror"` (`0` warnings across all 24 stacked kernel patches + `v4l2loopback.ko` + `dummy_psu.ko` + `u2mfn.ko`), `10/10` (`S3`) + `11/11` (`S3b`) source-bound ASan/UBSan/LSan pre-fix FAIL -> post-fix PASS suites, plus a **booted KASAN QEMU `6.18.65` guest** (`usercopy.c:102` BUG pre-fix -> clean post-fix & `90/90` GStreamer `v4l2sink` frames) for `v4l2loopback`. |
| **Hostile reviews** | [`03-gemini-review-s3a`](../../verification/verified-patches/saturation/reviews/03-gemini-review-s3a-linux-kernel.md), [`04-opus-review-s3b`](../../verification/verified-patches/saturation/reviews/04-opus-review-s3b-xen-drivers.md), [`05-gemini-review-s3b`](../../verification/verified-patches/saturation/reviews/05-gemini-review-s3b-xen-drivers.md), [`08-gemini-v4l2`](../../verification/verified-patches/saturation/reviews/08-gemini-review-aem-and-v4l2loopback.md), [`09-opus-v4l2`](../../verification/verified-patches/saturation/reviews/09-opus-review-v4l2loopback.md) (`claude-fable-5-2` review unavailable) |
| **Verified patches** | [`patches/verified/saturation/s3-linux-kernel/`](../../patches/verified/saturation/s3-linux-kernel/) (`20` patch files) |

## Summary of verified kernel & module fixes

1. **`usbip-host` (`S3-01` `K1`, `drivers/usb/usbip/stub_rx.c` — crediting `djnn.sh`, 2026-05-22):** Cancelling a USB transfer (`CMD_UNLINK`) concurrently with completion (`stub_complete`) touched freed `stub_priv` after dropping `priv_lock` in `sys-usb` (`qvm-usb`). Fixed by snapshotting/marking `priv->unlinking` under `priv_lock`.
2. **`xen-pciback` (`S3-02` `K2` & `S3-05` `K3`):** Rejects signed `offset < 0` or out-of-4-KiB offsets in `conf_space.c` (previously `-0xff0` / `0xfffff010` bypassed BAR0/ROM/command write filters when `permissive=True` and read adjacent ECAM pages on non-zero PCI segments; uncompromised Linux stubdomains block negative offsets in sysfs), and guards NULL `dev_data` in Qubes's `xen-pciback-pm-suspend.patch`.
3. **`xen-netback` (`S3b-01` `0001` & `S3b-02` `0002`):** Adds `RING_REQUEST_PROD_OVERFLOW` and bounded request budgets to `xenvif_ctrl_action()` (fixing a guest-triggerable `SCHED_FIFO` IRQ CPU spin / `xenwatch` hang without calling `xenvif_fatal_tx_err()`), orders `ctrl_ring` setup/teardown safely around `vif->queues`, and bounce-buffers Toeplitz hash mappings via `kcalloc()` with lockless `READ_ONCE`/`smp_load_acquire` TX queue lookup *(retracting v1's DMA-corruption claim: Xen returns `GNTST_bad_page` on `vmalloc` GFNs)*.
4. **`gntdev-dmabuf`, `gntalloc`, `xenbus`, `xen-blkback`, & `privcmd` (`0003`–`0007`):** Bounds-checks SG segment offsets/lengths in `gntdev-dmabuf.c` (`CONFIG_XEN_GNTDEV_DMABUF=y`, preventing `gfns[]` heap overflow and `GFN 0` foreign grants), fixes `gntalloc` `add_grefs()` page leak & `gref_size` `-1` underflow, fixes `xenbus_dev_frontend` `XS_TRANSACTION_END` `WARN_ON`/pin, fixes `xen-blkback` `kthread_run()` partial-failure `ring->xenblkd` UAF, and adds `.mremap`/`.open` guards in `privcmd.c` *(upstream HVM-driver-domain hardening; Qubes `dom0` & stubdomains are PV)*.
5. **Out-of-tree `v4l2loopback v0.15.3`, `dummy-psu`, & `u2mfn`:** Clamps `bytesused` & `write()` `count` under lock and tracks mapped `timeout_image` VMAs + `ctl_mutex` close/remove serialization in `v4l2loopback` (fixing a live-demonstrated `mm/usercopy.c:102` `BUG` in KASAN QEMU; includes credited `v0.15.4` upstream backports), locks/restricts `/dev/dummy_psu` (`0600`, `.owner = THIS_MODULE`), and drops unused `u2mfn.ko` (`0666` `/proc/u2mfn`) from `stable-6.18` (matching `main`, plus standalone `u2mfn.c` fix).

## Am I affected? & Workaround

```bash
# In a Linux qube (check that obsolete u2mfn / optional dummy_psu / v4l2loopback are not unexpectedly loaded):
lsmod | grep -E '^(u2mfn|dummy_psu|v4l2loopback)\b' || echo "none loaded"
```

If unused `u2mfn` is present on `6.18.x`, prevent accidental loading in TemplateVMs with `echo "install u2mfn /bin/false" | sudo tee /etc/modprobe.d/disable-u2mfn.conf`.
