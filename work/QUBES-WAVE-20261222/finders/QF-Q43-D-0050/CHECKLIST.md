# Chunk Q43-D-0050 Bug-Class Sweep Checklist

Scope: `qubes-core-admin/qubes/log.py:1-77` (4 functions) and `qubes-core-admin/qubes/utils.py:1-532` (26 functions) in tree `r43` (609 lines, 30 functions total).

## a. C memory & integer safety (and Python numeric/length/I/O bounds)
- Checked: Both files are pure Python (no C extensions, `ctypes`, or native buffers). Checked Python numeric parsing, integer bounds, formatting, and socket/pipe I/O across all 30 functions:
  - `parse_size` (`qubes/utils.py:101-126`): negative inputs with a suffix (e.g. `-1K`) return negative integers and non-numeric prefixes (e.g. `abcK`) raise `ValueError` instead of `QubesException`. Only called by `qubes/tools/qmemmand.py:292,295` on root-owned `/etc/qubes/qmemman.conf`; no untrusted input reaches it.
  - `mbytes_to_kmg`, `kbytes_to_kmg`, `bytes_to_kmg` (`qubes/utils.py:129-147`): dead code with no external callers in `r43` (removed in `r44`).
  - `size_to_human` (`qubes/utils.py:150-159`): pure numeric formatting on dom0 backup volume sizes (`qubes/backup.py:531,565`).
  - `urandom` (`qubes/utils.py:173-177`): always returns 64 bytes (SHA-512 digest) regardless of `size`, which would misbehave if called with `size != 64`; sole caller (`qubes/vm/qubesvm.py:2802`) passes hardcoded `64` after `qubes/tools/qubesd.py:21` runs `os.getrandom(1)`.
  - `path_to_sbdf` (`qubes/utils.py:461-490`): `regex` allows unbounded `[0-9a-f]+` hex digits for bus/device/function and computes `bus_num = int(part_match["bus"], 16) + bus_offset` without checking `bus_num <= 0xff` or `bus_num <= subordinate_bus_number`. Part of `LEAD Q43-D-0050-01`.
  - `sanitize_stderr_for_log` (`qubes/utils.py:356-367`): truncates to 4096 bytes before byte-wise filtering; callers (`run_service_for_stdio` / `run_for_stdio`) always pass `bytes` because `stdout=PIPE, stderr=PIPE`.
- Result: No memory corruption or cross-boundary integer overflow; bus arithmetic without `subordinate_bus_number` bounds in `path_to_sbdf` contributes to `LEAD Q43-D-0050-01`.

## b. Shared memory & double-fetch / TOCTOU
- Checked: No vchan/Xen grant rings or X11 SHM in this chunk. Checked filesystem/sysfs TOCTOU windows:
  - `get_timezone` (`qubes/utils.py:46-69`): checks `os.path.islink("/etc/localtime")` then `readlink`/`stat`, operating strictly on root-owned dom0 `/etc/localtime` and `/usr/share/zoneinfo`.
  - `replace_file` (`qubes/utils.py:244-273`): uses `tempfile.NamedTemporaryFile(dir=tmp_dir, prefix=prefix, delete=False)` (`O_CREAT | O_EXCL`, mode `0600`), then `os.fchmod(tmp.fileno(), permissions)` and `os.fsync(tmp.fileno())` on the open fd before atomic `os.rename`, operating only in trusted dom0 directories (`qubes.xml`, `firewall.xml`, reflink pool).
  - `sbdf_to_path` (`qubes/utils.py:415-449`) and `path_to_sbdf` (`qubes/utils.py:490-507`): read dom0 kernel sysfs (`/sys/bus/pci/devices/...`) across multiple steps; sysfs is dom0 kernel-owned (no guest-writable memory). However, between PCI hotplug/topology changes and VM start, `path_to_sbdf` does not verify that each hop's sysfs parent matches the prior bridge (`LEAD Q43-D-0050-01`).
- Result: No shared-memory double-fetch; PCI topology validation gap tracked in `LEAD Q43-D-0050-01`.

