# Findings: Q44-G-0071

## LEAD Q44-G-0071-01 | qubes-linux-utils/udev/udev-block-add-change:61 | Tab word-splitting in refresh_another env invocation enables root command and environment injection

- **Trust boundaries and call chain:**
  1. `USBVM (sys-usb) -> AppVM / VaultVM` (via `qvm-usb` USB/IP): A user attaches a USB device from `sys-usb` to a target AppVM/VaultVM. A compromised `sys-usb` controls the USB/IP server and can expose a USB Mass Storage block device (`sd*`, `MAJOR=8`) with a partition table. Inside the victim VM, `60-persistent-storage.rules:133` runs `IMPORT{builtin}="blkid"` on the whole disk, then kernel partition enumeration triggers `qubes-linux-utils/udev/udev-qubes-block.rules:28` (`ACTION=="add", RUN+="/usr/lib/qubes/udev-block-add-change"`; unlike `udev-usb-add-change:25`, neither rule nor script excludes `/vhci_hcd`) -> `udev-block-add-change:85-87` (`[ -f /sys$DEVPATH/partition ]` -> `refresh_another /$(realpath --relative-to=/sys $parent)`) -> `udev-block-add-change:61-63` running as `root`.
  2. `guest -> dom0` (via `qvm-block` RW access to a dom0-hosted block device such as a PCIe SD card reader `mmcblk*` or secondary disk) and `physical SD card / USB -> dom0` or `sys-usb`: `dom0` installs `qubes-utils` (including `99-qubes-block.rules` and `udev-block-add-change`) and keeps PCIe SD card readers in `dom0` by default (previously observed running `blkid` and `udev-block-add-change` in `EXP-U32`). When a compromised qube with RW `qvm-block` access writes a crafted partition table and RAID superblock to the device and detaches/rescans (or when a physical SD card/USB drive is inserted into `dom0`/`sys-usb`), the same `99-qubes-block.rules:28-29` -> `udev-block-add-change:85-87` -> `refresh_another:61-63` path executes as `root` in `dom0` (or `sys-usb`).
  3. Secondary local/loop vector (`udev-block-add-change:85-87` or `96-98` -> `refresh_another:61-63`): any partitioned loop device whose backing filename contains a horizontal tab (`0x09`) reaches `refresh_another` via `ID_LOOP_BACKING_FILENAME`.

- **Attacker-controlled inputs, vulnerable code, and root cause:**
  ```bash
  # qubes-linux-utils/udev/udev-block-add-change:58-64
  refresh_another() {
      # launch this script for other device
      local devpath=$1
      local launch_env=$(udevadm info -q all -x -p "$devpath" \
              | grep ^E: | cut -d ' ' -f 2- | tr ' ' ':')
      env -i PATH=$PATH $launch_env $0
  }
  ```
  - `udevadm info -q all -x` ignores `-x` (`--export`) when `-q all` is used and emits raw unquoted `E: KEY=VALUE` lines verbatim.
  - Line 62 replaces only ASCII space (`0x20`) with `:` (`tr ' ' ':'`), leaving horizontal tab (`0x09`) untouched.
  - Line 63 passes `$launch_env` unquoted to `env -i PATH=$PATH $launch_env $0`. Under bash's default `IFS` (`space`, `tab`, `newline`), any `0x09` inside a udev property splits the line into separate `argv` tokens for `env`. The first token lacking `=` is executed by `env` as an arbitrary command as `root` (with subsequent tab-separated tokens as its arguments); any token containing `=` injects an arbitrary environment variable (such as `BASH_ENV`, `PATH`, or `LD_PRELOAD`) into the child `#!/bin/bash` invocation of `/usr/lib/qubes/udev-block-add-change`.
  - Attacker-controlled raw udev properties that preserve `0x09` (verified statically in systemd `udevadm` and `libblkid`):
    1. `ID_FS_VERSION`: `udev-builtin-blkid` stores `VERSION` verbatim via `udev_builtin_add_property` without `blkid_safe_string` or `blkid_encode_string`, and `systemd-udevd` writes (`E:%s=%s\n`) and `udevadm info -q all` prints (`E: %s=%s\n`) it verbatim. In `libblkid`, both `probe_isw` (Intel Matrix RAID at LBA `-2`, `"%6s"` over a 48-byte buffer from offset `+0x18`, allowing up to 23 arbitrary non-NUL bytes with no checksum) and `probe_ddf` (SNIA DDF RAID anchor at LBA `-1`/`-256`, `ddfrev[8]` at `+0x20` when `primary_lba == 0`, 8 raw bytes with no checksum) copy unsanitized disk bytes directly into `VERSION`. Because the Linux kernel parses MBR/GPT at LBA 0/1 independently of end-of-disk RAID signatures, the disk simultaneously creates a partition (triggering `refresh_another` on the parent) and populates `ID_FS_VERSION` on the parent disk. (Embedded newlines in `ID_FS_VERSION` likewise split lines in `/run/udev/data/b<M>:<m>`.)
    2. `ID_LOOP_BACKING_FILENAME`: `udev-builtin-blkid` duplicates `lo_file_name` (up to 63 bytes) verbatim with `memdup_suffix0` into `ID_LOOP_BACKING_FILENAME` without escaping.

