# Lead: qubes-vmm-xen-stubdom-linux bundles vulnerable libusb-1.0.23 (CVE-2026-23679, CVE-2026-47104) and busybox-1.38.0 with volumeid/tar/cpio/awk enabled

- **Plausible severity:** Medium (actively shipped in Qubes OS 4.3 and R4.4 HVM stubdomains; parses untrusted USB descriptors from attached USB devices)
- **Detected by:** Vendored archive checksum inventory + OSV vulnerability lookup
- **Known-finding check:** 0 matches in `/srv/qubes-lab/tracker/advisories/` (`EXP-U31` audited stubdom Linux kernel 6.6.44 commits, not bundled `libusb` or `busybox` CVEs).

## Code reference

- Repository: `QubesOS/qubes-vmm-xen-stubdom-linux` (`main` `33cfacfd50a1`, shipped in `qubes-os-r4.3.yml` and `qubes-os-main.yml`)
- Vendored archives & build wiring:
  - `checksums/libusb-1.0.23.tar.bz2.sha512`
  - `Makefile.stubdom:23-30` (`full` stubdom links `libusb-1.0.23` into `qemu-system-i386` with `--enable-libusb`)
  - `checksums/busybox-1.38.0.tar.bz2.sha512`
  - `busybox/busybox.config` (`CONFIG_VOLUMEID=y`, `CONFIG_TAR=y`, `CONFIG_CPIO=y`, `CONFIG_AWK=y`, `CONFIG_UDHCPD=y`, `CONFIG_MOUNT=y`)

## Data path from the other qube or untrusted device

1. **libusb-1.0.23 in QEMU HVM stubdomain (`full` build):** When a USB device is attached to an HVM qube via `qvm-usb` (`sys-usb` -> USB/IP -> stubdomain `vhci` -> `mdev`/`qusb.sh` -> QEMU `usb-host` using `libusb`), `libusb-1.0.23` parses the device's USB configuration and Interface Association Descriptors (IADs) inside the stubdomain QEMU process.
   - `CVE-2026-23679` (`libusb < 1.0.30`): NULL pointer dereference in `parse_interface()` on a malformed USB configuration descriptor where `bNumEndpoints > 0` is followed by a class-specific descriptor whose `bLength` exceeds the remaining buffer.
   - `CVE-2026-47104` (`libusb < 1.0.30`): 1-byte out-of-bounds read in `parse_iad_array()` in `descriptor.c` on a malformed IAD descriptor where `bLength == size - 1` (OSV notes virtualized environments with USB passthrough).
2. **busybox-1.38.0 in stubdomain rootfs:** `busybox/busybox.config` compiles `CONFIG_VOLUMEID=y` (`CVE-2026-124742`, `CVE-2026-124743` filesystem metadata parsing), `CONFIG_TAR=y` (`CVE-2026-108119`), `CONFIG_CPIO=y` (`CVE-2026-124744`), and `CONFIG_AWK=y` (`CVE-2022-30065`, `CVE-2023-42366`) into the stubdomain's `/bin/busybox`. The verifier lane should check whether `mount /dev/xvdd /tmp/boot -o ro` (`rootfs/init:112`) invokes BusyBox `volume_id` probing on guest/storage media and whether unnecessary applets (`tar`, `cpio`, `awk`) can be disabled in `busybox.config`.

## Threat-model placement

- **Attacker & controlled input:** Malicious physical USB device (or compromised `sys-usb` forwarding crafted USB descriptors over USB/IP) attached to an HVM qube.
- **Boundary crossed:** Untrusted USB device / `sys-usb` -> HVM device-model stubdomain QEMU process. (The stubdomain isolates the HVM from `dom0`, so impact is crashing or reading OOB memory in that HVM's QEMU device model rather than `dom0` takeover.)
- **Precondition:** HVM qube using the `full` Linux stubdomain with USB passthrough enabled.

## Minimal defensive reproduction idea

1. Verify the shipped `qubes-vmm-xen-stubdom-linux` package on Qubes 4.3.2 links `libusb 1.0.23` and check whether any patches for `CVE-2026-23679` / `CVE-2026-47104` exist in `qubes-vmm-xen-stubdom-linux` (none present under `libusb/`).
2. Run a standalone unit test against `libusb-1.0.23`'s `descriptor.c` (`parse_interface` / `parse_iad_array`) built with ASan/UBSan using a minimal malformed USB descriptor buffer to confirm the NULL dereference and 1-byte OOB read, and confirm `libusb >= 1.0.30` fixes both.
3. Audit `busybox/busybox.config` to verify whether `volume_id` is invoked by `rootfs/init` on untrusted block devices and whether `CONFIG_TAR`, `CONFIG_CPIO`, `CONFIG_AWK`, and `CONFIG_VOLUMEID` are needed in the stubdomain at all.
