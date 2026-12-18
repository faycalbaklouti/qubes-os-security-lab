# <a name="upstream-qemu-lsi53c895a-reentrant-unplug-uaf-xen_pt-realize-time-uafdouble-free-and-qubes-stubdom-double-bufferc--host-libusb-fixes"></a>Memory bugs in the QEMU of HVM stubdomains and its GUI buffer, found in the source and not shown live

Memory-safety bugs affect the emulated LSI SCSI controller, PCI, USB and IGD passthrough in QEMU, and the Qubes GUI buffer.  On the default Linux HVM qubes the SCSI controller is unplugged before userspace runs. 

None of them is a demonstrated security vulnerability under the Qubes threat model, because no end-to-end attack from a guest through its stubdomain to Xen or dom0 was shown. Some QEMU paths need non-default HVMs or passthrough that dom0 starts. Any GUI buffer leak would go from the stubdomain toward dom0, not to the guest. Stubdomain memory corruption is the [first stage of an attack on Xen or dom0](#architectural-significance-stage-1-defense-in-depth).

| Status | 18 December 2026 |
|---|---|
| Severity | MEDIUM on Qubes OS 4.3.2. The LSI unplug bug is HIGH upstream in QEMU, and on non-unplugging `kernel=''` HVMs with read-only or SCSI disks. |
| Threat model | Outside: source-level candidates, no end-to-end attack shown |
| Shown by | Source and model review. A `qtest` run in an ASan build of QEMU later reproduced the LSI bug, not a live stubdomain. |
| Upstream | Not sent to QEMU, whose policy needs human-written patches and a real-name sign-off. The bundled Qubes issue was closed without a reaction. |
| Fix | Four patches in this repository |
| Workaround | No runtime workaround is verified |

## <a name="historical-source-observations--scope-limits-not-verified-exploits"></a>Six source findings

### 1. The LSI controller can unplug itself while its script runs

With a certain DMA mode set, the SCRIPTS engine of the emulated LSI controller can write the unplug command to the Xen platform device. That unplugs the SCSI disks synchronously, past the controller's reentrancy guard. It frees the controller's timer, address space and config, and in QEMU `9.0.2` the controller state itself, while the script is still running on the stack: a heap use-after-free.

Qubes libxl adds this controller with a `scsi-hd` disk by default on Linux HVMs, for the read-only modules disk `xvdd`. The `dm-argv` of `sys-net` confirmed that live on 5 December 2026. But default Linux HVMs (`sys-net`, `sys-usb`) unplug it at `t = 0.000000s` through `xen_platform`, before userspace runs. It stays reachable at runtime on non-unplugging Windows, BSD or `kernel=''` HVMs with a read-only or SCSI disk, or with `xen_emul_unplug=never`, and it is HIGH upstream in QEMU.

### 2. PCI passthrough frees memory twice when setup fails

When the passthrough setup of a device fails, QEMU frees the MSI state without clearing its pointer, and it frees the MSI-X state while a child object still points into it. The 3-bit BAR index is not checked, and the walk over PCI capabilities has no cycle limit. Guests cannot reach this code: it runs only while dom0 sets up or detaches a passthrough device. It was downgraded to LOW defence in depth.

### 3. The stubdomain GUI buffer keeps old data on reconnect

On viewer reconnect, `double_buffer_init()` allocates a new 8 KiB buffer without freeing the old one or resetting its offset and count. This was verified on 2 December 2026 by compiling the pristine source with `gcc -O2 -Wall -Wextra -Werror`: the counters showed `mallocs=2, frees=0, data_count=12` kept across `double_buffer_init()`. No live vchan leak was demonstrated.

The source also suggests a qube could abort its own stubdomain. A VBE 4bpp mode of `16000x2097` requests 128 MiB of grant pages inside a 144 MiB stubdomain, and trips `assert(data != NULL)` in Patch `0004`. The hostile review verified that the VBE width stays `16000`, which is 128 MiB, not `32000` and 256 MiB.

### 4. The LSI controller mishandles a truncated message

On a truncated MSGOUT, a 32-bit byte counter underflows and freezes the controller. An assertion that the current request is empty is reachable, and the first byte of a stack buffer leaks uninitialized. Default Linux HVMs unplug this controller at boot.

### 5. USB host passthrough trusts the alternate setting

In `stubdom-full`, the libusb host backend uses the device-reported value as an index into the interface's alternate settings without searching the list or checking for an empty list.

### 6. IGD passthrough maps and truncates wrongly

For opt-in IGD passthrough only, Qubes Patch `0017` maps `/dev/mem` with `MAP_ANONYMOUS` and truncates the ROM's PCI offset to `unsigned char`.

[collapsed: Files, functions and mechanisms]

## <a name="architectural-significance-stage-1-defense-in-depth"></a>Why bugs inside the stubdomain still matter

No end-to-end exploit chain from a guest through its stubdomain to the host was demonstrated here, so these items stay below the QSB bar. But heap memory corruption from a guest into its QEMU stubdomain is **stage 1 of the boundary between an HVM qube and Xen or dom0**. Examples are the LSI bug here on non-unplugging HVMs, and the default-active `std VGA` bugs `CVE-2026-17516` and `77913` in [Advisory 46](46-MEDIUM-qemu-902-stubdom-stdvga-cve-ide-uas-xhci-and-scsi-hardening.md).

Inside `<qube>-dm`, QEMU runs as `UID 0` in a PV Xen domain with `XSM_DM_PRIV` target privileges. It has open `/dev/xen/privcmd`, `DM_OP` and `ioreq` handles, which `-sandbox on,spawn=deny` doesn't block in-process. It also has `xen-pciback` backends, and QMP and vchan sockets to dom0.

That exposes bugs that reach from a stubdomain into Xen or dom0. Examples are the live-proven [`#11325` (`00a`)](../01-in-qubes-threat-model-qsb/00a-HIGH-xen-ioreq-p2m-host-page-uaf.md) on unpatched R4.3, `S1B-01` in [Advisory 37](37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md), `S3-02` in [Advisory 39](39-MEDIUM-linux-618-usbip-host-uaf-pciback-netback-v4l2loopback-and-oot.md), and the `xen-pciback` disconnect bug and `LIBXL-QMP-01` in [Advisory 31](31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp.md).

## <a name="workaround--fix-status"></a>Workaround

**No runtime configuration workaround is verified.** Don't change `video-model` on critical qubes.

## Fix and how it was tested

Use the standalone replacements: [`11326c-qemu-902-lsi53c895a-unplug-msgout.patch`](../../patches/verified/xen-qemu/11326c-qemu-902-lsi53c895a-unplug-msgout.patch), [`11326d-qemu-902-xen-pt-usb-hardening.patch`](../../patches/verified/xen-qemu/11326d-qemu-902-xen-pt-usb-hardening.patch), [`11326e-qubes-stubdom-double-buffer.patch`](../../patches/verified/xen-qemu/11326e-qubes-stubdom-double-buffer.patch) and [`11326e-qubes-gui-daemon-double-buffer.patch`](../../patches/verified/xen-qemu/11326e-qubes-gui-daemon-double-buffer.patch). They compile into the Qubes QEMU 9.0.2 `qemu-system-i386` with `--enable-werror`, and they pass real-source ASan/UBSan/LSan tests that fail before them (`PRE FAIL -> POST PASS`, [index and logs](../../patches/verified/xen-qemu/README.md)).

Don't apply the withdrawn [13](../../patches/fourth-pass/13-qemu-lsi53c895a-unplug-uaf-and-msgout.patch) or [15](../../patches/fourth-pass/15-qubes-stubdom-double-buffer-fix.patch), or the snapshot-only [14](../../patches/fourth-pass/14-qemu-xen-pt-and-usb-libusb-hardening.patch).

The hostile verification `v-w2-qstub` checked the findings against live Qubes OS 4.3.2 (`xen-hvm-stubdom-linux-4.3.4`, QEMU `9.0.2`, `guest-sys-net.log`, `guest-sys-usb.log`). The evidence is a source and model review and earlier dom0 configuration logs, and the test of finding 3 in [Trace 22](../../traces/22-asan-xenstored-qubes-guid-pacat-vchan-qstub.txt) fails to link.

On 5 December 2026, [Advisory 46](46-MEDIUM-qemu-902-stubdom-stdvga-cve-ide-uas-xhci-and-scsi-hardening.md) reported a reproduction of the LSI use-after-free (`0009`) and a separate 60 KiB out-of-bounds read in `scsi-disk` (`0010`). Both ran in a real ASan `qemu-system-i386` under `qtest`, failing before the fix and passing after. Neither a live Xen stubdomain run nor a guest-to-host attack was shown.

## Upstream

The fixes were not sent to QEMU. QEMU's `docs/devel/llm-usage.rst` requires commit messages, cover letters and replies to be written by humans and forbids automated posting, and QEMU needs a real-name DCO ([accounting, section 3-B](../../docs/not-sent-accounting-2026-12-12.md#3-b-qemu)). These items were in the bundled issue [QubesOS/qubes-issues#11326](https://github.com/QubesOS/qubes-issues/issues/11326), which this audit closed on 4 December 2026 without a maintainer reaction ([section 3-C](../../docs/not-sent-accounting-2026-12-12.md#3-c-qubes-stubdomain-repositories)).

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

The check found no path to guest control of Xen's or dom0's instruction pointer (`RIP`): each HVM's QEMU runs in its own unprivileged stubdomain (`PC_CONTROLLED = 0`). Inside the stubdomain, no tested case gave unassisted control either. A dummy callback was reached only when a unit harness poisoned a structure on purpose. 

[collapsed: Results, proof files and command to repeat the check]

## Corrections to this page

The original QSB labels for `QSTUB-01` and `QSTUB-03` in [00b](../retracted/RETRACTED-00b-CRITICAL-qemu-stubdom-vram-overflow-and-mapcache-uaf.md) were **RETRACTED** ([reporter correction](../../verification/maintainer-triage/2026-12-02-qemu-and-frontends-correction.md)).

The published test of finding 3 never validated it: [Trace 22](../../traces/22-asan-xenstored-qubes-guid-pacat-vchan-qstub.txt) fails to link `double_buffer_init`.

## Review records

[collapsed: Finding IDs, fourth-pass review and ledger]

Models used: finding and verification by Gemini 4 Neon, patches by a model the records don't name, patch review by Gemini 4 Neon, text by Claude Opus 5.5.
