# QEMU `9.0.2` stubdomain upstream backports (`xhci`, `rtl8139`, `piix3-ide`, `libusb`) and Qubes R4.3 HVM GUI grant-page leak fixes (non-QSB)

> **Upstream (checked 12 December 2026):** `security@xenproject.org` (private report on `hw/usb/xen-usb.c`, 10 Dec 2026); QEMU itself was not contacted because of its LLM contribution policy.

> **Non-QSB scope & provenance summary:** In Qubes OS 4.3, every HVM qube runs QEMU inside its own isolated, unprivileged Linux stubdomain (`-sandbox on`), so device-model crashes or memory corruption stay inside that guest's own stubdomain unless chained with a separate hypervisor bug (`02-opus-review-s2`). Upstream QEMU post-`9.0.2` fixes backported here are **explicitly credited to upstream QEMU** (`f91b0544fe`, `cfa70f3a82`, `59fc7b747d`, `f3a10c1c45`, `a01344d9d7`, `b1e73b2ddb`, `6c712a86f6`, `59cb510910`, `a86338565c`, `434b0d52dc`, `4ffa12178c`, `c257745248`, `aeea0c2804`), alongside Qubes-specific fixes for `qubes-gui-agent-xen-hvm-stubdom` and `qubes-vmm-xen-stubdom-linux`. Three earlier draft sub-claims (`nec-usb-xhci` `numintrs=1`, `intel-hda` `st->bpl` UAF, and `FD_ISSET(-1)` reachability) were **refuted** by `qtest` / source review and removed.

In plain English: Qubes OS 4.3.2's HVM stubdomain ships QEMU `9.0.2` (`xen-hvm-stubdom-linux-4.3.4`), which lacks several upstream QEMU `9.1`–`11.1` security/stability fixes for devices actually attached to Qubes HVMs (`rtl8139` network loopback OOB read, `piix3-ide` `nsector=0` divide-by-zero crash, and `-full` stubdomain `nec-usb-xhci` / `usb-host` timer and MSI-X reentrancy bugs) and omits display-surface grant cleanup in Qubes R4.3's HVM GUI agent across guest resolution changes.

| | |
|---|---|
| **Classification** | **Outside QSB bar (`02-outside-threat-model-worth-fixing`, MEDIUM stubdomain containment & HVM availability)** |
| **Packages / sources tested** | `xen-hvm-stubdom-linux-4.3.4-1.fc41` (`qemu-9.0.2` + R4.3 patches), `qubes-gui-agent-xen-hvm-stubdom` (`397b35c` R4.3 / `9c7c030` `main`), `qubes-vmm-xen-stubdom-linux` (`45b6b86` `release4.3` / `main`) |
| **Verification** | Full `qemu-system-i386` `--enable-werror` build (`[1551/1551]`, `0` warnings), real-binary `qtest` execution (`t1`, `t1-intrs4`, `t2` `SIGFPE -> 0x41/0x04`, `t3` `CVE-2026-17588` blocked, `t3b` `CVE-2026-111819` blocked), `43/43` upstream QEMU device `qtest` suites (`xhci`, `ide`, `rtl8139`, `intel-hda`, `qos`), and ASan/UBSan unit suites. *Not booted as a repacked stubdomain initramfs in `dom0`.* |
| **Hostile review & coverage** | [`02-opus-review-s2-qemu-stubdom.md`](../../verification/verified-patches/saturation/reviews/02-opus-review-s2-qemu-stubdom.md), [`s2-qemu-stubdom-coverage.md`](../../verification/verified-patches/saturation/coverage-ledgers/s2-qemu-stubdom-coverage.md) (`claude-fable-5-2` review unavailable) |
| **Verified patches & upstream `master` diffs** | [`patches/verified/saturation/s2-qemu-stubdom/`](../../patches/verified/saturation/s2-qemu-stubdom/) (`01`–`05`) + [`patches/verified/qemu-upstream-master/`](../../patches/verified/qemu-upstream-master/README.md) (`01`–`03` on QEMU `master` `7223ad1c9ba3`, compiled-object ASan/UBSan `8/8` verified in [Trace 50](../../traces/50-qemu-master-xen-usb-hvm-mapcache-asan-ubsan.txt); `hw/usb/xen-usb.c` reported to `security@xenproject.org` on 10 Dec 2026) |

## Verified fixes (distinguishing instantiated Qubes HVM devices from compiled-in code)

1. **Devices instantiated in Qubes 4.3 HVMs:**
   - **Default HVM NIC (`rtl8139`) & net-core loopback (upstream backports `59fc7b747d`, `f3a10c1c45`, `a01344d9d7` + `b1e73b2ddb` / `CVE-2025-12464`, `4ffa12178c`):** Fixes >=4-byte heap OOB read into guest RX buffer on short VLAN loopback frames in `rtl8139` and pads short loopback frames in `qemu_receive_packet()`.
   - **Default HVM IDE (`piix3-ide`, upstream backport `6c712a86f6`):** Rejects `WIN_SPECIFY` `nsector == 0` (which killed QEMU with `SIGFPE` in `qtest` `t2`) and `nsector > 255`.
   - **`-full` Stubdomain USB (`nec-usb-xhci` & `host-libusb` for `qvm-usb`, upstream backports `f91b0544fe` / `CVE-2026-17588`, `cfa70f3a82` / `CVE-2026-111819`, `59cb510910`, `a86338565c`, `322894eed3`, `4daeaa2fe0`, `5257259428`, `12d8ee9d53`, `45684127cd`):** Engages `mem_reentrancy_guard` across both xHCI timers (`t3`) and `xhci_attach`/`detach`/`wakeup`/`complete`/`wakeup_endpoint` (`t3b`), and fixes `host-libusb` submit-failure and `qvm-usb detach` `bh_nodev` UAFs.
   - **R4.3 HVM GUI agent (`qubes-gui-agent-xen-hvm-stubdom` `01` + `01c`):** Backports `MSG_WINDOW_DUMP_ACK` (`qubesgui_free_image_data`) so guest display-mode changes stop leaking grant-shared framebuffer pages, and zeroes `send_wmhints` stack padding.
   - **PCI passthrough & stubdomain helpers (`02`, `02b`, `03`):** Fixes short `pread`/`pwrite` `0` return in `xen_host_pci_config_read/write`, 16-bit `rom->pcioffset` truncation in `xen_pt_graphics.c` (preserving `MemoryRegion`-owned `bios` ROM RAM for Intel iGPU passthrough), MSI-X BIR bounds, and `vchan-socket-proxy` `EAGAIN`/`SIGPIPE` handling on `main` & `release4.3`.
