# Covered & Verified Clean Surfaces — EXP-U2 (Dom0 Block Auto-Probing & R4.3 Device API v2)

Host baseline inspected read-only:
- Bare-metal Qubes OS 4.3.2 (`perf3bm`, `boot_id: ef0697c8-6fe4-404b-a5cb-a2e10a927de9`)
- Standard Anaconda Qubes OS 4.3.2 nested lab (`e2e1-dom0`, `boot_id: c9003412-a75d-4e74-b4a9-3f31cef0422d`)
- Shipped dom0 packages: `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-dom0-linux-4.3.26-1.fc41`, `qubes-core-admin-client-4.3.36-1.fc41`, `qubes-usb-proxy-dom0-4.3.6-1.fc41`, `qubes-desktop-linux-manager-4.3.26-1.fc41`, `qubes-utils-4.3.19-1.fc41`, `systemd-udev-256.17-1.fc41`, `lvm2-2.03.25-4.fc41`, `util-linux-2.40.4-1.fc41`, `cryptsetup-2.8.1-1.fc41`, `udisks2-2.10.2-1.fc41`, `mdadm-4.3-4.fc41`, `btrfs-progs-6.17.1-1.fc41`, `qemu-img-9.1.3-2.fc41`.

## 1. Dom0 `udev`, `blkid`, `mdadm`, `btrfs`, `udisks2`, `cryptsetup`, and `lvm_thin` Probing

1. **Default `lvm_thin` VM LVs (`/dev/mapper/qubes_dom0-vm--*`) Are Never Probed by `blkid` in Dom0:**
   - `/usr/lib/udev/rules.d/11-dm-lvm.rules:22` splits `DM_NAME` into `DM_VG_NAME` and `DM_LV_NAME` (`vm-<qube>-<vol>[-snap|-import|-<ts>-back]`; verified in `qubes/storage/lvm.py:137` that all `ThinPool` LVs always start with `vm-` even in secondary VGs/pools).
   - `/usr/lib/udev/rules.d/12-qubes-ignore-lvm-devices.rules:4` sets `ENV{DM_UDEV_DISABLE_DISK_RULES_FLAG}="1"` and `ENV{UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG}="1"` on all `ENV{DM_UUID}=="LVM-*"`, `ENV{DM_LV_NAME}=="|vm-*"` devices.
   - `/usr/lib/udev/rules.d/13-dm-disk.rules:15` checks `ENV{DM_UDEV_DISABLE_DISK_RULES_FLAG}=="1", GOTO="dm_end"`, skipping both `IMPORT{builtin}="blkid"` (line 26) and `OPTIONS+="watch"` (inotify close-write re-probing, line 57). Verified live on `perf3bm` via `udevadm info` and `lsblk` (zero `ID_FS_*` or `ID_PART_*` properties on all `dm-10..dm-41` VM LVs).

2. **Loop Devices (`loop*`), Xen Frontends (`xvd*`), `FilePool` Snapshots (`snapshot-*`/`origin-*`), and Ephemeral Crypt Devices (`*@crypt`/`vm-volatile-*`) Skip `blkid` in Dom0:**
   - `/usr/lib/udev/rules.d/00-qubes-ignore-devices.rules:5-16` sets `ENV{DM_UDEV_DISABLE_DISK_RULES_FLAG}="1"` (and `ENV{UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG}="1"` on `loop*` and `xvd*`), and `/sys/module/loop/parameters/max_part` is `0` on dom0 (`perf3bm`), preventing automatic kernel loop partition nodes (`loopNpM`).
   - `/usr/lib/udev/rules.d/60-persistent-storage.rules:7,10` skips `dm-*` unconditionally and exits immediately when `ENV{UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG}=="1"`.

