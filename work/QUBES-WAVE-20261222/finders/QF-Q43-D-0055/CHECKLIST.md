# Bug-Class Sweep Checklist: Chunk `Q43-D-0055`

Target: `/srv/lanes/qubeswave/trees/r43/qubes-core-admin/qubes/api/admin.py:1777-2192` (14 functions, 416 lines, Python).
Comparison tree checked: `/srv/lanes/qubeswave/trees/r44/qubes-core-admin/qubes/api/admin.py` (plus `qubes/api/__init__.py`, `qubes/ext/admin.py`, `qubes/firewall.py`, `qubes/backup.py`, `qubes-rpc-policy/generate-admin-policy`).

## a. C memory & integer safety
- Checked: Pure Python chunk with one ctypes FFI boundary in `vm_notes_set` (`qubes/api/admin.py:2171-2180`) calling `libqubes-pure.so.0` `qubes_pure_code_point_safe_for_display(uint32_t)`.
  - Verified C signature at `qubes-linux-utils/qrexec-lib/unicode.c:12` and `pure.h:190` (`bool qubes_pure_code_point_safe_for_display(uint32_t code_point)`). `safe_for_display.restype = c_bool` is set (`admin.py:2173`); `argtypes` is unset so Python `ord(c)` (`0..0x10FFFF`) passes as 32-bit `c_int`, which is bit-identical to `uint32_t` for all Unicode scalar values. No out-of-bounds memory access or truncation.
- Checked integer/timestamp parsing reached from this chunk:
  - `vm_firewall_set` (`admin.py:1833`) -> `qubes/firewall.py:169-237`: `DstPorts` bounds ports `0 <= p < 65536` and `lo <= hi`; `IcmpType` bounds `len <= 3`, `isdigit()`, `0 <= v <= 255`; `DstHost` prefixlen bounded `0..32` (IPv4) / `0..128` (IPv6); `Expire` calls `datetime.datetime.fromtimestamp(int(untrusted_value))` (unbounded digits can raise `OverflowError`/`OSError`/`ValueError`, caught by `QubesDaemonProtocol.respond` as unhandled exception and connection aborted; valid far-future timestamps up to year 9999 succeed and feed into `Firewall.save()` timer issue in section h).
  - `_send_stats_single` (`admin.py:2093-2096`): casts hypervisor `xc.domain_getinfo` values with `int(...)`; no untrusted guest arithmetic.
  - `vm_notes_set` (`admin.py:2162`): `len(untrusted_payload) > 256000` (already superseded by `QubesDaemonProtocol.buffer_size = 65536` at `qubes/api/__init__.py:293`).
- Found: Clean for C memory/integer corruption; integer/timestamp range in `Expire` enables far-future timers (see section h / `LEAD Q43-D-0055-01`).

## b. Shared memory & double-fetch
- Checked: No direct Xen grant rings, vchan rings, or X11 SHM buffers in this chunk.
- Checked async/state TOCTOU windows:
  - `backup_execute` (`admin.py:1986-2004`): `await self._load_backup_profile(self.arg)` yields to the event loop while calling `passphrase_vm.run_service_for_stdio(...)` BEFORE checking `self.arg in self.app.api_admin_running_backups` and BEFORE inserting `self.app.api_admin_running_backups[self.arg] = backup_task`. Result: a stalled `passphrase_vm` cannot be cancelled via `admin.backup.Cancel`, and concurrent `admin.backup.Execute` calls on the same profile bypass the duplicate-backup guard during the await (`LEAD Q43-D-0055-02`).
  - `backup_info` (`admin.py:2043-2048`): `os.path.exists(profile_path)` before `open(profile_path)` in `_load_backup_profile` operates on root-owned `/etc/qubes/backup/`; no untrusted race.
  - `vm_firewall_set` (`admin.py:1840-1841`) -> `Firewall.save()` (`qubes/firewall.py:626-635`): assigns `self.dest.firewall.rules = rules` and atomically writes `firewall.xml` BEFORE firing `firewall-changed` -> `NetVMMixin.reload_firewall_for_vm` (`qubes/vm/mix/net.py:511-531`). If QubesDB write fails on a >3072-byte `dsthost`, in-memory rules and `firewall.xml` stay poisoned while QubesDB rules for the VM were already wiped via `untrusted_qdb.rm(base_dir)` (`LEAD Q43-D-0055-01`).
  - `vm_notes_set` (`admin.py:2192`) -> `QubesVM.set_notes` (`qubes/vm/qubesvm.py:2757-2765`): opens `notes.txt` with `"w"` (non-atomic truncate/write, dom0-owned directory; reliability detail only).
