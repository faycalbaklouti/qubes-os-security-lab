# Bug-Class Sweep Checklist: Q44-G-0116

Chunk: `Q44-G-0116` (`r44`, class `G`)
File: `qubes-core-admin/qubes/storage/__init__.py:1-898` (61 functions)

## a. C memory & integer safety
- Scope: Python module (`qubes-core-admin/qubes/storage/__init__.py`), so no native C buffers, pointers, or struct padding.
- Checked integer handling and bounds:
  - `Volume.__init__` (`__init__.py:143,148`): `int(revisions_to_keep)` and `int(size)` rely on caller validation. Admin API callers (`qubes/api/admin.py:673,735`, `qubes/api/internal.py:233`) enforce `validate_number` (`qubes/api/__init__.py:357-379`: ASCII digits only, <= 19 digits, no spurious leading zeros).
  - `Storage.set_revisions_to_keep` (`__init__.py:818-821`): rejects `value < -1`.
  - `Volume.encrypted_volume_path` (`__init__.py:455-470`): `qube_name` is capped at 31 chars by `qubes.vm.validate_name` (`qubes/vm/__init__.py:50`), so worst-case `_`/`-` escaping (`62` chars) plus `vm-volatile-` (`12`) and `-crypt@private-changes` (`22`) stays at `96 < 128` (`DM_NAME_LEN`).
  - `BYTES_TO_ZERO = 1 << 16` (`__init__.py:48`): constant 64 KiB buffer.
- Result: No memory or integer vulnerabilities in this chunk.

## b. Shared memory & double-fetch
- Scope: No Xen grant rings, vchan rings, or X11 SHM in this file.
- Checked filesystem/XML TOCTOU patterns:
  - `Volume.start_encrypted` (`__init__.py:231-236`): `must_stop = os.path.exists(name)` before `cryptsetup -- close` operates in root-owned `/dev/mapper/` in dom0 under `QubesVM.startup_lock` (`qubes/vm/qubesvm.py:1572`).
  - `Volume.stop_encrypted` (`__init__.py:273-274`): `os.path.exists(name)` before `cryptsetup -- close` in dom0 `/dev/mapper/`.
  - `Volume.is_running` / `Storage.start` / `Storage.stop` (`__init__.py:537-538, 843, 860-862, 873-874`): state markers live in dom0-owned `/var/run/qubes/`, inaccessible to guests. Note non-security concurrency detail: `Storage.start` touches `vol.state_file` after `void_coros_maybe` completes rather than before, and `LinuxModules` (`kernel` volume) shares a single `vid` (kernel version string) across VMs, so one VM stopping unlinks the kernel state file (harmless because `LinuxModules.snapshots_disabled` is always `False`).
  - `Storage._is_already_attached` / `Storage.detach` / `Storage.used_frontends` (`__init__.py:662, 673, 889`): parse dom0 libvirt XML (`XMLDesc()`); unreachable in production.
- Result: No cross-boundary double-fetch or TOCTOU security defects.

## c. Path, filename & filesystem safety
- `Volume.encrypted_volume_path` (`__init__.py:455-470`): injectively escapes `_` -> `_u` then `-` -> `_d` on validated `qube_name`; no `/`, `-`, or `@` can appear in `escaped_qube_name`. `device_name` comes from dom0 `vm.volumes` keys (`root`, `private`, `volatile`, `kernel`, `private-changes`), never arbitrary untrusted strings (`admin.py:1666`).
- `Volume.start_encrypted` (`__init__.py:228-235, 249-259`): asserts `name.startswith("/dev/mapper/")` and `"/" not in name[12:]`; opens newly created dom0 `/dev/mapper/...` block device (`open(path, "wb+")` or `dd of=`).
- `Volume.stop_encrypted` (`__init__.py:270-274`): asserts `name.startswith("/dev/mapper/")`; receives path from `encrypted_volume_path`.
- `Volume.state_file` (`__init__.py:527-535`): encodes `f"{self.pool.name}:{self.vid}".replace("-", "--").replace("/", "-")` and prepends `VOLUME_STATE_PREFIX` (`"volume-running-"`) inside `VOLUME_STATE_DIR` (`"/var/run/qubes/"`). Guaranteed single filename component without `/` or `..`.
- `Storage.kernels_dir` (`__init__.py:684-699`): uses `self.vm.volumes["kernel"].kernels_dir` or `os.path.join(qubes_base_dir, qubes_kernels_base_dir, self.vm.kernel)`. Checked `_setter_kernel` (`qubes/vm/qubesvm.py:69-81`) and `property.sanitize` (`qubes/__init__.py:380-414`): `/` is rejected; `".."` and `"."` are accepted by `_setter_kernel`, which resolves only to dom0 root-owned `/var/lib/qubes` or `/var/lib/qubes/vm-kernels` (no `vmlinuz`, `initramfs`, `modules.img`, or `default-kernelopts-*.txt`, rejected at `LinuxModules.verify()`).
- `Storage.verify` (`__init__.py:771`): checks `os.path.exists(self.vm.dir_path)` in dom0.
- Result: No path traversal or symlink/filesystem escape in this chunk.

