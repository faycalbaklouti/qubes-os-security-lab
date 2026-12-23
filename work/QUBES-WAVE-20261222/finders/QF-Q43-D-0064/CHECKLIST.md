# Bug-Class Sweep Checklist: Q43-D-0064 (`qubes-core-admin/qubes/storage/__init__.py:1-900`)

Target tree: `r43` (`/srv/lanes/qubeswave/trees/r43/qubes-core-admin/qubes/storage/__init__.py`, lines 1-900, 62 functions).
Comparison tree: `r44` (`/srv/lanes/qubeswave/trees/r44/qubes-core-admin/qubes/storage/__init__.py`).

## a. C memory & integer safety
- **Checked:** Pure Python module (no C buffers, pointers, or ctypes). Checked integer parsing/bounds across `Volume.__init__` (`__init__.py:144,149`), `Storage.set_revisions_to_keep` (`__init__.py:812-830`), and upstream Admin API `validate_size` (`qubes/api/__init__.py:249-263`, enforcing ASCII digits only, `< 20` digits, no leading zeros, optional `-` when `allow_negative=True`).
- **Found:** Clean. `Storage.set_revisions_to_keep` rejects `value < -1` (`__init__.py:813`). Large positive `revisions_to_keep` values (up to 19 digits) are only compared against `len(revisions)` in pool drivers without pre-allocating memory.

## b. Shared memory & double-fetch / TOCTOU
- **Checked:**
  - `Volume.start_encrypted` (`__init__.py:231-245`): checks `os.path.exists(name)` before `cryptsetup -- close`, then `self.start()`, then `cryptsetup open`. Executed in dom0 under VM startup flow (`QubesVM.start` holds `startup_lock`), with `/dev/mapper/` owned by root in dom0; no guest can create or race `/dev/mapper/` nodes.
  - `Volume.stop_encrypted` (`__init__.py:272-274`): checks `os.path.exists(name)` before `cryptsetup -- close`, then calls `self.stop()`. Runs in dom0 after domain teardown or start failure.
  - `Storage.start` (`__init__.py:834-857`) & `Volume.is_running` (`__init__.py:536-537`): checks `vol.source.snapshots_disabled and vol.source.is_running()` before starting volumes, then creates `vol.state_file` after `void_coros_maybe`. Only dom0/admin-local-rwx can start a template and its dependent VM concurrently; the template guest is not spawned until after `Storage.start` completes (`qubesvm.py:1477,1496`).
- **Found:** Clean under the cross-boundary threat model (no guest-controlled shared memory or guest-raceable dom0 state).

## c. Path, filename & filesystem safety
- **Checked:**
  - `Volume.encrypted_volume_path` (`__init__.py:454-469`): escapes `qube_name` via `.replace("_", "_u").replace("-", "_d")` (strictly injective, strips all `-`) and constructs `/dev/mapper/vm-volatile-<escaped>-crypt@<device_name>`. Cannot collide with LVM (`/dev/mapper/<vg>-<lv>` has one un-doubled `-`), LUKS (`luks-<uuid>`), or other qubes. `qube_name` is validated by `qubes.vm.validate_name` (<=31 chars, `[A-Za-z0-9_-]`), keeping dm-crypt device names well under `DM_NAME_LEN` (128).
  - `Volume.start_encrypted` (`__init__.py:228-234,246-258`) & `Volume.stop_encrypted` (`__init__.py:269-273`): assert `name.startswith("/dev/mapper/")`; `start_encrypted` also asserts `"/" not in name[12:]` and writes 64 KiB of zeros (`BYTES_TO_ZERO`) to `/dev/mapper/...`.
  - `Volume.state_file` (`__init__.py:526-534`): escapes `f"{self.pool.name}:{self.vid}".replace("-", "--").replace("/", "-")` (removes all `/`) and prefixes `volume-running-` under dom0 root-owned `/var/run/qubes/`. No path traversal possible.
  - `Storage.kernels_dir` (`__init__.py:679-694`): joins `qubes_kernels_base_dir` with `self.vm.kernel` (or delegates to `volumes["kernel"].kernels_dir`). Checked `_setter_kernel` (`qubes/vm/qubesvm.py:69-81`): rejects `"/"` but allows `".."` or `"."`, which `@tag:backup-restore-mgmt` can set via `admin.vm.property.Set` on `@tag:backup-restore-in-progress`. Traced all consumers (`qubesvm.py:308,2032,2038,2073,2707`): they only read root-owned dom0 files (`vmlinuz`, `initramfs`, `modules.img`, `default-kernelopts-*.txt`, `memory-hotplug-supported`) inside `/var/lib/qubes/`, none of which are guest-writable, and `templates/libvirt/xen.xml` uses Jinja2 `autoescape=True` (`qubes/app.py:1036`).