- Found: Async registration TOCTOU in `backup_execute` (`LEAD Q43-D-0055-02`) and save-before-QubesDB-validation ordering in `vm_firewall_set` (`LEAD Q43-D-0055-01`).

## c. Path, filename & filesystem safety
- Checked backup profile path construction (`admin.py:1865-1869, 1978-1986, 2017-2018, 2035-2043`):
  - `profile_path = os.path.join(qubes.config.backup_profile_dir, profile_name + ".conf")`.
  - All three public callers (`backup_execute`, `backup_cancel`, `backup_info`) enforce `self.enforce(self.arg)` and `self.enforce("/" not in self.arg)`. `QubesDaemonProtocol.eof_received` (`qubes/api/__init__.py:331`) splits on the first `\0`, so `self.arg` cannot contain NUL, and `qrexec-daemon` `sanitize_name` restricts remote args to `[A-Za-z0-9_+.-]`. With `"/" not in self.arg` and suffix `".conf"`, even `self.arg == ".."` resolves to `/etc/qubes/backup/...conf` inside `/etc/qubes/backup`. No path traversal.
- Checked backup profile dom0 home `chown` side effect (`admin.py:2048` -> `_load_backup_profile:1959` -> `qubes/backup.py:454-476`):
  - Calling read-only `admin.backup.Info+<profile>` on any profile that includes `dom0` invokes `Backup.__init__` -> `get_files_to_backup()`, which runs `subprocess.check_call(["sudo", "chown", "-R", local_user, home_dir])` and recursively traverses `home_dir` (`LEAD Q43-D-0055-03`; note `chown` side effect overlaps `QubesOS/qubes-core-admin#1030`).
- Checked notes file path (`admin.py:2154, 2192` -> `qubes/vm/qubesvm.py:2741-2765`):
  - `os.path.join(self.dir_path, self.notes_file)` where `notes_file` is hardcoded `"notes.txt"` and `dir_path` is dom0-owned `/var/lib/qubes/<type>/<vm.name>`. No guest symlink or traversal exposure.
- Checked firewall XML path (`qubes/firewall.py:602, 626`): uses hardcoded `firewall_conf` in dom0-owned `vm.dir_path` with `qubes.utils.replace_file(..., permissions=0o664)`.
- Found: Unexpected dom0 filesystem mutation (`sudo chown -R`) from read-only `admin.backup.Info` (`LEAD Q43-D-0055-03`).

## d. Protocol framing & escaping
- Checked `QubesDaemonProtocol` framing (`qubes/api/__init__.py:330-350`): `connection_params, untrusted_payload = buf.split(b"\0", 1)`; `meth_arg, src, dest_type, dest = connection_params.split(b" ", 3)`; `dest_type` restricted to `name` or `keyword adminvm`; `decode_vm` validates VM name or exact 41-byte lowercase `uuid:`.
- Checked `vm_firewall_set` (`admin.py:1830-1836`) -> `Rule.from_api_string` (`qubes/firewall.py:450-478`):
  - `untrusted_payload.decode("ascii", errors="strict").splitlines()` splits on ASCII line separators (`\n`, `\r`, `\v`, `\f`, `\x1c`-`\x1e`); each line is strictly parsed by `RuleOption` (`safe_set = ascii_letters + digits + ":;,./-_[]"`) or `Comment` (`safe_set` + space). No XML/QubesDB/nftables delimiter injection (`\n`, `\0`, spaces, quotes, `{`, `}` are all rejected outside `Comment`, and `Comment.rule` returns `None` so comments never reach QubesDB/nftables).