## c. Path, filename & filesystem safety
- Checked:
  - `get_timezone` (`qubes/utils.py:46-69`): dom0 `/etc/localtime` only (note: hardlink branch returns `bytes` instead of `str`, a dom0-local functional bug).
  - `replace_file`, `rename_file`, `remove_file`, `fsync_path` (`qubes/utils.py:244-303`): all callers (`qubes/app.py:1216`, `qubes/firewall.py:626`, `qubes/storage/reflink.py:308,450,456,460,468,481,495`, `qubes/storage/__init__.py:869`) pass trusted absolute dom0 paths under `/var/lib/qubes` or storage pool directories; no guest-controlled path components reach these functions.
  - `sbdf_to_path` (`qubes/utils.py:381-449`), `path_to_sbdf` (`qubes/utils.py:461-508`), `is_pci_path` (`qubes/utils.py:513-532`): regexes allow only `[0-9a-f]`, `_`, `:`, `.`, `-` (no `/` or `..`), preventing directory traversal outside `/sys/bus/pci/devices/`. However, `path_to_sbdf` constructs `/sys/bus/pci/devices/{current_dev}` globally instead of walking the parent bridge's sysfs subtree, enabling cross-bridge PCI device aliasing (`LEAD Q43-D-0050-01`).
- Result: No path traversal; global flat sysfs lookup in `path_to_sbdf` leads to `LEAD Q43-D-0050-01`.

## d. Protocol framing & escaping
- Checked:
  - `Formatter.formatMessage` (`qubes/log.py:35-43`): builds `fmt` exclusively from hardcoded placeholders and evaluates `fmt % record.__dict__`; guest-controlled strings inside `record.message` are not re-interpreted as format specifiers.
  - `format_doc` (`qubes/utils.py:72-98`): passes docstring text to `docutils.core.publish_programmatically(..., parser_name="restructuredtext")` with default docutils settings (`file_insertion_enabled=True`). Traced all callers (`qubes/api/admin.py:347`, `qubes/tools/__init__.py:157`): `admin.py:337-343` validates `self.arg in dest.property_list()` and loads only static dom0 Python property `__doc__` strings, so no attacker-controlled RST ever reaches docutils.
  - `sanitize_stderr_for_log` (`qubes/utils.py:356-367`): truncates to 4096 bytes and strictly allowlists `string.ascii_letters + string.digits + string.punctuation + " "` (`0x20-0x7E`), mapping `\r`, `\n`, `\t`, `\x1b`, `\x00`, and all non-ASCII bytes to `_`. Verified all callers (`qubesvm.py:1753,1810`, `core3ext.py:758-759,794-795`, `qubesappmenusext/__init__.py:77,84,103,110`) receive `bytes` and embed the result safely.
  - `match_vm_name_with_special` (`qubes/utils.py:234-241`): exact prefix matching for `@tag:` and `@type:`, exact equality otherwise; called only on dom0 backup profile YAML (`qubes/api/admin.py:1936,1946`), and VM names cannot begin with `@`.
  - `is_pci_path` (`qubes/utils.py:520-532`): interpolates `root_buses` from dom0 `/sys/devices/pci*` into a linear-time regex (no ReDoS); accepts non-canonical `0000_` prefixes and arbitrary multi-hop offsets (and if `root_buses` were empty, `r"\A()_..."` would match `"_00.0"`).
- Result: No log/format/RST injection; PCI path non-canonical parsing contributes to `LEAD Q43-D-0050-01` and `LEAD Q43-D-0050-02`.