## d. Protocol framing & escaping
- **LEAD (`Q44-G-0116-01`)** — `Storage.resize` (`__init__.py:714-723`):
  - Calls `self.vm.run_service_for_stdio("qubes.ResizeDisk", input=volume.name.encode(), user="root")` with default `filter_esc=False` (`qubes/vm/qubesvm.py:2257, 2322`), so `qrexec-client` forwards raw bytes from the untrusted guest without `-t`/`-T` filtering.
  - On non-zero exit, `e.stderr.decode("ascii", errors="ignore").replace("%", "")` (`__init__.py:718-719`) strips only `%` and non-ASCII bytes (>= `0x80`), leaving all 7-bit ASCII control characters `0x00..0x1F` and `0x7F` intact (unlike `qubes.utils.sanitize_stderr_for_log` at `qubes/utils.py:377-388`).
  - Raw `ESC` (`0x1B`) / CSI / OSC / CR / LF / BEL sequences are embedded into `StoragePoolException` and rendered to dom0 terminal (`qvm-volume resize`) and logs.
  - Raw `NUL` (`0x00`) bytes are written verbatim into `QubesDaemonProtocol.send_exception` (`qubes/api/__init__.py:587`), which uses `\x00` as the wire-protocol field delimiter; clients (`qubesadmin/base.py:126-141`, `qubesadmin/exc.py:32`) split the guest's NUL bytes into extra `%`-format arguments and crash with `TypeError`.
- `Volume.__xml__` / `_sanitize_config` (`__init__.py:179-181, 1118-1130`): builds XML attributes via `lxml.etree.Element` (auto-escaped).
- `Storage.block_devices` / `BlockDevice.__init__` (`__init__.py:56-66, 435-441, 472-487, 805-815`): rendered into `templates/libvirt/xen.xml:133-161` under Jinja2 `autoescape=True` (`qubes/app.py:1394`).
- `Storage._is_already_attached` (`__init__.py:659-668`) and `Storage.detach` (`__init__.py:670-682`): non-security r44 functional regression (both unreachable in production; no non-test callers across `r44`, superseded by `qubes/ext/block.py`). Both use XPath `"//domain/devices/disk/source[@dev='/dev/$vid']"` where `$vid` inside single quotes is a literal string rather than a variable reference, so neither ever matches; additionally `Storage.detach` passes `<source>` (`disks[0]`) instead of `<disk>` to `libvirt_domain.detachDevice()`.
- Result: 1 security lead (`Q44-G-0116-01`) in `Storage.resize`; 1 non-security functional regression noted in unreachable `Storage._is_already_attached` / `Storage.detach`.

## e. Command & option injection (Shell/C/Python)
- `Volume.start_encrypted` (`__init__.py:236-259`) and `Volume.stop_encrypted` (`__init__.py:274`):
  - `qubes.utils.cryptsetup` (`qubes/utils.py:361-374`) calls `asyncio.create_subprocess_exec` (no shell) with `"/usr/sbin/cryptsetup"`, passes `"--"` before subcommand/device/name, and uses `--type=plain` (no on-disk LUKS header parsing of guest-written ciphertext).
  - Fallback `dd` (`__init__.py:252-259`) uses `create_subprocess_exec` with no shell and `of=/dev/mapper/...`.
- `Storage.resize` (`__init__.py:714-716`): `run_service_for_stdio` passes fixed `"qubes.ResizeDisk"` and `user="root"` via `create_subprocess_exec` (`qubes/vm/qubesvm.py:2317-2325`); `input=volume.name.encode()` is sent over stdin to the guest, not a shell command in dom0.
- Result: No command or option injection in dom0.

## f. Policy, authorization & state machine
- Checked all default policies (`qubes-core-admin/qubes-rpc-policy/*`):
  - `85-admin-backup-restore.policy` allows `@tag:backup-restore-mgmt` to call `admin.vm.Create*`, `admin.vm.CreateInPool*`, `admin.vm.volume.{Import,ImportWithSize,Info,List,Set.revisions_to_keep}`, `admin.vm.property.Set` on `@tag:backup-restore-in-progress` (halted restored VMs). All inputs reaching `Storage.__init__`, `Storage.init_volume`, `Storage.set_revisions_to_keep`, `Storage.kernels_dir` were checked and found safe against cross-boundary escalation.
  - `90-default.policy` allows `@anyvm` to call `qubes.NotifyUpdates` (reaches `Storage.outdated_volumes` via `qubes/api/misc.py:172` — fast metadata-only check across `lvm`/`reflink`/`file`/`kernels`) and `@dispvm` services (reaches DispVM `Storage.create`/`verify`/`start`/`block_devices`/`stop`/`remove`, all properly locked and isolated).
  - `admin.vm.volume.{Resize,Revert,Clear,CloneFrom,CloneTo,Set.rw,Set.ephemeral}` and `admin.pool.*` are restricted to `admin-local-rwx` / `admin-global-rwx` (not granted to untrusted guests under defaults).