- Checked `_load_backup_profile` passphrase framing (`admin.py:1910-1915`) -> `launch_scrypt` (`qubes/backup.py:206-241`):
  - Only `b"\n" not in passphrase` is checked (`admin.py:1915`). `launch_proc_with_pty` (`qubes/backup.py:183-191`) disables only `ECHO`, leaving `ICANON`, `ISIG`, `ICRNL`, `VKILL` (`0x15`), `VERASE` (`0x7f`), `VINTR` (`0x03`), `VQUIT` (`0x1c`), `VSUSP` (`0x1a`), `VEOF` (`0x04`) active!
  - Writing `b"<backup_id>!<filename>!" + passphrase + b"\n"` to this canonical-mode PTY lets `passphrase_vm` erase the `backup_id!filename!` domain-separation prefix (`0x15`), suspend/kill `scrypt` (`0x1a`/`0x03`/`0x1c`), split lines (`\r`), truncate C strings (`\x00`), supply an empty passphrase `b""` (reducing the key to public `backup_id!filename!`), or overflow Linux's 4096-byte canonical line buffer `N_TTY_BUF_SIZE` so `FileIO.write` drops `\n` or blocks (`LEAD Q43-D-0055-02`).
- Checked `_backup_progress_callback` (`admin.py:1964-1967`) and `_send_stats_single` (`admin.py:2090-2097`):
  - `send_event` (`qubes/api/__init__.py:446-459`) encodes ASCII `\0`-delimited key/value pairs. `profile_name` is ASCII without `\0`/`/`; `name` is a libvirt domain name; numeric fields are `int`/`float`. No framing injection.
- Checked `vm_notes_set` (`admin.py:2171-2186`):
  - Verified `qubes-linux-utils/qrexec-lib/unicode-allowlist-table.c` (217 lines): contains zero C0 (`0x00-0x1f`), DEL (`0x7f`), C1 (`0x80-0x9f`), Bidi override/isolate (`0x061c`, `0x202a-0x202e`, `0x2066-0x2069`), or surrogate (`0xd800-0xdfff`) code points. Only `\t` and `\n` are added explicitly; invalid UTF-8 raises `ProtocolError`. Clean.
- Found: Canonical-mode PTY control/length/empty-passphrase framing flaw in `_load_backup_profile` -> `launch_scrypt` (`LEAD Q43-D-0055-02`).

## e. Command & option injection (Shell/C/Python)
- Checked all subprocess invocations reachable from this chunk:
  - `_load_backup_profile` (`admin.py:1910`) -> `passphrase_vm.run_service_for_stdio("qubes.BackupPassphrase+" + self.arg)` -> `asyncio.create_subprocess_exec(qrexec_client_path, "-d", str(name), ..., "{}:QUBESRPC {} {}".format(user, service, source))`: uses `execve` (no shell), `self.arg` is ASCII without `/` or `\0`. Note minor bug at `admin.py:1911`: uses `self.arg` instead of `profile_name` (identical for all current callers; fixed in `r44`).
  - `_load_backup_profile` (`admin.py:1879, 1957-1958`) -> `Backup._wrap_and_send_files` (`qubes/backup.py:766-770`): `compression_filter` comes exclusively from root-owned `/etc/qubes/backup/<profile>.conf` in dom0 (trusted admin config, not untrusted VM input).
  - `Backup.get_files_to_backup` (`qubes/backup.py:469`): `subprocess.check_call(["sudo", "chown", "-R", local_user, home_dir])` uses fixed argv list with dom0 group/passwd lookups (no shell/arg injection, though unexpected side effect on read-only `backup_info`).
  - `vm_firewall_set` -> `qubesagent/firewall.py:525-562`: `DstHost` restricts hostnames to `[a-z0-9-._]`, resolved via `socket.getaddrinfo` (no shell), and `NftablesWorker` emits only IP addresses from `getaddrinfo` into `nft -f /dev/stdin`.
- Found: No command or option injection from untrusted inputs.

