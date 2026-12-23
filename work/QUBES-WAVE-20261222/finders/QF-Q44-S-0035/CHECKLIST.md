# Whole-Chunk Security Sweep Checklist: Q44-S-0035

Scope: 11 shell scripts (568 lines, 23 functions) in `qubes-core-agent-linux/vm-systemd/` (`r44` tree, compared with `r43`).
Threat model evaluated: `guest -> dom0`, `guest -> GuiVM`, `guest -> VaultVM`, `USBVM -> dom0`, `AppVM -> NetVM/ProxyVM` (and upstream NetVM -> downstream AppVM), `guest -> stubdom`, and `cross-qube RPC`.

## (a) C Memory & Integer Safety
- Checked: All 11 files in `Q44-S-0035` (`bind-dirs.sh`, `misc-post-stop.sh`, `misc-post.sh`, `mount-dirs.sh`, `network-proxy-setup.sh`, `network-proxy-stop.sh`, `network-uplink-wait.sh`, `qubes-early-vm-config.sh`, `qubes-random-seed.sh`, `qubes-sysinit.sh`, `setup-minimal-vm`).
- Finding: Not applicable to source code in this chunk (100% POSIX `sh` / `bash` shell scripts; zero C/C++ code). Arithmetic in bash (`bind-dirs.sh:82,143,145`) operates on bounded internal counters (`symlink_level_counter <= 10`, recursion `depth <= 100`). Clean.

## (b) Shared Memory & Double-Fetch
- Checked: QubesDB reads (`bind-dirs.sh:177-227`, `misc-post-stop.sh:3`, `mount-dirs.sh:27-30`, `network-proxy-setup.sh:8,21`, `network-uplink-wait.sh:9` via `init/functions:173`, `qubes-early-vm-config.sh:22,42`, `qubes-random-seed.sh:2`, `qubes-sysinit.sh:31,58,72`) and sysfs reads (`qubes-sysinit.sh:43-52`).
- Finding: Every QubesDB key consumed by these scripts (`/qubes-vm-persistence`, `/persist/*`, `/default-user`, `/qubes-ephemeral-storage`, `/qubes-netvm-network`, `/qubes-netvm-gateway6`, `/qubes-mac`, `/name`, `/qubes-timezone`, `/qubes-random-seed`, `/qubes-vm-type`, `/qubes-service/*`) is written by trusted dom0 (`qubesd` / `qubes/vm/qubesvm.py`, `qubes/ext/services.py`, `qubes/ext/custom_persist.py`) into the VM-private QubesDB before or during early boot. Verified in `qubes/ext/services.py:224-265` and `qubes/ext/core_features.py:31-166` that TemplateBasedVMs cannot write any of these keys via `qubes.FeaturesRequest`. No Xen grant rings, X11 SHM, or cross-domain double-fetch surfaces exist in this chunk. Clean.

## (c) Path, Filename & Filesystem Safety
- Checked:
  - `bind-dirs.sh:79-134` (`realpath`, `umount`, `mk_parent_dirs`, `touch`, `cp --archive --recursive`, `mount --bind`) and `bind-dirs.sh:191-226` (`custom-persist` pre-creation `mk_parent_dirs`, `touch`, `chown`, `chmod`).
  - `misc-post-stop.sh:3-15` (`/home/$USERNAME/QubesIncoming` cleanup via `find ... -mindepth 1 -maxdepth 1 -type f|d -empty -delete`).
  - `misc-post.sh:14-20` (`/rw/config/rc.local*` execution).
  - `mount-dirs.sh:9-48` (`/rw`, `/home`, `/usr/local` mounting and `initialize_home`).
  - `qubes-early-vm-config.sh:11-52` (`/rw/config/rc.local-early*`, `/etc/hostname`, `/etc/hosts`, `/etc/localtime`, `/etc/timezone`, `/etc/sysconfig/clock`).
  - `qubes-sysinit.sh:23-25,67-84` (`/run/qubes` `0775` group `qubes`, `/run/qubes-service` `0755` `root:root`, regex-validated service marker `touch`/`rm -f`).
  - `setup-minimal-vm:37-42` (`ln -nsf /dev/null /run/systemd/zram-generator.conf`).
