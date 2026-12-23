# Bug-Class Audit Checklist: Q43-D-0090

Target chunk: `Q43-D-0090` (`tree r43`, class `R43D`, 410 lines, 27 functions)
Files:
- `qubes-core-agent-linux/init/functions:1-264`
- `qubes-core-agent-linux/init/setup-rw.sh:1-96`
- `qubes-core-agent-linux/init/setup-rwdev.sh:1-50`

All three files are VM-side shell scripts installed in guest Linux qubes (`/usr/lib/qubes/init/`); none run in `dom0`.

## a. C memory & integer safety
- **Checked:** `init/functions:13,20` (`qsvc` countdown), `init/functions:104,113` (`umount_retry` countdown), `init/functions:158,160` (`get_prefix_from_subnet` arithmetic), `init/setup-rwdev.sh:10,16-18` (`private_size` calculation).
- **Result:** Clean. There is no C code in this chunk. Shell arithmetic in `get_prefix_from_subnet` (`init/functions:158,160`) evaluates only parameter string lengths (`${#1}`, `${#x}`), never expanding raw `$subnet` inside `$((...))`, and its sole caller (`network/setup-ip:101`) passes dom0-written `/qubes-netmask` or `/net-config/<MAC>/netmask`. `setup-rwdev.sh:16-18` multiplies `blockdev --getsz /dev/xvdb` by 512 in 64-bit shell arithmetic and clamps to `max_size=10485760` (10 MiB).

## b. Shared memory & double-fetch
- **Checked:** `init/functions:51,75,79,83,87,139` (QubesDB reads), `init/functions:14-22,63,94-97,121-122,207-252`, `setup-rw.sh:5-95`, `setup-rwdev.sh:12-49`.
- **Result:** Clean. No Xen grant rings, vchan rings, or X11 shared memory are touched. All QubesDB keys read (`/qubes-vm-type`, `/type`, `/qubes-vm-persistence`, `/qubes-vm-updateable`, `/qubes-mac`) are written by `dom0` for this VM only (`qubes-core-admin/qubes/vm/qubesvm.py:2788-2881`, `qubes/vm/dispvm.py:1014`, `qubes/ext/r3compatibility.py:61`); no peer qube, NetVM, USBVM, or stubdom can write to another VM's QubesDB. Early-boot filesystem operations run as `root` under `qubes-mount-dirs.service` (`Before=local-fs.target rw.mount usr-local.mount home.mount qubes-gui-agent.service`) before user sessions or `qubes-qrexec-agent.service` start.

## c. Path, filename & filesystem safety
- **Checked:** `init/functions:4-5,22,63,90-101,105-108,121-122,184-264`, `setup-rw.sh:3-96`, `setup-rwdev.sh:9-49`.
- **Result:** Clean against all Qubes OS cross-boundary trust boundaries.
  - `is_protected_file` (`init/functions:90-101`) uses `grep -Fxrq -- "${1}" "$pfilelist"` (`-r` does not follow symlinks inside the searched directory, `--` terminates options, and every caller passes a hardcoded `/etc/*` path).
  - `disable_persistent_home` / `disable_persistent_usrlocal` (`init/functions:256-264`) create hardcoded flag files under `/var/run/qubes/` during early boot (`qubes-mount-dirs.service`) on a fresh `/run` tmpfs before user processes start (even though `qubes-sysinit.sh:23-24` sets `/run/qubes` `0775 root:qubes`).
  - `setup-rw.sh` and `setup-rwdev.sh` act strictly on the VM's own `/dev/xvdb`, `/rw`, `/usr/local.orig`, `/home`, and `/var/lib/qubes/first-boot-completed`.
  - **Non-security / intra-VM observations (not cross-boundary defects under Qubes OS defaults):**
    1. `init/functions:244,249` (`initialize_home`): on a template switch where a user's UID or GID changes, `find "$home_root/$homedirwithouthome" -uid "$homedir_uid" -print0 | xargs -0 chown "$uid"` and `chgrp "$gid"` omit `-h` (`--no-dereference`), so a symlink inside `/rw/home/<user>` owned by the previous UID/GID would cause `chown`/`chgrp` to dereference the symlink onto rootfs files. Under Qubes OS defaults this does not cross a trust boundary: VM `user` and `root` share a trust domain (`qubes-core-agent-passwordless-root`), default Fedora/Debian templates share `1000:1000`, and `qubes.Filecopy` (`qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c:109`, `qubes-linux-utils/qrexec-lib/unpack.c:314-318`) rejects symlinks escaping `~/QubesIncoming/<vm>` unless `--allow-unsafe-symlinks` is explicitly enabled.
    2. `init/functions:227` (`initialize_home`): `mkdir "${enable_selinux+-Z}"` omits `:` (unlike `setup-rw.sh:78,81` which use `${enable_selinux:+-Z}`), so `-Z` is always passed when `enable_selinux=''` on non-SELinux systems (GNU coreutils `mkdir -Z` silently returns 0 without SELinux).
    3. `init/functions:213` (`initialize_home`): `awk -F : '/\/home/ ...'` matches `/home` in any `/etc/passwd` field and word-splits `getent passwd` output on whitespace; operates only on local `/etc/passwd`.

