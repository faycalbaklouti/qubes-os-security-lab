# Stubdomain `xen_pt`: 4-byte config writes skip the save-back in Qubes Patch0005 (live, bare metal)

Reproduced, low impact. On a real Qubes OS 4.3.2 host, an xHCI controller was passed through to an HVM qube. The stock R4.3 stubdomain QEMU (`xen-hvm-stubdom-linux-4.3.4-1.fc41`) does not apply a 4-byte write to a BAR while memory decode is on. The BAR register reads back the new address, but the device keeps answering at the old one until the guest rewrites `COMMAND`. Guest writes to the cache line size and interrupt line registers also read back as the merged host value instead of what the guest wrote. The same QEMU with only the Patch0005 fix applied moves the mapping at once and reads back the guest's values. Normal use (Linux driver bind, `lsusb`) works with all three builds.

This was filed as the minor issue [QubesOS/qubes-issues#11403](https://github.com/QubesOS/qubes-issues/issues/11403), which links this page and is open on 18 December 2026.

## Cause

Qubes' own `qemu/patches/0005-hw-xen-xen_pt-Save-back-data-only-for-declared-regis.patch` computes `emul_mask |= ((1 << (reg->size * 8)) - 1) << ...`. For a 4-byte register, `1 << 32` is undefined, and on x86 it gives 0. So `pci_default_write_config()`, and with it `pci_update_mappings()`, is skipped for every 4-byte emulated register (BARs, ROM BAR). The save-back loop also passes the post-handler hardware value `val` instead of the emulated bytes, so 1-2 byte emulated registers get the host-merged value.

`QubesOS/qubes-vmm-xen-stubdom-linux#65` (Mar 2024, `Fixes QubesOS/qubes-issues#9003`) fixed the sibling `1 << (emul_len * 8)` shift in the same hunk. The `emul_mask` line was left. Both `release4.3` (`45b6b86`) and `main` (`33cfacf`, QEMU 11.1.3) still carry it.

## What the guest did

`t6l-pt-guest.py`, run as root in the qube, unbinds `xhci_hcd`, reads BAR0 (`0xf2010004`, 64-bit, 64 KiB) and picks a free address (`0xf2030000`). Then:

1. one 4-byte `setpci BASE_ADDRESS_0.L=0xf2030004` with memory decode on;
2. toggle `COMMAND` memory decode off and on (2-byte writes);
3. move BAR0 back with one 4-byte write, decode on;
4. toggle again.

After each step it reads 32 bits at offset 0 of the old and the new address through `/dev/mem`. xHCI `CAPLENGTH/HCIVERSION` reads `0x01200080`, and an unmapped address reads `0xffffffff`. Then it rebinds the driver and runs `lsusb`.

## Results

Each cell shows what the old address and then the new address read. Step 0 precedes the first write.

| Step | shipped / stock-rebuilt | pt5 |
|---|---|---|
| 0 | `0x01200080`, `0xffffffff` | `0x01200080`, `0xffffffff` |
| 1 | **`0x01200080`, `0xffffffff`** (still at old address) | `0xffffffff`, `0x01200080` |
| 2 | `0xffffffff`, `0x01200080` | `0xffffffff`, `0x01200080` |
| 3 | **`0xffffffff`, `0x01200080`** | `0x01200080`, `0xffffffff` |
| 4 | `0x01200080`, `0xffffffff` | `0x01200080`, `0xffffffff` |

After step 1, the BAR0 config register reads `0xf2030004` in all runs. Config readback after the guest driver ran (first 64 bytes, `lspci -xxx`), differences only:

| Register | shipped / stock-rebuilt | pt5 |
|---|---|---|
| `COMMAND` (0x04) | `0x0102` (SERR# bit from the host) | `0x0002` |
| cache line size (0x0c) | `0x00` (guest wrote 0x10) | `0x10` |
| interrupt line (0x3c) | `0x10` | `0x0b` |

Normal use: in all three runs the guest rebinds `xhci_hcd`, `lsusb` lists both xHCI root hubs, and MSI setup works (`xen_pt_msi_setup: MSI mapped with pirq 151` in the stubdomain log).

## Impact

Only the qube's view of its device is affected. Linux disables decode around 64-bit BAR updates, and hvmloader assigns BARs with decode off, so a normal guest never hits the stale mapping. That's why passthrough qubes work today. A guest (or driver) that moves a 32-bit BAR with decode on, or that relies on reading back the cache line size, sees wrong behavior. No security impact: the guest already owns the device, and nothing leaves its own stubdomain.

## Builds compared

The stubdomain rootfs was swapped per run with a bind mount over `/usr/libexec/xen/boot/qemu-stubdom-linux-rootfs`, held only while the qube started (`rpm -V xen-hvm-stubdom-linux` clean afterwards). Only `bin/qemu` differs from the shipped rootfs. The file list, modes and owners are identical.

| Run | `bin/qemu` |
|---|---|
| shipped | from `xen-hvm-stubdom-linux-4.3.4-1.fc41` |
| stock-rebuilt | QEMU 9.0.2 + the 21 v4.3.4 Qubes patches + gui-agent `397b35c`, configure line from `Makefile.stubdom`, Fedora 41 flags |
| pt5 | stock-rebuilt + `xen_pt-patch0005-fix.diff` only |

The rootfs SHA-256 sums are `9e7934a2…8778` (shipped), `e22398e0…ba0c` (stock-rebuilt) and `b99402ff…3fe0` (pt5). The full sums of the two rebuilt rootfs images are in `rootfs-SHA256SUMS`.

## Environment

- Host: bare-metal Qubes OS 4.3.2 (Xeon E-2386G, VT-d), real Xen, KSM off in dom0.
- Versions: `xen-4.19.6-7.fc41`, `qubes-core-dom0-4.3.53-1.fc41`, `xen-hvm-stubdom-linux-4.3.4-1.fc41`, dom0 + guest kernel `6.18.66-2.qubes.fc41`.
- Device: onboard Tiger Lake-H xHCI `00:14.0` (8086:43ed, nothing plugged in), assigned with `qvm-pci assign --required --option no-strict-reset=true`.
- Qube: throwaway HVM AppVM on `fedora-44-xfce`, 1024 MB, `kernelopts swiotlb=2048 iomem=relaxed`, no network.

## Files

- `pt-shipped.log`, `pt-stock-rebuilt.log`, `pt-pt5.log`: the full host and guest output per run.
- `pt-shipped.stubdom-xen_pt-lines.log`, `pt-pt5.stubdom-xen_pt-lines.log`: the `xen_pt` lines of the stubdomain console. The full console holds a machine id, so it is kept out.
- `t6l-pt-wrap.sh`, `t6l-pt.sh`, `t6l-pt-guest.py`: the exact scripts.
- `xen_pt-patch0005-fix.diff`: the source change in the pt5 build, the same as the Patch0005 hunk of [`full-tcb/18`](../../patches/verified/full-tcb-20261210/18-qubes-vmm-xen-stubdom-linux-r43-complete.diff), in source form.
- `rootfs-SHA256SUMS`.

## Not covered

The `main` branch (QEMU 11.1.3 stubdomain) was not built or booted, though the code line is identical there. The Windows/NVIDIA scenario of `qubes-issues#9003` was not retried.

Host cleanup: `00:14.0` returned to dom0's `xhci_hcd` (both root hubs in `lsusb`), and the qube was removed. `xl pci-assignable-remove -r` did not rebind it (`driver_override` stayed `pciback`). Clearing `driver_override` and binding by hand did.

<!-- models: QubesOS/qubes-issues#11403 -->
## Models used for each step of QubesOS/qubes-issues#11403

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown |
| verification | Claude Opus 5.5 (bare-metal runs of 12 Dec, proof record) |
| review | earlier pre-posting review unknown (RESUBMIT-ATTRIB); this lane's council: round 1 plan critique by GPT 6.3 Astra, round 2 cut-only edits and reader by GPT 6.3 Astra |
| text | Claude Fable 5.1 (clean-context writer, prose_writer.py), cut-only edits by GPT 6.3 Astra (council); fact sheet, plan, small author fixes and restorations by Claude Opus 5.5 (this lane) |
| kind judgement | Claude Opus 5.5 and GPT 6.3 Astra (SEC-KIND-SWEEP-20261214, as that lane is configured; kept bug:low) |
<!-- /models: QubesOS/qubes-issues#11403 -->

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