- Finding: No cross-boundary security issue under Qubes OS defaults.
  - For `misc-post-stop.sh:12-15`: `qfile-unpacker` (`qubes-rpc/qfile-unpacker.c:28`) only unpacks peer-qube files inside `/home/$USERNAME/QubesIncoming/$QREXEC_REMOTE_DOMAIN/` (depth >= 2). `find` runs without `-L`/`-H` (does not follow symlinks) and is bounded to `-mindepth 1 -maxdepth 1 -empty`, so peer qubes via `qubes.Filecopy` cannot inject symlinks or redirect deletions.
  - Non-lead intra-VM hardening note (outside Qubes cross-boundary threat model and non-default): when opt-in `service.custom-persist` is enabled AND `qubes-core-agent-passwordless-root` is removed, `bind-dirs.sh:197-223` runs before `init()` creates `/rw/bind-dirs` (line 229), so `mk_parent_dirs` (`bind-dirs.sh:204,212`) creates `/rw/bind-dirs` or `/rw/home` and `/rw/home/user` owned by `$owner:$group` (e.g. `user:user`) under world-traversable `/rw` (`0755`). In addition, `bind-dirs.sh:197` checks `! [ -e "$rw_path" ]` (which follows symlinks and is true for a dangling symlink), so `user` inside that VM could replace a `file:` target under `/rw/home/user/` with a dangling symlink (e.g. to `/etc/ld.so.preload`) causing root on next boot to `touch`, `chown`, and `chmod` the rootfs target, or swap sibling root-owned `/rw/bind-dirs/` entries. Because this is strictly intra-VM (`user -> root` inside one qube, where default Qubes templates ship passwordless root and `custom-persist` is off by default), it is not a cross-boundary security lead.

## (d) Protocol Framing & Escaping
- Checked:
  - `bind-dirs.sh:178-192,226` (QubesDB `/persist/` `key = value` parsing and `:`-delimited metadata extraction).
  - `mount-dirs.sh:27-30` (QubesDB `/persist/` regex match for `= /home$` and `= /usr/local$`).
  - `qubes-early-vm-config.sh:35-36` (`sed -i` substitution of `${name}` into `/etc/hosts` and `ln -sf ../usr/share/zoneinfo/"$timezone"` at line 44).
  - `qubes-sysinit.sh:71-81` (`qubesdb-multiread /qubes-service/` parsing with anchored regex `^([[:alnum:]_][[:alnum:]._-]*)\ =\ ([01])$`).
  - `qubes-random-seed.sh:2` (base64 seed piped directly to `/dev/urandom`).
- Finding: No cross-boundary escaping/framing defect. Dom0 validates VM names via `validate_name` (`qubes/vm/__init__.py:44`), `/persist/` entries via `CustomPersist._check_value` (`qubes/ext/custom_persist.py:61-87`), and `/qubes-service/` via `ServicesExtension` (`qubes/ext/services.py:86-152`), and `qubes-sysinit.sh:75` re-enforces strict character allowlisting before file creation/removal.
- Minor functional note (non-security): `mount-dirs.sh:28-29` matches literal `= /home$` and `= /usr/local$` while `bind-dirs.sh:226` skips `^(/home|/usr/local)$` after stripping `dir:owner:group:mode:`, so metadata-prefixed `/persist/` entries targeting `/home` or `/usr/local` are ignored by both scripts.

## (e) Command & Option Injection (Shell/C/Python)
- Checked: Every variable expansion, command substitution, `source`, `eval`, `sed`, `find`, `mount`, `chown`, `chmod`, `systemctl`, and `for` loop across all 11 scripts:
  - `bind-dirs.sh:44,62,84,99,108,112,114,124-125,134,145-147,171-173,183-187,209,221-222` (quoted paths; intentional SC2046 word splitting of numeric `%u %g` from `stat` at lines 108 and 112; `source "$file_name"` at line 173 restricted to template/local `.conf` files and skips `/rw/config/qubes-bind-dirs.d` when `custom-persist` is enabled).
  - `misc-post-stop.sh:3-4,12-14` (`INCOMING_DIR` quoted; `USERNAME` from dom0 `/default-user`).
  - `misc-post.sh:16-18` (`"${rc}"` quoted; local `/rw/config/rc.local*` skipped under `custom-persist`).
  - `mount-dirs.sh:11,36,41` (quoted `$(private_device)`).
  - `network-proxy-setup.sh:17` (`"${modprobe_fail_cmd}"` is readonly `'true'` or `'false'`).
  - `network-uplink-wait.sh:9-15` (`QUBES_MANAGED_IFACE` quoted; sourced from dom0 `/qubes-mac` via `init/functions:170-186`).
  - `qubes-early-vm-config.sh:12-16,25,27-28,35-36,44-50` (quoted variables; dom0 `/name` and `/qubes-timezone`).
  - `qubes-sysinit.sh:2,23,43-53,67-69,71-81` (globbing check: `r44` changed `set -euf` to `set -eu` at line 2 so `/sys/bus/pci/devices/*` expands at line 43, leaving `for i in $services` at line 73 without `noglob`; however `$services` comes only from dom0 `/qubes-service/`, lines contain ` = [01]`, and line 75 regex rejects any glob characters).
  - `setup-minimal-vm:31-32,37-42,46` (only hardcoded arguments).