3. **Downstream `btrfs`, `mdadm`, `lvm2 pvscan`, `udisks2`, and `90-qubes-dmroot.rules` Auto-Assembly Are Blocked on Ignored VM Devices:**
   - Because `blkid` never runs on VM LVs, loop devices, zvols, or ephemeral crypt devices, `ID_FS_TYPE`, `ID_FS_USAGE`, and `ID_PART_ENTRY_NAME` remain unset:
     - `/usr/lib/udev/rules.d/64-btrfs.rules:6` and `64-btrfs-dm.rules:4` (`ENV{ID_FS_TYPE}!="btrfs", GOTO="btrfs_end"`) do not invoke `btrfs ready` kernel ioctls.
     - `/usr/lib/udev/rules.d/64-md-raid-assembly.rules:25-39` (`ENV{ID_FS_TYPE}=="linux_raid_member|ddf_raid_member|isw_raid_member"`) does not invoke `mdadm --incremental`.
     - `/usr/lib/udev/rules.d/69-dm-lvm.rules:18,21` skips both `ENV{DM_UUID}=="LVM-?*"` and `ENV{ID_FS_TYPE}!="LVM2_member"`, never invoking `lvm pvscan` or `vgchange -aay`.
     - `/usr/lib/udev/rules.d/80-udisks2.rules:20` only runs `mdadm --examine` when `ENV{ID_FS_TYPE}=="linux_raid_member"`, and `udisksd` (`udisks2-2.10.2`) reads udev `ID_FS_*` database properties (`IdType: ""`, `IdUsage: ""` verified live via `udisksctl dump` on `perf3bm`) without running its own superblock prober on `add`/`change`.
     - `/usr/lib/udev/rules.d/90-qubes-dmroot.rules:5` (`ENV{ID_PART_ENTRY_NAME}=="Root filesystem"`) does not trigger on VM volumes, and `/usr/lib/udev/rules.d/99-qubes-block.rules:18` skips `udev-block-add-change` when `DM_UDEV_DISABLE_DISK_RULES_FLAG=="1"` and `QUBES_EXPORT_BLOCK_DEVICE!="1"`.

4. **Standard Anaconda LVM Qubes 4.3.2 Installations Protect Default `lvm_thin` Volumes Against Guest Fake PV Headers:**
   - `lvm2-2.03.25-4.fc41` compiles in `scan_lvs=0` (`lvmconfig --type full devices`), preventing LVM2 from scanning `LVM-*` thin LVs for nested PVs.
   - Standard Anaconda LVM installs (`e2e1-dom0`) also populate `/etc/lvm/devices/system.devices` (`use_devicesfile=1`) pinning LVM2 strictly to the host LUKS PV (`IDTYPE=crypt_uuid`). (The gap when `system.devices` is absent on Btrfs installs or upgraded/image hosts with non-`LVM-*` devices is reported in `EXP-U2-02`.)

5. **No Dom0 Invocation of `qemu-img` or Host Partition Parsers on VM Disks; Ephemeral `cryptsetup` Uses `--type=plain`:**
   - Auditing all dom0 code across `qubes-core-admin`, `qubes-core-admin-linux`, `qubes-core-admin-client`, `qubes-desktop-linux-manager`, and `qubes-linux-utils` confirmed `qemu-img` (installed in dom0 only as a dependency, `qemu-img-9.1.3-2.fc41`) is never invoked on VM volumes.
   - `Volume.start_encrypted()` (`qubes/storage/__init__.py:238-246`) invokes `/usr/sbin/cryptsetup --key-file=/dev/urandom --cipher=aes-xts-plain64 --type=plain -- open <dev> <name>`, which parses zero LUKS headers from the underlying volume and zeroes the first 64 KiB of the opened plain dm-crypt device (`BYTES_TO_ZERO = 65536`).
   - `blkid_safe_string()` in `libblkid` (`util-linux-2.40.4`) replaces all control characters (`< 0x20`, including `	` and `
`) and spaces with `_`, blocking `$IFS` command-argument injection into `env` in `udev-block-add-change` (leaving only the `nullglob` property-drop bug in `EXP-U2-06`).

## 2. Qubes R4.3 Device API v2 & Storage Driver Boundaries

