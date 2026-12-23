# Q44-S-0027 Whole-Chunk Bug-Class Sweep

Chunk: `Q44-S-0027` (`r44`, class `S`, 523 lines, 34 functions across 7 shell scripts under `qubes-core-agent-linux/init/`).
All 7 files execute inside Linux guest qubes (mostly as early-boot guest `root` before `qubes-qrexec-agent.service` and user sessions start) and consume dom0-populated QubesDB keys and root-owned local configuration.

## a. C memory & integer safety
- **Checked:** All 7 files in `Q44-S-0027` are POSIX `sh` / `bash` scripts; no C code is present. Inspected all shell integer arithmetic:
  - `init/functions:20,114,147` (bounded loop counters in `qsvc`, `setup_private_snapshot`, `umount_retry`);
  - `init/functions:191-194` (`get_prefix_from_subnet` CIDR bit calculation using string lengths and literal factor `*2`/`/4`);
  - `init/resize-rootfs-if-needed.sh:18,26,28,30` (`ext4_block_count * ext4_block_size / 512`, `rootfs_size + boot_data_size + size_margin`);
  - `init/setup-rwdev.sh:19-21` (`$(blockdev --getsz "$dev") * 512`, capped at `max_size=10485760`).
- **Found:** No integer overflow/truncation or memory safety issues reachable by an untrusted qube. All numeric values come from local kernel block devices, dom0 QubesDB, or hardcoded constants.

## b. Shared memory & double-fetch
- **Checked:** No vchan, Xen grant ring, or X11 SHM handling exists in this chunk. Inspected QubesDB reads and filesystem check-then-use sequences:
  - QubesDB reads: `init/functions:51,75,79,83,89,121,173` (all keys are populated by trusted dom0 in `qubes-core-admin`);
  - Device/mount checks: `init/functions:105-117` (`/dev/mapper/snapshot-private` and `/dev/xvde` wait loop), `init/setup-rw.sh:9,25,79,93-99` (`/rw`, `/rw/config`, `/rw/usrlocal`, `/home`), `init/setup-rwdev.sh:15-52` (`cmp` + `blkid` + `mkfs.ext4`), `init/functions:14-22` (`/var/run/qubes-service-environment` wait loop), `init/functions:241-286` (`initialize_home` directory creation and ownership adjustment).
- **Found:** No cross-boundary shared-memory or double-fetch defects. All early-boot filesystem checks run as guest root before `qubes-qrexec-agent.service` and user sessions start.

## c. Path, filename & filesystem safety
- **Checked:**
  - `init/control-printer-icon.sh:7-14`: hardcoded `/etc/xdg/autostart/print-applet.desktop`;
  - `init/functions:127-131` (`is_protected_file`): searches root-owned `/etc/qubes/protected-files.d` and `/rw/config/protected-files.d` with `grep -Fxrq -- "${1}" "$pfilelist"`;
  - `init/functions:155-156` (`get_mac_from_iface`): reads `/sys/class/net/$iface/address` for kernel-named Xen interfaces;
  - `init/functions:221-286` (`initialize_home`): validates `home_root` starts with `/` and `mode` is `unconditionally` or `ifneeded`, uses `--` in `mkdir`, copies `/etc/skel`, and adjusts UID/GID on template switch;
  - `init/relabel-root.sh:6-8`: `setfiles -r /mnt -- "/etc/selinux/$SELINUXTYPE/contexts/files/file_contexts" /mnt`;
  - `init/relabel-rw.sh:8-11`: `restorecon -R /rw` (uses `lsetfilecon` without dereferencing symlinks) and `touch "--reference=$ctx_file" /rw/.autorelabel`;
  - `init/setup-rw.sh:22-99`: root-owned `/rw`, `/rw/config/*`, `/rw/usrlocal`, `/home`, `/var/lib/qubes/first-boot-completed`, using `--` for `cp`/`mkdir`;
  - `init/setup-rwdev.sh:15-51`: fixed block device path from `private_device()`.
