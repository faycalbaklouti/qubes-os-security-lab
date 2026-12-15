### Qubes OS release

Qubes OS 4.3.2 on bare metal with VT-d (`xen-hvm-stubdom-linux-4.3.4-1.fc41`, `xen-4.19.6-7.fc41`). `main` of qubes-vmm-xen-stubdom-linux (`33cfacf`) still has the same line in patch 0005; I didn't test `main`.

### Brief summary

In an HVM qube with a PCI device assigned, the stubdomain QEMU drops part of the guest's config space writes. A 4-byte write to an emulated config register never reaches `pci_default_write_config()`. If the guest moves a BAR while memory decode is on, the BAR reads back the new address but the device keeps answering at the old one until the guest writes `COMMAND` again.

The cause is in Qubes' `qemu/patches/0005-hw-xen-xen_pt-Save-back-data-only-for-declared-regis.patch`:

```c
emul_mask |= ( (1 << (reg->size * 8) ) - 1 ) << ((find_addr & 3) * 8);
```

For a 4-byte register this is `1 << 32` on an `int`, which is undefined and gives 0 on x86, so the save-back loop skips every 4-byte register (BARs, ROM BAR). QubesOS/qubes-vmm-xen-stubdom-linux#65 fixed the `1 << (emul_len * 8)` shift a few lines below (for #9003); this one was left.

The same loop also passes `val` (the value written to the real device, already merged with host bits) instead of the emulated bytes. So 1-2 byte emulated registers read back the host-merged value: cache line size reads 0x00 after the guest wrote 0x10, and `COMMAND` shows the host's SERR# bit.

### Steps to reproduce

1. Assign a PCI device to an HVM qube (`qvm-pci assign --required`) and add `iomem=relaxed` to its kernelopts. I used the onboard xHCI with nothing plugged in.
2. In the qube, as root: unbind the driver, then note BAR0 with `setpci -s <dev> BASE_ADDRESS_0.L`.
3. Move BAR0 to a free address with one 4-byte write, leaving memory decode on: `setpci -s <dev> BASE_ADDRESS_0.L=<new|flags>`.
4. Read 32 bits at the old and the new address through `/dev/mem`.
5. Toggle decode (`setpci -s <dev> COMMAND.W=<cmd & ~2>`, then back) and read both again.

The script I used is in the proof folder linked below (`t6l-pt-guest.py`).

### Expected behavior

After step 3 the device answers at the new address and the old one reads `0xffffffff`, as with real hardware. Config registers read back what the guest wrote.

### Actual behavior

Bare-metal Qubes OS 4.3.2 (Xeon E-2386G, VT-d), onboard xHCI `8086:43ed` assigned to an HVM qube based on `fedora-44-xfce`. BAR0 is moved from `0xf2010000` to `0xf2030000`. Offset 0 of the BAR holds `CAPLENGTH/HCIVERSION` = `0x01200080`; an unmapped address reads `0xffffffff`.

Stock stubdomain, right after the 4-byte BAR0 write, then after toggling decode:

```
[1 after 4-byte BAR0 write] config: BAR0=0xf2030004 COMMAND=0x0102 | MMIO read32 old 0xf2010000+0 = 0x01200080 | new 0xf2030000+0 = 0xffffffff
[2 after COMMAND toggle] config: BAR0=0xf2030004 COMMAND=0x0102 | MMIO read32 old 0xf2010000+0 = 0xffffffff | new 0xf2030000+0 = 0x01200080
```

Same QEMU with the fix below, right after the 4-byte BAR0 write:

```
[1 after 4-byte BAR0 write] config: BAR0=0xf2030004 COMMAND=0x0002 | MMIO read32 old 0xf2010000+0 = 0xffffffff | new 0xf2030000+0 = 0x01200080
```

| Register after the guest driver ran | Stock | Fixed |
|---|---|---|
| `COMMAND` | `0x0102` | `0x0002` |
| cache line size | `0x00` | `0x10` |
| interrupt line | `0x10` | `0x0b` |

Normal use works in both: the driver rebinds and `lsusb` lists the root hubs. Linux disables decode around 64-bit BAR updates and hvmloader programs BARs with decode off, so ordinary guests don't hit the stale mapping. That's why I'd call it minor.

### Additional information

A possible fix for the save-back hunk, tested in the "fixed" column above (stubdomain rootfs with only `bin/qemu` rebuilt):

```diff
-            emul_mask |= ( (1 << (reg->size * 8) ) - 1 ) << ((find_addr & 3) * 8);
+            emul_mask |= (uint32_t)(((1ULL << (reg->size * 8)) - 1ULL) << ((find_addr & 3) * 8));
...
-    write_val = val;
+    emul_mask >>= (addr & 3) << 3;
     for (index = 0; index < len; index += emul_len) {
         emul_len = 0;
-        while (emul_mask & 0xff) {
+        while (index + emul_len < len && (emul_mask & 0xff)) {
             emul_len++;
             emul_mask >>= 8;
         }
         if (emul_len) {
-            uint32_t mask = ((1L << (emul_len * 8)) - 1);
-            pci_default_write_config(d, addr + index, write_val & mask, emul_len);
+            uint32_t saved_w1c = 0;
+            write_val = 0;
+            memcpy(&write_val, d->config + addr + index, emul_len);
+            memcpy(&saved_w1c, d->w1cmask + addr + index, emul_len);
+            memset(d->w1cmask + addr + index, 0, emul_len);
+            pci_default_write_config(d, addr + index, write_val, emul_len);
+            memcpy(d->w1cmask + addr + index, &saved_w1c, emul_len);
         } else {
             emul_mask >>= 8;
             emul_len = 1;
         }
-        write_val >>= emul_len * 8;
     }
```

