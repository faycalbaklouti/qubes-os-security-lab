# Facts: QubesOS/qubes-issues#11403 (in-place edit of our open issue)

Kind and priority: bug:low. Template: Minor bug report, the six headings exactly.
Title (new): PCI device in an HVM qube still answers at the old address after a BAR write [bug:low]
Qubes OS release line: R4.3 (xen-hvm-stubdom-linux 4.3.4-1)

- What the user sees (the summary must name the trigger: one 4-byte write while memory decoding is on): in an HVM qube with an assigned PCI device, a single 4-byte write that moves a BAR while memory decoding is on doesn't move the device. The BAR reads back the new address, but the device keeps answering at the old one until the qube turns memory decoding off and on again.
- Who hits it: a guest or driver that moves a BAR with one 4-byte write while decoding is on. Linux normally turns decoding off before it updates a 64-bit BAR, and hvmloader programs BARs with decoding off, so ordinary guests don't hit it; that's why it's minor.
- Steps (run on 12 Dec on bare-metal Qubes OS 4.3.2 with VT-d, onboard xHCI 8086:43ed at dom0:00_14.0 with nothing plugged in):
  1. Create an HVM app qube from `fedora-44-xfce` with no net qube, called `test-hvm` here, then in dom0:
     qvm-prefs test-hvm kernelopts "swiotlb=2048 iomem=relaxed"
     qvm-pci assign --required --option no-strict-reset=true test-hvm dom0:00_14.0
     qvm-start test-hvm
  2. In the qube, as root: unbind the device's driver, then read BAR0: setpci -s <dev> BASE_ADDRESS_0.L (`<dev>` was 00:06.0 in the qube).
  3. With memory decoding still on, move BAR0 to a free address with one 4-byte write that keeps the low flag bits, for example setpci -s <dev> BASE_ADDRESS_0.L=0xf2030004 for a BAR0 of 0xf2010004.
  4. Read 32 bits at the old and the new address through /dev/mem.
  5. Turn memory decoding off and on with two 2-byte COMMAND writes, then read both addresses again.
  The guest script that ran steps 2 to 5 (for 8086:43ed): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8c6daa1d58d08155333e09d0f3faf356d856a4a0/proofs/t6-live__stubdom-xen-pt-patch0005/t6l-pt-guest.py
- Expected: after step 3 the device answers at the new address and the old address reads 0xffffffff.
- Actual (observed, exact lines; offset 0 of this controller reads 0x01200080, an unmapped address reads 0xffffffff):
  [1 after 4-byte BAR0 write] config: BAR0=0xf2030004 COMMAND=0x0102 | MMIO read32 old 0xf2010000+0 = 0x01200080 | new 0xf2030000+0 = 0xffffffff
  [2 after COMMAND toggle] config: BAR0=0xf2030004 COMMAND=0x0102 | MMIO read32 old 0xf2010000+0 = 0xffffffff | new 0xf2030000+0 = 0x01200080
- Cause: line 51 of Qubes' QEMU patch 0005 ("Save back data only for declared registers") builds the mask of emulated bytes with `emul_mask |= ( (1 << (reg->size * 8) ) - 1 ) << ((find_addr & 3) * 8);`. For a 4-byte register this shifts an int by 32 bits, which C leaves undefined and which gives a mask of 0 on x86, so the save-back loop skips `pci_default_write_config()` for the BAR and QEMU doesn't remap it. Permalink: https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/blob/45b6b8687b080947b2643910c5897ad3d95ddc50/qemu/patches/0005-hw-xen-xen_pt-Save-back-data-only-for-declared-regis.patch#L51 (4.3.4; the same line is on main 33cfacf, not tested there).
- QubesOS/qubes-vmm-xen-stubdom-linux#65 (write it qualified) fixed a similar shift a few lines below in the same patch (#8631, #8783, #9003); this line was left.
- Tested change: QEMU rebuilt with a change to hw/xen/xen_pt.c on top of patch 0005 (64-bit mask, and the loop saves the emulated bytes instead of the value sent to the device): with it BAR0 moved right after the write; a rebuild without the change behaved like the shipped build. Diff: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8c6daa1d58d08155333e09d0f3faf356d856a4a0/proofs/t6-live__stubdom-xen-pt-patch0005/xen_pt-patch0005-fix.diff
- Regression check: in all three builds the Linux driver rebound and lsusb listed the xHCI root hubs.
- No fix PR exists.
- Workaround: toggle memory decoding after moving a BAR, or move BARs with decoding off.
- Proof page (shipped, rebuilt and changed builds, logs and scripts): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8c6daa1d58d08155333e09d0f3faf356d856a4a0/proofs/t6-live__stubdom-xen-pt-patch0005/README.md
- Layout (council round 1): the six template headings only. Actual behavior: the observed result in one or two sentences, with at most one verbatim error line. Additional information: cause pointer, fix link, the one limitation, the proof link, then exactly one plain `<details><summary>...</summary>` fold with the command and the decisive output lines listed under Actual above; no bold summary, no other fold. Use `qube`, never `VM`. Write cross-repository links as owner/repo#N.
- No security-grounds paragraph.
- Disclosure sentence (exact, last line): Written with AI assistance: AI models found the bug, ran the test on a bare-metal Qubes OS 4.3.2 system, tested the change and wrote this report, with nothing checked by hand.