1. **`DeviceSerializer` Property Packing/Unpacking Cannot Be Injected via Untrusted USB/Block Descriptors (`qubes/device_protocol.py:69-258`):**
   - `serialize_str()` wraps values in `'...'` and escapes every internal `'` as `'`, so serialized values never contain unescaped `='`.
   - In `unpack_properties()`, `partition("='")` followed by `rpartition("' ")` always splits on the rightmost `"' "` immediately preceding the next key's `='` delimiter, preventing `'` + space substrings inside `name`, `manufacturer`, `product`, or `serial` from injecting fake properties (`attachment`, `interfaces`, `device_id`, or `_options`).
   - `sanitize_str()` enforces strict ASCII printable character sets (`ALLOWED_CHARS_KEY`, `ALLOWED_CHARS_PARAM`) and rejects control characters/newlines with `ProtocolError`.

2. **Persistent `DeviceAssignment` Identity Pinning Cannot Be Spoofed by `UnknownDevice` Degradation or `:`/`+`/`_` Delimiters (`qubes/device_protocol.py:540-584, 1388-1404, 1551-1563`):**
   - `DeviceCollection.attach()` (`qubes/devices.py:207`), `USBDeviceExtension._auto_attach_devices()` (`core3ext.py:563,567`), `BlockDeviceExtension.on_domain_start()` (`qubes/ext/block.py:619,623`), and `qubes.ext.utils.device_list_change()` (`qubes/ext/utils.py:94`) all skip `UnknownDevice` and verify `assignment.matches(device)` (`self.device_id in ("*", device.device_id)`). Degrading a device entry to `UnknownDevice` never causes an unverified device to auto-attach in place of a pinned `device_id` (e.g. a FIDO2/YubiKey).
   - `VirtualDevice.check_device_id_for_qarg()` (`device_protocol.py:560-576`) enforces lossless round-trip verification (`self._decode_device_id(encoded.replace("+", ":")) == self.device_id`), rejecting `+`, `*`, whitespace, and 7-underscore (`_______` -> `?******`) collisions with `UnexpectedDeviceProperty`.
   - `USBDevice.device_id` formats `f"{vendor_id}:{product_id}:{serial}:{interfaces}"`; because `vendor_id` and `product_id` come before `serial` and `interfaces` is non-empty after the final `:`, a colon in a physical USB `iSerialNumber` descriptor cannot forge another device's `vendor_id`, `product_id`, or `interfaces` tuple.

3. **Jinja2 Libvirt XML Autoescaping Blocks Option XML Injection (`qubes/app.py:1028-1037`):**
   - `Qubes.env` initializes `jinja2.Environment(..., undefined=jinja2.StrictUndefined, autoescape=True)`, escaping `<`, `>`, `&`, `"`, and `'` in `templates/libvirt/devices/block.xml` and `xen.xml`.

4. **Volume Import (`admin.vm.volume.Import` / `ImportWithSize`) & Storage Drivers (`lvm.py`, `reflink.py`, `file.py`):**
   - `qubes-rpc/admin.vm.volume.Import` streams raw bytes directly to the volume path via `dd bs=128K of="$path" count="$size" iflag=count_bytes,fullblock conv=sparse,notrunc,nocreat,fdatasync` without parsing image headers or partition tables in dom0, verifies exact byte counts (`not enough data` / `too much data`), and commits via `internal.vm.volume.ImportEnd` only on exact match.
   - `ThinVolume` (`qubes/storage/lvm.py:644-743`) and `ReflinkVolume` (`qubes/storage/reflink.py:334-409`) serialize `create`, `remove`, `import_data`, `import_data_end`, `import_volume`, `revert`, `resize`, `start`, and `stop` under `@Volume.locked` (`self._lock = asyncio.Lock()`), reject dirty/running volumes, and pass `--` before volume arguments in `_get_lvm_cmdline()` (`lvm.py:919-953`).

5. **`qui-devices` & `qubes-device-agent` (`qubes-desktop-linux-manager`):**
   - `qubes-device-agent` (`qui/tools/qubes_device_agent.py:75,134-139,233-235`) validates `source` and all target VM names with `sanitize_domain_name(..., assert_sanitized=True)` and validates `device_name` with `DeviceSerializer.sanitize_str()`; `confirm_device_attachment()` (`qubes/ext/utils.py:259-262`) only accepts `allow:<chosen>` when `chosen in front_names`. (Pango markup escaping in `qui-devices` and `qubes-device-agent` is already tracked in `QubesOS/qubes-desktop-linux-manager#366`.)
