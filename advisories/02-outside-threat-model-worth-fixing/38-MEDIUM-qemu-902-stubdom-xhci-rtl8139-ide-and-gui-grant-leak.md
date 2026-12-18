# <a name="qemu-902-stubdomain-upstream-backports-xhci-rtl8139-piix3-ide-libusb-and-qubes-r43-hvm-gui-grant-page-leak-fixes-non-qsb"></a>QEMU 9.0.2 in R4.3 stubdomains lacks upstream device fixes, and the HVM GUI agent leaks grant pages

Every HVM qube on Qubes OS 4.3.2 has a stubdomain that runs QEMU 9.0.2, which lacks upstream fixes from 9.1 to 11.1 for devices these qubes use. A guest can make its own QEMU read past a buffer in the `rtl8139` network card or crash it with a division by zero in the `piix3-ide` disk controller. In `-full` stubdomains it can also hit reentrancy bugs in the USB controller. The R4.3 HVM GUI agent leaks grant-shared framebuffer pages whenever the guest changes its display mode. No workaround is listed because the effects stay inside the qube's own stubdomain. Qubes `main` (R4.4) moves the stubdomain to QEMU 11.1.3.

None of these is a security vulnerability under the Qubes threat model. In Qubes OS 4.3, every HVM qube runs QEMU inside its own isolated, unprivileged Linux stubdomain (`-sandbox on`), so a crash or memory corruption in the device model stays inside that guest's stubdomain unless it is chained with a separate hypervisor bug. No such chain was demonstrated here. Qubes builds but doesn't use the affected `xen-usb` code. Only the `xen-usb` bugs went to the Xen security team. They are still worth fixing, because a compromised stubdomain is the first step toward bugs like [Advisory 00a][a00a], which crossed from a stubdomain into Xen on unpatched R4.3.

| Status | 18 December 2026 |
|---|---|
| Severity | MEDIUM: stubdomain containment and HVM availability |
| Threat model | Outside the QSB bar: the effects stay inside the qube's own stubdomain |
| Shown by | A full QEMU build, `qtest` runs of the real binary, 43 upstream device suites and sanitizer tests. Not booted as a stubdomain in dom0. |
| Upstream | QEMU not contacted. `xen-usb` reported to the Xen security team, no reply. The Qubes backports not sent. |
| Fix | Patches in this repository |
| Workaround | None |

## <a name="verified-fixes-distinguishing-instantiated-qubes-hvm-devices-from-compiled-in-code"></a>What goes wrong in devices that Qubes HVMs use

### The default network card (`rtl8139`)

Short VLAN loopback frames make `rtl8139` read 4 bytes or more past a heap buffer into the guest's receive buffer. The backports fix `rtl8139` and pad short loopback frames in `qemu_receive_packet()`. They are upstream commits `59fc7b747d`, `f3a10c1c45`, `a01344d9d7` and `b1e73b2ddb` (CVE-2025-12464), and `4ffa12178c`.

### The default disk controller (`piix3-ide`)

`WIN_SPECIFY` with `nsector == 0` killed QEMU with `SIGFPE` in `qtest` `t2`. Backport `6c712a86f6` rejects `nsector == 0` and `nsector > 255`.

### USB in `-full` stubdomains (`nec-usb-xhci` and `host-libusb`)

`qvm-usb` uses `nec-usb-xhci` and `usb-host` through `host-libusb`. Qubes starts the `-full` stubdomain only for qubes with the `audio-model` or `stubdom-qrexec` feature ([review][review]).

The backports engage `mem_reentrancy_guard` across both xHCI timers (`t3`) and across `xhci_attach`, `detach`, `wakeup`, `complete` and `wakeup_endpoint` (`t3b`). They fix two `host-libusb` use-after-frees: after a failed submit and in `bh_nodev` on `qvm-usb detach`. The upstream commits are `f91b0544fe` (CVE-2026-17588), `cfa70f3a82` (CVE-2026-111819), `59cb510910`, `a86338565c`, `322894eed3`, `4daeaa2fe0`, `5257259428`, `12d8ee9d53` and `45684127cd`.

### The R4.3 HVM GUI agent leaks grant pages

Patches `01` and `01c` for `qubes-gui-agent-xen-hvm-stubdom` backport `MSG_WINDOW_DUMP_ACK` (`qubesgui_free_image_data`), so display-mode changes in the guest stop leaking grant-shared framebuffer pages. They also zero the stack padding of `send_wmhints`. Qubes already fixed the surface release on `main` (`e859d11` and `766724f`, November 2026).

### PCI passthrough and stubdomain helpers

Patches `02`, `02b` and `03` fix a short `pread`/`pwrite` that returned `0` in `xen_host_pci_config_read/write`. They fix a 16-bit truncation of `rom->pcioffset` in `xen_pt_graphics.c`, which keeps the `MemoryRegion`-owned `bios` ROM RAM for Intel iGPU passthrough. They also bound the MSI-X BIR, and handle `EAGAIN` and `SIGPIPE` in `vchan-socket-proxy` on `main` and `release4.3`.

## Code that Qubes builds but doesn't use

