# Bug-Class Sweep Checklist: Q44-G-0071

Chunk: `Q44-G-0071` (`r44`, class `G`, 312 lines, 10 functions)
Files:
- `qubes-linux-utils/udev/qubes-dmroot-udev:1-47`
- `qubes-linux-utils/udev/udev-block-add-change:1-198`
- `qubes-linux-utils/udev/udev-block-remove:1-17`
- `qubes-linux-utils/udev/udev-usb-add-change:1-39`
- `qubes-linux-utils/udev/udev-usb-remove:1-11`

## a. C memory & integer safety
- Checked: all 5 files are POSIX `sh` / `bash` scripts; no C code is present in this chunk.
- Shell arithmetic and numeric tests checked:
  - `udev-block-add-change:9` (`SIZE=$[ $(cat /sys/$DEVPATH/size) * 512 ]`): operates on kernel-generated sysfs sector counts; if `/sys/$DEVPATH/size` vanishes mid-event, bash emits a non-fatal arithmetic error and dom0 `qubes/ext/block.py:164-168` defaults invalid size to `0`.
  - `udev-block-add-change:133,139,160` (`$MAJOR -eq 7`, `$MAJOR -eq 43`, `cat /sys/$DEVPATH/ro -eq 1`): kernel attributes only.
- Found: no security defect.

## b. Shared memory & double-fetch (TOCTOU)
- Checked:
  - `udev-block-add-change:14-21` (`xs_remove`), `66-80` (`is_attached`), `115-130` (`is_used`/`is_attached`): concurrent hotplug/mount/detach can race sysfs reads against `qubesdb-write`, reconciled on subsequent udev `change`/`remove` events; in `is_attached:73-78`, a disappearing `vbd-*/physical_device` does not falsely match because any prior matching value would already have returned `0`.
  - `udev-block-add-change:61-63` (`refresh_another`): reads udev database properties populated by `blkid` for the parent/slave device via `udevadm info -q all -x` and passes them unsafely into `env -i` (**LEAD Q44-G-0071-01**).
  - `udev-block-add-change:102` and `udev-block-remove:11-16`: `/run/qubes/block-slave-cache-$NAME` is written and read in `/run/qubes` (`2770 root:qubes` per `qubes-core-admin/linux/system-config/tmpfiles-qubes.conf:1`); intra-domain only (not reachable across Qubes VM boundaries, and `fs.protected_symlinks=1` mitigates symlink clobber).
- Found: `refresh_another` untrusted udev DB consumption (**LEAD Q44-G-0071-01**); no other cross-boundary TOCTOU bug.

## c. Path, filename & filesystem safety
- Checked:
  - `qubes-dmroot-udev:10-44`: verifies `/dev/mapper/dmroot` is a symlink, resolves via `readlink -f`, requires `[ -b "$dev" ]` and `/dev/xvd*` prefix before writing `/run/udev/rules.d/90-qubes-root.rules` at early VM boot. Clean.
  - `udev-block-add-change:145-157`: checks ancestor directories of loop `backing_file` for `.qubes-exclude-block-devices` using quoted `"$backing_file"` and `"$dir_to_check"`. Functional gap: `[[ "$NAME" = 'loop'* ]]` matches loop partitions (`loop0p1`), for which `/sys/block/loop0p1/loop/backing_file` does not exist, skipping the check; in stock dom0 `00-qubes-ignore-devices.rules` suppresses `loop*p*` (`DM_UDEV_DISABLE_DISK_RULES_FLAG=1`), and in a VM creating partitioned loop devices requires root (already noted during `EXP-U25` review of `qubes-core-admin-linux#246`).
  - `udev-block-add-change:86-87,96-97` and `183-187`: `readlink -f`, `realpath --relative-to=/sys`, `dirname`, and `basename` operate on kernel sysfs block paths.
  - `udev-block-add-change:102` and `udev-block-remove:11-16`: predictable cache file path `/run/qubes/block-slave-cache-$NAME` in `2770 root:qubes` (intra-domain hardening note only).