## d. Protocol framing & escaping
- **Checked:** `init/functions:34` (`systemd_version_changed`), `init/functions:97` (`is_protected_file`), `init/functions:131` (`get_iface_from_mac`), `init/functions:156-160` (`get_prefix_from_subnet`), `init/functions:213-218` (`initialize_home`).
- **Result:** Clean. No wire protocol, Assuan, XML, desktop-entry, or X11 framing exists here. `is_protected_file` uses `grep -Fx --` (fixed string, whole line, option terminator). `get_iface_from_mac` passes dom0-validated hex:colon `/qubes-mac` (`qubes-core-admin/qubes/vm/mix/net.py:39-46`) to `grep -i "$mac"`. `systemd_version_changed` (`init/functions:34`) omits `-F` on local `systemctl --version` output, but has zero callers across `r43`/`r44` and shipped templates.

## e. Command & option injection (Shell/C/Python)
- **Checked:** Every variable expansion and command invocation in `init/functions:1-264`, `setup-rw.sh:1-96`, `setup-rwdev.sh:1-50`.
- **Result:** Clean. No `eval`, `sh -c`, backticks, or untrusted argument expansion occurs. All parameter references (`$1`, `$iface`, `$mac`, `$subnet`, `$home_root`, `$mode`, `$uid`, `$gid`, `$homedirwithouthome`, `$dev`, `$journal`, `$content`) are quoted where word-splitting/globbing would matter.
  - **Non-security robustness notes:**
    - `init/functions:105-108` (`umount_retry`) omits `--` before `"$1"` (unreachable; zero callers in `r43`/`r44`).
    - `init/functions:160` (`get_prefix_from_subnet`) sets `prefix` without `local` (benign because sole caller `network/setup-ip:101` runs inside `$(...)`).
    - `setup-rwdev.sh:29` quotes `"$journal"` (`"-O ^has_journal"` / `"-O has_journal"`), passing a single argv with a leading space in the `-O` optarg to `mkfs.ext4` (static constant, tolerated by `e2fsprogs`).
    - `setup-rwdev.sh:17,20` leaves `$private_size` unquoted, but line 16 enforces an integer value from `$(( ... ))` clamped to `10485760`.

## f. Policy, authorization & state machine
- **Checked:** `init/functions:7-23` (`qsvc`), `init/functions:50-88` (VM type/persistence/custom-persist predicates), `init/functions:90-101` (`is_protected_file`), `init/functions:136-152` (`get_qubes_managed_iface`), and callers `qubes-rpc/qubes.WaitForNetworkUplink`, `qubes-rpc/prepare-suspend`, `vm-systemd/{mount-dirs.sh,qubes-early-vm-config.sh,bind-dirs.sh,misc-post.sh,qubes-sysinit.sh}`.
- **Result:** Clean against cross-boundary trust boundaries.
  - `qsvc` and `is_custom_persist_enabled` rely on root-owned `/var/run/qubes-service/*` populated by `qubes-sysinit.sh:55-65` from dom0 QubesDB with regex allowlist `^([[:alnum:]_][[:alnum:]._-]*)\ =\ ([01])$`. All systemd callers of `is_custom_persist_enabled` are ordered after `qubes-sysinit.service`.
  - `qubes.WaitForNetworkUplink` is invoked only by dom0 (`qubes-core-admin/qubes/vm/mix/net.py:396`) and is not exposed to peer qubes in default qrexec policy.
  - **Non-default / intra-VM note:** `is_protected_file` (`init/functions:93`) still consults `/rw/config/protected-files.d` when opt-in `custom-persist` is enabled (unlike `bind-dirs.sh`, `qubes-early-vm-config.sh`, `misc-post.sh`, `firewall.py`, and `prepare-suspend`). Because `custom-persist` is opt-in, writing `/rw/config/protected-files.d` requires prior root in the same VM (which already controls `/dev/xvdb`), and `is_protected_file` only skips updating `/etc/resolv.conf`, `/etc/hostname`, and `/etc/timezone` without executing code, this is not a cross-boundary vulnerability under Qubes OS defaults.