These fixes harden QEMU 9.0.2 devices that Qubes `libxl` doesn't instantiate. They backport `434b0d52dc` and `811ec415a6` (`net_checksum_calculate`), `aeea0c2804` (CVE-2026-48914, `virtio-blk`) and `8e4649cac9` (`e1000e`), and add bounds checks to the unused `xen-usb` and `xen-block`.

Three diffs for QEMU `master` `7223ad1c9ba3` fix the `xen-usb` port and `SET_ADDRESS` handling, the `hw/i386/xen` subsections and chained entries in `xen/mapcache`. Compiled-object ASan/UBSan runs verified them `8/8` ([Trace 50](../../traces/50-qemu-master-xen-usb-hvm-mapcache-asan-ubsan.txt)).

## <a name="architectural-significance-stage-1-defense-in-depth"></a>Why the stubdomain matters

No guest-to-host exploit chain through the stubdomain was demonstrated. Memory corruption from a guest into its `sys-net-dm` or `sys-usb-dm` stubdomain, in default or in `-full` devices, is still the first stage of a path into Xen or dom0. Examples are the `-full` `nec-usb-xhci` CVE-2026-17588 and CVE-2026-111819 on this page, and the default `std VGA` CVE-2026-17516 and CVE-2026-77913 in [Advisory 46](46-MEDIUM-qemu-902-stubdom-stdvga-cve-ide-uas-xhci-and-scsi-hardening.md).

Inside `sys-net-dm` and `sys-usb-dm`, QEMU runs as `UID 0` in a PV Xen domain with `XSM_DM_PRIV` target privileges. It holds open `/dev/xen/privcmd`, `DM_OP` and `ioreq` handles, which `-sandbox on,spawn=deny` does **not** block in-process, `xen-pciback` PCI-passthrough backends, and QMP and vchan sockets to dom0. A compromised stubdomain can directly reach these bugs in Xen or dom0:

| Bug | Advisory |
|---|---|
| `ioreq` mapping of a freed host page, proven live on unpatched R4.3 ([qubes-issues#11325][i11325]) | [00a][a00a] |
| Missing bounds in `bind_pt_irq` | [37][a37] |
| `xen-pciback` config-space offsets | [39][a39] |
| libxl's QMP client can be made to assert | [31][a31] |

## <a name="am-i-affected-read-only-check-in-dom0"></a>Am I affected?

Run this read-only check in dom0:

```bash
rpm -q xen-hvm-stubdom-linux xen-hvm-stubdom-linux-full
```

Qubes OS 4.3.2 ships QEMU `9.0.2` in `xen-hvm-stubdom-linux-4.3.4`. The USB fixes apply to `-full`.

## Fix and how it was tested

The patches are [`patches/verified/saturation/s2-qemu-stubdom/`](../../patches/verified/saturation/s2-qemu-stubdom/) (`01`–`05`) and the diffs for QEMU `master` in [`patches/verified/qemu-upstream-master/`](../../patches/verified/qemu-upstream-master/README.md) (`01`–`03` on `7223ad1c9ba3`).

The packages and sources tested were `xen-hvm-stubdom-linux-4.3.4-1.fc41` (`qemu-9.0.2` with the R4.3 patches), `qubes-gui-agent-xen-hvm-stubdom` (`397b35c` on R4.3, `9c7c030` on `main`) and `qubes-vmm-xen-stubdom-linux` (`45b6b86`, `release4.3` and `main`).

A full `qemu-system-i386` build with `--enable-werror` finished (`[1551/1551]`, `0` warnings). `qtest` runs of the real binary covered `t1`, `t1-intrs4`, `t2` (`SIGFPE -> 0x41/0x04`), `t3` (CVE-2026-17588 blocked) and `t3b` (CVE-2026-111819 blocked). `43/43` upstream QEMU device `qtest` suites passed (`xhci`, `ide`, `rtl8139`, `intel-hda`, `qos`), and so did the ASan/UBSan unit suites. The patches were *not* booted as a repacked stubdomain initramfs in dom0.

The patches credit upstream QEMU for 20 commits: the 19 named above and `c257745248`. The Qubes-specific fixes cover `qubes-gui-agent-xen-hvm-stubdom` and `qubes-vmm-xen-stubdom-linux`.

## Upstream

| Finding | State on 17 December 2026 |
|---|---|
| QEMU backports | Not sent. QEMU's contribution policy requires human-written mail and a real-name DCO, and the backports carry fixes that upstream QEMU already has. |
| R4.3 backport pull request | Not sent: nothing was shown escaping the qube's own stubdomain, and marmarek asked on [qubes-vmm-xen#230][vmmxen230] that we not send minor pull requests. Qubes `main` (R4.4) moved its stubdomain to QEMU 11.1.3. |
| `xen-usb` | `hw/usb/xen-usb.c` was reported to the Xen security team on 10 December 2026. No reply, and no `xen-usb` commit in QEMU since. |
| GUI grant leak | Not sent: Qubes fixed the surface release on `main` itself. An R4.3 backport needs a live test showing that repeated resolution changes exhaust the stubdomain's grant pages or memory. |
| Stubdomain helpers | Not sent: they run inside the stubdomain and read dom0's trusted QMP socket and `dm-argv`. |
| Bundled issue | [qubes-issues#11326][i11326], which covered the stubdomain bounds fixes, was closed by this audit on 4 December 2026 without a maintainer reaction. |

QEMU's policy is `docs/devel/llm-usage.rst`. The move to QEMU 11.1.3 is commit `33cfacf` in `qubes-vmm-xen-stubdom-linux`, and the `xen-usb` report went to `security@xenproject.org`. The [record of unsent patches of 12 December 2026][nsa] has the full reasons.

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

 Given the isolation of each HVM stubdomain (`<qube>-dm`), a separate check found no path from these bugs to Xen's or dom0's instruction pointer (`PC_CONTROLLED = 0`). The check did not test each bug against Xen or rule out every path. Inside `<qube>-dm`, no tested case gave unassisted control, and with the patches none of the tested cases corrupted a callback there.

<details>
<summary>Results, proof files and how to repeat the check</summary>

 From `<qube>-dm` into Xen or dom0 (Tier 2), control is absent (`PC_CONTROLLED = 0`) because of the PV stubdomain isolation. Inside `<qube>-dm` (Tier 1), the cases are Class A1 (`SIGFPE`/`SIGABRT`/read-only) and Class C (`0` unassisted `PC` control), with `PC_CONTROLLED = 0` across `104/104` runs and ASan `qemu-system-i386 -qtest` after the fixes.

Source and `objdump -d` checks of `qemu-system-i386`, with Full RELRO, PIE, NX and CET verified in [Proof 17a](../../verification/pc-control-proofs/proofs/lane-17-obscure-m1-m3-m4a-m7-userspace-abi.md), confirm these points:

- `piix3-ide` with `nsector=0` faults on `idiv` (`SIGFPE`).
- `bm->dma_cb` is only ever assigned the fixed `.text` symbols `{NULL, &ide_dma_cb, &ide_atapi_cmd_read_dma_cb}`, never guest bytes.
- `ehci` aborts through `g_assert_not_reached()`.
- `rtl8139` only reads (`PC_CONTROLLED = 0`).

The heap and use-after-free cases without help (`std VGA`, `lsi53c895a`, which Linux HVMs unplug at boot, `xhci`, `dirty_bitmap` and `mapcache`) give `PC_CONTROLLED = 0`. They reach a dummy callback only when a unit harness poisons `IRQState` or `QEMUTimer` inside `<qube>-dm` on purpose. After the fixes (`11326a..e`, `s2`, `p3-qemu-902` Round 2, and live `qemu-system-i386 -qtest`), `104/104` C runs and `-qtest` exit `0` with `canary_hits = 0, PC_CONTROLLED = 0`.

The proof is [`lane-06-11326-qemu-s2-p3.md`](../../verification/pc-control-proofs/proofs/lane-06-11326-qemu-s2-p3.md), with its JSON verdict [`lane-06-11326-qemu-s2-p3.json`](../../verification/pc-control-proofs/verdicts/lane-06-11326-qemu-s2-p3.json). The `M1`–`M12` matrix is explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run it from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-06-11326-qemu-s2-p3/tests/run_test.py
```

</details>

## Corrections to this page

Three earlier draft claims were refuted by `qtest` or source review and removed: `nec-usb-xhci` with `numintrs=1`, a use-after-free of `st->bpl` in `intel-hda`, and the reachability of `FD_ISSET(-1)`.

The upstream table was updated on 18 December 2026 from this repository's submission records.

Correction, 18 December 2026: the page listed 13 upstream commits as credited to upstream QEMU, but the patches name 20.

## Review records

<details>
<summary>Hostile review and coverage ledger</summary>

The hostile review is [`02-opus-review-s2-qemu-stubdom.md`][review], and the coverage ledger is [`s2-qemu-stubdom-coverage.md`](../../verification/verified-patches/saturation/coverage-ledgers/s2-qemu-stubdom-coverage.md). The review found that every effect stays inside the attacking HVM's own stubdomain. A `claude-fable-5-2` review was unavailable.

</details>

[a00a]: ../01-in-qubes-threat-model-qsb/00a-HIGH-xen-ioreq-p2m-host-page-uaf.md
[i11325]: https://github.com/QubesOS/qubes-issues/issues/11325
[i11326]: https://github.com/QubesOS/qubes-issues/issues/11326
[vmmxen230]: https://github.com/QubesOS/qubes-vmm-xen/pull/230
[review]: ../../verification/verified-patches/saturation/reviews/02-opus-review-s2-qemu-stubdom.md
[nsa]: ../../docs/not-sent-accounting-2026-12-12.md#3-b-qemu
[a31]: 31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp.md
[a37]: 37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md
[a39]: 39-MEDIUM-linux-618-usbip-host-uaf-pciback-netback-v4l2loopback-and-oot.md

Models used: finding by a model the records don't name, review by Claude Opus 5.5, patches by a model the records don't name, text by Claude Opus 5.5, text review by GPT 6.3 Astra.