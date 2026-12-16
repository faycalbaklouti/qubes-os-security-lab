### Qubes OS release

Qubes OS 4.3.2 (`xen-hvm-stubdom-linux-4.3.4-1.fc41`)

### Brief summary

An HVM qube can't move BAR0 of an assigned PCI device with a single 4-byte write while memory decoding is on. The BAR reads back the new address, but the device keeps answering at the old one until the qube turns memory decoding off and on again.

### Steps to reproduce

1. Use an unused xHCI controller whose BAR0 is a 64 KiB 64-bit memory BAR below 4 GiB, with nothing plugged in. I tested the onboard controller `8086:43ed` at `dom0:00_14.0`, and the commands below are for that device.
2. Create an HVM app qube from `fedora-44-xfce` with 1024 MB of memory and no net qube, called `test-hvm` here.
3. In dom0, run the commands below. The first lets the qube read `/dev/mem`, and the second assigns the controller with the reset option this test used:
   ```
   qvm-prefs test-hvm kernelopts "swiotlb=2048 iomem=relaxed"
   qvm-pci assign --required --option no-strict-reset=true test-hvm dom0:00_14.0
   qvm-start test-hvm
   ```
4. In the qube, as root, unbind the driver of the device and read the low half of BAR0: `setpci -s <dev> BASE_ADDRESS_0.L`. Here `<dev>` is the address of the device inside the qube, `00:06.0` in my run.
5. Leave memory decoding on and move BAR0 to a free address with one 4-byte write that keeps its low flag bits, for example `setpci -s <dev> BASE_ADDRESS_0.L=0xf2030004` for a BAR0 of `0xf2010004`.
6. Read BAR0 back, then read 32 bits at the old and at the new address through `/dev/mem`.
7. Turn memory decoding off and on again by clearing and setting bit 1 of `COMMAND` with two 2-byte writes, then read both addresses again.

The [guest script](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8c6daa1d58d08155333e09d0f3faf356d856a4a0/proofs/t6-live__stubdom-xen-pt-patch0005/t6l-pt-guest.py) runs steps 4 to 7 and requires `8086:43ed`. The script then moves BAR0 back, rebinds the driver and runs `lsusb`.

### Expected behavior

After step 5 the device answers at the new address, and the old address reads `0xffffffff`.

### Actual behavior

After step 5 the device still answers at the old address. The mapping changes only after the toggle of step 7. The script numbers the BAR write 1 and the toggle 2:

```
[1 after 4-byte BAR0 write] config: BAR0=0xf2030004 COMMAND=0x0102 | MMIO read32 old 0xf2010000+0 = 0x01200080 | new 0xf2030000+0 = 0xffffffff
[2 after COMMAND toggle] config: BAR0=0xf2030004 COMMAND=0x0102 | MMIO read32 old 0xf2010000+0 = 0xffffffff | new 0xf2030000+0 = 0x01200080
```

In this test the controller answers `0x01200080` at offset 0, and the unmapped address reads `0xffffffff`.

### Additional information

