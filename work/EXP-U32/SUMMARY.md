# EXP-U32: cards and devices that land in dom0 (PCI SD readers, PCIe hot-add, FireWire)

Lane EXP-U32, 14 Dec 2026. Nothing was posted anywhere.

Short answer: a PCI SD card reader is the weak spot. It stays in dom0 on a default R4.3.2 install, and after a
kernel update the dom0 initramfs contains the SD drivers. A card left in the slot at boot was then booted as dom0's
root after the user typed the normal disk passphrase, with the LUKS volume readable by code from the card. That is
a new way to reach our open QubesOS/qubes-issues#11407, which our open QubesOS/qubes-core-admin-linux#255 fixes
(tested here: dom0's own root boots, and the card boots again once it is reverted). While dom0 runs, its udev also
assembles RAID members from a card, registers Btrfs file systems and lets a card take over dom0's
`/dev/disk/by-uuid` links (user-reported area: QubesOS/qubes-issues#2055); a one-line udev rule stops that and also
keeps the card out of the initramfs, tested in three arms, but it would break setups that keep `/boot` on an SD
card, so it goes to the maintainers as a question first. PCIe hot-add reached nothing in dom0.
FireWire, Thunderbolt and CardBus were read in source only; nothing new beyond the open QubesOS/qubes-issues#2454.

All live results come from a private nested Qubes OS 4.3.2 lab (`u32`) on aws4 with KSM on at L0, booted with an
emulated `sdhci-pci` reader and four spare `pcie-root-port`s (`raw/bin/boot-u32.sh`). Evidence files are named after
their run (`raw/ev/<run>/`, `raw/host/`); scripts are in `raw/bin/` and `raw/cards/`.

## Findings, ranked

| # | Kind (proposed) | Component | Boundary | Configuration | Evidence tier | Result |
|---|---|---|---|---|---|---|
| 01 | security, same class as #11407 (`sec:mid` there) | dom0 initramfs: dracut 103 `lvm_scan` without the LVM devices file, hostonly packing of the loaded SD drivers | physical SD slot to dom0 boot (evil maid; AEM shows its secret as usual) | default R4.3.2 with a PCI SD reader, after a kernel update that ran once a card had been used | live, nested lab, 4 arms | stock: card's root booted, LUKS volume readable by the card's init; #255: dom0's root; udev rule: dom0's root; reverted: card's root again (initramfs byte-identical to stock) |
| 02 | hardening (`existing-issue` #2055) | `qubes-core-admin-linux` `00-qubes-ignore-devices.rules` | card contents to dom0's md/Btrfs code and dom0's device names | default R4.3.2 with a PCI SD reader | live, nested lab, 3 arms | stock: md array assembled and offered by `qvm-block`, Btrfs registered, dom0 by-uuid links taken over; rule: none of that, card still usable through `qvm-block`; reverted: md assembly and link takeover again |
| 03 | reliability, `tracker-only` | `qubes-linux-utils` `udev-block-add-change` | none | block devices in dom0 | live, nested lab | 120-partition card: udev busy about 11 minutes, workers killed (quadratic `lsblk` calls) |

Reports: `finding-01/report.md` to `finding-03/report.md`. Machine-readable: `findings.json`. Surfaces that held:
`covered-clean.md`.

## SD card reader (sdhci-pci, PCI class 0805): card inserted while dom0 runs

The controller stays bound to `sdhci-pci` in dom0 with the default `rd.qubes.hide_all_usb` (`raw/ev/00-baseline`).
Cards were inserted with QMP `blockdev-change-medium` (`raw/host/qmp.log`); a desktop session was logged in.
"Rule" = the finding 02 udev rule installed; "reverted" = stock file put back.

| Card | dom0 kernel | udev, LVM, md (stock) | Desktop (stock) | qvm-block | With the rule | Reverted |
|---|---|---|---|---|---|---|
| c03 vfat + exFAT + Btrfs | MBR parsed | `ID_FS_*` on all; Btrfs registered (`ID_BTRFS_READY=1`); by-label/by-uuid links | 3 gvfs volumes, `should_automount=0`; nothing mounted | card + 3 partitions | nothing probed, no gvfs volumes, all still offered | - |
| c06 md RAID1 (metadata 1.2) | raid1 loaded | **`md127` assembled and started**, `MD_FOREIGN=yes`; left `broken` after removal | volume `u32mdfs`, not mounted | **`dom0:md127`** | no array, mdadm not run | assembled again |
| c04 LVM PV, VG `qubes_dom0` | - | `pvscan`: `excluded: device is not in devices file`; nothing activated | - | card | `pvscan` not started | - |
| c05 LVM PV, other VG | - | excluded the same way | - | card | not run | - |
| c02 ext4 x2 with dom0's `/boot` and root UUIDs | MBR parsed | **dom0's `/boot` and root by-uuid links point at the card**; mounts unchanged | Qubes "Device available" notice only | card + 2 partitions | links stay on dom0's devices | links taken over again |
| c07 LUKS2 with dom0's LUKS UUID | - | **dom0's LUKS by-uuid link points at the card**; udisksd reads the header | "268 MB Encrypted", no prompt | card | link stays on `sda3`, no gvfs volume | - |
| c08 LUKS2, own UUID | - | `crypto_LUKS` | as c07 | card | not run | - |
| c01 GPT, 120 partitions | all 120 created, no errors | udev busy ~11 min, workers killed (finding 03) | no volumes | card + 120 | not run | - |
| Normal use (attach to a qube, mount, write, read, detach) | | | | `QUBE_RW_OK` | `QUBE_RW_OK` | - |

No card was mounted in any run, no unlock or mount prompt appeared (whole-screen dumps `raw/shots/*-a-inserted-30s.png`),
and dom0's `/`, `/boot` and swap never changed.

## SD card reader: kernel update, then boot with the card left in

Steps per arm (`raw/bin/boottest.sh`): insert card c09 (VG `qubes_dom0`, LVs `root` and `swap`, `root` holds a
harmless diagnostic `/sbin/init`), run `kernel-install add` as the kernel package does, reboot with the card left
in, type the normal passphrase.

| Arm | Initramfs after `kernel-install` | Root that booted |
|---|---|---|
| Stock (`raw/host/boot-stock2`) | SD stack incl. `mmc_block` packed (the installer's initramfs had none); no `system.devices`; `grub.cfg` unchanged | **the card's**: `U32-INIT: PID 1 is /sbin/init from the SD card's qubes_dom0/root`, `U32-HYPERVISOR: xen`, `luks-40b2c296-... (readable, sector 1 starts with "LABELONE", type "LVM2 001")` |
| udev rule (`raw/host/boot-udevfix`) | SD stack packed; new rule inside; no `system.devices` | dom0's own; card present, not probed |
| #255 (`raw/host/boot-p255`) | SD stack packed; `system.devices` included | dom0's own; initramfs: `Volume group "qubes_dom0" not found` for the card before the passphrase |
| Both reverted (`raw/host/boot-revert`) | SD stack packed; no `system.devices`; no SD rule | **the card's again** (`EXT4-fs (dm-0): mounted filesystem fd013807-...`); the passphrase had to be typed a second time because the script typed it before the prompt appeared under host load (`boot-revert/NOTE.txt`) |

## PCIe hot-add (QMP `device_add` on spare root ports)

| Device hot-added (QEMU accepted each `device_add`) | dom0 after 60 s | After a root-only `echo 1 > /sys/bus/pci/rescan` (control) |
|---|---|---|
| e1000e NIC (class 0200) | not enumerated | `e1000e` bound, `eth0` in dom0 |
| NVMe disk with a `qubes_dom0` VG | not enumerated | `nvme0n1`; running dom0 LVM excludes it (devices file) |
| qemu-xhci (0c03) + USB stick | not enumerated | `xhci_hcd` bound, stick is `sdb` in dom0, usbguard inactive |
| second sdhci-pci reader (0805) | not enumerated | `sdhci-pci` bound |

Without `CONFIG_HOTPLUG_PCI` nothing reached dom0 (`raw/host/hotadd-stock/4-dom0-after-hotadd.txt`). The control
shows that boot-time hiding does not cover devices enumerated later, which matters for the PCIe hotplug work in
qubes-issues#6620; only root can trigger it on R4.3.2 (`covered-clean.md`).

## FireWire, Thunderbolt/USB4, CardBus (source only)

See `covered-clean.md` (last table). Summary: USB4 host interfaces (0c0340) are hidden by `rd.qubes.hide_all_usb`;
Thunderbolt 3 NHIs (0880), FireWire OHCI (0c0010) and CardBus bridges (0607) keep dom0 drivers. Without
`CONFIG_HOTPLUG_PCI`, Thunderbolt devices plugged in after boot are not enumerated; CardBus enumerates by itself
(`cb_alloc()`); FireWire gives physical DMA to any node that presents an SBP-2 unit directory. All of this is
covered by the open #2454 (`P: major`, security). QEMU emulates none of these controllers, so nothing was run.

## For the verifier lane and the judge

Nothing was queued in JUDGE-QUEUE: EXP rule 7 sends findings through a verifier lane first.

| Item | Kind | Target | Planned text | Proof folder for publishing |
|---|---|---|---|---|
| Finding 01 | comment on our own open issue (security candidate; no new issue) | QubesOS/qubes-issues#11407 | `planned/11407-comment.md` (`<PROOF_URL>` to fill after publishing) | `proof-for-publish/QubesOS__qubes-issues__11407-sd-card/` |
| Finding 02 | comment on the user-reported issue with a design question (opt-out for `/boot` or a LUKS header on an SD card); PR only if the maintainers want the rule | QubesOS/qubes-issues#2055 | `planned/2055-comment.md` | `proof-for-publish/QubesOS__qubes-issues__2055-sd-udev/` |
| Finding 03 | tracker only | - | - | - |

Notes for whoever posts:

- Lane REV-255-UKI has a revision of #255 (`7f5491d4`, `rd.qubes.lvm_device=` for no-hostonly/UKI images) and a
  planned reply on #255. By reading, that revision covers the SD path too (the initramfs devices file lists only
  dom0's PV; not tested here), and no-hostonly images always contain the SD drivers, so the #11407 comment and that
  reply should agree; posting them together is simplest.
- The udev rule patch is on branch `exp-u32-sd-udev` (`finding-02/patch/qubes-core-admin-linux-udev-sd.bundle`,
  commit `b153d83` on main `f2120f6`, author `faycalbaklouti <133955468+...>`, unsigned).
- `QubesOS/qubes-issues#2055 EXP-U32` is in `ISSUE-FIX-CLAIMS.txt`.
- Proof folders say "nested lab" and contain no host names; scripts contain lab paths such as `/srv/e2e/u32`,
  which the publishing scrubber should handle.

## Not covered

- Real hardware. All runs used QEMU's `sdhci-pci` (PCI class 0805); Realtek `rtsx_pci` readers (class ff00) and
  O2 Micro/Genesys readers go through the same `mmc_block` and udev rules, by source.
- A no-hostonly or UKI initramfs (by reading dracut it always packs the SD drivers).
- Thunderbolt, FireWire and CardBus devices (no QEMU emulation; source reading only).
- The pciback/sys-usb alternative for #2055 (`finding-02/patch/alternative-not-tested/`): the lab has no emulated
  IOMMU, so sys-usb could not be given the reader; and the approach breaks readers on certified laptops (#9653).
- Card types other than SD: the slot-based `removable` match was checked on the emulated SD card only
  (`type=SD removable=removable`); MMC-type cards are covered by reading `drivers/mmc/core/bus.c`.

## Harness incidents (none affects a result)

- `1141-c06-md-raid1` (in `raw/ev/`) is a stock run started under a "fixed" label: dom0 has no `patch` binary, so the
  first rule install failed. The run was stopped and the helpers changed to install whole files checked against
  upstream's hash. It is not used anywhere.
- My scripts powered the lab off hard twice (stopping a unit whose cgroup held QEMU at 11:44, and a power-off wait
  that quit QEMU after the udev-rule arm at 12:13). Both times dom0 was not mid-test; it replayed its journals on
  the next boot. QEMU was then started in its own scope.
- In the reverted boot arm the script typed the passphrase before the prompt appeared (host load ~80); it was typed
  again at the waiting prompt (`raw/host/boot-revert/NOTE.txt`).
- The first stock reboot (`raw/host/boot-stock`) hung at Xen's "Rebooting." in this nested setup and was restarted
  with QMP `system_reset`; that run's `kernel-install` had also failed (wrong kernel path), so it is superseded by
  `boot-stock2`.

## Cleanup

- Lab `u32` on aws4: dom0 package files restored before shutdown (`rpm -V qubes-core-dom0-linux` clean,
  `raw/host/rpm-restore.txt`), dom0 powered off, `/srv/e2e/u32` deleted (overlay, card images, logs); no `u32` QEMU
  process, systemd unit or tail left on aws4 (checked 13:56 UTC). No other lab or host was touched.
- Throwaway qube `e2e-exp-u32-target` existed only inside that lab and went with it.
- aws2 scratch: clones and card images deleted after this folder was written; the patch is kept as a bundle in
  `finding-02/patch/`.
- Claim `QubesOS/qubes-issues#2055 EXP-U32` stays in `ISSUE-FIX-CLAIMS.txt` for the planned comment.
