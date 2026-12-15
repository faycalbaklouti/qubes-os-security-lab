## SD card reader (sdhci-pci, class 0805): card inserted while dom0 runs

Nested Qubes OS 4.3.2 lab on aws4 (KSM on at L0), dom0 boot_id `4a98f3a4-5d27-4259-80bb-2b4bc5181a60`, kernel
`6.18.64-1.qubes.fc41`, `qubes-core-dom0-linux-4.3.26-1`, `systemd-256.17-1`, `lvm2-2.03.25-4`, `mdadm-4.3-4`,
`udisks2-2.10.2-1`, `gvfs-1.56.1-1`. The SD host controller stays bound to `sdhci-pci` in dom0 with the default
`rd.qubes.hide_all_usb`. Cards were inserted with QMP `blockdev-change-medium id=sdcard0` (logged in `qmp.log`).
A desktop session (user `user`, xfce4-session, gvfs-udisks2-volume-monitor) was logged in on `:0`.

| Card | dom0 kernel | udev (blkid, rules) | LVM / md | udisks, gvfs, desktop | qvm-block | Left after removal |
|---|---|---|---|---|---|---|
| c03 vfat + exFAT + Btrfs (MBR) | parses MBR, `p1 p2 p3` | `ID_FS_*` for all three; `/dev/disk/by-label`, `by-uuid` links; Btrfs builtin passes p3 to the kernel (`ID_BTRFS_READY=1`) | - | udisks `HintAuto=true`; gvfs offers three volumes, `can_mount=1 should_automount=0`; Qubes "Device available" notification; nothing mounted | `dom0:mmcblk0`, `p1..p3` with labels | nothing |
| c06 md RAID1, metadata 1.2, ext4 inside | `md/raid1:md127: active with 1 out of 1 mirrors`, raid1 module loaded | `mdadm --incremental --export /dev/mmcblk0 --offroot` (64-md-raid-assembly.rules), then blkid on md127 (`ext4`, `by-label/u32mdfs`) | **md127 assembled and started** (auto-read-only), `MD_FOREIGN=yes` | md127 `HintSystem=true`; gvfs volume `u32mdfs` `can_mount=1 should_automount=0` | **`dom0:md127` offered to qubes** | **md127 `broken (auto-read-only)` until stopped by hand** |
| c04 LVM PV, VG `qubes_dom0` (root, swap LVs) | - | `ID_FS_TYPE=LVM2_member`, `lvm pvscan --cache ... --autoactivation event /dev/mmcblk0` | `lvm: /dev/mmcblk0 excluded: device is not in devices file`; nothing activated. Without the devices file (as in the initramfs) LVM sees two VGs named `qubes_dom0` | udisks `HintAuto=true` | `dom0:mmcblk0` | nothing |
| c05 LVM PV, VG `u32cardvg` | - | same as c04 | excluded by the devices file | same | `dom0:mmcblk0` | nothing |
| c02 ext4 x2 with dom0's `/boot` and root UUIDs | parses MBR | **`/dev/disk/by-uuid/<dom0 /boot UUID>` -> `mmcblk0p1`, `/dev/disk/by-uuid/<dom0 root UUID>` -> `mmcblk0p2`** | - | - | `dom0:mmcblk0`, `p1`, `p2` | links point back at `sda2`/`dm-4` |
| c07 LUKS2 header with dom0's LUKS UUID | - | **`/dev/disk/by-uuid/<dom0 LUKS UUID>` -> `mmcblk0`** | - | udisksd reads the header (6 opens); gvfs "268 MB Encrypted" `should_automount=0` | `dom0:mmcblk0` | link back at `sda3` |
| c08 LUKS2 header, own UUID | - | `crypto_LUKS` | - | as c07 | `dom0:mmcblk0` | nothing |
| c01 GPT, 120 partitions | parses GPT, creates all 120 partitions (`mmcblk0p1..p120`), no kernel errors | udev spawns `udev-block-add-change` 177 times; each partition event refreshes the parent, which loops over all partitions calling `lsblk` (~90 opens per watched partition; O(N^2) fork amplification); udev stays busy ~11 min and kills slow workers after timeout | - | no volumes offered | `dom0:mmcblk0` and partitions listed | nothing |

Mounted file systems, swap and the `/boot` mount unit never changed (`boot.mount What=/dev/sda2 ActiveState=active`
in every run). No program mounted anything, and no prompt other than Qubes' own device notification appeared
(full-screen dumps `*-a-inserted-30s.png`, `*-b-observed.png`).