- **Found:** No cross-boundary security defects. Two non-security / intra-VM observations were evaluated and excluded:
  1. `init/functions:278,283` (`initialize_home`): `find "$home_root/$homedirwithouthome" -uid "$homedir_uid" -print0 | xargs -0 chown "$uid"` (and `chgrp "$gid"`) omits `-h` (`--no-dereference`), so a symlink inside `/rw/home/<user>` would be followed if a template switch changed the user's numeric UID/GID. Checked whether an untrusted peer qube could plant an external symlink via `qubes.Filecopy`: `qubes-linux-utils/qrexec-lib/unpack.c` / `pure.h` rejects absolute and `..`-escaping symlinks, so peer qubes cannot plant targets outside `QubesIncoming`. A local user planting a symlink inside their own VM is intra-VM user-to-root (outside the Qubes OS threat model, and default templates grant passwordless root).
  2. `init/functions:261`: `mkdir "${enable_selinux+-Z}"` uses `+` instead of `:+` while line 239 sets `enable_selinux=''` on non-SELinux systems (unlike `init/setup-rw.sh:82,85` which use `${enable_selinux:+-Z}`). Purely local/functional quirk.

## d. Protocol framing & escaping
- **Checked:**
  - `init/control-printer-icon.sh:10,13`: static `sed -i` patterns with no dynamic interpolation (functional note: line 13 inserts `NotShowIn=QUBES;` whereas line 10 removes `;QUBES`, leaving `QUBES;` if re-enabled; intra-VM functional only);
  - `init/functions:34`: `dmesg | grep -q "$systemd_pkg_version running in system mode."` (unreachable: zero callers in `r44`);
  - `init/functions:131`: `grep -Fxrq` fixed-string whole-line match;
  - `init/functions:165`: `ip -o link | grep -i "$mac"` (`$mac` validated by dom0 `qubes/vm/mix/net.py:38-46` as `([0-9a-f]{2}:){5}[0-9a-f]{2}`);
  - `init/functions:247`: `getent passwd | awk -F : '/\/home/ { ... }'` (matches `/home` anywhere in `/etc/passwd` line rather than only field 6; template/root-owned `/etc/passwd` only, not cross-boundary);
  - `init/resize-rootfs-if-needed.sh:24-25`: `dumpe2fs` anchored `^Block count:` / `^Block size:` parsing.
- **Found:** No cross-boundary protocol framing or escaping vulnerabilities.

## e. Command & option injection (Shell/C/Python)
- **Checked:** Audited every variable expansion, command substitution, sourcing statement, option flag, and external command invocation across all 523 lines.
  - All callers of `qsvc` pass hardcoded service literals (including `vm-init.d/qubes-core:19-20` over literal `cups ntpd`), and `init/functions:22` quotes `"$1"`.
  - `init/relabel-root.sh:4` and `init/relabel-rw.sh:6` source root-owned `/etc/selinux/config` during early boot before qrexec/user sessions.
  - `init/functions:116-117` (`setup_private_snapshot`) passes fixed dm name `snapshot-private` and `$(blockdev --getsz /dev/xvdb)` inside double quotes.
  - `init/setup-rwdev.sh:20,23` uses unquoted `$private_size` (always integer from arithmetic expansion line 19/21); line 32 passes quoted `"$journal"` (`-O ^has_journal` or `-O has_journal`, fixed literals).
  - `init/functions:191-194` (`get_prefix_from_subnet`) quotes `"$3"` in parameter stripping and evaluates only length/integer arithmetic inside `$(( ... ))`.
- **Found:** No command or option injection reachable across a trust boundary.

## f. Policy, authorization & state machine
- **Checked:**
  - Verified provenance of all QubesDB keys read in `init/functions` (`/qubes-vm-type`, `/type`, `/qubes-vm-persistence`, `/qubes-ephemeral-storage`, `/qubes-vm-updateable`, `/qubes-mac`, `/qubes-netmask`, `/qubes-service/*`): all are written by trusted dom0 (`qubes-core-admin/qubes/vm/qubesvm.py`, `dispvm.py`).
  - Verified R4.4 ephemeral storage state machine (`init/functions:86-118`, `init/setup-rwdev.sh:7-12`, `init/setup-rw.sh:7`, `vm-systemd/mount-dirs.sh:7-15`, `qubes-core-admin/qubes/vm/dispvm.py:480-540,1228-1229`, `qubes-linux-utils/udev/udev-qubes-block.rules:21`): dom0 sets `xvdb` read-only (`rw=False`), attaches encrypted ephemeral `xvde`, and writes `/qubes-ephemeral-storage=1`. Inside the guest, `setup_private_snapshot` uses dm-snapshot non-persistent mode (`N`), and `setup-rwdev.sh` + `mount-dirs.sh` run with `set -e` so failure to find `/dev/xvde` or create `snapshot-private` fails closed without falling back to `/dev/xvdb`. `snapshot-private` matches `ENV{DM_NAME}=="snapshot-*"` in `udev-qubes-block.rules:21`, preventing accidental export to dom0.
  - Checked `qsvc` timeout (`init/functions:13-22`): 10s wait for `/var/run/qubes-service-environment`; systemd services order `After=qubes-sysinit.service`.
