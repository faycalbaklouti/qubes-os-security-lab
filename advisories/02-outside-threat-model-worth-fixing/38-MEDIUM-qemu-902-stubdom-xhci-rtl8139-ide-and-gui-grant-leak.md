# QEMU `9.0.2` stubdomain upstream backports (`xhci`, `rtl8139`, `piix3-ide`, `libusb`) and Qubes R4.3 HVM GUI grant-page leak fixes (non-QSB)

> **Non-QSB scope & provenance summary:** In Qubes OS 4.3, every HVM qube runs QEMU inside its own isolated, unprivileged Linux stubdomain (`-sandbox on`), so device-model crashes or memory corruption stay inside that guest's own stubdomain unless chained with a separate hypervisor bug (`02-opus-review-s2`). Upstream QEMU post-`9.0.2` fixes backported here are **explicitly credited to upstream QEMU** (`f91b0544fe`, `cfa70f3a82`, `59fc7b747d`, `f3a10c1c45`, `a01344d9d7`, `b1e73b2ddb`, `6c712a86f6`, `59cb510910`, `a86338565c`, `434b0d52dc`, `4ffa12178c`, `c257745248`, `aeea0c2804`), alongside Qubes-specific fixes for `qubes-gui-agent-xen-hvm-stubdom` and `qubes-vmm-xen-stubdom-linux`. Three earlier draft sub-claims (`nec-usb-xhci` `numintrs=1`, `intel-hda` `st->bpl` UAF, and `FD_ISSET(-1)` reachability) were **refuted** by `qtest` / source review and removed.

In plain English: Qubes OS 4.3.2's HVM stubdomain ships QEMU `9.0.2` (`xen-hvm-stubdom-linux-4.3.4`), which lacks several upstream QEMU `9.1`–`11.1` security/stability fixes for devices actually attached to Qubes HVMs (`rtl8139` network loopback OOB read, `piix3-ide` `nsector=0` divide-by-zero crash, and `-full` stubdomain `nec-usb-xhci` / `usb-host` timer and MSI-X reentrancy bugs) and omits display-surface grant cleanup in Qubes R4.3's HVM GUI agent across guest resolution changes.

| | |
|---|---|
| **Classification** | **Outside QSB bar (`02-outside-threat-model-worth-fixing`, MEDIUM stubdomain containment & HVM availability)** |
| **Packages / sources tested** | `xen-hvm-stubdom-linux-4.3.4-1.fc41` (`qemu-9.0.2` + R4.3 patches), `qubes-gui-agent-xen-hvm-stubdom` (`397b35c` R4.3 / `9c7c030` `main`), `qubes-vmm-xen-stubdom-linux` (`45b6b86` `release4.3` / `main`) |
| **Verification** | Full `qemu-system-i386` `--enable-werror` build (`[1551/1551]`, `0` warnings), real-binary `qtest` execution (`t1`, `t1-intrs4`, `t2` `SIGFPE -> 0x41/0x04`, `t3` `CVE-2026-17588` blocked, `t3b` `CVE-2026-111819` blocked), `43/43` upstream QEMU device `qtest` suites (`xhci`, `ide`, `rtl8139`, `intel-hda`, `qos`), and ASan/UBSan unit suites. *Not booted as a repacked stubdomain initramfs in `dom0`.* |
| **Hostile review & coverage** | [`02-opus-review-s2-qemu-stubdom.md`](../../verification/verified-patches/saturation/reviews/02-opus-review-s2-qemu-stubdom.md), [`s2-qemu-stubdom-coverage.md`](../../verification/verified-patches/saturation/coverage-ledgers/s2-qemu-stubdom-coverage.md) (`claude-fable-5-2` review unavailable) |
| **Verified patches** | [`patches/verified/saturation/s2-qemu-stubdom/`](../../patches/verified/saturation/s2-qemu-stubdom/) (`01`, `01b`, `01c`, `02`, `02b`, `03`, `04`, `05`) |

## Verified fixes (distinguishing instantiated Qubes HVM devices from compiled-in code)

1. **Devices instantiated in Qubes 4.3 HVMs:**
   - **Default HVM NIC (`rtl8139`) & net-core loopback (upstream backports `59fc7b747d`, `f3a10c1c45`, `a01344d9d7` + `b1e73b2ddb` / `CVE-2025-12464`, `4ffa12178c`):** Fixes >=4-byte heap OOB read into guest RX buffer on short VLAN loopback frames in `rtl8139` and pads short loopback frames in `qemu_receive_packet()`.
   - **Default HVM IDE (`piix3-ide`, upstream backport `6c712a86f6`):** Rejects `WIN_SPECIFY` `nsector == 0` (which killed QEMU with `SIGFPE` in `qtest` `t2`) and `nsector > 255`.
   - **`-full` Stubdomain USB (`nec-usb-xhci` & `host-libusb` for `qvm-usb`, upstream backports `f91b0544fe` / `CVE-2026-17588`, `cfa70f3a82` / `CVE-2026-111819`, `59cb510910`, `a86338565c`, `322894eed3`, `4daeaa2fe0`, `5257259428`, `12d8ee9d53`, `45684127cd`):** Engages `mem_reentrancy_guard` across both xHCI timers (`t3`) and `xhci_attach`/`detach`/`wakeup`/`complete`/`wakeup_endpoint` (`t3b`), and fixes `host-libusb` submit-failure and `qvm-usb detach` `bh_nodev` UAFs.
   - **R4.3 HVM GUI agent (`qubes-gui-agent-xen-hvm-stubdom` `01` + `01c`):** Backports `MSG_WINDOW_DUMP_ACK` (`qubesgui_free_image_data`) so guest display-mode changes stop leaking grant-shared framebuffer pages, and zeroes `send_wmhints` stack padding.
   - **PCI passthrough & stubdomain helpers (`02`, `02b`, `03`):** Fixes short `pread`/`pwrite` `0` return in `xen_host_pci_config_read/write`, 16-bit `rom->pcioffset` truncation in `xen_pt_graphics.c` (preserving `MemoryRegion`-owned `bios` ROM RAM for Intel iGPU passthrough), MSI-X BIR bounds, and `vchan-socket-proxy` `EAGAIN`/`SIGPIPE` handling on `main` & `release4.3`.
2. **Compiled-in-only QEMU `9.0.2` hardening (not instantiated by Qubes `libxl`):** Backports `434b0d52dc` + `811ec415a6` (`net_checksum_calculate`), `aeea0c2804` (`CVE-2026-48914` `virtio-blk`), `8e4649cac9` (`e1000e`), and bounds checks in unused `xen-usb`/`xen-block`.

## Am I affected? (Read-only check in `dom0`)

```bash
rpm -q xen-hvm-stubdom-linux xen-hvm-stubdom-linux-full
```
