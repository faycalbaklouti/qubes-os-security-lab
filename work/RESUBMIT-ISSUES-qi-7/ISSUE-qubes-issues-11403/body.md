### Qubes OS release

R4.3.2 (`xen-hvm-stubdom-linux-4.3.4-1.fc41`)

### Brief summary

An HVM qube can't move a BAR of its PCI device with a single 4-byte write while memory decoding is on. The BAR reads back the new address, but the device keeps answering at the old one until the guest writes the command register again. Normal use wasn't affected in my test: the Linux driver binds and works.

### Steps to reproduce

1. Assign a PCI device to an HVM qube with `qvm-pci assign --required` and add `iomem=relaxed` to its kernelopts. I used the onboard xHCI controller with nothing plugged in, and the option `no-strict-reset=true`.
2. In the qube, as root, unbind the driver and note BAR0: `setpci -s <dev> BASE_ADDRESS_0.L`
3. Move BAR0 to a free address with one 4-byte write: `setpci -s <dev> BASE_ADDRESS_0.L=<new address and flags>`
4. Read 32 bits at the old and at the new address through `/dev/mem`.
5. Turn memory decoding off and on again with two writes to `COMMAND.W`, then read both addresses again.

[t6l-pt-guest.py](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8c6daa1d58d08155333e09d0f3faf356d856a4a0/proofs/t6-live__stubdom-xen-pt-patch0005/t6l-pt-guest.py) runs steps 2 to 5.

### Expected behavior

After step 3 the device answers at the new address, and the old address reads `0xffffffff`.

### Actual behavior

After step 3 the device still answers at the old address. It moves only after step 5:

```
[1 after 4-byte BAR0 write] config: BAR0=0xf2030004 COMMAND=0x0102 | MMIO read32 old 0xf2010000+0 = 0x01200080 | new 0xf2030000+0 = 0xffffffff
[2 after COMMAND toggle] config: BAR0=0xf2030004 COMMAND=0x0102 | MMIO read32 old 0xf2010000+0 = 0xffffffff | new 0xf2030000+0 = 0x01200080
```

`0x01200080` is the first register of the controller, and an unmapped address reads `0xffffffff`.

### Additional information

The cause is in the QEMU patch that Qubes adds to save config writes back ([patch 0005, line 51](https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/blob/45b6b8687b080947b2643910c5897ad3d95ddc50/qemu/patches/0005-hw-xen-xen_pt-Save-back-data-only-for-declared-regis.patch#L51) in 4.3.4):

```c
emul_mask |= ( (1 << (reg->size * 8) ) - 1 ) << ((find_addr & 3) * 8);
```

For a 4-byte register this shifts an `int` by 32 bits, which is undefined. The shipped build then skips the save-back for a BAR, as the trace shows. I think the mask comes out as 0 there. QubesOS/qubes-vmm-xen-stubdom-linux#65 fixed the same kind of shift a few lines below (for #9003). `main` has the same line.

The loop also passes the value that goes to the real device instead of the emulated bytes. So after the guest driver ran, the cache line size register read `0x00`, although the guest had written `0x10`.

I tested a change that fixes both: [xen_pt-patch0005-fix.diff](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8c6daa1d58d08155333e09d0f3faf356d856a4a0/proofs/t6-live__stubdom-xen-pt-patch0005/xen_pt-patch0005-fix.diff). With it the device moved right after step 3, and the driver and `lsusb` worked as before. Fixing only the shift probably isn't enough, because the loop would then write the host address of a BAR into the emulated config.

I don't see a security impact: the qube only gets a wrong view of a device it already controls. A guest probably hits this only if it moves a BAR without turning decoding off first.

I tested on bare metal (Xeon E-2386G with VT-d, xHCI `8086:43ed`, HVM qube on `fedora-44-xfce`). [Logs and scripts](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/8c6daa1d58d08155333e09d0f3faf356d856a4a0/proofs/t6-live__stubdom-xen-pt-patch0005)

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

Models used: finding by unknown, verification by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by Claude Fable 5.2.

Written with AI assistance.