## e. Command & option injection (Shell/C/Python)
- Checked:
  - `get_timezone` (`qubes/utils.py:56-67`): invokes `subprocess.Popen(["find", "/usr/share/zoneinfo", "-inum", str(tz_info.st_ino), "-print", "-quit"], stdout=subprocess.PIPE)` with list argv (no shell) and integer inode from dom0 `/etc/localtime`.
  - `run_program` (`qubes/utils.py:314-322`): uses `asyncio.create_subprocess_exec(*args, **kwargs)` (no shell). When non-root and `sudo=True`, prepends `"sudo"` without `"--"`, so verified all callers: `cryptsetup` (`utils.py:345`, `"/usr/sbin/cryptsetup"`), `Volume.start_encrypted` (`storage/__init__.py:251`, `"dd"` with dom0 mapper path), `FileVolume._destroy_blockdev`/`start` (`storage/file.py:293,517,523`, hardcoded `DESTROY_SCRIPT`/`CREATE_SCRIPT` and dom0 volume/mapper paths). None accept untrusted guest argv.
  - `cryptsetup` (`qubes/utils.py:340-353`): calls `/usr/sbin/cryptsetup` via `run_program(..., sudo=True, cwd="/", stdin=DEVNULL)`. Callers (`qubes/storage/__init__.py:228-246,269-273`) assert `/dev/mapper/` prefix, forbid `/`, and pass `"--"` before subcommand/arguments. Note: `env={"LC_ALL": "C", **os.environ}` lets an existing `LC_ALL` in `os.environ` override `"C"` (dom0-local quirk only).
  - `systemd_notify` / `systemd_extend_timeout` (`qubes/utils.py:205-231`): read dom0 `NOTIFY_SOCKET` only during `qubesd` startup; `qubes/tools/qubesd.py:88` pops `NOTIFY_SOCKET` before serving requests so children cannot inherit it.
- Result: Clean.

## f. Policy, authorization & state machine
- Checked:
  - `get_entry_point_one` (`qubes/utils.py:180-194`): loads only installed dom0 entry points in fixed groups (`qubes.vm`, `qubes.storage`, `qubes.devices`), requiring uniqueness. All Admin API callers pre-validate against registered entry points (`admin.py:750,1213-1218`) or policy-gated endpoints.
  - `random_string` (`qubes/utils.py:197-202`): uses `secrets.choice` CSPRNG; `admin.py:470` generates 32-char (~190-bit) volume clone tokens with collision enforcement.
  - `path_to_sbdf` (`qubes/utils.py:454-510`) + `is_pci_path` (`qubes/utils.py:513-532`):
    - **Finding (`LEAD Q43-D-0050-01`)**: `path_to_sbdf` does not verify sysfs parent-child bridge topology, `subordinate_bus_number`, root-bus membership on hop 0, or canonical `sbdf_to_path` format (and re-runs `segment_re` if `bus_offset == 0`). Verified on Qubes' own `tests-data/sysfs/sys` fixture that forged cross-bridge paths (`00_08.1-c4_00.0`, `00_08.1-bf_00.0`, `c0_03.5-01_00.0`), non-canonical `0000_` prefixes (`0000_c0_03.5-00_00.0-00_00.0`), and raw BDFs (`c6_00.0`, `0000:c6:00.0`) all resolve to `0000:c6:00.0` or `0000:c1:00.0`. This bypasses exact-argument qrexec deny rules on `admin.vm.device.pci.{Attach,Assign}` (for delegated mgmt/GuiVM setups), bypasses `DeviceAlreadyAttached` (`qubes/devices.py:213`, which compares `port_id` strings against canonical `sbdf_to_path` output), and can attach an unrelated PCI device behind another bridge after PCI hotplug/bus renumbering.
  - `sbdf_to_path` (`qubes/utils.py:373-451`) + `is_pci_path` (`qubes/utils.py:513-532`):
    - **Finding (`LEAD Q43-D-0050-02`)**: `admin.vm.device.pci.Assign+dom0+<invalid_port_id>+_` (with wildcard `device_id='*'`) skips `PCIDevice` validation (`qubes/api/admin.py:1596`) and has no `device-pre-assign:pci` handler in `qubes/ext/pci.py`, persisting arbitrary `port_id` into `qubes.xml`. On `qubesd` restart, `LocalVM.load_extras` (`qubes/vm/__init__.py:503-523`) calls `sbdf_to_path(port_id)` whenever `not is_pci_path(port_id)` and only catches `KeyError`, so `sbdf_to_path`'s `ValueError` (`qubes/utils.py:394`) persistently crashes `qubesd` on startup. The same crash triggers even for legitimate multi-hop PCI paths when a root bus is absent at boot because `is_pci_path` depends on live `/sys/devices/pci*`.