- **Found:** No policy, authorization, or state-machine bypasses.

## g. Network & firewall
- **Checked:** `get_mac_from_iface` (`init/functions:152-159`), `get_iface_from_mac` (`init/functions:161-168`), `get_qubes_managed_iface` (`init/functions:170-186`), `get_prefix_from_subnet` (`init/functions:189-201`), and callers `network/setup-ip`, `network/udev-qubes-network.rules`, `vm-systemd/network-uplink-wait.sh`, `qubes-rpc/qubes.WaitForNetworkUplink`, `qubes-core-admin/qubes/vm/mix/net.py`.
- **Found:** No cross-boundary security vulnerability under Qubes OS defaults. Evaluated a non-default robustness issue in `get_iface_from_mac` (`init/functions:165`): it runs `ip -o link | grep -i "$mac"` without restricting to Xen `vif` interfaces or `link/ether` or limiting to one line, while default networked Qubes VMs share the hardcoded MAC `00:16:3e:5e:6c:00` (`qubes/vm/mix/net.py:127`). Under Qubes defaults this is not exploitable across trust boundaries because:
  1. `sys-net` and `sys-usb` have `netvm=None`, so `/qubes-mac` is unset and `get_qubes_managed_iface` returns immediately at line 174;
  2. `udev-qubes-network.rules` only starts `qubes-network-uplink@%k.service` (`setup-ip`) for `SUBSYSTEMS=="xen", KERNEL=="eth*", DRIVERS=="vif"`;
  3. On networked AppVMs/ProxyVMs (`work`, `sys-firewall`), `eth0` is attached in Xen domain XML at boot prior to `qubes-qrexec-agent.service` (`qubes-app-linux-usb-proxy` auto-attach), and downstream `vif` interfaces in `sys-firewall` carry dom0-assigned MAC `fe:ff:ff:ff:ff:ff`;
  4. `qubes.WaitForNetworkUplink` is dom0-only (deferred netvm) and only checks unit/link state rather than configuring an interface.

## h. Error paths & resource exhaustion
- **Checked:**
  - Wait loops: `init/functions:13-21` (`qsvc`, max 10s), `init/functions:104-115` (`setup_private_snapshot`, max 10s), `init/functions:138-149` (`umount_retry`, max 5 retries, unreachable);
  - Disk scan bound: `init/setup-rwdev.sh:13,19-23` caps zero-check at 10 MiB;
  - Non-fatal error handling: `init/setup-rw.sh:14-18` (`resize2fs`), `init/setup-rwdev.sh:47-52` (`fsck.ext4`) log failures cleanly without exposing untrusted input;
  - Background job cleanup: `init/functions:265-286` (`initialize_home`) waits on all spawned PIDs before returning.
- **Found:** No untrusted-qube-triggerable resource exhaustion or partial-state security flaw.

## i. Historical QSB & duplicate check
- **Checked:** Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for all 7 filenames and key functions, and diffed `r43` vs `r44` across all 7 files.
- **Found:**
  - `r43` vs `r44` delta: `control-printer-icon.sh`, `relabel-root.sh`, `relabel-rw.sh`, and `resize-rootfs-if-needed.sh` are byte-identical; `functions`, `setup-rw.sh`, and `setup-rwdev.sh` differ only by the new R4.4 `ephemeral-storage` helpers (`has_ephemeral_storage`, `private_device`, `setup_private_snapshot`) and their call sites.
  - No historical QSBs target `qubes-core-agent-linux/init/*`. Related non-security open PRs in `history.tsv` are `QubesOS/qubes-core-agent-linux#707` (printer applet startup) and `#709` (`mount-dirs` daemon-reload).