The xen_pt handlers already store the emulated value in `d->config`, so passing those bytes back makes `pci_default_write_config()` a no-op on the value while it still runs the PCI core side effects (BAR remap). `w1cmask` is masked so status bits aren't cleared a second time. Fixing only the shift isn't enough: the loop would then write `val`, which for a BAR holds the host address, into the emulated config (reasoned from the handlers, not tested).

Proof (versions, scripts, full logs for the shipped, rebuilt-stock and fixed stubdomain): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8c6daa1d58d08155333e09d0f3faf356d856a4a0/proofs/t6-live__stubdom-xen-pt-patch0005/README.md

<details><summary>Guest trace, stock stubdomain (shipped 4.3.4 rootfs)</summary>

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

<details><summary>Guest trace, Patch0005 fixed</summary>

```
guest device: 0000:00:06.0 | kernel 6.18.66-2.qubes.fc41.x86_64
driver before: /sys/bus/pci/drivers/xhci_hcd
unbound 0000:00:06.0 from xhci_hcd
BAR0 lo=0xf2010004 hi=0x00000000 -> address 0xf2010000, flags 0x4; COMMAND=0x0002 (memory decode on)
free target address for BAR0: 0xf2030000

config space (first 64 bytes) before:
00: 86 80 ed 43 02 00 90 02 11 30 03 0c 10 40 00 00
10: 04 00 01 f2 00 00 00 00 00 00 00 00 00 00 00 00
20: 00 00 00 00 00 00 00 00 00 00 00 00 58 14 00 10
30: 00 00 00 00 70 00 00 00 00 00 00 00 0b 01 00 00
[0 baseline] config: BAR0=0xf2010004 COMMAND=0x0002 | MMIO read32 old 0xf2010000+0 = 0x01200080 | new 0xf2030000+0 = 0xffffffff

step 1: one 4-byte write to BAR0, memory decode stays on
  $ setpci -s 0000:00:06.0 BASE_ADDRESS_0.L=0xf2030004
[1 after 4-byte BAR0 write] config: BAR0=0xf2030004 COMMAND=0x0002 | MMIO read32 old 0xf2010000+0 = 0xffffffff | new 0xf2030000+0 = 0x01200080
config space (first 64 bytes) after step 1:
00: 86 80 ed 43 02 00 90 02 11 30 03 0c 10 40 00 00
10: 04 00 03 f2 00 00 00 00 00 00 00 00 00 00 00 00
20: 00 00 00 00 00 00 00 00 00 00 00 00 58 14 00 10
30: 00 00 00 00 70 00 00 00 00 00 00 00 0b 01 00 00

step 2: toggle memory decode off and on (2-byte COMMAND writes)
  $ setpci -s 0000:00:06.0 COMMAND.W=0x0
  $ setpci -s 0000:00:06.0 COMMAND.W=0x2
[2 after COMMAND toggle] config: BAR0=0xf2030004 COMMAND=0x0002 | MMIO read32 old 0xf2010000+0 = 0xffffffff | new 0xf2030000+0 = 0x01200080

step 3: move BAR0 back with one 4-byte write, decode on
  $ setpci -s 0000:00:06.0 BASE_ADDRESS_0.L=0xf2010004
[3 after 4-byte write back] config: BAR0=0xf2010004 COMMAND=0x0002 | MMIO read32 old 0xf2010000+0 = 0x01200080 | new 0xf2030000+0 = 0xffffffff
  $ setpci -s 0000:00:06.0 COMMAND.W=0x0
  $ setpci -s 0000:00:06.0 COMMAND.W=0x2
[4 after COMMAND toggle] config: BAR0=0xf2010004 COMMAND=0x0002 | MMIO read32 old 0xf2010000+0 = 0x01200080 | new 0xf2030000+0 = 0xffffffff

rebound 0000:00:06.0 to xhci_hcd
regression: lsusb in guest:
Bus 001 Device 001: ID 1d6b:0002 Linux Foundation 2.0 root hub
Bus 001 Device 002: ID 0627:0001 Adomax Technology Co., Ltd QEMU Tablet
Bus 002 Device 001: ID 1d6b:0002 Linux Foundation 2.0 root hub
Bus 003 Device 001: ID 1d6b:0003 Linux Foundation 3.0 root hub
[   25.638227] usb usb2: Product: xHCI Host Controller
[   25.638236] usb usb2: Manufacturer: Linux 6.18.66-2.qubes.fc41.x86_64 xhci-hcd
[   25.638620] usb usb3: Product: xHCI Host Controller
[   25.638628] usb usb3: Manufacturer: Linux 6.18.66-2.qubes.fc41.x86_64 xhci-hcd
```
</details>

Written with AI assistance.