- Result: 2 leads (`LEAD Q43-D-0050-01`, `LEAD Q43-D-0050-02`).

## g. Network & firewall
- Checked: No nftables/iptables/routing/NetVM/DNS code in this chunk.
  - `replace_file` (`qubes/utils.py:244-273`) is used by `Firewall.save` (`qubes/firewall.py:626`) to atomically write `/var/lib/qubes/.../firewall.xml` with `0o664` permissions and fsync, preventing truncated firewall configs on crash/ENOSPC.
  - `systemd_notify` / `systemd_extend_timeout` (`qubes/utils.py:205-231`) use `AF_UNIX` `SOCK_DGRAM` to dom0's `NOTIFY_SOCKET` only.
- Result: Clean.

## h. Error paths & resource exhaustion
- Checked:
  - `replace_file` (`qubes/utils.py:258-273`): removes temporary file in `except:` block on any exception, closing fd in `try/finally`.
  - `fsync_path` (`qubes/utils.py:298-303`): closes fd in `finally`.
  - `void_coros_maybe` (`qubes/utils.py:325-337`): iterates unordered `done` set from `asyncio.wait(coros)` and re-raises on the first failed task encountered, leaving any other failed tasks' exceptions unretrieved (dom0-internal reliability quirk, not guest-triggerable).
  - `get_vm_logger` (`qubes/log.py:70-77`): loggers persist in `logging.Logger.manager.loggerDict`, but `dispNNNN` names are bounded to `0..9999` and arbitrary VM creation requires explicit `admin.vm.Create.*` policy.
  - `sbdf_to_path` (`qubes/utils.py:394`) in `LocalVM.load_extras` (`qubes/vm/__init__.py:508`): uncaught `ValueError` persistently prevents `qubesd` startup (`LEAD Q43-D-0050-02`).
  - `sanitize_stderr_for_log` (`qubes/utils.py:359`): hard 4096-byte slice caps CPU/log size in this helper (note: callers' `p.communicate()` is outside this chunk).
- Result: Persistent startup crash error path tracked in `LEAD Q43-D-0050-02`; remaining error paths clean.

## i. Historical QSB & duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` (159 `qubes-core-admin` entries) and `/srv/lanes/qubeswave/ref/tracker/`:
  - `QSB-038` (qube name handling / qrexec bypass), `QSB-066` (libvirt XML injection), `QSB-118` (`qvm-copy-to-vm` error reporting): unrelated to `qubes/log.py` and `qubes/utils.py`; `sanitize_stderr_for_log` (`qubes/utils.py:356-367`) properly strips control chars/newlines.
  - `ADV:42-MEDIUM` / `QubesOS/qubes-core-admin#1009` (`pci: do not enable no-strict-reset/permissive for False`): touches `qubes/ext/pci.py` option parsing, not `path_to_sbdf`/`sbdf_to_path`/`is_pci_path`.
  - `ADV:92-LOW-OPTIN-limited-gui-domain-can-assign-dom0-pci-devices` (`qubes-issues#11423`): covers `qubes-mgmt-salt-dom0-virtual-machines`'s `template-gui.jinja` putting `sys-gui` into `admin-local-rwx`; distinct from our `path_to_sbdf` aliasing bypass (`LEAD Q43-D-0050-01`) and `sbdf_to_path` `load_extras` startup crash (`LEAD Q43-D-0050-02`), though it confirms that `sys-gui` setups exercise `admin.vm.device.pci.{Assign,Attach}` in real opt-in configurations.
  - `ADV:RETRACTED-19-HIGH-OPTIN-sys-gui-device-backend-domain-check` (`qubes-issues#11323`): retracted backend-domain and `devices_denied` claims; unrelated to PCI path topology resolution or `qubes.xml` loading crashes.
  - `QubesOS/qubes-core-admin#1047` / `ben-grande/qubes-core-admin#1`: performance PRs for device listing caches; unrelated to `path_to_sbdf`/`sbdf_to_path` security validation.
- Result: Both `LEAD Q43-D-0050-01` and `LEAD Q43-D-0050-02` are **new** (not present in `history.tsv` or `ref/tracker/`), and both exist identically in `r44`.
