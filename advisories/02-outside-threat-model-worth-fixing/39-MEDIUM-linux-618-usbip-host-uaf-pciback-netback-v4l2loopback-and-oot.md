# <a name="linux-61865--out-of-tree-module-fixes-usbip-host-uaf-xen-pciback-negative-offset-xen-netback-control-ring-gntdev-dmabuf-v4l2loopback-and-dummy-psuu2mfn-non-qsb"></a>Linux 6.18: a USB client can make sys-usb use freed memory, a qube can stall its net qube, and more driver and module fixes

A qube with a USB device from sys-usb can make the sys-usb kernel use freed memory by cancelling a transfer as it completes. Source-based sanitizer tests showed this, not a live Qubes run. Linux `6.18.65` and mainline `v7.4-rc5` remain unfixed. Any qube can also make its net qube's CPU spin through the control ring of `xen-netback`.  If the obsolete `u2mfn` module is present, block it ([Workaround](#workaround)).

None of these was shown to be a security vulnerability under the Qubes threat model. The usbip bug needs `qvm-usb`, which is not the default. The netback and `blkback` items only deny service, and Qubes' [XSA tracker](https://www.qubes-os.org/security/xsa/) does not count availability-only bugs as security issues. The `xen-pciback` items need `permissive=True`, or a multi-segment host and a compromised stubdomain, and the rest stay inside one qube. Hostile reviews found that no new finding crosses a boundary of a default installation at the QSB bar.

This audit still tracks the usbip and netback bugs as security findings for the upstream projects, because each crosses from one qube into another: the usbip bug into the kernel of `sys-usb` in a non-default setup, and the netback bug into the net qube, which it can only stall. The attacker of the usbip bug is a compromised qube with a USB device attached from `sys-usb` by `qvm-usb`, and the boundary is the one between that qube and the kernel of `sys-usb`.   `djnn.sh` discovered and published the bug on 22 May 2026. The netback bug lets any qube stall its net qube, which only denies service.

They are still worth fixing: the usbip bug corrupts the kernel memory of `sys-usb` from a client qube, and the netback bug lets any qube stall the net qube that other qubes share.

| Status | 18 December 2026 |
|---|---|
| Severity | MEDIUM: a kernel use-after-free in `sys-usb` that needs `qvm-usb`, availability, permissive PCI, and memory safety inside one qube |
| Threat model | The usbip bug is at the boundary between a `qvm-usb` client and `sys-usb`, but `qvm-usb` is not the default and it wasn't reproduced live. The rest is outside the QSB bar. |
| Shown by | Source-based sanitizer tests failed before the fixes and passed after. `v4l2loopback` also ran in a booted KASAN guest. |
| Upstream | usbip: declined by the USB maintainer. netback: no reply. `v4l2loopback`: pull request open. |
| Fix | Patches in this repository |
| Workaround | Block the obsolete `u2mfn` module where it is present |

## <a name="summary-of-verified-kernel--module-fixes"></a>What goes wrong

### Cancelling a USB transfer makes sys-usb use freed memory

In the `usbip-host` driver (`drivers/usb/usbip/stub_rx.c`), cancelling a USB transfer (`CMD_UNLINK`) while it completes (`stub_complete`) touched a freed `stub_priv` after `priv_lock` was dropped. That is a use-after-free and double free of `priv`, `priv->urbs[]` and `urb` in the kernel of `sys-usb` (Ring 0), triggered from the `qvm-usb` client qube. The fix snapshots and marks `priv->unlinking` under `priv_lock` and credits `djnn.sh`.

The closest Qubes bulletins are [QSB-042](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-042-2018.txt) (XSA-270) and [QSB-092](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-092-2023.txt) (XSA-432), about a qube attacking the kernel driver of the qube that serves it, and [QSB-064](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-064-2021.txt) (XSA-365, `blkback`).  [Advisory 48][a48] has follow-up `usbip` fixes for a DMA-flag mismatch and another `stub_priv` use-after-free.

### xen-pciback accepts negative config-space offsets

