# Reporter correction: QEMU stubdomain and reverse-boundary driver claims — 2 December 2026

**Status: no end-to-end security impact demonstrated for either [#11326](https://github.com/QubesOS/qubes-issues/issues/11326) or [#11329](https://github.com/QubesOS/qubes-issues/issues/11329).** The original `00b` and `00e` CRITICAL/QSB classifications and their “verified fix” labels are **RETRACTED**. **Retracting those QSB and patch claims does NOT clear the underlying source code — all four `#11326` C source bugs (in deployed QEMU `9.0.2`, QEMU `master` `3c061218`, and `qubes-gui-daemon` `double-buffer.c`) and all five `#11329` Linux `6.18.63`/`6.18.64` C source bugs (`xen-netfront.c` shared-ring double-fetch, `vhci_tx.c` UAF, `usbip_pad_iso` OOB `memmove`, `xen-blkfront.c` `grants_used` double-free + `BLKIF_OP_DISCARD`, and `usbip_recv_xbuff` signed-int narrowing) remain verified unpatched in pristine upstream source.** The original trace files are preserved, not silently rewritten. Do not install the withdrawn patches.

## Trace 20 is not a before/after test

All four standalone C models in [`reproducers/fourth-pass/linux-reverse-frontends-usbip/`](../../reproducers/fourth-pass/linux-reverse-frontends-usbip/) select the supposed fixed branch with `#ifdef FIXED`. The saved runner compiled its “PRE-FIX” binaries with `-DFIXED=0`. **A macro defined to zero is still defined**: both `-DFIXED=0` and `-DFIXED=1` selected the fixed branch; **no pre-fix model was executed** in that recorded run. The original [Trace 20](../../traces/20-asan-linux-61864-reverse-netfront-blkfront-usbip.txt) prints `[FIXED]` in every “PRE-FIX” section and records no ASan crash. Its SHA-256 is `ba540256e919e6e11d54989e89c8f7bf702462f48814bd06f8fd702eecc11e40`. Its [`.cast`](../../traces/20-asan-linux-61864-reverse-netfront-blkfront-usbip.cast) is a timed replay of the same invalid text, not independent evidence.

**Read-only self-check from this repository:**

```bash
sha256sum traces/20-asan-linux-61864-reverse-netfront-blkfront-usbip.txt
rg -n '#ifdef FIXED' reproducers/fourth-pass/linux-reverse-frontends-usbip/*.c
rg -n 'PRE-FIX|\[FIXED\]' traces/20-asan-linux-61864-reverse-netfront-blkfront-usbip.txt
```

Expected: the hash above, multiple `#ifdef FIXED` lines, and `[FIXED]` immediately under each `PRE-FIX (-DFIXED=0)` heading. This check **disproves the published model before/after claim**; it does not reproduce a guest-to-AppVM vulnerability. The previously recorded module disassembly and limited object builds remain *different, narrower* observations. No compromised `sys-net`, `sys-firewall`, or `sys-usb` was shown triggering a kernel corruption in a real AppVM, and no patched kernel was installed for a before/after run.

**Other corrected claims:**

- The earlier “YubiKey/smartcard to vault causes `HARDENED_USERCOPY` `BUG()`” example is unsupported: for non-scatter-gather USB file-descriptor reads, the kernel `check_copy_size()` rejects `bytes > INT_MAX` *before* `check_object_size()` with `-EFAULT` rather than this claimed panic. Other proposed consumers require separate source-bound and live tests; this correction does not declare them safe.
- A default `vault` with no NetVM is not reached by the network frontend path. Direct `sys-net` to an ordinary AppVM is not the default route when `sys-firewall` is in between. USB/IP and block-device paths require the user to attach a device, and the ISO scenario requires an active isochronous transfer. No claim of default zero-click Ring-0 takeover or kernel-memory exfiltration has survived review.
- Former fourth-pass patches [`18`](../../patches/fourth-pass/18-linux-usbip-core-iso-and-actual-length.patch)–[`21`](../../patches/fourth-pass/21-linux-xen-blkfront-free-ring-uaf-double-free.patch) are **WITHDRAWN** at their original URLs: `18` has no source-linked before/after; `19` can choose the wrong VHCI virtual-device lock for a USB hub child; `20` can regress XDP tailroom and still mishandles multislot frames; `21` can leave grant/page references behind on split requests. Source-level Kbuild of an object is not a verified fix.

## Trace 22 and QEMU 4.3 compatibility

The public [`QSTUB-05` section of Trace 22](../../traces/22-asan-xenstored-qubes-guid-pacat-vchan-qstub.txt) ends in `undefined reference to double_buffer_init` and other **link failures**. It never exercised the claimed patched buffer code. Other Trace 22 segments are a mixture of source-bound checks and standalone models, **not** a real QEMU 9.0.2 stubdomain before/after.

The originally asserted “single refresh tick” 504-byte guest-controlled VRAM overflow was not seen in a running QEMU process. A later source review found that entering VGA graphics mode initially selects a full redraw that skips dirty-bitmap synchronization on that tick. Xen can return `0xff` for the dirty map when its tracked range alternates; treating the overflowing bytes as guest-controlled in that case was not justified. This **does not prove** that the capacity defect is absent: it narrows what remains to be demonstrated in the real device model.

The original [`11`](../../patches/fourth-pass/11-qemu-xen-hvm-dirty-bitmap-bounds.patch) and [`12`](../../patches/fourth-pass/12-qemu-xen-mapcache-vaddr-and-chain-invalidation.patch) QEMU patches are **WITHDRAWN**. Patch 11 lacks range containment and correct dirty offsets on split framebuffer ranges. Three of patch 12's four hunks do not apply to deployed Qubes 4.3 QEMU 9.0.2, and its QEMU 11.x variant does not correctly unmap grant-backed entries. The bundled [`13`](../../patches/fourth-pass/13-qemu-lsi53c895a-unplug-uaf-and-msgout.patch) diff is unsafe on the QEMU 9.0.2 code path (possible unpaired object release). The [`15`](../../patches/fourth-pass/15-qubes-stubdom-double-buffer-fix.patch) buffer candidate has no passing source-linked test and its separate post-patch UBSan check failed. Their exact original bytes and hashes remain in [`patches/fourth-pass/withdrawn/`](../../patches/fourth-pass/withdrawn/) and are cataloged in [WITHDRAWN.md](../../patches/WITHDRAWN.md).

**Read-only check of the public evidence:**

```bash
rg -n 'undefined reference to.*double_buffer_' traces/22-asan-xenstored-qubes-guid-pacat-vchan-qstub.txt
head -n 5 patches/fourth-pass/12-qemu-xen-mapcache-vaddr-and-chain-invalidation.patch
```

Expected: several undefined symbols; the former patch URL begins `WITHDRAWN` and `NOT A PATCH`, not a unified diff. *(A separate clean `gcc -O2 -Wall -Wextra -Werror` test compiled directly against pristine `qubes-gui-daemon` `gui-common/double-buffer.c` @ `9d1dc9648e7f` confirmed `double_buffer_init()` on viewer reconnect leaks the prior 8 KiB allocation and retains nonzero `data_count`.)* No guest-driven crash in the installed QEMU 9.0.2 process, complete stage-one stubdomain chain, installed patched package, or live post-fix check has been recorded. Live `dom0` and `sys-net` packages (`xen-hvm-stubdom-linux-4.3.4-1.fc41`, `kernel-6.18.64-1.qubes.fc41`) were verified on 2 December 2026 against `yum.qubes-os.org/r4.3/{current,security-testing}` to match current `latest + security-testing` before AWS host SSH went offline.

## Minimum next review packet

1. Keep the source-level observations **separate by component**, without calling a model, disassembly, or application-only check a live exploit. Build each corrected change against the *actual Qubes 4.3* QEMU/kernel package; record compiler warnings, kernel configuration, and exact source commit.
2. For `#11329`, fix `-DFIXED=0` / `#ifdef FIXED` in fresh supplemental models, but also test real changed kernel code. Exercise normal network traffic, USB hubs, ISO devices, block request splitting, and XDP. Record failing baseline, passing patched build, and a real, isolated attach/packet negative before claiming an impact or remedy.
3. For `#11326`, use QEMU 9.0.2 source-bound pre/post tests that cover the refresh-tick state machine, dirty offsets, grant-backed unmapping, and ordinary VGA/USB operation. A real guest-to-QEMU input-driven negative is needed to claim a stubdomain attack chain or a verified fix. Never reset the shared Qubes VM just to obtain one.
4. Do not seek a Qubes security-team action or submit approval-seeking PRs until the claimed effect is independently reproducible at the user's stated bar. A refused direct Fable review does **not** count as an adversarial pass.
