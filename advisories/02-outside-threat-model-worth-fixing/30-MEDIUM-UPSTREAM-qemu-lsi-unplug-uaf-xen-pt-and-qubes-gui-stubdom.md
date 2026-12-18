# <a name="upstream-qemu-lsi53c895a-reentrant-unplug-uaf-xen_pt-realize-time-uafdouble-free-and-qubes-stubdom-double-bufferc--host-libusb-fixes"></a>Memory bugs in the QEMU of HVM stubdomains and its GUI buffer, found in the source and not shown live

Memory-safety bugs affect the emulated LSI SCSI controller, PCI, USB and IGD passthrough in the stubdomain QEMU of HVM qubes, and the Qubes GUI buffer. They were found by reading the source, and no complete live impact was shown. On the default Linux HVM qubes the SCSI controller is unplugged before userspace runs. No runtime workaround is verified, so the fixes are patches in this repository.

None of them is a demonstrated security vulnerability under the Qubes threat model, because no end-to-end attack from a guest through its stubdomain to Xen or dom0 was shown. Some QEMU paths need non-default HVMs or passthrough that dom0 starts. Any GUI buffer leak would go from the stubdomain toward dom0, not to the guest. They are still worth fixing: memory corruption inside a stubdomain is the [first stage of the boundary](#architectural-significance-stage-1-defense-in-depth) between an HVM qube and Xen or dom0.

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

When the passthrough setup of a device fails, QEMU frees the MSI state without clearing its pointer, and it frees the MSI-X state while a child object still points into it. The 3-bit BAR index is not checked, and the walk over PCI capabilities has no cycle limit. The hostile review found that guests can't reach this code: it runs only while dom0 sets up or detaches a passthrough device. It was downgraded to LOW defence in depth.

### 3. The stubdomain GUI buffer keeps old data on reconnect

On viewer reconnect, `double_buffer_init()` allocates a new 8 KiB buffer without freeing the old one or resetting its offset and count. This was verified on 2 December 2026 by compiling the pristine source with `gcc -O2 -Wall -Wextra -Werror`: the counters showed `mallocs=2, frees=0, data_count=12` kept across `double_buffer_init()`. No live vchan leak was demonstrated.

The source also suggests a qube could abort its own stubdomain. A VBE 4bpp mode of `16000x2097` requests 128 MiB of grant pages inside a 144 MiB stubdomain, and trips `assert(data != NULL)` in Patch `0004`. The hostile review verified that the VBE width stays `16000`, which is 128 MiB, not `32000` and 256 MiB.

### 4. The LSI controller mishandles a truncated message

On a truncated MSGOUT, a 32-bit byte counter underflows and freezes the controller. An assertion that the current request is empty is reachable, and the first byte of a stack buffer leaks uninitialized. Default Linux HVMs unplug this controller at boot.

### 5. USB host passthrough trusts the alternate setting

In `stubdom-full`, the libusb host backend uses the device-reported value as an index into the interface's alternate settings without searching the list or checking for an empty list.

### 6. IGD passthrough maps and truncates wrongly

For opt-in IGD passthrough only, Qubes Patch `0017` maps `/dev/mem` with `MAP_ANONYMOUS` and truncates the ROM's PCI offset to `unsigned char`.

<details>
<summary>Files, functions and mechanisms</summary>

Finding 1 is in `hw/scsi/lsi53c895a.c` and `hw/i386/xen/xen_platform.c`. With `LSI_DMODE_DIOM`, SCRIPTS `lsi_memcpy()` writes `UNPLUG_IDE_SCSI_DISKS` (`0x0001`) to `xen-platform` port `0x10`. That bypasses the per-device `MemReentrancyGuard` of `LSIState` and synchronously calls `object_unparent()`, which runs `lsi_scsi_exit()`: `timer_free(s->scripts_timer)` without NULLing, destroying `pci_io_as`, freeing `dev->config`, and in QEMU `9.0.2` freeing `LSIState *s` itself, while `lsi_execute_script()` is still executing on the stack.

Finding 2 is in `hw/xen/xen_pt*.c`, at realize time. `xen_pt_config_delete()` frees `s->msi` without setting it to `NULL`. `xen_pt_msix_init()` registers `&msix->mmio` as a QOM child before the error path runs `g_free(s->msix)`. The 3-bit BIR `0..7` is unchecked, and the capability walk has no cycle limit. It runs only during the dom0-initiated `xen_pt_realize()` or detach.

Finding 3 is in the Qubes `gui-common/double-buffer.c` and `gui-agent-qemu/qubes-gui.c`, in `qubes-gui-daemon` and its submodule `qubes-gui-agent-xen-hvm-stubdom`, not in `qubes-gui-common`. `double_buffer_init()` allocates a fresh 8 KiB `buffer` on viewer reconnect without freeing the old buffer or resetting `data_offset`/`data_count`. The source compiled on 2 December 2026 was `qubes-gui-daemon` `gui-common/double-buffer.c` at `9d1dc9648e7f`.

Finding 4 is in `lsi53c895a.c`: `uint32_t s->dbc` underflows on a truncated MSGOUT, `assert(s->current == NULL)` is reachable, and `buf[0]` is an uninitialized stack leak.

Finding 5 is in `hw/usb/host-libusb.c` (`stubdom-full`). It indexes `altsetting[alt]` directly by `bAlternateSetting` without searching `altsetting[0..num_altsetting-1]`, and without a `num_altsetting > 0` check.

Finding 6 is Patch `0017` in `hw/xen/xen_pt_graphics.c`: opt-in IGD passthrough uses `MAP_ANONYMOUS` on `/dev/mem` and truncates `rom->pcioffset` to `unsigned char`.

</details>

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

<details>
<summary>Results, proof files and command to repeat the check</summary>

The proof index files the path from `<qube>-dm` to Xen or dom0 (tier 2) as **absent** (`PC_CONTROLLED = 0`), by PV stubdomain isolation. Inside `<qube>-dm` (tier 1) it is Class A1 (`SIGFPE`/`SIGABRT`/read-only) and Class C (`0` unassisted `PC` control), with `PC_CONTROLLED = 0` across `104/104` runs and ASan `qemu-system-i386 -qtest` after the fix.

Source and `objdump -d` verification of `qemu-system-i386`, with Full RELRO, PIE, NX and CET verified in [Proof 17a](../../verification/pc-control-proofs/proofs/lane-17-obscure-m1-m3-m4a-m7-userspace-abi.md), confirm these results. `piix3-ide` `nsector=0` faults on `idiv` (`SIGFPE`). `bm->dma_cb` is only ever assigned fixed `.text` symbols `{NULL, &ide_dma_cb, &ide_atapi_cmd_read_dma_cb}`, never guest bytes. `ehci` aborts through `g_assert_not_reached()`, and `rtl8139` is read-only (`PC_CONTROLLED = 0`).

The unassisted heap and use-after-free cases (`std VGA`, `lsi53c895a`, which Linux HVMs unplug at boot, `xhci`, `dirty_bitmap`, `mapcache`) yield `PC_CONTROLLED = 0`. They reach a dummy callback only when a unit harness artificially poisons `IRQState`/`QEMUTimer` inside `<qube>-dm`.

After the fixes (`11326a..e`, `s2`, `p3-qemu-902` Round 2 and live `qemu-system-i386 -qtest`), `104/104` C runs and `-qtest` exit `0` with `canary_hits = 0, PC_CONTROLLED = 0`.

The proof is [`lane-06-11326-qemu-s2-p3.md`](../../verification/pc-control-proofs/proofs/lane-06-11326-qemu-s2-p3.md), with its JSON verdict [`lane-06-11326-qemu-s2-p3.json`](../../verification/pc-control-proofs/verdicts/lane-06-11326-qemu-s2-p3.json). The mechanism matrix `M1`–`M12` is explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run it from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-06-11326-qemu-s2-p3/tests/run_test.py
```

</details>

## Corrections to this page

The original QSB labels for `QSTUB-01` and `QSTUB-03` in [00b](../retracted/RETRACTED-00b-CRITICAL-qemu-stubdom-vram-overflow-and-mapcache-uaf.md) were **RETRACTED** ([reporter correction](../../verification/maintainer-triage/2026-12-02-qemu-and-frontends-correction.md)).

The published test of finding 3 never validated it: [Trace 22](../../traces/22-asan-xenstored-qubes-guid-pacat-vchan-qstub.txt) fails to link `double_buffer_init`.

## Review records

<details>
<summary>Finding IDs, fourth-pass review and ledger</summary>

| Finding | ID |
|---|---|
| 1. LSI unplug | `QSTUB-02` |
| 2. PCI passthrough | `QSTUB-04` |
| 3. GUI buffer | `QSTUB-05` |
| 4. LSI MSGOUT | `QSTUB-06` |
| 5. USB passthrough | `QSTUB-07` |
| 6. IGD passthrough | `QSTUB-08` |

The hostile verifier's verdict is [`v-w2-qstub`](../../verification/adversarial-review/fourth-pass/v-w2-qstub-verdict.json). The [fourth-pass ledger](../../verification/adversarial-review/09-fourth-pass-memory-corruption-ledger.md) lists all findings from that review.

</details>

Models used: finding and verification by Gemini 4 Neon, patches by a model the records don't name, patch review by Gemini 4 Neon, text by Claude Opus 5.5, text review by GPT 6.3 Astra.