`conf_space.c` didn't reject a signed `offset < 0` or an offset outside 4 KiB. Under `permissive=True`, `-0xff0` and `0xfffff010` bypassed the write filters for BAR0, the ROM and the command register. On multi-segment PCIe hosts (`segment != 0`), `offset = -4096` (`-0x1000`) **read the ECAM config pages of adjacent PCI functions even in non-permissive mode**. Large negative offsets (`-0x40000000`) faulted dom0's vmalloc guard space under `CONFIG_PANIC_ON_OOPS=y`.

An uncompromised Linux stubdomain blocks negative offsets in sysfs, so this needs a compromised stubdomain kernel or PV driver domain. The fix rejects those offsets and guards a NULL `dev_data` in Qubes's `xen-pciback-pm-suspend.patch`.

### xen-netback trusts its control ring

`xenvif_ctrl_action()` had no `RING_REQUEST_PROD_OVERFLOW` check and no request budget, so a guest could make an IRQ thread spin on a CPU at `SCHED_FIFO`, or hang `xenwatch`. The fix adds both, without calling `xenvif_fatal_tx_err()`, and orders the setup and teardown of `ctrl_ring` safely around `vif->queues`. It also bounce-buffers the Toeplitz hash mappings with `kcalloc()` and looks up TX queues locklessly with `READ_ONCE`/`smp_load_acquire`.

### Other Xen driver bugs

Patches `0003`–`0007` fix these:

| Driver | What the fix does |
|---|---|
| `gntdev-dmabuf` | Bounds-checks SG segment offsets and lengths, which prevents a `gfns[]` heap overflow and `GFN 0` foreign grants |
| `gntalloc` | Fixes a page leak in `add_grefs()` and a `-1` underflow of `gref_size` |
| `xenbus` | Fixes a `WARN_ON` and a pin on `XS_TRANSACTION_END` in `xenbus_dev_frontend` |
| `xen-blkback` | Fixes a `ring->xenblkd` use-after-free after a partial `kthread_run()` failure, and the `WARN_ON` splats below |
| `privcmd` | Adds `.mremap` and `.open` guards in `privcmd.c`, hardening for PVH/HVM driver domains only |

The `gntdev-dmabuf` fix concerns kernels built with `CONFIG_XEN_GNTDEV_DMABUF=y`. In `xen-blkback` (`S3b-07`), **any default unprivileged qube** could trigger `WARN_ON` splats and a `W` kernel taint in dom0 at will by leaving out `ring-ref` or `event-channel` on connect. Only logs and taint are affected unless `panic_on_warn=1`. The `privcmd` guards don't apply to Qubes: dom0 and the stubdomains are PV, and XSA-487 is "No" on Qubes.

### Out-of-tree modules

In `v4l2loopback v0.15.3`, the fix clamps `bytesused` and the `count` of `write()` under the lock, tracks mapped `timeout_image` VMAs, and serializes close and remove with `ctl_mutex`. It fixes a `HARDENED_USERCOPY` kernel `BUG` at `mm/usercopy.c:102` and includes credited upstream `v0.15.4` backports.

For `dummy-psu`, the fix locks `/dev/dummy_psu` and restricts it to `0600`, with `.owner = THIS_MODULE`.

The fix drops unused `u2mfn.ko` (`/proc/u2mfn` mode `0666`) from `stable-6.18`, matching `main`. Shipping `u2mfn.ko` with `U1` alone is **not sufficient**. `/proc/u2mfn` then still leaks unzeroed 4 KiB kernel pages to any local user, and it calls `apply_to_page_range()` without `mmap_lock` or `TASK_SIZE` bounds. Dropping the module is the required fix.

## <a name="am-i-affected--workaround"></a>Am I affected?

```bash
# In a Linux qube (check that obsolete u2mfn / optional dummy_psu / v4l2loopback are not unexpectedly loaded):
lsmod | grep -E '^(u2mfn|dummy_psu|v4l2loopback)\b' || echo "none loaded"
```

`lsmod` lists loaded modules. `modinfo u2mfn` checks whether the module is installed. The usbip bug concerns `sys-usb` when you attach USB devices to other qubes with `qvm-usb`.

## Workaround

Attach USB devices with `qvm-usb` only to qubes you trust. The netback bug has no workaround.