## g. Network & firewall
- **Checked:** `init/functions:118-167` (`get_mac_from_iface`, `get_iface_from_mac`, `get_qubes_managed_iface`, `get_prefix_from_subnet`), callers `network/setup-ip:101,208`, `vm-systemd/network-uplink-wait.sh:9`, `qubes-rpc/qubes.WaitForNetworkUplink:7`, `network/udev-qubes-network.rules`, and `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:807`.
- **Result:** Clean. This chunk defines no nftables/iptables rules or forwarding paths.
  - **Bidirectional / USBVM analysis:**
    - In `sys-net`, `netvm=None` so `/qubes-mac` is absent and `get_qubes_managed_iface` returns empty immediately (`init/functions:139-143`).
    - In `sys-firewall` (ProxyVM) and AppVMs, neither downstream qubes (`vifX.Y` interfaces created by dom0 with MAC `fe:ff:ff:ff:ff:ff`) nor upstream NetVMs can create local interfaces or inject strings into `ip -o link` output.
    - `udev-qubes-network.rules` triggers `qubes-network-uplink@%k.service` (`setup-ip`) strictly on `SUBSYSTEMS=="xen", KERNEL=="eth*", DRIVERS=="vif"` without calling `get_qubes_managed_iface`.
    - Although Qubes VMs share default MAC `00:16:3e:5e:6c:00` (`qubes-core-admin/qubes/vm/mix/net.py:131`) and `get_iface_from_mac` (`init/functions:131`) does not filter for Xen `vif` devices or cap output to one line, boot-time `qubes-network-uplink.service` (`Before=network.target`) runs before `qubes-qrexec-agent.service` and dom0's `domain-start` USB auto-attach (`core3ext.py:807`). A compromised `sys-usb` presenting a spoofed USB NIC only after user-approved runtime USB attach cannot hijack boot uplink setup and at most causes multi-line `iface` failure (exit 3) if a deferred-netvm `qubes.WaitForNetworkUplink` later occurs (while an attached USB device from a compromised `sys-usb` already has direct USB-bus access to the AppVM).

## h. Error paths & resource exhaustion
- **Checked:** `init/functions:13-21` (`qsvc`), `init/functions:104-114` (`umount_retry`), `init/functions:231-237,244-252` (`initialize_home`), `setup-rw.sh:10-15,26`, `setup-rwdev.sh:7,10,16-49`.
- **Result:** Clean. Polling/retry loops are bounded (`qsvc` max 10s, `umount_retry` max 6 iterations). `setup-rwdev.sh` bounds zero-scanning to 10 MiB (`cmp --bytes`), aborts on `mkfs.ext4`/`tune2fs` failure, and logs `fsck.ext4 -p` non-zero exit codes without bricking boot. `initialize_home` waits on all spawned child PIDs per entry. No untrusted qube can induce unbounded memory, CPU, FD, or lock consumption via any function in this chunk.

## i. Historical QSB & duplicate check
- **Checked:** `/srv/lanes/qubeswave/history.tsv` (all 635 rows), `/srv/lanes/qubeswave/ref/tracker/`, `trees/r43` vs `trees/r44` diffs, and `qubesidx.py similar`/`query` hits on `initialize_home` and `get_iface_from_mac`.
- **Result:** Clean.
  - 14 QSBs in `history.tsv` mention `qubes-core-agent-linux` (`QSB-001`, `QSB-009`, `QSB-014`–`QSB-021`, `QSB-038`, `QSB-056`, `QSB-118`, `QSB-119`), none involving `init/functions`, `init/setup-rw.sh`, or `init/setup-rwdev.sh`.
  - The only matching history entry in this area is non-security PR `QubesOS/qubes-core-agent-linux#709` (`mount-dirs: do not reload systemd configuration`, modifying `vm-systemd/mount-dirs.sh`).
  - `r43` vs `r44` diff adds only ephemeral-storage snapshot support (`has_ephemeral_storage`, `private_device`, `setup_private_snapshot` in `init/functions`, and `dev=$(private_device)` in `setup-rw.sh`/`setup-rwdev.sh`); no security fix in `r44` is missing from `r43` in this chunk.