I think the cause is in patch 0005 of the stubdomain QEMU, "Save back data only for declared registers" ([lines 51 to 76](https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/blob/45b6b8687b080947b2643910c5897ad3d95ddc50/qemu/patches/0005-hw-xen-xen_pt-Save-back-data-only-for-declared-regis.patch#L51-L76) in 4.3.4). Line 51 builds the mask of the emulated bytes:

```c
emul_mask |= ( (1 << (reg->size * 8) ) - 1 ) << ((find_addr & 3) * 8);
```

For a 4-byte register this shifts an `int` by 32 bits, which C leaves undefined. If the compiler emits a 32-bit x86 shift, the CPU masks the shift count to 0. So `1 << 32` would give 1, and the mask would be 0. The save-back loop below it would then skip `pci_default_write_config()` for the BAR, and QEMU wouldn't remap it. The trace fits this: the mapping changes only after the two `COMMAND` writes. For this 2-byte register the shift is a well-defined `1 << 16`. QubesOS/qubes-vmm-xen-stubdom-linux#65 fixed the same kind of shift inside that loop (#8631, #8783, #9003). I found the same line on `main` at 33cfacfd but didn't run that build.

The save-back loop also passes the value that goes to the real device, not the emulated bytes. I think this explains a second difference between the builds. The script dumps the config space after it unbinds the driver. In that dump the cache line size (offset `0x0c`) read `0x00` with the shipped build. With the modified build it read `0x10` ([log of the modified build](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8c6daa1d58d08155333e09d0f3faf356d856a4a0/proofs/t6-live__stubdom-xen-pt-patch0005/pt-pt5.log)).

I rebuilt QEMU with [a change to `hw/xen/xen_pt.c` on top of patch 0005](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8c6daa1d58d08155333e09d0f3faf356d856a4a0/proofs/t6-live__stubdom-xen-pt-patch0005/xen_pt-patch0005-fix.diff). The modified QEMU computes the mask in 64 bits and aligns it with the written bytes. The loop saves the emulated bytes without clearing write-1-to-clear bits. With this build BAR0 moved right after the write, while a rebuild without the change behaved like the shipped build. In all three runs the Linux driver rebound and `lsusb` listed both xHCI root hubs. From reading [the BAR handler](https://github.com/qemu/qemu/blob/v9.0.2/hw/xen/xen_pt_config_init.c#L472-L543) of QEMU 9.0.2, I think fixing only the shift isn't enough, because the loop would then write the host address of a BAR into the emulated config.

I don't see a security impact: the qube only gets a wrong view of a device it already controls. The same mask applies to the other 4-byte emulated registers, such as the other BARs and the ROM BAR. I tested only BAR0. Linux normally turns decoding off before it updates a 64-bit BAR like this one, and hvmloader programs BARs with decoding off. So I wouldn't expect the usual setup of this controller to hit the stale mapping.

I tested on bare metal with VT-d (Xeon E-2386G). The [logs and scripts](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/8c6daa1d58d08155333e09d0f3faf356d856a4a0/proofs/t6-live__stubdom-xen-pt-patch0005) cover the shipped build, the rebuild without the change and the modified build.

<details><summary>Guest trace with the shipped stubdomain</summary>

```
guest device: 0000:00:06.0 | kernel 6.18.66-2.qubes.fc41.x86_64
driver before: /sys/bus/pci/drivers/xhci_hcd
unbound 0000:00:06.0 from xhci_hcd
BAR0 lo=0xf2010004 hi=0x00000000 -> address 0xf2010000, flags 0x4; COMMAND=0x0102 (memory decode on)
free target address for BAR0: 0xf2030000

config space (first 64 bytes) before:
00: 86 80 ed 43 02 01 90 02 11 30 03 0c 00 40 00 00
10: 04 00 01 f2 00 00 00 00 00 00 00 00 00 00 00 00
20: 00 00 00 00 00 00 00 00 00 00 00 00 58 14 00 10
30: 00 00 00 00 70 00 00 00 00 00 00 00 10 01 00 00
[0 baseline] config: BAR0=0xf2010004 COMMAND=0x0102 | MMIO read32 old 0xf2010000+0 = 0x01200080 | new 0xf2030000+0 = 0xffffffff

step 1: one 4-byte write to BAR0, memory decode stays on
  $ setpci -s 0000:00:06.0 BASE_ADDRESS_0.L=0xf2030004
[1 after 4-byte BAR0 write] config: BAR0=0xf2030004 COMMAND=0x0102 | MMIO read32 old 0xf2010000+0 = 0x01200080 | new 0xf2030000+0 = 0xffffffff
config space (first 64 bytes) after step 1:
00: 86 80 ed 43 02 01 90 02 11 30 03 0c 00 40 00 00
10: 04 00 03 f2 00 00 00 00 00 00 00 00 00 00 00 00
20: 00 00 00 00 00 00 00 00 00 00 00 00 58 14 00 10
30: 00 00 00 00 70 00 00 00 00 00 00 00 10 01 00 00

step 2: toggle memory decode off and on (2-byte COMMAND writes)
  $ setpci -s 0000:00:06.0 COMMAND.W=0x100
  $ setpci -s 0000:00:06.0 COMMAND.W=0x102
[2 after COMMAND toggle] config: BAR0=0xf2030004 COMMAND=0x0102 | MMIO read32 old 0xf2010000+0 = 0xffffffff | new 0xf2030000+0 = 0x01200080

step 3: move BAR0 back with one 4-byte write, decode on
  $ setpci -s 0000:00:06.0 BASE_ADDRESS_0.L=0xf2010004
[3 after 4-byte write back] config: BAR0=0xf2010004 COMMAND=0x0102 | MMIO read32 old 0xf2010000+0 = 0xffffffff | new 0xf2030000+0 = 0x01200080
  $ setpci -s 0000:00:06.0 COMMAND.W=0x100
  $ setpci -s 0000:00:06.0 COMMAND.W=0x102
[4 after COMMAND toggle] config: BAR0=0xf2010004 COMMAND=0x0102 | MMIO read32 old 0xf2010000+0 = 0x01200080 | new 0xf2030000+0 = 0xffffffff

rebound 0000:00:06.0 to xhci_hcd
regression: lsusb in guest:
Bus 001 Device 001: ID 1d6b:0002 Linux Foundation 2.0 root hub
Bus 001 Device 002: ID 0627:0001 Adomax Technology Co., Ltd QEMU Tablet
Bus 002 Device 001: ID 1d6b:0002 Linux Foundation 2.0 root hub
Bus 003 Device 001: ID 1d6b:0003 Linux Foundation 3.0 root hub
[   25.679976] usb usb2: Product: xHCI Host Controller
[   25.679985] usb usb2: Manufacturer: Linux 6.18.66-2.qubes.fc41.x86_64 xhci-hcd
[   25.680394] usb usb3: Product: xHCI Host Controller
[   25.680403] usb usb3: Manufacturer: Linux 6.18.66-2.qubes.fc41.x86_64 xhci-hcd
```

</details>

Models used: finding by unknown, verification by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5, title first written by Claude Opus 5.5 (posting step unknown).

Written with AI assistance.
