# Facts: QubesOS/qubes-issues#11359 (in-place edit of our open issue)

Template: Bug report (Markdown template), the six headings exactly. Kind and priority stay `[bug:mid]`. No security-grounds paragraph (bug).
New title (no component prefix): dom0 hides only the devices of the last rd.qubes.hide_pci= option [bug:mid]

## What the user sees
- If the dom0 kernel command line has `rd.qubes.hide_pci=` more than once, only the devices of the last option are hidden from dom0 (bound to `pciback`). The devices of the earlier options keep their normal dom0 drivers.
- Who hits it: anyone who hides PCI devices with this option and splits the list over two options, for example when a second line is added in GRUB later. A single option with a comma-separated list works.

## Steps (placeholders, because the addresses differ per machine; the run below used 00:1f.2 and 00:1f.3)
1. In dom0, run `lspci -k` and pick two PCI devices whose `Kernel driver in use` is not `pciback` and that dom0 doesn't need to boot (not the disk controller or the graphics card). Call their addresses `<A>` and `<B>`.
2. Add `rd.qubes.hide_pci=<A> rd.qubes.hide_pci=<B>` to the dom0 kernel command line (GRUB), with `<A>` in the first option, then reboot.
3. In dom0: `lspci -k -s <A>` and `lspci -k -s <B>`.

## Expected / Actual (observations)
- Expected: both show `Kernel driver in use: pciback`, as with one option `rd.qubes.hide_pci=<A>,<B>`.
- Actual (Qubes OS 4.3.2 dom0 in a VM, with `qubes-core-dom0-linux` built from `main` without the PR, initramfs rebuilt, rebooted with `rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=00:1f.3`):
  ```
  00:1f.2 (first rd.qubes.hide_pci= arg):
  	Kernel driver in use: ahci
  00:1f.3 (second rd.qubes.hide_pci= arg):
  	Kernel driver in use: pciback
  ```
  With the PR, both showed `Kernel driver in use: pciback` after the same reboot.

## Cause (one permalink)
- The dracut module reads the option with `getarg`, which returns only the last occurrence: https://github.com/QubesOS/qubes-core-admin-linux/blob/261db2ec539d01749966ecec7ef3466cb7eaad79/dracut/modules.d/90qubes-pciback/qubes-pciback.sh#L55 (tag v4.3.26, the R4.3 package `qubes-core-dom0-linux` 4.3.26). `getargs` returns all of them.

## Workaround
- Put all addresses in one option, comma-separated: `rd.qubes.hide_pci=<A>,<B>`.

## Fix
- Our open PR QubesOS/qubes-core-admin-linux#251 reads every occurrence. It carries the explanation.

## Releases
- Affected: R4.3 (`qubes-core-dom0-linux` 4.3.26); same code on `main`.

## Proof
- https://github.com/faycalbaklouti/qubes-os-security-lab/blob/127a77bc616c44d83c73d38261f23b9028e1f06e/proofs/QubesOS__qubes-core-admin-linux__251/README.md (reboot of a Qubes OS 4.3.2 dom0 with both options, stock build and PR build; the lines above are from its before-stock log).

## Fold (one, under Additional information): decisive lines of the stock reboot, verbatim from the proof page's before-stock log (selected lines; two of its kernel lines kept)
```
rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=00:1f.3
00:1f.2 (first rd.qubes.hide_pci= arg):
00:1f.2 SATA controller [0106]: Intel Corporation 82801IR/IO/IH (ICH9R/DO/DH) 6 port SATA Controller [AHCI mode] [8086:2922] (rev 02)
	Kernel driver in use: ahci
00:1f.3 (second rd.qubes.hide_pci= arg):
00:1f.3 SMBus [0c05]: Intel Corporation 82801I (ICH9 Family) SMBus Controller [8086:2930] (rev 02)
	Kernel driver in use: pciback
Dec 12 17:06:45 dom0 kernel: pciback 0000:00:03.0: xen_pciback: seizing device
Dec 12 17:06:45 dom0 kernel: pciback 0000:00:1f.3: xen_pciback: seizing device
```
The first line is the tail of the logged command line (its start, with the LUKS UUID, is left out). 00:03.0 is the USB controller hidden by `rd.qubes.hide_all_usb`. Summary text for the fold, for example: "Stock reboot with both options (decisive lines)".

## Notes for the writer
- Our PR is open, so the issue stays short and points to it.
- Release line: R4.3 (`qubes-core-dom0-linux` 4.3.26)
- Under Actual, keep the four driver lines visible; the fold adds the command line and the kernel's seize lines.
- Expected claims no documented rule, only the comma-separated comparison.
- Don't name the log file by its full name; say "the proof page".
- No mentions, no lab or host names.
- Last line, exactly: Written with AI assistance: AI models found the bug, tested it on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