## f. Policy, authorization & state machine
- Checked `@qubes.api.method` classifiers and `generate-admin-policy` (`qubes-rpc-policy/generate-admin-policy:55-65`) for all 11 RPC endpoints in this chunk:
  - `admin.vm.device.denied.Remove`: `scope="local", write=True` -> `include/admin-local-rwx`. Missing `self.enforce(not self.arg)` in `r43` (fixed via `wants_arg=False` in `r44`); no bypass under default `*` rule.
  - `admin.vm.firewall.Get`: `scope="local", read=True` -> `include/admin-local-ro`. Missing `dest_adminvm=False` in `r43` (added in `r44`); `AdminVM` lacks `.firewall` so calling on `dom0` raises caught `AttributeError`.
  - `admin.vm.firewall.Set`: `scope="local", write=True` -> `include/admin-local-rwx` AND explicitly granted in default `85-admin-backup-restore.policy:16` (`@tag:backup-restore-mgmt -> @tag:backup-restore-in-progress`). Exposes `vm_firewall_set` to untrusted paranoid backup restore DispVM (`LEAD Q43-D-0055-01`).
  - `admin.vm.firewall.Reload`: `scope="local", execute=True` -> `include/admin-local-rwx`. Missing `dest_adminvm=False` in `r43` (added in `r44`).
  - `admin.backup.Execute`, `admin.backup.Cancel`: `scope="global", execute=True` -> `include/admin-global-rwx` (dom0/full-admin only).
  - `admin.backup.Info`:
    1. **Out-of-scope VM disclosure (`admin.py:2038, 2048-2049`, `qubes/backup.py:488-576`)**: `backup_info` computes `domains = self.fire_event_for_filter(self.app.domains)` and passes `filtered_domains=domains` to `Backup.get_backup_summary()`, but `get_backup_summary` prints EVERY VM in `self._files_to_backup` (unfiltered `self.app.domains` from `_load_backup_profile:1933`, including `dom0` home, `vault`, `sys-net`, `sys-firewall`, types, sizes, running state, snapshot state, total size) without checking `filtered_domains`, using `filtered_domains` ONLY for `"VMs not selected for backup:"` (`LEAD Q43-D-0055-03`).
    2. **Wrong `arg` in `AdminExtension.admin_vm_list` (`qubes/ext/admin.py:95-120`)**: forwards `"+" + arg` (the backup profile name) as the argument to `admin.vm.List`, breaking policies matching `admin.vm.List +` (`LEAD Q43-D-0055-03`).
    3. **Misclassified scope in `r43` (`admin.py:2031`)**: tagged `scope="local", read=True` -> `include/admin-local-ro` despite `self.enforce(self.dest.name == "dom0")`; changed to `scope="global", read=True` -> `include/admin-global-ro` in `r44`, which directly exposes `admin.backup.Info` to opt-in read-only GUI domains (`sys-gui` with `admin-global-permissions: ro`) (`LEAD Q43-D-0055-03`).
  - `admin.vm.Stats`: `scope="global", read=True` -> `include/admin-global-ro`. Calls `stats_filters = self.fire_event_for_permission()` (`admin.py:2111`), but `r43` `qubes/ext/admin.py` has NO handler for `admin-permission:admin.vm.Stats`, so `stats_filters` is always empty and all running VMs' names, CPU, and RAM stats leak to any `admin-global-ro` caller (`LEAD Q43-D-0055-04`; duplicate of tracker `ADV:89`, fixed in `r44`).
  - `admin.vm.CurrentState`: `scope="local", read=True` -> `include/admin-local-ro`. Enforces empty arg/payload and per-VM policy. Clean.
  - `admin.vm.notes.Get` / `admin.vm.notes.Set`: `scope="local", read/write` -> `include/admin-local-ro` / `admin-local-rwx`. Missing `self.enforce(not self.arg)` in `r43` (fixed via `wants_arg=False` in `r44`); no bypass under default `*` policy.
- Found: Three policy/authorization/state-machine leads (`LEAD Q43-D-0055-01`, `02`, `03`, `04`).