- **Found:** Clean (no exploitable path traversal or symlink/temp-file vulnerability in chunk `1-900`).

## d. Protocol framing & escaping
- **Checked:**
  - `Volume.__xml__` (`__init__.py:179-181`) & `Volume.config` (`__init__.py:488-510`): uses `_sanitize_config` (`__init__.py:1110-1122`) and `lxml.etree.Element("volume", **config)` (no XML string interpolation; Admin API-modifiable fields are typed `int`/`bool`).
  - `Storage.attach` (`__init__.py:636-649`): constructs `<disk>` XML using `lxml.etree.Element`/`SubElement.set` (proper XML attribute escaping).
  - `Storage._is_already_attached` (`__init__.py:658-665`), `Storage.detach` (`__init__.py:667-677`), `Storage.used_frontends` (`__init__.py:878-886`): parse dom0 libvirt `XMLDesc()` with `lxml.etree.fromstring` and compare attributes using exact Python string equality (no XPath string interpolation in `r43`).
  - `Storage.resize` (`__init__.py:703-718`) -> `QubesDaemonProtocol.send_exception` (`qubes/api/__init__.py:461-470`): calls `self.vm.run_service_for_stdio("qubes.ResizeDisk", input=volume.name.encode(), user="root")` **without** `filter_esc=True`, then formats `e.stderr.decode("ascii", errors="ignore").replace("%", "")` directly into `StoragePoolException` without calling `qubes.utils.sanitize_stderr_for_log`.
- **Found:** **LEAD `Q43-D-0064-01`** (`qubes/storage/__init__.py:709-717`): Unsanitized guest `stderr` from `qubes.ResizeDisk` injects raw terminal escape sequences (`\x1b` CSI/OSC/DCS) into dom0 `qvm-volume`/terminal output and `qubesd` debug logs, and injects raw NUL bytes (`\x00`) that break the NUL-delimited `0x32` Admin API exception framing in `QubesDaemonProtocol.send_exception`.

## e. Command & option injection (Shell/C/Python)
- **Checked:**
  - `Volume.start_encrypted` (`__init__.py:235-258`): calls `qubes.utils.cryptsetup("--", "close", name)` and `qubes.utils.cryptsetup("--key-file=/dev/urandom", "--cipher=aes-xts-plain64", "--type=plain", "--", "open", self.block_device().path, name)` via `asyncio.create_subprocess_exec` (`qubes/utils.py:318,340-353`, no shell, explicit `--` option terminator). Non-root fallback runs `dd` via `create_subprocess_exec` with `of=/dev/mapper/<name>` (no shell, `"/" not in name`).
  - `Volume.stop_encrypted` (`__init__.py:273`): calls `qubes.utils.cryptsetup("--", "close", name)` with explicit `--` terminator and no shell.
  - `Storage.resize` (`__init__.py:709-711`): invokes `qrexec-client` via `asyncio.create_subprocess_exec` (`qubes/vm/qubesvm.py:1902-1910`) with fixed service string `"root:QUBESRPC qubes.ResizeDisk dom0"` and passes `volume.name.encode()` on stdin (no shell, no guest-controlled argv).
- **Found:** Clean (no command or option injection).