- Finding: No cross-boundary command or option injection. Clean.

## (f) Policy, Authorization & State Machine
- Checked:
  - `qubes-sysinit.sh:8-85` (service flag initialization, VM type and persistence marker files, `software-rendering` PCI GPU detection, `/run/qubes-service-environment` readiness sentinel).
  - `bind-dirs.sh:159-229` and `mount-dirs.sh:17-50` (`custom-persist` state transitions, disabling `/home`, `/usr/local`, `/rw/config/qubes-bind-dirs.d`, `/rw/config/rc.local*`, `/rw/config/rc.local-early*`).
  - `qubes-early-vm-config.sh:11-52` (`custom-persist` skip of `rc.local-early*`, `is_protected_file` checks).
  - `setup-minimal-vm:20-58` (`minimal-netvm` / `minimal-usbvm` runtime masking and sysctl application).
  - `qubes-random-seed.sh:2` (one-shot seed consumption and `qubesdb-rm` cleanup).
- Finding: No cross-boundary authorization or policy bypass. Minor intra-VM consistency note: `qubes-early-vm-config.sh:21,41` calls `is_protected_file` (`init/functions:124-135`), which still reads `/rw/config/protected-files.d` even when `custom-persist` is enabled (only suppresses hostname/timezone overwrite in that VM, no cross-boundary impact). Clean.

## (g) Network & Firewall
- Checked both directions (downstream AppVM -> NetVM/ProxyVM on `vif+` and upstream NetVM -> downstream AppVM on uplink) and lifecycle ordering for `network-proxy-setup.sh:1-25`, `network-proxy-stop.sh:1-7`, and `network-uplink-wait.sh:1-16`, cross-checked against `qubes-network.service`, `qubes-firewall.service`, `qubes-iptables.service`, `qubes-antispoof.service`, `qubes-network-uplink.service`, `qubes-network-uplink@.service`, `network/qubes-ipv4.nft`, `network/qubes-ipv6.nft`, `network/qubes-ipv6-disabled.nft`, `network/qubes-antispoof.nft`, and `network/qubes-setup-dnat-to-ns`:
  - Startup ordering: `qubes-antispoof.service` -> `qubes-iptables.service` -> `qubes-firewall.service` (`Before=qubes-network.service`, `Type=notify-reload`) -> `qubes-network.service` (`network-proxy-setup.sh` sets `ip_forward=1`, and `ipv6/conf/all/forwarding=1` only when dom0 `/qubes-netvm-gateway6` is non-empty).
  - Shutdown ordering: systemd reverses `Before=qubes-network.service`, so `network-proxy-stop.sh` disables IPv4 and IPv6 forwarding (`0`) before `qubes-firewall.service` removes its tables.
  - IPv4/IPv6 symmetry: `network-proxy-setup.sh:19-24` enables IPv4 forwarding when `/qubes-netvm-network` is set and IPv6 forwarding strictly when `/qubes-netvm-gateway6` is set; `network-proxy-stop.sh:3-7` disables both.
  - Uplink waiting (`network-uplink-wait.sh:9-15`): waits only on the interface matching dom0 `/qubes-mac` (`sys-net` has no `/qubes-mac`; downstream `vif*` backend MACs in `sys-firewall` are fixed `fe:ff:ff:ff:ff:ff` and not guest-controlled).
  - Known fail-open edge case on internal service failure: because `qubes-network.service` has ordering (`After`) but not `Requires=qubes-firewall.service`, if `qubes-firewall.service` fails internally on startup before creating its drop-by-default `qubes-firewall` nftables table, `network-proxy-setup.sh` still sets `ip_forward=1` while `qubes-ipv4.nft` forward chain has `policy accept`. Already audited in `AUDIT:exp-11352-order-2026-12-14` and `proofs/QubesOS__qubes-core-agent-linux__forwarding-waits-for-firewall/` (tracked upstream in `QubesOS/qubes-issues#2248`), which confirmed no downstream qube can trigger `qubes-firewall` failure before `READY`; thus rated `bug:low`, not a cross-boundary vulnerability triggered by an untrusted qube.