- Found: no new cross-boundary path traversal or symlink vulnerability.

## d. Protocol framing & escaping
- Checked:
  - `udev-block-add-change:61-62` (`refresh_another`): `udevadm info -q all -x` ignores `-x` and outputs raw unquoted `E: KEY=VALUE` lines; `tr ' ' ':'` replaces only ASCII space (`0x20`), leaving horizontal tab (`0x09`) intact, and raw newlines in unsanitized properties (`ID_FS_VERSION`) split lines in `/run/udev/data/b<M>:<m>` (**LEAD Q44-G-0071-01**).
  - `udev-block-add-change:8`: `DESC="`echo "${ID_MODEL} (${ID_FS_LABEL})" | iconv -f utf8 -t ascii//TRANSLIT`"` — verified in `bash` that inner double quotes inside backticks prevent command substitution of `$(...)`/backticks in `ID_MODEL` and `ID_FS_LABEL`; dom0 consumer `qubes-core-admin/qubes/ext/block.py:111-112` enforces an allowlist on `/qubes-block-devices/*/desc`.
  - `udev-usb-add-change:16,19` and `udev-usb-remove:6`: `tr . _` maps dots to underscores for QubesDB paths; `ID_VENDOR_ENC`/`ID_MODEL_ENC` are `\xNN`-encoded by systemd `usb_id` and `ID_SERIAL_SHORT` is whitespace/char-sanitized (`#+-.:=@_`); dom0 `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py` sanitizes the read values (downstream GUI prompt markup issue already tracked separately).
- Found: **LEAD Q44-G-0071-01**.

## e. Command & option injection (Shell/C/Python)
- Checked:
  - `udev-block-add-change:58-64` (`refresh_another`): **VULNERABLE (LEAD Q44-G-0071-01)** — unquoted `$launch_env` in `env -i PATH=$PATH $launch_env $0` splits on horizontal tab (`0x09`) under bash's default `IFS`, allowing arbitrary `root` command execution and arbitrary environment variable injection (`BASH_ENV`, `LD_PRELOAD`, `PATH`, etc.) from attacker-controlled raw udev properties (`ID_FS_VERSION` via `libblkid` `probe_isw`/`probe_ddf`, `ID_LOOP_BACKING_FILENAME` via `udev-builtin-blkid`), plus `nullglob` drops glob-bearing property tokens.
  - `udev-block-add-change:190-195`: `qubesdb-write` omits `--`; because `qubesdb-cmd.c:320` uses glibc `getopt_long` without leading `+`, a `-`-prefixed `$DESC` (e.g., from `ID_MODEL` starting with `-`) is parsed as CLI flags. Verified non-security: consuming 1 argument leaves 9 positional arguments which `cmd_write` (`qubesdb-cmd.c:164`, `argc % 2`) rejects before any write, and consuming 2 arguments (`-d` + next arg) sets `dest_domain` to `"/qubes-block-devices/<name>/size"` which fails `qdb_open`; impact is limited to the device failing to register in QubesDB.
  - `udev-block-add-change:51`: `/sbin/dmsetup info "$(cat $sys_devpath/dm/name)"` omits `--`, but LVM2 rejects leading `-` in VG/LV names and device-mapper creation requires root (not cross-boundary reachable).
  - `udev-block-remove:13-14`: unquoted `$(cat /run/qubes/block-slave-cache-$NAME)` passed to `udevadm trigger /sys/class/block/$dev` (intra-domain `/run/qubes` only).
  - `udev-usb-add-change:12,16,21,25,32-36` and `udev-usb-remove:4,6,9`: `$TYPE` (`%d/%d/%d`) and `$DEVPATH` are kernel-formatted; all `qubesdb-write` arguments are double-quoted and none can begin with `-` (`DESC` starts with hex or `:`, `VERSION` is numeric, `ID_USB_INTERFACES` starts with `:` or is empty); under `IMPORT{program}` (`99-qubes-usb.rules:10-11`), neither `qubesdb-write` nor `modprobe` emits attacker data to stdout.
