# Retracted: kernel takeover of a qube through netfront, blkfront and USB/IP

**Retracted on 2 December 2026. No end-to-end security impact was demonstrated.** This page once claimed a confirmed zero-click Ring-0 takeover on default Qubes OS, from a backend into the qube it serves, and "verified" fixes for the frontend drivers. Both claims are withdrawn. The test that was meant to prove them never ran the unfixed code.

The page moved here on 12 December 2026 from `advisories/01-in-qubes-threat-model-qsb/00e-CRITICAL-reverse-boundary-xen-netfront-blkfront-usbip-ring0.md`, so that the ranked advisory folders list only active reports. The [retracted pages index](README.md) lists the others. The [correction note](../../verification/maintainer-triage/2026-12-02-qemu-and-frontends-correction.md) has the full correction in plain English and the read-only evidence checks.

## Why the test proved nothing

The [original Trace 20](../../traces/20-asan-linux-61864-reverse-netfront-blkfront-usbip.txt) was run with `-DFIXED=0`. All branches of the model used `#ifdef FIXED`, which is true for any value. So both runs, labeled before and after the fix, executed the fixed standalone code. Every "PRE-FIX" section prints `[FIXED]`, and none recorded an ASan failure.

Disassembly and limited object builds were the rest of the evidence. They do not establish an attack, or a correct repair, in a running app qube.

## Withdrawn patches: do not apply them

Four original patches are withdrawn: [18](../../patches/fourth-pass/18-linux-usbip-core-iso-and-actual-length.patch), [19](../../patches/fourth-pass/19-linux-usbip-vhci-tx-rx-dequeue-uaf.patch), [20](../../patches/fourth-pass/20-linux-xen-netfront-rx-double-fetch-and-xdp.patch) and [21](../../patches/fourth-pass/21-linux-xen-blkfront-free-ring-uaf-double-free.patch). Some are incomplete or introduce regressions. [WITHDRAWN.md](../../patches/WITHDRAWN.md) catalogs their original bytes.

None of these is a proven target of the claimed paths: `vault`, which normally has no net qube, a USB device that was never attached, or a normal app qube with networking.

## What still holds: five source defects in the frontend drivers

Retracting the bulletin claim, Trace 20 and the patch claims does not clear the Linux `6.18.63` and `6.18.64` source code. All five C defects in the frontend drivers were verified as unpatched:

1. Network frontend, for qubes with networking. The continuation path fetches a shared-ring response twice with `RING_COPY_RESPONSE`, a time-of-check to time-of-use race. The result goes into `skb_add_rx_frag()`. The code is at `drivers/net/xen-netfront.c:1116, 1175, 1190-1192`.
2. USB/IP virtual host controller, when USB/IP is attached. `priv` and `urb` are used after they are freed. The code is at `drivers/usb/usbip/vhci_tx.c:41-44, 69-140` and `vhci_hcd.c:921-925`.
3. USB/IP isochronous padding, on attached isochronous USB traffic. `usbip_pad_iso()` calls `memmove` without a check. The code is at `drivers/usb/usbip/usbip_common.c:708-770`.
4. Block frontend, on attached block devices. `grants_used` is freed twice on a partial unmap, and `BLKIF_OP_DISCARD` aliases a union. The code is at `drivers/block/xen-blkfront.c:1236-1269, 1470-1485`.
5. USB/IP receive buffer. `usbip_recv_xbuff()` narrows the size to a signed `int size`. The code is at `drivers/usb/usbip/usbip_common.c:791-803`. The earlier example of a `HARDENED_USERCOPY BUG()` in `devio.c` is refuted.

## Patches for those defects

Each driver has its own source fix for Linux 6.18.65:

- [`11329a-linux-xen-netfront-rx-single-fetch.patch`](../../patches/verified/linux-kernel/11329a-linux-xen-netfront-rx-single-fetch.patch)
- [`11329b-linux-xen-blkfront-ring-cleanup.patch`](../../patches/verified/linux-kernel/11329b-linux-xen-blkfront-ring-cleanup.patch)
- [`11329c-linux-usbip-core-bounds.patch`](../../patches/verified/linux-kernel/11329c-linux-usbip-core-bounds.patch)
- [`11329d-linux-usbip-vhci-rootport-race.patch`](../../patches/verified/linux-kernel/11329d-linux-usbip-vhci-rootport-race.patch)

