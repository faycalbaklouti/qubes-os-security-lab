# Lead: qubes-linux-utils udev-block-add-change refresh_another() unquoted env injection

- **Plausible severity:** High (if a live udev property such as `ID_LOOP_BACKING_FILENAME`, `ID_MODEL`, or `DM_NAME` preserves an ASCII TAB `\x09` in `systemd-udevd`; Medium for same-VM `udisksctl` / untrusted disk-image attachment)
- **Detected by:** `shellcheck -S warning` (`SC2046` lines 67, 86, 87, 97; `SC2155` line 61) and `semgrep r/bash` (`unquoted-variable-expansion-in-command` line 63)
- **Known-finding check:** 0 matches in `/srv/qubes-lab/tracker/advisories/` or existing lane leads.

## Code reference

- Repository: `QubesOS/qubes-linux-utils` (`main` `3272160ced6a`)
- File: `udev/udev-block-add-change:58-64` (called at lines `87` and `97`), triggered by `udev/udev-qubes-block.rules:28-29` (`ACTION=="add|change", RUN+="/usr/lib/qubes/udev-block-add-change"`)

```bash
refresh_another() {
    # launch this script for other device
    local devpath=$1
    local launch_env=$(udevadm info -q all -x -p "$devpath" \
            | grep ^E: | cut -d ' ' -f 2- | tr ' ' ':')
    env -i PATH=$PATH $launch_env $0
}
```

## Data path from the other qube or untrusted media

1. `udev-block-add-change` runs as `root` under `systemd-udevd` in `dom0`, `sys-usb`, and every Linux qube/storage VM on every block `add`/`change` event.
2. When a partitioned block device (such as a USB mass-storage device, SD card, or loop device attached via `losetup -P` / `udisksctl loop-setup`) emits a partition uevent (`/sys$DEVPATH/partition` exists, line 85) or a device-mapper slave uevent (line 96), the script calls `refresh_another` on the parent disk.
3. `refresh_another()` reads all `E: KEY=VALUE` udev properties of the parent device from `udevadm info -q all -x`, replaces only ASCII space (`0x20`) with `:`, and passes `$launch_env` **unquoted** to `env -i PATH=$PATH $launch_env $0`.
4. Bash splits unquoted `$launch_env` using default `IFS` (`<space><tab><newline>`) and performs glob expansion. Any `E:` property value containing a literal TAB (`\x09`) splits into a separate argument to `env` that lacks `=`. GNU `env` treats the first non-`KEY=VALUE` argument as the executable to invoke as `root` instead of `$0`.
5. Note on property sources: we verified that `blkid -p -o udev` replaces `\t` with `_` in `ID_FS_LABEL`, whereas systemd's loop rule populates unescaped `E: ID_LOOP_BACKING_FILENAME` alongside `ID_LOOP_BACKING_FILENAME_ENC` (from `lo_file_name` / backing file path). Other udev helpers (`usb_id`, `scsi_id`, `ata_id`, `dmsetup`) should be tested on a live Qubes 4.3 system to check whether any of them preserve `\x09` from physical/USB/SCSI strings.

## Threat-model placement

- **Attacker & controlled input:**
  1. An untrusted qube sending a disk image whose filename contains `\t` (e.g., via `qubes.Filecopy --allow-all-names` or inside an archive) that a user or tool attaches as a partitioned loop device in a higher-trust storage VM or `dom0`.
  2. A malicious USB mass-storage / SD / block device attached to `sys-usb` (or `dom0` without `sys-usb`) if any non-`blkid` udev helper preserves `\x09` in an `E:` property.
  3. An unprivileged local user in a hardened non-passwordless-sudo qube (e.g., Kicksecure `user-sysmaint-split`) using `udisksctl loop-setup` on a partitioned image with `\t` in its path.
- **Boundary crossed:** Untrusted disk image / USB device (or unprivileged VM user) -> `root` inside `sys-usb`, storage qube, or `dom0` (`udevd`).
- **Precondition:** A udev `E:` property on a parent block device (with at least one partition or dm slave) retains a literal `\x09` in `udevadm info -q all -x` output.

## Minimal defensive reproduction idea

1. In a throwaway Fedora/Debian Qubes VM (never on shared host `dom0`), create a small partitioned raw image whose filename contains a literal TAB character (e.g., `disk$'\t'/bin/true.img`) and attach it with `losetup -fP`.
2. Inspect `udevadm info -q all -x -p /sys/class/block/loopX` to confirm whether `E: ID_LOOP_BACKING_FILENAME` preserves the literal TAB byte.
3. Also test USB/SCSI/dm properties (`ID_MODEL`, `ID_VENDOR`, `ID_SERIAL`, `DM_NAME`) under real `systemd-udevd` in the throwaway VM to determine whether a USB/block device alone (without a loop filename) can inject a TAB.
4. Defensive fix direction (for a Claude writer lane): read `udevadm info -q property -p "$devpath"` line-by-line into a bash array (`mapfile -t launch_env < <(...)`) and invoke `env -i PATH="$PATH" "${launch_env[@]}" "$0"` (or validate `KEY=VALUE` format and pass `--` before `"$0"`), and quote all `$DEVPATH`/`$parent`/`$dev` expansions throughout `udev-block-add-change`.