## f. Policy, authorization & state machine
- **Checked:**
  - Default qrexec policies (`qubes-rpc-policy/85-admin-backup-restore.policy`, `90-admin-default.policy.header`): `@tag:backup-restore-mgmt` (paranoid backup restore DispVM) can call `admin.vm.volume.{Import,ImportWithSize,Info,List,Set.revisions_to_keep}` on `@tag:backup-restore-in-progress` and `admin.vm.Create.*` / `admin.vm.property.Set`; `BackupRestoreExtension` (`qubes/ext/backup_restore.py:34-40`) blocks starting any VM tagged `backup-restore-in-progress`. All other `admin.vm.volume.*` (`Resize`, `Revert`, `CloneFrom`, `CloneTo`, `Clear`, `Set.rw`, `Set.ephemeral`) require `admin-local-rwx`.
  - `Volume.ephemeral` setter (`__init__.py:200-215`): rejects enabling ephemeral on `snap_on_start`, `save_on_stop`, non-dom0, or read-only volumes. Although `admin.vm.volume.Set.ephemeral` (`admin.py:583`) does not enforce `is_halted()`, `Storage.stop` (`__init__.py:862-865`) unconditionally calls `stop_encrypted` so dm-crypt devices are still cleaned up if `ephemeral` is flipped to `False` while running.
  - `Storage.set_revisions_to_keep` (`__init__.py:812-830`): enforces `value >= -1` and requires the VM (and any running DispVMs of an AppVM) to be halted when toggling `-1` (`snapshots_disabled`).
  - `Storage._update_volume_config_source` (`__init__.py:570-584`): walks acyclic VM template hierarchy (`DispVM -> AppVM -> TemplateVM`).
  - Dead/non-security defects noted: `Volume.__neq__` (`__init__.py:170-171`) is an unreachable typo for `__ne__`; `Storage.unused_frontend` (`__init__.py:871-876`, legacy dead path with no production callers) calls `list.difference()` on `AVAILABLE_FRONTENDS` in `r43` (fixed in `r44`); `Storage.detach` (`__init__.py:672`, legacy dead path) indexes `disk.xpath("source")[0]` without empty check.
- **Found:** Clean for cross-boundary policy/authorization bypasses.

## g. Network & firewall
- **Checked:** Whole chunk (`qubes/storage/__init__.py:1-900`).
- **Found:** Not applicable; storage abstraction contains no network interface, routing, DNS, or nftables/firewall logic.

## h. Error paths & resource exhaustion
- **Checked:**
  - `Storage.resize` (`__init__.py:703-718`): calls `self.vm.run_service_for_stdio("qubes.ResizeDisk", input=volume.name.encode(), user="root")` without `stdout=subprocess.DEVNULL`, without any output byte cap (buffered unboundedly by `asyncio.subprocess.Process.communicate()` in `qubes/vm/qubesvm.py:1934`), and without `asyncio.wait_for(..., timeout=...)`.
  - `Volume.start_encrypted` (`__init__.py:217-258`) & `Storage.start`/`stop`/`remove` (`__init__.py:777-798,832-869`): checked partial failure cleanup (`qubesvm.py:1477-1537` calls `storage.stop()` on post-storage start failure; if `storage.start()` itself raises midway, already-started volumes stay started until next stop/remove — dom0-local error edge case, not guest-triggerable because the guest is not yet spawned). If a volume is smaller than `BYTES_TO_ZERO` (64 KiB), zeroing in `start_encrypted` raises `OSError` and aborts VM start cleanly.
- **Found:** **LEAD `Q43-D-0064-02`** (`qubes/storage/__init__.py:709-711`): Compromised running qube can exhaust dom0 `qubesd` memory (OOM DoS affecting all qubes) by flooding `qubes.ResizeDisk` stdout/stderr, or stall `admin.vm.volume.Resize` indefinitely before `qubes/api/admin.py:518` persists `qubes.xml`.

## i. Historical QSB & duplicate check
- **Checked:** Searched `/srv/lanes/qubeswave/history.tsv` (636 entries) and `/srv/lanes/qubeswave/ref/tracker/` (`advisories/`, `docs/`, `work/`) for `storage/__init__.py`, `Storage.resize`, `qubes.ResizeDisk`, `run_service_for_stdio`, `sanitize_stderr_for_log`, `filter_esc`, `send_exception`, `ephemeral`, `cryptsetup`, and `kernels_dir`.
- **Related prior items reviewed:**
  - `QSB-050` (TemplateVM reinstall private volume reset) — unrelated.
  - `QSB-066` (libvirt XML injection via features) — fixed by Jinja `autoescape=True` (`qubes/app.py:1036`); XML paths in `Storage` use `lxml.etree` safely.
  - `QSB-118` (dom0 command injection in `qvm-copy-to-vm` error reporting) — different component (`qfile-dom0-agent.c` / `gui-fatal.c`).
  - `ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion` — covers `qmemman` and `qubesdb-daemon`, not `qubesd`/`Storage.resize`.
  - `ADV:11-LOW-dom0-qubesd-startup-and-save-failures` — covers dotted VM names and control chars in `qubes.xml` save, not `Storage.resize` stderr or `send_exception` framing.
- **Found:** Neither `Q43-D-0064-01` nor `Q43-D-0064-02` appears in `history.tsv` or `ref/tracker/`; both are new and also present identically in `r44` (`qubes/storage/__init__.py:708-723`).