## g. Network & firewall
- Checked `vm_firewall_get` (`1812-1824`), `vm_firewall_set` (`1826-1841`), `vm_firewall_reload` (`1843-1854`) end to end through `qubes/firewall.py`, `qubes/vm/mix/net.py:511-531, 748-766`, `qubes/ext/r3compatibility.py:74-125`, and `qubes-core-agent-linux/qubesagent/firewall.py`:
  - `Firewall.policy` is always `drop` (`qubes/firewall.py:505`), empty rule list fails closed (drop all).
  - `qdb_entries(addr_family=4|6)` separates `dst4` and `dst6` cleanly (`qubes/firewall.py:654-656`).
  - `DstHost("")` (`action=accept dsthost=`) is accepted by `qubes/firewall.py:130-137`, serialized as `dsthost=`, and causes `socket.getaddrinfo('', None)` -> `gaierror` -> `RuleParseError` -> `qubesagent/firewall.py:319` fails closed to `[{'action': 'drop'}]` (verified via local Python `socket.getaddrinfo` check; no fail-open bypass).
  - `DstHost` has NO length limit: a >3050-byte `dsthost` (so serialized rule exceeds `QDB_MAX_DATA = 3072` in `qubes-core-qubesdb/include/qubesdb.h:93` and `daemon/db-cmds.c:127`) passes `vm_firewall_set` and is saved to `firewall.xml`, then raises `qubesdb.Error` in `NetVMMixin.reload_firewall_for_vm` (`qubes/vm/mix/net.py:527`) AFTER `untrusted_qdb.rm(base_dir)` wiped existing rules and BEFORE the watch trigger write, and aborts `NetVMMixin.on_domain_qdb_create` (`mix/net.py:752-759`) if `sys-firewall` restarts while such a VM is running (`LEAD Q43-D-0055-01`).
  - Upstream/downstream interface spoofing rules (`qubesagent/firewall.py:486-507`) are outside this chunk and unaffected by `vm_firewall_*` API handlers.
- Found: `QDB_MAX_DATA` rule length mismatch in `vm_firewall_set` -> `DstHost` -> `reload_firewall_for_vm` (`LEAD Q43-D-0055-01`).

## h. Error paths & resource exhaustion
- Checked request size cap: `QubesDaemonProtocol.buffer_size = 65536` (`qubes/api/__init__.py:293`) caps every incoming `admin.*` request at 64 KiB in both `r43` and `r44`.
- Checked `vm_firewall_set` (`admin.py:1826-1841`) -> `Firewall.save()` (`qubes/firewall.py:637-643`):
  - Every `admin.vm.firewall.Set` call with a future `expire=<epoch>` schedules a new `loop.call_later(delay, self._expire_rules)` without storing or cancelling previous `TimerHandle`s, leaking handles (and pinned `Firewall`/`QubesVM` references even after VM removal) and enabling a synchronized thundering herd of blocking `load()` + atomic `save()` + `firewall-changed` calls in `qubesd` (`LEAD Q43-D-0055-01`).
  - `vm_firewall_set` also mutates `self.dest.firewall.rules = rules` before `self.dest.firewall.save()` succeeds, leaving in-memory state dirty on save failure.
  - Non-ASCII payloads in `vm_device_denied_remove` (`1791`) and `vm_firewall_set` (`1830`) raise unhandled `UnicodeDecodeError` in `r43` (fixed to `ProtocolError` in `r44`), caught and aborted by `QubesDaemonProtocol.respond`.
- Checked `_load_backup_profile` (`admin.py:1910`) & `backup_execute` (`admin.py:1994`):
  - `passphrase_vm.run_service_for_stdio(...)` calls `await p.communicate()` with NO stdout/stderr byte cap and NO timeout (`qubes/vm/qubesvm.py:1933`): compromised `passphrase_vm` can OOM `qubesd` or hang `backup_execute` indefinitely before `api_admin_running_backups` is populated (`LEAD Q43-D-0055-02`).
