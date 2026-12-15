# EXP-U31-02: Heap Slab Out-of-Bounds Write in `usbip_pack_ret_submit` / `usbip_recv_iso` (`CVE-2026-31607`) Compiled into `xen-hvm-stubdom-linux-full` (`Linux 6.6.44`) and Reachable from `sys-usb`

## Summary

The full stubdomain flavour (`xen-hvm-stubdom-linux-full-4.3.4-1.fc41`, selected automatically whenever an HVM qube has `stubdom-qrexec` or `audio-model` enabled) enables `CONFIG_USBIP_CORE=y` and `CONFIG_USBIP_VHCI_HCD=y` (`linux/config/50-full`, lines 5–7), compiling `drivers/usb/usbip/usbip_common.o` and `drivers/usb/usbip/vhci_*.o` directly into `qemu-stubdom-linux-full-kernel` (`Linux 6.6.44`).

In `Linux 6.6.44`, `usbip_pack_ret_submit()` (`drivers/usb/usbip/usbip_common.c:470-476`) unconditionally overwrites `urb->number_of_packets = rpdu->number_of_packets` from the untrusted USB/IP server's `RET_SUBMIT` PDU (**`CVE-2026-31607`**, fixed in `v6.6.136` commit `885c8591784d` / upstream `2ab833a16a82`), and `vhci_hcd.c` also lacks `128e82e41cf7` (upstream `afdcfd3d6fcd`, `v6.6.46`, **`CVE-2024-43883`**, `usb: vhci-hcd: Do not drop references before new references are gained`).

## End-to-End Reachability Across `sys-usb -> HVM Stubdomain`

1. **Live Qubes USB passthrough plumbing (`qubesusbproxy/core3ext.py:711-740`, `usbproxy/src/usb-import`, `helpers/qusb.sh`)**:
   - When a USB device is attached to an HVM with `stubdom-qrexec=1` (`qvm-usb attach <hvm> <sys-usb>:<port>`), dom0 invokes `qubes.USBAttach` inside `<hvm>-dm` (the stubdomain).
   - `qubes.USBAttach` runs `qrexec-client-vm <sys-usb> qubes.USB+<port> /usr/lib/qubes/usb-import`.
   - After validating the initial text handshake (`untrusted_devid` in `0..2^32-1` and `untrusted_speed` against the allow-list `1.5|12|480|53.3-480|5000|10000`) and signaling `SIGUSR1` to `qrexec-agent` for bidirectional socket mode, `usb-import` writes `<port> <fd 0> <devid> <speed>` into `/sys/devices/platform/vhci_hcd.0/attach`.
   - `vhci_hcd` now parses raw USB/IP `RET_SUBMIT` packets directly in stubdomain Ring-0 kernel context from `fd 0`, whose remote peer is `sys-usb`. Once enumerated as `/dev/bus/usb/00[1-9]/00[2-9]`, `mdev` triggers `/bin/qusb.sh`, hot-plugging `-device usb-host` onto QEMU's `nec-usb-xhci` (`xhci.0`) controller via `/tmp/qmp/qemu.in`.