- Checked state-machine invariants:
  - `Volume.ephemeral` getter/setter (`__init__.py:183-215`) + `Storage.stop` (`__init__.py:864-874`): `Storage.stop` unconditionally calls `stop_encrypted` so changing `ephemeral` to `False` while running still closes the dm-crypt mapping.
  - Non-security functional gaps noted (dom0-only, not guest-triggerable):
    - `Storage.set_revisions_to_keep` (`__init__.py:830-833`) checks running `dispvms` for `AppVM` when toggling `-1`, but does not check running `appvms` for `TemplateVM`.
    - `Storage.clone_volume` (`__init__.py:745`) calls `dst.import_volume(src_volume)` directly, bypassing `Storage.import_volume`'s `src_volume.is_running() and src_volume.snapshots_disabled` guard (`__init__.py:930`).
    - `Volume.__neq__` (`__init__.py:170-171`) is misspelled (`__ne__` in Python 3); unreachable and harmless because Python 3 automatically delegates `!=` to `not __eq__`.
- Result: No policy bypass or cross-boundary state-machine security defect.

## g. Network & firewall
- Not applicable: `qubes-core-admin/qubes/storage/__init__.py` handles virtual block storage and libvirt disk metadata only; no network interfaces, routing, or nftables/iptables rules.
- Result: Clean (N/A).

## h. Error paths & resource exhaustion
- **LEAD (`Q44-G-0116-02`)** — `Storage.resize` (`__init__.py:714-723`):
  - `await self.vm.run_service_for_stdio("qubes.ResizeDisk", input=volume.name.encode(), user="root")` runs `p.communicate(input=input)` (`qubes/vm/qubesvm.py:2340-2349`) with `stdout=subprocess.PIPE`, `stderr=subprocess.PIPE`, **no byte cap**, and **no timeout** (even though `stdout` is discarded on return!).
  - A compromised running guest whose volume is resized can stream unbounded data on `stdout` or `stderr` to exhaust dom0 RAM and OOM-kill `qubesd` (persistent dom0 DoS affecting all qubes).
  - Or, by never exiting `qubes.ResizeDisk`, the guest wedges `admin.vm.volume.Resize` indefinitely, blocking the dom0 caller and preventing `finally: self.app.save()` (`qubes/api/admin.py:678-679`) from persisting the resized volume size to `qubes.xml`.
- Other error paths checked:
  - `Volume.start_encrypted` (`__init__.py:238-259`): if zeroing fails after `cryptsetup open`, `QubesVM.start` (`qubesvm.py:1622-1631`) does not call `storage.stop()`, leaving the dm-crypt device open until next start/remove (dom0-only cleanup quirk, not guest-triggerable).
  - `Storage.remove` (`__init__.py:782-803`): catches `IOError`/`OSError` around `vol.remove()` and `void_coros_maybe(results)` but not `StoragePoolException` (dom0-only error recovery quirk).
  - `Storage.stop` (`__init__.py:864-874`): if `void_coros_maybe` raises, `remove_file(vol.state_file)` is skipped (dom0-only error path after domain teardown).
- Result: 1 security lead (`Q44-G-0116-02`) in `Storage.resize`.

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `storage/__init__.py`, `Storage.resize`, `qubes.ResizeDisk`, `run_service_for_stdio`, `sanitize_stderr_for_log`, `StoragePoolException`, `send_exception`, and `detachDevice`:
  - `QSB-050` (TemplateVM reinstall private volume): unrelated.
  - `QSB-066` (XML injection through libvirt domain configuration): mitigated for `BlockDevice`/`kernels_dir` via Jinja2 `autoescape=True` (`qubes/app.py:1394`) and `lxml.etree.Element`.
  - `QSB-118` (dom0 command injection in `qvm-copy-to-vm` error reporting): unrelated component.
  - `AUDIT:exp-u49-2026-12-14` (`qubes/storage/zfs.py`): separate ZFS import issue.
  - `AUDIT:exp-u62-2026-12-15` (guest escape sequences via update tools): audited `qubes-vm-update`/`qubes.NotifyUpdates` only; did not audit `Storage.resize` / `qubes.ResizeDisk`.
  - `ADV:11-LOW-dom0-qubesd-startup-and-save-failures`: unrelated control-char property save issue.
- Result: Neither `Q44-G-0116-01` nor `Q44-G-0116-02` appears in `history.tsv` or `ref/tracker/`; both are new leads present identically in both `r44` and `r43`.