- **Preconditions under Qubes OS defaults and unverified assumptions:**
  - `USBVM -> AppVM/VaultVM`: requires a user to attach any USB device from a compromised `sys-usb` to the victim VM via `qvm-usb`; requires no disk mounting or further user interaction.
  - `guest -> dom0`: requires a compromised guest with RW `qvm-block` access to a dom0-hosted block device (e.g., an SD card in a dom0 PCIe SD reader) followed by detach/re-scan/re-insertion/reboot, or physical insertion of a crafted SD card into dom0 (or USB drive on a system without `sys-usb`).
  - Unverified assumptions to check on target Qubes R4.3/R4.4 packages (Fedora 41 dom0, Fedora 44 / Debian 13 templates): (1) whether `util-linux` `libblkid` in those specific distro builds still uses `"%6s"` (vs `"%.6s"`) in `probe_isw` (verified `"%6s"` in local `libblkid1 2.39.3`; `probe_ddf` unconditionally copies 8 raw bytes regardless), and (2) whether `64-md-raid-assembly.rules` / `mdadm` interferes with `isw_raid_member`/`ddf_linux_raid` whole-disk events before the partition event runs `refresh_another`.

- **Decisive verification observation (description only):**
  - On a throwaway Qubes VM (for `qvm-usb`/USB-storage or loop) or nested lab dom0 (for SD/block), attach a block device containing both a standard partition table and an end-of-disk RAID header whose version field embeds a horizontal tab followed by a benign marker command or environment assignment (e.g., invoking a harmless command that creates a sentinel file or logs its `argv`/`id`).
  - Verify before a fix that `udevadm info -q all -x -p <parent_devpath>` emits the literal `0x09` byte in `E: ID_FS_VERSION=...` and that the partition's `udev-block-add-change` event executes the injected command as `uid=0` (or injects the environment variable into the child shell).
  - Verify after fixing `refresh_another` (for example, re-triggering via `udevadm trigger` or parsing `udevadm info --query=property` line-by-line into a bash array of `KEY=VALUE` pairs with `env -i -- "${env_args[@]}" "$0"` and rejecting/sanitizing control characters and keys outside an allowlist) that the injected command never executes and normal block export/refresh still works.

- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  - **NEW.** Not present in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`.
  - Prior tracker item `EXP-U2-06` (`ref/tracker/work/EXP-U2-ver/SUMMARY.md:203`) tested only glob metacharacters in `ID_FS_LABEL` and explicitly stated *"there is no way to inject a variable or a command"*, missing horizontal tab (`0x09`) word-splitting via `ID_FS_VERSION` / `ID_LOOP_BACKING_FILENAME`.
  - Prior tracker item `EXP-U32-03` (`ref/tracker/work/EXP-U32-ver/verdicts.json:33`) covered only the `O(N^2)` `lsblk` udev stall on 120-partition disks.

- **Applies to `r43`:**
  - **Yes.** `diff -u` confirmed `/srv/lanes/qubeswave/trees/r43/qubes-linux-utils/udev/udev-block-add-change` is byte-for-byte identical to `r44`.

- **Cross-repo variant check (`qubesidx.py` + `rg` across `r44`):**
  - `rg` across all of `r44` confirmed `udev-block-add-change:61-63` is the only call site combining `udevadm info` with `env -i`.
  - `qubesidx.py similar r44:qubes-linux-utils/udev/udev-block-add-change:refresh_another` top outside-chunk hits checked:
    - `qubes-core-admin/linux/system-config/create-snapshot:13-36` (`get_dev`): quotes all paths and passes `--` to `losetup` — clean.
    - `qubes-app-linux-usb-proxy/src/usb-import:73-79` (`attach`): quotes arguments and uses `%u` formatting — clean.
    - `qubes-app-linux-usb-proxy/src/usb-export:41-81,113` (`resolve_device`, `udevadm info --query=property --value --property=QUBES_USB_RESET`): only tests non-emptiness of a single property — clean.
  - `qubesidx.py query --tree r44 "udevadm info env unquoted shell variable word splitting command injection"` top outside-chunk hits checked:
    - `qubes-core-agent-linux/vm-systemd/setup-minimal-vm:45-47` (`limit_udev`): constant `udevadm control --children-max=2` — clean.
    - `qubes-app-linux-input-proxy/qubes-rpc/input-proxy-arg:1-42` (`<script-main>`): quotes all variable expansions — clean.
  - No cross-repo sibling variants found.

- **Confidence:** `high` — every step from `libblkid` raw `VERSION` extraction (`probe_isw`/`probe_ddf`) and `udev-builtin-blkid` (`ID_FS_VERSION`/`ID_LOOP_BACKING_FILENAME`) through `systemd-udevd` DB serialization (`E:%s=%s\n`), `udevadm info -q all -x` output (`E: %s=%s\n`), `tr ' ' ':'` preserving `0x09`, and bash word-splitting `$launch_env` into `env -i` command execution was verified directly in the target source, binaries, and bash runtime.