- Checked `backup_info` (`admin.py:2048`):
  - `Backup.__init__` -> `get_files_to_backup()` runs synchronous `subprocess.check_call(["sudo", "chown", "-R", ...])` and synchronous `get_disk_usage(home_dir)` on `qubesd`'s main asyncio event loop, blocking all `qubesd` operations for every qube (`LEAD Q43-D-0055-03`).
- Checked `vm_stats` (`admin.py:2101-2130`):
  - Sets `self.cancellable = True` so client disconnect cleanly stops the loop via `QubesDaemonProtocol.connection_lost`. In `r43`, `get_vm_stats` has no shared cache (unlike `r44`'s `check_stats_cache_validity()`), so multiple `admin-global-ro` connections repeat `xc.domain_getinfo(0, 1024)` every `stats_interval` (minor compared to already-known `ADV:89`).
- Checked `vm_notes_set` (`admin.py:2171-2186`):
  - Calls `CDLL(LIBQUBES_PURE)` per invocation and invokes ctypes once per character (up to 65,536 chars per request, restricted to `admin-local-rwx`). Low overhead, no persistent leak/hang.
- Checked `vm_device_denied_remove` (`admin.py:1806`):
  - `i not in to_remove` uses `list` lookup (`O(N*M)`), bounded by 64 KiB payload (~9,362 entries) and restricted to `admin-local-rwx`.
- Found: Resource exhaustion / blocking event-loop issues in `LEAD Q43-D-0055-01`, `02`, and `03`.

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - Historical QSBs checked: QSB-038 (qube name policy bypass — `decode_vm` validates names/UUIDs), QSB-047 (DispVM firewall — separate lifecycle path), QSB-051 (backup compression filter on restore — `_load_backup_profile` only reads dom0-owned `/etc/qubes/backup/*.conf`), QSB-066 (XML injection — firewall `RuleOption`/`Comment` safe_set excludes XML special chars).
  - Prior tracker advisories & audits checked:
    - `ADV:89-LOW-OPTIN-limited-gui-domain-sees-names-and-activity-of-other-qubes` (`history.tsv:226`): **exact duplicate** of `LEAD Q43-D-0055-04` (`admin.vm.Stats` missing filter in `r43`, fixed in `r44` commit `4c9e3d0b`).
    - `docs/audits/dom0-core-and-xen-notes-2026-12-13.md:104`: erroneously listed `admin.backup.Info` as "filtered per qube by the admin extension", missing the `Backup.get_backup_summary` `filtered_domains` bypass and wrong `+arg` in `ext/admin.py:114` (`LEAD Q43-D-0055-03` is **new**; only the underlying `sudo chown -R` in `qubes/backup.py:469` overlaps `docs/submissions.md:32` PR `QubesOS/qubes-core-admin#1030`).
    - `ref/tracker/audit/phase1/core-admin.md:99-107` (`L3`): previously noted canonical-mode PTY control characters (`0x15`/`0x7f`/`0x03`) in `qubes/backup.py:236` / `admin.py:1915` (unfixed in `r43` and `r44`); the unbounded `run_service_for_stdio` stdout/stderr OOM/no-timeout hang, uncancellable pre-registration await in `backup_execute`, empty passphrase, and >4095-byte `N_TTY_BUF_SIZE` truncation in `LEAD Q43-D-0055-02` are **new**.
    - `ADV:04-HIGH` / `ADV:05-MEDIUM` (`history.tsv:137,139`): covered missing `_expire_rules` rescheduling on `Firewall.load()`/`clone()` (and a patch cancelling `_expire_timer` on disk removal), whereas uncancelled `loop.call_later` accumulation across repeated `admin.vm.firewall.Set` calls from `@tag:backup-restore-mgmt` and >3072-byte `dsthost` exceeding `QDB_MAX_DATA` in `LEAD Q43-D-0055-01` are **new** and present in both `r43` and `r44`.
    - `ADV:92-LOW-OPTIN-limited-gui-domain-can-assign-dom0-pci-devices` (`history.tsv:229`): covers Salt formula granting `admin-local-rwx` to limited `sys-gui` (separate repo `qubes-mgmt-salt-dom0-virtual-machines`).