If the unused `u2mfn` is present on `6.18.x`, prevent accidental loading in templates with `echo "install u2mfn /bin/false" | sudo tee /etc/modprobe.d/disable-u2mfn.conf`.

## Fix and how it was tested

The `20` patches are in [`patches/verified/saturation/s3-linux-kernel/`](../../patches/verified/saturation/s3-linux-kernel/): 10 kernel patches (`0001`–`0007`, `S3-01`, `S3-02` and `S3-05`), 7 for `dummy-psu`, 1 for `u2mfn`, 1 that drops `u2mfn` from the Qubes `stable-6.18` kernel package, and 1 for `v4l2loopback`. The 10 kernel patches bring the stack of 14 earlier verified patches to 24.

The sources tested were Qubes `kernel-6.18.65-1.qubes.fc41` (`ba4fc73ae` with 14 verified patches from this repository), `v4l2loopback v0.15.3` (`a7e4a4de`), `qubes-dummy-psu` (`49475d8` and `4602afb`) and `u2mfn` (`97271bab`). The audit read all 33 Xen kernel driver files line by line, `26,707` lines, as well as `usbip` and Qubes's out-of-tree kernel modules.

A strict Kbuild with `KCFLAGS="-Wall -Wextra -Wno-unused-parameter -Werror"` gave `0` warnings across all 24 stacked kernel patches and `v4l2loopback.ko`, `dummy_psu.ko` and `u2mfn.ko`. Source-bound ASan/UBSan/LSan suites failed before the fixes and passed after: `10/10` for `S3` and `11/11` for `S3b` ([Review records](#review-records)). For `v4l2loopback`, a booted KASAN QEMU `6.18.65` guest hit the `usercopy.c:102` `BUG` before the fix and ran clean after it, with `90/90` GStreamer `v4l2sink` frames.

## Upstream

| Finding | State on 17 December 2026 |
|---|---|
| usbip | Three RFC series went to linux-usb on 11 and 12 December 2026. Greg Kroah-Hartman, the USB maintainer, refused them on 12 and 13 December 2026. On the use-after-free series he wrote "Again, no, please stop." A series already on a list is not sent again. |
| `xen-netback` control ring | `[net] xen-netback: check the control ring producer index` went to netdev and xen-devel on 12 December 2026, with a copy to the Xen security team ([mail][netback-mail]). No reply, and no matching fix in Linux mainline. |
| `v4l2loopback` | [v4l2loopback#685][v4l2-685] is open ([proof][v4l2-proof]). |
| `xen-pciback` suspend patch | Not sent: the bug is in a Qubes-only patch, has no attacker, and was not reproduced. |
| The rest | No submission recorded |

The usbip series are [RFC v1][usbip-v1] (11 December), [RFC v2][usbip-v2] (12 December) and [`[RFC PATCH 0/4] usbip: fix use-after-free and cleanup bugs in stub and vhci`][usbip-uaf] (12 December, [proof][usbip-proof]). `sashiko-bot` flagged the missing `Signed-off-by:` on the usbip mails, as expected for anonymous RFCs. The copy of the netback mail went to `security@xenproject.org`.

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

None of the Linux frontend, `pciback` or `qvm-usb` kernel bugs tested gave an attacker control of an instruction pointer across a Qubes boundary, before or after the fixes (`PC_CONTROLLED = 0`).

<details>
<summary>Results, proof files and reproduction command</summary>

The proof files its result as Class A1 / Class C.

`elf_cfg_check.py --assert-zero-indirect-calls` ran on 5 entire compiled kernel modules (`xen-netfront.ko`, `xen-blkfront.ko`, `vhci-hcd.ko`, `usbip-host.ko` and `xen-blkback.ko`, `442` functions in all) and on `usbip_pad_iso`/`usbip_recv_xbuff` in `usbip-core.ko`. It found no dynamic indirect calls or jumps.

The mechanism proofs ([Proof 17b](../../verification/pc-control-proofs/proofs/lane-17-obscure-m4b-m5-kernel-slub-callbacks.md) `M5`, [Proof 17c](../../verification/pc-control-proofs/proofs/lane-17-obscure-m2-m8-format-signext.md) `M8`, [Proof 17e](../../verification/pc-control-proofs/proofs/lane-17-obscure-m6-m12-dma-iommu-xen-emul.md) `M6`) found these:

- `0` function pointers in the `vhci_*` and `usbip_*` structs
- `0` indirect calls on negative `xen-pciback` config offsets (`-0xff0`/`-0x1000`)
- deterministic `ud2` traps on the `BUG_ON` of `blkfront` and `v4l2loopback`
- hardware VT-d/AMD-Vi IOMMU sandboxing of the DMA of `sys-usb`: `transfer_dma = 0` cannot touch Xen, dom0 or other qubes

After the fixes (`11329a..d`, `s3`, `p2`), all `16/16` cases exit `0` with `PC_CONTROLLED = 0`.

The proof is [`lane-07-11329-linux-frontends-usbip.md`](../../verification/pc-control-proofs/proofs/lane-07-11329-linux-frontends-usbip.md), with its JSON verdict [`lane-07-11329-linux-frontends-usbip.json`](../../verification/pc-control-proofs/verdicts/lane-07-11329-linux-frontends-usbip.json). The mechanism matrix `M1`–`M12` is explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run it from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-07-11329-linux-frontends-usbip/tests/run_test.py
```

</details>

## Corrections to this page

Two earlier claims were **refuted** by a hostile review and retracted: DMA corruption in `xen-netback` (`S3b-02`), because Xen returns `GNTST_bad_page` on `vmalloc` GFNs, and reachability of `S3b-03` from Qubes PV stubdomains.

On 12 December 2026 the page added the `[RFC PATCH 0/4]` usbip series and v4l2loopback#685 to its upstream status. On 18 December 2026 it added the netback mail and brought the upstream table up to date.

## Review records

<details>
<summary>Finding IDs and hostile reviews</summary>

| Finding | ID |
|---|---|
| usbip use-after-free | `S3-01` (`K1`) |
| `xen-pciback` offsets and suspend patch | `S3-02` (`K2`) and `S3-05` (`K3`) |
| `xen-netback` control ring | `S3b-01` (`0001`) and `S3b-02` (`0002`) |
| `xen-blkback` warnings | `S3b-07` |
| `u2mfn` | `U1` |

The hostile reviews are [`03-gemini-review-s3a`](../../verification/verified-patches/saturation/reviews/03-gemini-review-s3a-linux-kernel.md), which made the `u2mfn` point, [`04-opus-review-s3b`](../../verification/verified-patches/saturation/reviews/04-opus-review-s3b-xen-drivers.md), which refuted the two earlier claims, [`05-gemini-review-s3b`](../../verification/verified-patches/saturation/reviews/05-gemini-review-s3b-xen-drivers.md), [`08-gemini-v4l2`](../../verification/verified-patches/saturation/reviews/08-gemini-review-aem-and-v4l2loopback.md) and [`09-opus-v4l2`](../../verification/verified-patches/saturation/reviews/09-opus-review-v4l2loopback.md).  A `claude-fable-5-2` review was unavailable.

</details>

[a48]: 48-MEDIUM-linux-618-usbip-dma-flag-mismatch-pciback-aer-and-pv-frontends.md
[netback-mail]: https://lore.kernel.org/all/179710989817.3733247.18008165618947494723@proton.me/
[v4l2-685]: https://github.com/v4l2loopback/v4l2loopback/pull/685
[v4l2-proof]: ../../proofs/v4l2loopback__v4l2loopback__qbuf-bytesused/README.md
[usbip-v1]: https://lore.kernel.org/all/179702178325.2144882.12541772547559263173@proton.me/
[usbip-v2]: https://lore.kernel.org/all/179705376184.2692759.3157093445238577862@proton.me/
[usbip-uaf]: https://lore.kernel.org/all/179707125195.2941208.7396187423049414477@proton.me/
[usbip-proof]: ../../proofs/linux__usbip__stub-rx-vhci-four-fixes/README.md

Models used: finding by a model the records don't name (the usbip bug by its outside finder, `djnn.sh`), review by Gemini 4 Carbon and Claude Opus 5.5, patches by a model the records don't name, text by Claude Opus 5.5, text review by GPT 6.3 Astra.