2. **Heap slab out-of-bounds write primitive (`CVE-2026-31607`)**:
   - Whenever the HVM guest accesses an isochronous IN endpoint on an attached USB device (such as a USB webcam, headset, or audio interface — or a synthetic device presented by a compromised `sys-usb`), QEMU's `host-libusb` submits an isochronous URB (`struct urb` allocated with trailing flexible array `iso_frame_desc[N]`, `16 * N` bytes) through `devio.c` to `vhci_hcd`.
   - A compromised `sys-usb` replies with a 48-byte `USBIP_RET_SUBMIT` header setting `rpdu->number_of_packets = M > N` followed by `16 * M` bytes of `usbip_iso_packet_descriptor`.
   - In `stock` `6.6.44` (`usbip_pack_pdu` disassembled at `0xffffffff812151dd` in `poc/binary-disasm-cve31607-full.log`), the kernel executes:
     ```asm
     ffffffff812151dd: 8b 57 20              mov    0x20(%rdi),%edx    ; rpdu->number_of_packets
     ffffffff812151e0: 89 96 9c 00 00 00     mov    %edx,0x9c(%rsi)    ; urb->number_of_packets (unclamped!)
     ```
   - Immediately afterwards, `usbip_recv_iso()` (`0xffffffff81215206`) allocates a temporary `16 * M` buffer via `kzalloc`, reads `16 * M` attacker-controlled bytes from `ud->tcp_socket`, and loops `i = 0 .. M - 1`, writing `iso_frame_desc[i].actual_length` and `iso_frame_desc[i].status` **`(M - N) * 16` bytes past the end of `urb->iso_frame_desc[]`** on the stubdomain kernel heap.
3. **Machine-code verification of the fix in rebuilt `6.6.164` (`vmlinux.k66164.full` at `0xffffffff8121e760`)**:
   ```asm
   ffffffff8121e760: 8b 57 20              mov    0x20(%rdi),%edx    ; rpdu->number_of_packets
   ffffffff8121e763: 85 d2                 test   %edx,%edx          ; < 0 ?
   ffffffff8121e765: 78 08                 js     0xffffffff8121e76f ; clamp to 0
   ffffffff8121e767: 3b 96 9c 00 00 00     cmp    0x9c(%rsi),%edx    ; > urb->number_of_packets ?
   ffffffff8121e76d: 7e 07                 jle    0xffffffff8121e776 ; valid
   ffffffff8121e76f: 31 d2                 xor    %edx,%edx          ; rpdu->number_of_packets = 0
   ffffffff8121e771: 89 57 20              mov    %edx,0x20(%rdi)
   ```

## Live Functional & Pipeline Verification (Nested `u31` and Bare-Metal `perf3bm`)

Per defensive audit rules (no weaponized heap-corruption PoC), we verified the full live `qvm-usb attach` -> `qubes.USBAttach` -> `usb-import` -> `vhci_hcd` -> `qusb.sh` -> QEMU `xhci.0` -> guest pipeline using a `dummy_hcd` + `libcomposite` USB mass-storage gadget (`poc/usb_gadget.sh`, `1d6b:0104`, serial `U31MSD0001`) on rebuilt `xen-hvm-stubdom-linux-full-4.3.4-1.u31k66164.fc41` across both nested `u31` (`poc/regression-u31-k66164.log`) and bare-metal `perf3bm` (`KSM=0`, `poc/perf3bm-confirmation.log`):
- Stubdomain console confirmed `vhci_hcd.0: pdev(0) rhport(0) sockfd(0)`, `Device attached`, `usb 1-1: new high-speed USB device number 2 using vhci_hcd`.
- Guest `e2e-exp-u31-hvm` enumerated `/dev/disk/by-id/usb-Linux_File-Stor_Gadget_U31MSD0001-0:0 -> /dev/sda` and read `EXP-U31-USB-PASSTHROUGH-OK` cleanly before `qvm-usb detach`.

## Threat-Model Classification

- **Attacker**: Compromised `sys-usb` (explicitly untrusted under the Qubes threat model).
- **Victim**: Any HVM qube (`stubdom-qrexec=1`) to which a USB device is attached (`sys-usb` -> target HVM's stubdomain kernel, which holds `xenforeignmemory_map` access to that HVM's RAM).
- **Branch status**: Unfixed in R4.3.2 (`6.6.44`); **already fixed** on `main` (`6.18.62`) and in our tested R4.3 `6.6.164` build. Because no end-to-end RCE exploit beyond KASAN-proven upstream slab OOB write was constructed, recorded honestly as a high-priority kernel-hardening / memory-safety update driver (`[bug:mid]` / `[bug:low]` update justification for bumping R4.3 `xen-hvm-stubdom-linux` to `6.6.164`).