| Check | Result |
|---|---|
| Build | Kbuild with `-Werror`. |
| Sanitizers on the real source | ASan and UBSan: `PRE FAIL -> POST PASS`. |
| Hostile review | PASS. |
| Boot | The kernel `6.18.65-patched` with `11329a` to `11329d` booted in a PVH test qube ([Trace 32][trace32], [Trace 35][trace35]). This was a functional test. `xen-blkfront` passed 16 MiB of `O_DIRECT` I/O. `xen-netfront` passed pings of normal size and of 8192 bytes. The kernel logged `0` warnings. |
| Test against a compromised net qube or USB qube | None. The hostile triggers are verified by source reading and ASan only, and no live exploit of an app qube was demonstrated. |

The [patch index](../../patches/verified/linux-kernel/README.md) has the logs. [Advisory 48](../02-outside-threat-model-worth-fixing/48-MEDIUM-linux-618-usbip-dma-flag-mismatch-pciback-aer-and-pv-frontends.md) has follow-up fixes for the USB/IP virtual host controller, the block frontend and the network frontend.

## Code execution: what was checked

The analysis found no way for these kernel bugs to hijack a CPU instruction pointer across a Qubes boundary. This covers the bugs in the Linux frontends, in `pciback` and in `qvm-usb`. The analysis classifies them as Class A1 and Class C, with `PC_CONTROLLED = 0` before and after the fixes.

<details>
<summary>How the code-execution checks were run</summary>

`elf_cfg_check.py --assert-zero-indirect-calls` ran over five entire compiled kernel modules, `442` functions in total:

- `xen-netfront.ko`
- `xen-blkfront.ko`
- `vhci-hcd.ko`
- `usbip-host.ko`
- `xen-blkback.ko`

It also covered `usbip_pad_iso` and `usbip_recv_xbuff` in `usbip-core.ko`. The result is `0` dynamic indirect calls and `0` dynamic indirect jumps.

Three proofs of unusual mechanisms add to this:

- [Proof 17b](../../verification/pc-control-proofs/proofs/lane-17-obscure-m4b-m5-kernel-slub-callbacks.md), mechanism `M5`: `0` function pointers in the `vhci_*` and `usbip_*` structures.
- [Proof 17c](../../verification/pc-control-proofs/proofs/lane-17-obscure-m2-m8-format-signext.md), mechanism `M8`: `0` indirect calls on negative `xen-pciback` config offsets (`-0xff0`, `-0x1000`).
- [Proof 17e](../../verification/pc-control-proofs/proofs/lane-17-obscure-m6-m12-dma-iommu-xen-emul.md), mechanism `M6`: the VT-d or AMD-Vi IOMMU confines DMA from `sys-usb`, so `transfer_dma = 0` can't touch Xen, dom0 or other qubes.

The `BUG_ON` paths in `blkfront` and `v4l2loopback` end in deterministic `ud2` traps.

The runs after the fixes cover `11329a..d`, `s3` and `p2`. All `16/16` cases exit `0` with `PC_CONTROLLED = 0`.

</details>

The [proof notes](../../verification/pc-control-proofs/proofs/lane-07-11329-linux-frontends-usbip.md) come with a [JSON verdict](../../verification/pc-control-proofs/verdicts/lane-07-11329-linux-frontends-usbip.json). The [proof index](../../verification/pc-control-proofs/README.md) has the matrix of unusual mechanisms `M1` to `M12`. [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt) is the recorded run.

To run the proof from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-07-11329-linux-frontends-usbip/tests/run_test.py
```

[trace32]: ../../traces/32-live-patched-xen-4196-and-kernel-61865-boot.txt
[trace35]: ../../traces/35-live-kernel-11329-11331-netfront-blkfront-gntdev.txt

Models used: finding by Gemini 4 Neon, text by Claude Fable 5.2, with edits by Claude Opus 5.5. The [review ledgers](../../verification/adversarial-review/) name the models of the audit passes.