- Finding: No new cross-boundary network or firewall defect in this chunk. Clean.

## (h) Error Paths & Resource Exhaustion
- Checked:
  - `bind-dirs.sh:1,82-92,143` (`set -e`, bounded symlink resolution `<= 10`, bounded recursion `<= 100`).
  - `mount-dirs.sh:7` (`set -e`; `systemctl daemon-reload || exit 0` at line 50).
  - `network-proxy-setup.sh:1,11-18` (no `set -e`, so `readonly modprobe_fail_cmd='false'` at line 14 does not abort the script if `modprobe` fails at line 17, nor does a `qubes-setup-dnat-to-ns` failure at line 18; reliability quirk only, no untrusted trigger).
  - `qubes-sysinit.sh:2,16-18,38,63,72` (`set -eu`, xenbus wait loop, explicit fail on invalid VM type/persistence; `qubesdb-multiread /qubes-service/` returns 0 even when empty and dom0 always populates `/qubes-service/meminfo-writer`).
  - `setup-minimal-vm:45-47` (`udevadm control --children-max=2` mitigates udev worker RAM exhaustion in minimal NetVM/USBVM).
  - `qubes-random-seed.sh:2` (removes `/qubes-random-seed` only on successful read/write via `&&`).
- Finding: No cross-boundary resource exhaustion or error-path vulnerability. Clean.

## (i) Historical QSB, Tracker & `r43` Delta Cross-Check
- Checked `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/r43-delta.tsv`, `/srv/lanes/qubeswave/ref/tracker/`, and `qubesidx.py` semantic/call-graph queries:
  - Historical QSBs on `qubes-core-agent-linux` (`QSB-001`, `QSB-009`, `QSB-014`, `QSB-038`, `QSB-056`, `QSB-118`, `QSB-119`): none target `vm-systemd/` scripts (`QSB-056` anti-spoofing is in `network/qubes-antispoof.nft` ordered before `network-proxy-setup.sh`; `QSB-014`/`QSB-118`/`QSB-119` are in `qubes-rpc/`).
  - Prior tracker/upstream items touching chunk files:
    - `QubesOS/qubes-core-agent-linux#709` (`perf:low`, open PR): removes `systemctl daemon-reload` from `mount-dirs.sh:50`.
    - `AUDIT:exp-11352-order-2026-12-14` & `proofs/QubesOS__qubes-core-agent-linux__forwarding-waits-for-firewall/` (`bug:low`, `QubesOS/qubes-issues#2248`): covers `network-proxy-setup.sh` enabling forwarding when `qubes-firewall.service` fails internally at boot.
    - `ADV:05-LOW-qubes-firewall-stop-and-restart-ip-leak` (`QubesOS/qubes-issues#11352`): covers manual stop/restart of `qubes-firewall`, not `network-proxy-stop.sh`.
    - `AUDIT:exp-u51-2026-12-14`: verified `bind-dirs.sh` and `custom-persist` behavior against docs.
  - `r43` vs `r44` delta check (verified with `diff -u` on all 11 scripts):
    - 8 scripts are byte-for-byte identical between `r43` and `r44`: `misc-post-stop.sh`, `misc-post.sh`, `network-proxy-setup.sh`, `network-proxy-stop.sh`, `network-uplink-wait.sh`, `qubes-early-vm-config.sh`, `qubes-random-seed.sh`, `setup-minimal-vm`.
    - `bind-dirs.sh`: changed `stat --printf "%U %G"` -> `"%u %g"` at lines 108 and 112 (fixes unmapped numeric UIDs/GIDs; no regression).
    - `mount-dirs.sh`: added `has_ephemeral_storage` mount with `-o nosuid,nodev` (lines 10-14) and `is_fully_persistent` guard ignoring `custom-persist` on TemplateVMs/StandaloneVMs (lines 17-22); no regression.
    - `qubes-sysinit.sh`: changed `set -euf` -> `set -eu` (line 2), added `open-urls-in-dispvm` to `DEFAULT_ENABLED_TEMPLATEVM` (line 12), and added PCI display-device scan for `software-rendering` (lines 41-56); no cross-boundary regression.
- Finding: No incomplete QSB fixes, regressions, or unpatched cross-boundary variants in `Q44-S-0035`.