- Found: **LEAD Q44-G-0071-01**; non-security hardening notes on `qubesdb-write`/`dmsetup` missing `--`.

## f. Policy, authorization & state machine
- Checked:
  - `udev-qubes-block.rules` + `udev-block-add-change`: unlike `udev-usb-add-change:25`, neither skips `/vhci_hcd` USB/IP-attached block devices (`MAJOR=8`), exposing AppVMs/VaultVMs to `udev-block-add-change` and `refresh_another` whenever `sys-usb` attaches a device via `qvm-usb` (enabling the `sys-usb -> AppVM/VaultVM` boundary in **LEAD Q44-G-0071-01**).
  - `udev-block-add-change:109`: `refresh_another` re-invokes `udev-block-add-change` directly, bypassing `99-qubes-block.rules` guards (`UDISKS_IGNORE`, `QUBES_EXPORT_BLOCK_DEVICE=0`, `MAJOR=202`); line 109 checks `DM_UDEV_DISABLE_DISK_RULES_FLAG=1` and `is_used` checks `holders`.
  - `qubes-dmroot-udev:15`: BRE `grep -q 'SYMLINK[[:space:]]*\+?=[[:space:]]*"?mapper/dmroot'` lacks `-E`, so `?` matches a literal `?` rather than making `"` optional (benign redundant rewrite of `90-qubes-root.rules`).
  - `udev-usb-remove:4-11`: lacks `[ "$DEVTYPE" != "usb_device" ]` and `/vhci_hcd` checks, causing harmless ENOENT `qubesdb-rm` calls on USB interface/vhci removals.
- Found: missing `/vhci_hcd` exclusion expands reachability of **LEAD Q44-G-0071-01** across `sys-usb -> AppVM/VaultVM`.

## g. Network & firewall
- Checked: no network interfaces, routing, `nftables`/`iptables`, DNS, or proxy logic exists in chunk `Q44-G-0071`.
- Found: N/A (clean).

## h. Error paths & resource exhaustion
- Checked:
  - `udev-block-add-change:85-92,123-130`: `refresh_another` per partition combined with the per-partition `is_used` (`lsblk`) loop causes `O(N^2)` work on disks with many partitions (already verified and documented in `EXP-U32-03` as `bug:low` reliability bug).
  - Error paths across all 5 scripts hold no persistent locks, file descriptors, or Xen grants.
- Found: already-tracked `EXP-U32-03` reliability issue; no new DoS lead.

## i. Historical QSB & duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` (636 rows) and `/srv/lanes/qubeswave/ref/tracker/`:
  - `EXP-U2-06` (`ref/tracker/work/EXP-U2-ver/SUMMARY.md:203`): examined only glob expansion on `ID_FS_LABEL` in `refresh_another()`, downgraded as cosmetic, and explicitly concluded no variable or command injection was possible — missed horizontal tab (`0x09`) word splitting via `ID_FS_VERSION` / `ID_LOOP_BACKING_FILENAME`.
  - `EXP-U32-03` (`ref/tracker/work/EXP-U32-ver/verdicts.json:33`): documented `O(N^2)` `lsblk` stall on 120-partition SD cards in `udev-block-add-change` (`bug:low`, tracker only).
  - `EXP-U25` (`qubes-issues#7000`, `qubes-core-admin-linux#246`): stale detached loop exports in `00-qubes-ignore-devices.rules` and `loop*p*` exclusion gap.
  - `LHF-SWEEP-SH-RUST-20261217/triage.tsv:383`: triaged `udev-usb-remove:6` as unreachable from another qube.
- Found: **LEAD Q44-G-0071-01** is NEW and unreported in both `history.tsv` and `ref/tracker/`.