2. **Compiled-in-only QEMU `9.0.2` hardening (not instantiated by Qubes `libxl`):** Backports `434b0d52dc` + `811ec415a6` (`net_checksum_calculate`), `aeea0c2804` (`CVE-2026-48914` `virtio-blk`), `8e4649cac9` (`e1000e`), and bounds checks in unused `xen-usb`/`xen-block`.

## Architectural significance (Stage-1 defense-in-depth)

No end-to-end guest -> stubdomain -> host exploit chain was demonstrated here, so these fixes remain outside the QSB bar. However, guest-to-stubdomain memory corruption in default or `-full` `sys-net-dm` / `sys-usb-dm` devices (such as `-full` `nec-usb-xhci` `CVE-2026-17588`/`CVE-2026-111819` here, or default-active `std VGA` `CVE-2026-17516`/`CVE-2026-77913` in [Advisory 46](46-MEDIUM-qemu-902-stubdom-stdvga-cve-ide-uas-xhci-and-scsi-hardening.md)) is **Stage 1 of the HVM -> stubdomain -> Xen/dom0 boundary**: inside `sys-net-dm` and `sys-usb-dm`, QEMU runs as `UID 0` in a PV Xen domain with `XSM_DM_PRIV` target privileges, open `/dev/xen/privcmd` / `DM_OP` / `ioreq` handles (which `-sandbox on,spawn=deny` does **not** block in-process), `xen-pciback` PCI-passthrough backends, and QMP/vchan sockets to `dom0` — directly exposing stubdomain-to-Xen/dom0 bugs such as live-proven [`#11325` (`00a`)](../01-in-qubes-threat-model-qsb/00a-CRITICAL-xen-ioreq-p2m-host-page-uaf.md) on unpatched R4.3, `S1B-01` ([Advisory 37](37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md)), `S3-02` ([Advisory 39](39-MEDIUM-linux-618-usbip-host-uaf-pciback-netback-v4l2loopback-and-oot.md)), and `M4-02`/`LIBXL-QMP-01` ([Advisory 31](31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp.md)).

## Am I affected? (Read-only check in `dom0`)

```bash
rpm -q xen-hvm-stubdom-linux xen-hvm-stubdom-linux-full
```

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Tier-2 `<qube>-dm` → Xen/`dom0`: **Absent (`PC_CONTROLLED = 0`)** by PV stubdomain isolation; Tier-1 inside `<qube>-dm`: Class A1 (`SIGFPE`/`SIGABRT`/read-only) & Class C (`0` unassisted `PC` control; `PC_CONTROLLED = 0` across `104/104` runs & ASan `qemu-system-i386 -qtest` post-fix)
- **What the proof shows:** In plain English: every HVM qube's QEMU runs inside its own unprivileged stubdomain (`<qube>-dm`), so none of these QEMU device bugs can control Xen's or `dom0`'s instruction pointer, and with the verified patches applied they cannot corrupt callbacks inside `<qube>-dm` either. Source and `objdump -d` verification of `qemu-system-i386` (with Full RELRO + PIE + NX + CET verified in [Proof 17a](../../verification/pc-control-proofs/proofs/lane-17-obscure-m1-m3-m4a-m7-userspace-abi.md)) confirm `piix3-ide` `nsector=0` faults on `idiv` (`SIGFPE`), `bm->dma_cb` is only ever assigned fixed `.text` symbols `{NULL, &ide_dma_cb, &ide_atapi_cmd_read_dma_cb}` (never guest bytes), `ehci` aborts via `g_assert_not_reached()`, and `rtl8139` is read-only (`PC_CONTROLLED = 0`). Unassisted heap/UAF cases (`std VGA`, `lsi53c895a` [unplugged at boot by Linux HVMs], `xhci`, `dirty_bitmap`, `mapcache`) yield `PC_CONTROLLED = 0` (reaching a dummy callback only when a unit harness artificially poisons `IRQState`/`QEMUTimer` inside `<qube>-dm`). Post-fix (`11326a..e`, `s2`, `p3-qemu-902` Round 2 + live `qemu-system-i386 -qtest`), `104/104` C runs and `-qtest` exit `0` with `canary_hits = 0, PC_CONTROLLED = 0`.
- **Proof artifacts & recorded trace:** [`lane-06-11326-qemu-s2-p3.md`](../../verification/pc-control-proofs/proofs/lane-06-11326-qemu-s2-p3.md) (JSON verdict: [`lane-06-11326-qemu-s2-p3.json`](../../verification/pc-control-proofs/verdicts/lane-06-11326-qemu-s2-p3.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-06-11326-qemu-s2-p3/tests/run_test.py
  ```

