# EXP-U32: Cards and devices that land in dom0: PCI SD readers, PCIe hotplug, FireWire

| Field | Value |
|---|---|
| Rank | 2 |
| Category | `unspecified-high` |
| Hosts | aws4 private lab `u32` |
| Effort | 6 to 8 hours |
| Depends on | nothing |
| Coverage table rows | 12 |

## Why it matters

Qubes puts USB controllers into sys-usb so that a hostile stick meets a qube that can be thrown away. Other buses stay in dom0. Many laptops have a PCI SD card reader (`sdhci-pci`, `rtsx_pci`), and a card put into it is a block device in dom0. Thunderbolt and USB4 can add PCIe devices while the machine runs, and FireWire controllers allow DMA.

The attacker is someone who can insert a card or plug in a device, the same attacker sys-usb exists for, or a user who trusts a card they were given. The boundaries are physical port to dom0 kernel drivers, and card contents to dom0's udev, blkid, LVM, udisks and desktop session.

Users reported this years ago and the reports are open: qubes-issues #2055 and #7886 for SD readers, #2454, #4353, #6620 and #1673 for FireWire and Thunderbolt. The audit has one sentence on it (`EXP-U3/covered-clean.md` line 38: "PCI SD card readers stay in dom0 ... PCIe hotplug disabled in dom0") and no test.

## Already covered (read first, don't repeat)

- EXP-U2 and EXP-U2-ver: dom0's udev ignore rules for qube volumes (dm and loop devices). They say nothing about physical cards.
- EXP-U25 and EXP-U25-ver: the LVM devices file on Btrfs and upgraded systems; scripts for planting hostile volume contents are in `EXP-U25/raw/bin/`.
- EXP-U9 lead L-01 and `qubes-core-admin-linux#255`: the dom0 initramfs ignores the LVM devices file.
- EXP-U3: `qubes-pciback.sh` and usbguard for USB. I3-e2e and EXP-U25 show how an install is driven in a nested VM.

## Scope

1. What decides dom0's behaviour: `QubesOS/qubes-core-admin-linux` `system-config/00-qubes-ignore-devices.rules`, `12-qubes-ignore-lvm-devices.rules`, `qubes-usbguard.conf`, `qubes-usb-rules.conf`, `dracut/modules.d/90qubes-pciback/qubes-pciback.sh`, `dracut/dracut.conf.d/qubes-disable-block-scan.conf`; the kernel command line the installer writes (`rd.qubes.hide_all_usb`, `rd.qubes.hide_pci`); `QubesOS/qubes-linux-kernel` `config-base` (`CONFIG_MMC_SDHCI_PCI`, `CONFIG_MISC_RTSX_PCI`, `CONFIG_HOTPLUG_PCI_PCIE`, `CONFIG_USB4`, `CONFIG_FIREWIRE_OHCI`, `CONFIG_FIREWIRE_SBP2`); udisks2, the Thunar volume manager and the Xfce settings as installed in dom0.
2. What an installed 4.3.2 system does when a card is inserted, when a PCIe device is hot-added, and when a FireWire controller is present.

## Method

1. Boot the private lab from a private copy of the boot script with extra emulated hardware: `-device sdhci-pci` with an `sd-card` drive, and a spare `pcie-root-port` for hot-add through QMP `device_add` (try `e1000e`, `nvme`, `qemu-xhci`, `sdhci-pci`). QEMU has no Thunderbolt or FireWire controller. For those two, read the kernel configuration and module autoload rules and say plainly what was and was not shown.
2. Baseline with nothing inserted: which dom0 drivers are bound, `lsblk`, `udevadm monitor`.
3. Insert cards (medium change or hot-add of the reader) that carry: a partition table with many partitions; ext4, vfat, exfat and Btrfs file systems with dom0's own root label and UUID; an LVM PV with a volume group named `qubes_dom0`; an md superblock; a LUKS header. Record in dom0 which programs open the card, the `ID_FS_*` properties, whether LVM lists or activates it, whether udisks or the desktop mounts it or offers to, what a kernel update (`dracut`, `grub2-mkconfig`) does with the card present, and what the next boot does with the card left in.
4. Hot-add a PCIe network card, an NVMe disk and a USB controller while dom0 runs. Do drivers bind? Does a network interface come up in dom0? Does usbguard apply to the new USB controller?
5. Fixes, smallest first, each with a before and after run plus normal use (boot, sys-usb start, `qvm-block`): hide SD host controllers (PCI class 0805) from dom0 the way USB controllers are hidden and give them to the USB qube, or keep them and stop the probing and mounting.

## Expected proof

One table per bus: what dom0's kernel, udev and desktop did. Logs with boot_id and the QMP commands. Whole-screen dumps if a mount prompt or an automount shows. A finding is a security finding only if card contents made dom0 act on them (mount, activate, boot from) or a hot-added device got a bound driver and a usable path into dom0. Link #2055 and #7886 as `existing-issue`; a fix for a user-reported issue may go upstream through the judge queue.

## Standard lane rules

- Read `/srv/qubes-lab/runs/completion-20261212/EXP-RULES.md` and `/srv/qubes-lab/runs/completion-20261212/BRIEF.md` on `aws` (and `/home/user/AGENTS.md` on the workstation) before starting.
- Defensive audit under the Qubes OS threat model only. A security finding must name a realistic attacker, the affected setup (default or opt-in), and a demonstrated confidentiality, integrity, or isolation break. Frame reliability, functional, and hardening bugs honestly.
- Keep evidence tiers distinct (bare metal, nested Qubes lab, KVM VM, harness/ASan/UBSan, container, source reading). Record the host, `/proc/sys/kernel/random/boot_id`, KSM state (`KSM on at L0` for nested labs, `KSM off` on `perf2bm`/`perf3bm`), and exact package versions or commit SHAs in every log.
- Search `/srv/qubes-lab/tracker` (`advisories/`, `proofs/`, `docs/`) and upstream issues/PRs before writing up any finding. Link existing user reports (`existing-issue`); non-security bugs found only by code analysis stay `tracker-only` under the `qubes-devel` steer, while verified security findings are exempt.
- Never post, push, comment, send mail, edit `/srv/qubes-lab/tracker`, start subagents, or post on Matrix. Do not touch `amd2` or unrelated AWS instances.
- On shared hosts (`perf2bm`, `perf3bm`, `aws3`/`aws4` `lab1`), use throwaway qubes (`e2e-exp-u32-*`), take `flock /root/e2e/LOCK` and log to `/root/e2e/SWAP.log` for any dom0 package swap, and restore stock packages with `rpm -V` clean before releasing the lock. Destroy private nested labs and scratch clones when finished.
- Lane directory on `aws` (`ssh -o BatchMode=yes -o ControlMaster=no -o ControlPath=none aws`): `/srv/qubes-lab/runs/completion-20261212/EXP-U32/`. Write `SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-NN/{report.md,poc/,patch/}`, and a one-line `STATUS` (`done` or `blocked: <reason>`) last.
