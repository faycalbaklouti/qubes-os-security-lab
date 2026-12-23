# Security Audit Findings: Chunk `Q43-D-0055`

Chunk: `qubes-core-admin/qubes/api/admin.py:1777-2192` (`r43`, 14 functions).
Leads recorded: 4 distinct leads covering 5 `lead` rows in `LEDGER.tsv` (`vm_firewall_set`, `_load_backup_profile`, `backup_execute`, `backup_info`, `vm_stats`).

---

## LEAD Q43-D-0055-01 | qubes-core-admin/qubes/api/admin.py:1826 | admin.vm.firewall.Set allows uncancelled qubesd timer accumulation and >3072-byte dsthost breaking QubesDB firewall reload

- **Trust boundary and call chain:**
  - `guest (@tag:backup-restore-mgmt DispVM during paranoid backup restore, or any admin-local-rwx VM) -> dom0 (qubesd)` and `guest -> dom0 -> NetVM (sys-firewall)`.
  - Default qrexec policy `qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:16` (`admin.vm.firewall.Set * @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0`) -> `/etc/qubes-rpc/admin.vm.firewall.Set` -> `QubesDaemonProtocol.respond` (`qubes/api/__init__.py:354`) -> `QubesAdminAPI.vm_firewall_set` (`qubes/api/admin.py:1826-1841`) -> `qubes.firewall.Rule.from_api_string` (`qubes/firewall.py:450-478`) -> `DstHost.__init__` (`qubes/firewall.py:130-137`) / `Expire.__init__` (`qubes/firewall.py:228-237`) -> `Firewall.save` (`qubes/firewall.py:600-643`) -> `NetVMMixin.on_firewall_changed` / `on_pre_spawn` / `on_domain_qdb_create` (`qubes/vm/mix/net.py:748-766`) -> `NetVMMixin.reload_firewall_for_vm` (`qubes/vm/mix/net.py:511-531`) -> `qubesdb.write` (`qubes-core-qubesdb/client/qdb-client.c:676`, `daemon/db-cmds.c:127`).

- **Attacker control, vulnerable code, and defect:**
  - Attacker controls `untrusted_payload` (up to 65,536 bytes per call, unlimited calls while the restore runs or while holding `admin-local-rwx`).
  - Vulnerable code in `qubes-core-admin/qubes/api/admin.py:1826-1841`:
    ```python
    @qubes.api.method("admin.vm.firewall.Set", scope="local", write=True)
    async def vm_firewall_set(self, untrusted_payload):
        self.enforce(not self.arg)
        rules = []
        for untrusted_line in untrusted_payload.decode(
            "ascii", errors="strict"
        ).splitlines():
            rule = qubes.firewall.Rule.from_api_string(
                untrusted_rule=untrusted_line
            )
            rules.append(rule)

        self.fire_event_for_permission(rules=rules)

        self.dest.firewall.rules = rules
        self.dest.firewall.save()
    ```
  - Downstream in `qubes-core-admin/qubes/firewall.py:130-137` (`DstHost.__init__`) and `637-643` (`Firewall.save`):
    ```python
                    self.type = "dsthost"
                    self.prefixlen = 0
                    safe_set = string.ascii_lowercase + string.digits + "-._"
                    if not all(c in safe_set for c in untrusted_value):
                        raise ValueError("Invalid hostname")
                    value = untrusted_value
    ```
    ```python
        if nearest_expire and not self.vm.app.vmm.offline_mode:
            loop = asyncio.get_event_loop()
            # by documentation call_at use loop.time() clock, which not
            # necessary must be the same as time module; calculate delay and
            # use call_later instead
            expire_when = nearest_expire - datetime.datetime.now()
            loop.call_later(expire_when.total_seconds(), self._expire_rules)
    ```
  - Two interacting defects occur:
    1. **Uncancelled `qubesd` timer leak and thundering-herd burst:** `Firewall.save()` discards the `asyncio.TimerHandle` returned by `loop.call_later(...)` and never cancels prior timers on subsequent `admin.vm.firewall.Set` calls or on VM removal. Repeated `admin.vm.firewall.Set` calls with future `expire=<epoch>` (valid up to year 9999) accumulate unbounded `TimerHandle` entries in dom0 `qubesd`'s event loop that pin the `Firewall` and `QubesVM` instances in memory past VM deletion, and targeting one near-future timestamp triggers `N` synchronous `self.load()` + atomic `self.save()` + `firewall-changed` calls in a single event-loop tick, stalling `qubesd` for all qubes.
    2. **Unbounded `dsthost` exceeds `QDB_MAX_DATA` (3072 bytes):** `DstHost` imposes no maximum hostname length (accepting up to ~65 KB in `[a-z0-9-._]`), and `vm_firewall_set` overwrites `self.dest.firewall.rules` and saves `firewall.xml` before `firewall-changed` writes to QubesDB. QubesDB enforces `QDB_MAX_DATA = 3072` (`qubes-core-qubesdb/include/qubesdb.h:93`, `client/qdb-client.c:676`, `daemon/db-cmds.c:127`). On a restored halted VM, `admin.vm.firewall.Set` succeeds and poisons `firewall.xml` so the VM later fails to start in `on_pre_spawn` -> `reload_firewall_for_vm`. On a running VM (e.g., from an `admin-local-rwx` caller), `reload_firewall_for_vm` calls `self.untrusted_qdb.rm(base_dir)` first and then aborts with `qubesdb.Error` before writing the completion watch entry; if `sys-firewall` subsequently restarts while that VM is running, `on_domain_qdb_create` (`qubes/vm/mix/net.py:752-759`) fails mid-loop and aborts firewall initialization for subsequent connected VMs.

- **Preconditions under Qubes OS defaults and unverified assumptions:**
  - Timer accumulation is reachable under default Qubes OS policy whenever the user runs `qvm-backup-restore --paranoid-mode` on an untrusted backup (the restore DispVM gets `@tag:backup-restore-mgmt` and restored qubes get `@tag:backup-restore-in-progress`), or from any opt-in VM with `admin-local-rwx` (e.g., `sys-gui`).
  - The cross-qube `sys-firewall` `on_domain_qdb_create` abort requires the poisoned VM to already be running when `admin.vm.firewall.Set` is called (opt-in `admin-local-rwx` caller, not halted paranoid-restore targets where `on_pre_spawn` stops the VM from starting).
  - Unverified assumption: exact rate of `qrexec` calls achievable by `@tag:backup-restore-mgmt` during a restore window before the user notices a slow restore (a few hundred calls over seconds is sufficient for a noticeable thundering herd; memory OOM requires tens of thousands of calls).

- **Decisive observation for verification:**
  - Call `admin.vm.firewall.Set` `N` times (e.g., 50 times) with a future `expire=<T>` on a test VM and verify whether `len(loop._scheduled)` grows by `N` instead of 1 and whether `Firewall._expire_rules` fires `N` times at `T` (and still fires after VM removal).
  - Call `admin.vm.firewall.Set` with a single rule containing a 3100-character ASCII lowercase `dsthost`, verify `firewall.xml` is saved with exit 0 on a halted VM and that `reload_firewall_for_vm` (or starting the VM) then raises `qubesdb.Error` after `untrusted_qdb.rm(base_dir)`.

- **Duplicate check:**
  - **New.** Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: `ADV:04-HIGH` and `ADV:05-MEDIUM` (`history.tsv:137,139`) addressed the converse bug (missing `_expire_rules` rescheduling on `Firewall.load()`/`clone()`, with one patch cancelling `_expire_timer` on `domain-remove-from-disk`), not uncancelled timer accumulation across repeated `admin.vm.firewall.Set` calls in stock code. Zero hits in `history.tsv` or `ref/tracker/advisories` and `docs` for `QDB_MAX_DATA` or `dsthost` length overflow.

- **Other tree (`r44`) status:**
  - **Same vulnerable code in `r44`.** Diffed `r43` vs `r44` `qubes/api/admin.py` and `qubes/firewall.py`: `r44` only wraps `UnicodeDecodeError` into `ProtocolError` and moves `wants_arg=False`/`dest_adminvm=False` to the decorator; `DstHost.__init__` still has no length bound and `Firewall.save()` still discards the `loop.call_later` handle.

- **Cross-repo variant check:**
  - `qubesidx.py similar r43:QubesAdminAPI.vm_firewall_set` top hits checked: `vm_firewall_get` (`admin.py:1812`, read-only), `NetVMMixin.reload_firewall_for_vm` (`mix/net.py:506`, directly exhibits the QubesDB failure after `rm`), `vm_firewall_reload` (`admin.py:1843`, triggers `firewall-changed` without mutating rules), `R3Compatibility.write_iptables_qubesdb_entry` (`ext/r3compatibility.py:80`, legacy iptables path skips if `qubes-firewall` feature is set, otherwise concatenates all rules into one QubesDB value also capped at `QDB_MAX_DATA`).
  - `qubesidx.py query --tree r43 "admin API sets firewall rules or schedules call_later timer without cancelling or writes unbounded string to qubesdb"` top hits checked: `Firewall._expire_rules` (`firewall.py:593`), `Firewall.save` (`firewall.py:600`), `vm_firewall_set` (`admin.py:1826`), `Firewall.qdb_entries` (`firewall.py:645`, no length check), `NetVMMixin.reload_firewall_for_vm` (`mix/net.py:506`), `qubes/utils.py:systemd_extend_timeout` (`218`, dom0-only systemd helper).

- **Confidence:** `medium` — Both missing checks (`DstHost` length vs `QDB_MAX_DATA = 3072` and discarded `loop.call_later` handles) are directly verified in `r43` and `r44` source, and `85-admin-backup-restore.policy:16` confirms default reachability during paranoid restore; rated `medium` rather than `high` because the default-reachable paranoid-restore scenario is an opt-in restore mode and causes DoS/resource leak rather than code execution or policy bypass.

---

## LEAD Q43-D-0055-02 | qubes-core-admin/qubes/api/admin.py:1910 | _load_backup_profile and backup_execute allow compromised passphrase_vm to OOM/hang qubesd uncancellably and inject canonical PTY control bytes into scrypt

- **Trust boundary and call chain:**
  - `passphrase_vm (compromised AppVM/VaultVM) -> dom0 (qubesd running as root)`.
  - dom0 (or global admin caller) invokes `admin.backup.Execute+<profile>` -> `QubesAdminAPI.backup_execute` (`qubes/api/admin.py:1969-2010`) -> `await self._load_backup_profile(self.arg)` (`qubes/api/admin.py:1994`, implementation at `1856-1962`) -> `await passphrase_vm.run_service_for_stdio("qubes.BackupPassphrase+" + self.arg)` (`qubes/api/admin.py:1910-1915`, `qubes/vm/qubesvm.py:1912-1941`) -> `Backup.backup_do` (`qubes/backup.py:832-990`) -> `_prepare_backup_header` / `_split_and_send` -> `launch_scrypt` (`qubes/backup.py:206-241`) -> `launch_proc_with_pty` (`qubes/backup.py:174-203`).

- **Attacker control, vulnerable code, and defect:**
  - When a backup profile in `/etc/qubes/backup/<profile>.conf` uses `passphrase_vm: <vm>`, the compromised `passphrase_vm` controls the entire stdout stream, stderr stream, timing, and exit behavior of the `qubes.BackupPassphrase+<profile>` qrexec service.
  - Vulnerable code in `qubes-core-admin/qubes/api/admin.py:1909-1915` (`_load_backup_profile`) and `1994-2004` (`backup_execute`):
    ```python
            try:
                passphrase, _ = await passphrase_vm.run_service_for_stdio(
                    "qubes.BackupPassphrase+" + self.arg
                )
                # make it foolproof against "echo passphrase" implementation
                passphrase = passphrase.strip()
                self.enforce(b"\n" not in passphrase)
    ```
    ```python
        backup = await self._load_backup_profile(self.arg)
        backup.progress_callback = functools.partial(
            self._backup_progress_callback, self.arg
        )

        # forbid running the same backup operation twice at the time
        if self.arg in self.app.api_admin_running_backups:
            raise qubes.exc.BackupAlreadyRunningError()

        backup_task = asyncio.ensure_future(backup.backup_do())
        self.app.api_admin_running_backups[self.arg] = backup_task
    ```
  - Downstream in `qubes-core-admin/qubes/vm/qubesvm.py:1933` (`run_service_for_stdio`) and `qubes-core-admin/qubes/backup.py:183-191, 236` (`launch_proc_with_pty`, `launch_scrypt`):
    ```python
        stdouterr = await p.communicate(input=input)
    ```
    ```python
        if not echo:
            termios_p = termios.tcgetattr(ctty_fd)
            # termios_p.c_lflags
            termios_p[3] &= ~termios.ECHO
            termios.tcsetattr(ctty_fd, termios.TCSANOW, termios_p)
    ...
        pty.write(passphrase + b"\n")
        pty.flush()
    ```
  - Four concrete failures arise across this boundary:
    1. **Unbounded stdout/stderr memory exhaustion in dom0 `qubesd`:** `run_service_for_stdio` calls `p.communicate()` with no byte cap on stdout or stderr; a compromised `passphrase_vm` streaming data on either descriptor exhausts dom0 RAM and OOM-kills `qubesd`.
    2. **Uncancellable hang & duplicate-backup race:** `_load_backup_profile` imposes no `asyncio.wait_for` timeout on `run_service_for_stdio`, AND `backup_execute` awaits `_load_backup_profile` before checking or inserting `self.app.api_admin_running_backups[self.arg]` (while `self.cancellable` remains `False`). If `passphrase_vm` holds stdout open without exiting, the backup hangs forever, `admin.backup.Cancel` returns `"Backup operation not running"`, and additional `admin.backup.Execute` calls on the same profile bypass `BackupAlreadyRunningError` and stack more hung tasks.
    3. **Canonical-mode PTY control character injection & empty passphrase:** `_load_backup_profile` checks only `b"\n" not in passphrase`. `launch_proc_with_pty` clears only `ECHO`, leaving `ICANON`, `ISIG`, `ICRNL`, `VKILL` (`0x15`), `VERASE` (`0x7f`), `VINTR` (`0x03`), `VQUIT` (`0x1c`), `VSUSP` (`0x1a`), `VEOF` (`0x04`) active. Byte `0x15` erases the `backup_id!filename!` per-chunk key-separation prefix (and prior bytes) before `scrypt` reads it; `0x1a` suspends `scrypt` (`SIGTSTP`) and hangs the backup; `0x03`/`0x1c` kills `scrypt`; `\r` splits the prompt via `ICRNL`; `\x00` truncates C strings in `scrypt`. Returning whitespace-only or empty stdout makes `passphrase.strip() == b""`, which passes `b"\n" not in passphrase` and `self.passphrase is None`, silently encrypting the entire backup using only the publicly known `backup_id!filename!` prefix.
    4. **Canonical PTY line-length overflow (>4095 bytes):** No maximum length is enforced on `passphrase`. Because `pty` is an unbuffered blocking `io.FileIO` (`open(pty_master, "wb+", buffering=0)`) connected to a canonical-mode Linux PTY (`N_TTY_BUF_SIZE = 4096`), a passphrase exceeding 4095 bytes causes a partial write that drops the trailing `\n` (deadlocking `scrypt` waiting for newline while `backup_do` awaits the confirmation prompt) or blocks `qubesd`'s event loop.

- **Preconditions under Qubes OS defaults and unverified assumptions:**
  - Requires a backup profile configured in dom0 with `passphrase_vm: <vm>` (a documented Qubes backup profile feature, not configured on a fresh install until a user creates such a profile) and dom0 (or a permitted admin caller) executing `admin.backup.Execute+<profile>`.
  - `passphrase_vm` is assumed to be compromised (or malfunctioning); while a compromised `passphrase_vm` already knows the passphrase it emits, it is still a lower-trust guest that must not be able to OOM or wedge dom0 `qubesd` or disrupt `scrypt` via TTY control signals.

- **Decisive observation for verification:**
  - Configure a test backup profile with `passphrase_vm` pointing to a test qube whose `qubes.BackupPassphrase` service (a) sleeps without closing stdout and observe that `admin.backup.Cancel` fails with `"Backup operation not running"` while `admin.backup.Execute` remains hung; (b) streams e.g. 128 MiB to stdout or stderr and observe `qubesd` RSS growing linearly without bound; (c) emits `b"foo\x15bar\n"` or `b"a\x1ab\n"` or `b" " * 1` or `b"A" * 5000 + b"\n"` and observe `launch_scrypt` erasing `backup_id!filename!`, hanging on `SIGTSTP`/missing newline, or encrypting with empty passphrase.

- **Duplicate check:**
  - **Partially reported / unfixed.** Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: `ref/tracker/audit/phase1/core-admin.md:99-107` (`L3`) previously noted the canonical-mode PTY control bytes (`0x15`, `0x7f`, `0x03`) at `qubes/backup.py:236` / `qubes/api/admin.py:1915`, and that issue remains unfixed in both `r43` and `r44`. The unbounded `run_service_for_stdio` stdout/stderr OOM & missing timeout, the uncancellable pre-registration await window in `backup_execute`, empty-passphrase acceptance, and >4095-byte PTY line truncation are **new**.

- **Other tree (`r44`) status:**
  - **Same vulnerable code in `r44`.** Diffed `r43` vs `r44` `qubes/api/admin.py` (`2446-2456`, `2532-2544`) and `qubes/backup.py`: `r44` only changed `"qubes.BackupPassphrase+" + self.arg` to `+ profile_name` and added a reason string to `self.enforce(b"\n" not in passphrase)`; all four flaws remain unchanged in `r44`.

- **Cross-repo variant check:**
  - `qubesidx.py similar r43:QubesAdminAPI._load_backup_profile` and `similar r43:QubesAdminAPI.backup_execute` hits checked: `backup_info` (`admin.py:2030`, uses `skip_passphrase=True`), `Backup.__init__` / `backup_do` (`backup.py:338, 832`; note `Backup._monitor_process` at `backup.py:806` calls `proc.stderr.read()` only after `proc.wait()`, so it is bounded by the 64 KiB kernel pipe buffer).
  - `qubesidx.py query --tree r43 "run_service_for_stdio reads untrusted VM stdout without size limit or writes passphrase to pty"` hits checked across `qubes-core-admin`: `QubesVM.run_service_for_stdio` (`qubes/vm/qubesvm.py:1912-1941`) itself has no size cap or default timeout; callers `qubes/storage/__init__.py:709` (`qubes.ResizeDisk`) and `qubes/ext/pci.py:506` (`qubes.DetachPciDevice`) also omit both `asyncio.wait_for` and `DEVNULL` redirection (same guest -> dom0 `qubesd` OOM/hang sibling pattern), whereas `qubes/vm/dispvm.py:506` uses both `wait_for` and `DEVNULL`, `qubes/ext/audio.py:109` uses `DEVNULL`, and `qubes/vm/mix/net.py:394` / `qubes/vm/qubesvm.py:1744,1798` add `wait_for` timeouts (still without stdout/stderr byte caps).

- **Confidence:** `high` — Every link in the call chain (`admin.py:1910-1915`, `admin.py:1994-2004`, `qubesvm.py:1933`, `backup.py:183-191, 236`) was read verbatim in both `r43` and `r44`, and `audit/phase1/core-admin.md:104` independently confirms the real-PTY control-character behavior.

---

## LEAD Q43-D-0055-03 | qubes-core-admin/qubes/api/admin.py:2030 | admin.backup.Info bypasses per-VM filtering in get_backup_summary and runs sudo chown -R on dom0 home from a read-only call

- **Trust boundary and call chain:**
  - `scoped management / read-only GUI domain (e.g. sys-gui with admin-global-permissions: ro in r44, or any VM granted admin.backup.Info / admin-local-ro on dom0 in r43) -> dom0 (qubesd) / out-of-scope qubes`.
  - `/etc/qubes-rpc/admin.backup.Info` -> `QubesDaemonProtocol.respond` (`qubes/api/__init__.py:354`) -> `QubesAdminAPI.backup_info` (`qubes/api/admin.py:2030-2050`) -> `self.fire_event_for_filter(self.app.domains)` (`qubes/ext/admin.py:94-128`) -> `self._load_backup_profile(self.arg, skip_passphrase=True)` (`qubes/api/admin.py:1856-1962`) -> `Backup.__init__` / `Backup.get_files_to_backup` (`qubes/backup.py:338-486`) -> `Backup.get_backup_summary(filtered_domains=domains)` (`qubes/backup.py:488-581`).

- **Attacker control, vulnerable code, and defect:**
  - A scoped caller with permission to invoke `admin.backup.Info+<profile>` on `dom0` controls `self.arg` (the backup profile name, e.g., the default `qubes-manager-backup`).
  - Vulnerable code in `qubes-core-admin/qubes/api/admin.py:2030-2050`:
    ```python
    @qubes.api.method(
        "admin.backup.Info", no_payload=True, scope="local", read=True
    )
    async def backup_info(self):
        self.enforce(self.dest.name == "dom0")
        self.enforce(self.arg)
        self.enforce("/" not in self.arg)

        domains = self.fire_event_for_filter(self.app.domains)

        profile_path = os.path.join(
            qubes.config.backup_profile_dir, self.arg + ".conf"
        )
        if not os.path.exists(profile_path):
            raise qubes.exc.PermissionDenied(
                "Backup profile {} does not exist".format(self.arg)
            )

        backup = await self._load_backup_profile(self.arg, skip_passphrase=True)
        summary = backup.get_backup_summary(filtered_domains=domains)
        return summary
    ```
  - Downstream in `qubes-core-admin/qubes/backup.py:454-475` (`get_files_to_backup`) and `514-576` (`get_backup_summary`), and `qubes-core-admin/qubes/ext/admin.py:94-120` (`admin_vm_list`):
    ```python
        # Dom0 user home
        if 0 in [vm.qid for vm in self.vms_for_backup]:
            ...
            subprocess.check_call(["sudo", "chown", "-R", local_user, home_dir])
            home_to_backup = [self.FileToBackup(home_dir, "dom0-home/")]
    ```
    ```python
        files_to_backup = self._files_to_backup

        for qid, vm_info in files_to_backup.items():
            ...
            summary_line += fmt.format(vm_info.vm.name)
            ...
        vms_not_for_backup = [
            vm.name for vm in filtered_domains if vm not in self.vms_for_backup
        ]
    ```
    ```python
    @qubes.ext.handler(
        "admin-permission:admin.vm.List",
        "admin-permission:admin.backup.Info",
    )
    def admin_vm_list(self, vm, event, arg, **kwargs):
        ...
        def filter_vms(dest_vm):
            request = parser.Request(
                "admin.vm.List",
                "+" + arg,
                vm.name,
                dest_vm.name,
    ```
  - Four defects compound in this path:
    1. **Per-VM filter bypass / out-of-scope VM metadata disclosure:** Although `backup_info` registers `admin-permission:admin.backup.Info` in `AdminExtension.admin_vm_list` and passes `filtered_domains=domains` to `get_backup_summary`, `_load_backup_profile` builds `vms_to_backup` from unfiltered `self.app.domains` (`admin.py:1933`) and `get_backup_summary` prints **every** VM in `self._files_to_backup` (VM name, class/updateable type, disk usage size, running state, snapshot-disabled status, dom0 user home size, and total backup size) without checking `filtered_domains`. `filtered_domains` is only consulted at `backup.py:572` for `"VMs not selected for backup:"`. Thus any scoped caller allowed `admin.backup.Info` learns the names, types, disk usage, and live running state of all out-of-scope qubes (including `vault`, `sys-net`, `sys-firewall`, and `dom0` home size) included in any backup profile.
    2. **Read-only call mutates dom0 home ownership and blocks `qubesd`:** Whenever the profile includes `dom0` (true by default when `include: null` and `dom0.include_in_backups=True`, or explicit `include: [dom0]`), calling read-only `admin.backup.Info` runs `Backup.get_files_to_backup()`, which synchronously executes `sudo chown -R <local_user> <home_dir>` in dom0 and recursively computes `get_disk_usage(home_dir)` on `qubesd`'s main asyncio event-loop thread, mutating dom0 filesystem metadata from a read-only (`read=True`) call and freezing `qubesd` for all qubes on repeated invocations.
    3. **Wrong qrexec argument forwarded in `AdminExtension.admin_vm_list`:** For `admin.backup.Info+<profile>`, `admin_vm_list` evaluates `admin.vm.List+<profile>` instead of `admin.vm.List+`, breaking policies that allow `admin.vm.List` with empty argument `+` (rather than `*`).
    4. **Scope misclassification in `r43`:** `admin.backup.Info` enforces `self.dest.name == "dom0"` (a global operation) yet is decorated with `scope="local", read=True` (`admin.py:2031`), placing it in `include/admin-local-ro` instead of `include/admin-global-ro`. In `r44`, this was changed to `scope="global", read=True` (`include/admin-global-ro`), which automatically exposes `admin.backup.Info` to opt-in read-only GUI domains (`sys-gui` with `admin-global-permissions: ro`).

- **Preconditions under Qubes OS defaults and unverified assumptions:**
  - Ordinary AppVMs are denied `admin.backup.Info` by default.
  - Requires a scoped caller allowed `admin.backup.Info` on `dom0` (in `r44`, automatically granted to opt-in `sys-gui` configured with `admin-global-permissions: ro` via `include/admin-global-ro`; in `r43`, requires an explicit policy rule or `include/admin-local-ro` entry targeting `dom0`) AND at least one backup profile `.conf` file in `/etc/qubes/backup/` (e.g., `qubes-manager-backup.conf` created by Qubes Backup tool).

- **Decisive observation for verification:**
  - Create a backup profile `/etc/qubes/backup/testprof.conf` with `include: [dom0, vault]` (or `include: null`) and a scoped caller VM permitted `admin.backup.Info` on `dom0` and `admin.vm.List` ONLY on one unrelated VM (not `vault`, not `dom0`). Invoke `admin.backup.Info+testprof` on `dom0`: verify the returned summary table still lists `vault` (name, type, size, running warning) and `dom0` (User home size), while `vault` is omitted only from the trailing `"VMs not selected for backup:"` list; also verify a root-owned marker file in dom0's home directory has its owner changed to the `qubes` user by the read-only `admin.backup.Info` call.

- **Duplicate check:**
  - **New** for the `admin.backup.Info` filter bypass (`get_backup_summary` ignoring `filtered_domains`), wrong `+arg` in `ext/admin.py:114`, and `r43` `scope="local"` misclassification: zero hits for `filtered_domains` in `history.tsv` and `ref/tracker/advisories` + `docs`, and `ref/tracker/docs/audits/dom0-core-and-xen-notes-2026-12-13.md:104` explicitly (and erroneously) marked `admin.backup.Info` as properly filtered per qube.
  - The underlying `sudo chown -R` in `qubes/backup.py:469` overlaps open PR `QubesOS/qubes-core-admin#1030` (`docs/submissions.md:32`: "backup: don't chown dom0 home before backup", `bug:mid`), though its reachability via read-only `admin.backup.Info` in `admin-global-ro` (`r44`) was not separately tracked.

- **Other tree (`r44`) status:**
  - **Same vulnerable code in `r44` (and more reachable there).** Verified `r44/qubes-core-admin/qubes/api/admin.py:2572-2590`, `r44/qubes-core-admin/qubes/backup.py:482-576`, and `r44/qubes-core-admin/qubes/ext/admin.py:130-146`: `r44` moved `admin.backup.Info` to `scope="global", read=True` (`include/admin-global-ro`), exposing it directly to read-only `sys-gui`, while keeping `get_backup_summary`, `get_files_to_backup` (`sudo chown -R`), and `policy_allows(vm, "admin.vm.List", "+" + arg, dest_vm.name)` unfixed.

- **Cross-repo variant check:**
  - `qubesidx.py similar r43:QubesAdminAPI.backup_info` hits checked: `_load_backup_profile` (`admin.py:1856`), `backup_execute` (`admin.py:1969`), `Backup.get_backup_summary` (`backup.py:488`), `pool_info` (`admin.py:691`, global pool stats only).
  - `qubesidx.py query --tree r43 "fire_event_for_filter returns filtered domains but summary or list ignores filter and exposes out of scope VMs"` hits checked: `admin.vm.List` (`admin.py:128-145`, properly iterates only `domains` returned by `fire_event_for_filter`), `admin.Events` (`admin.py:1035-1076`, properly filters every event via `AdminExtension.admin_events`), `admin.pool.volume.List` (`admin.py:816-827`, calls `fire_event_for_filter` with NO extension handler — already reported in tracker `ADV:89`).

- **Confidence:** `high` — Verified line by line across `qubes/api/admin.py`, `qubes/backup.py`, `qubes/ext/admin.py`, and `qubes-rpc-policy/generate-admin-policy` in both `r43` and `r44`, confirming `filtered_domains` is never checked in the `files_to_backup` loop of `get_backup_summary`.

---

## LEAD Q43-D-0055-04 | qubes-core-admin/qubes/api/admin.py:2101 | admin.vm.Stats leaks all running qubes' names and CPU/RAM stats to admin-global-ro callers in r43

- **Trust boundary and call chain:**
  - `scoped admin-global-ro caller (e.g. limited GUI domain sys-gui with admin-global-permissions: ro) -> dom0 (qubesd) / out-of-scope running qubes`.
  - `/etc/qubes-rpc/admin.vm.Stats` (`90-admin-default.policy` -> `include/admin-global-ro`) -> `QubesDaemonProtocol.respond` (`qubes/api/__init__.py:354`) -> `QubesAdminAPI.vm_stats` (`qubes/api/admin.py:2101-2130`) -> `self.fire_event_for_permission()` (`admin.py:2111`) -> `QubesAdminAPI._send_stats_single` (`admin.py:2052-2099`) -> `QubesHost.get_vm_stats` (`qubes/app.py:367-439`) -> `qubes.api.apply_filters([name], filters)` (`admin.py:2087`) -> `self.send_event(name, "vm-stats", ...)`.

- **Attacker control, vulnerable code, and defect:**
  - Any VM listed in `include/admin-global-ro` (with target `dom0`) invokes `admin.vm.Stats` on `dom0` with empty arg and empty payload.
  - Vulnerable code in `qubes-core-admin/qubes/api/admin.py:2101-2129`:
    ```python
    @qubes.api.method(
        "admin.vm.Stats", no_payload=True, scope="global", read=True
    )
    async def vm_stats(self):
        self.enforce(not self.arg)

        # run until client connection is terminated
        self.cancellable = True

        # cache event filters, to not call an event each time an event arrives
        stats_filters = self.fire_event_for_permission()

        only_vm = None
        if self.dest.name != "dom0":
            only_vm = self.dest

        self.send_event(self.app, "connection-established")

        info_time = None
        info = None
        id_to_name_map = {0: "dom0"}
        try:
            while True:
                info_time, info = self._send_stats_single(
                    info_time, info, only_vm, stats_filters, id_to_name_map
                )
                await asyncio.sleep(self.app.stats_interval)
        except asyncio.CancelledError:
            # valid method to terminate this loop
            pass
    ```
  - `vm_stats` explicitly fetches `stats_filters = self.fire_event_for_permission()` to filter `vm-stats` events per VM in `_send_stats_single` (`admin.py:2087`), but in `r43` **no extension** in `qubes-core-admin/qubes/ext/admin.py` registers a handler for `admin-permission:admin.vm.Stats`. Consequently `stats_filters` is always `[]`, `apply_filters([name], [])` passes every running domain, and dom0 continuously streams the VM names, `memory_kb`, `cpu_time`, `cpu_usage`, and `cpu_usage_raw` of every running qube on the host (including `vault`, `sys-net`, `sys-firewall`, etc.) to a caller whose policy restricts it to a subset of qubes.

- **Preconditions under Qubes OS defaults and unverified assumptions:**
  - Ordinary AppVMs are denied `admin.vm.Stats` by default.
  - Requires an opt-in scoped caller added to `include/admin-global-ro` (e.g., `sys-gui` with `admin-global-permissions: ro`).

- **Decisive observation for verification:**
  - From a VM granted `include/admin-global-ro` for `@adminvm` (and denied `admin.vm.Stats` on an out-of-scope running VM such as `vault`), invoke `admin.vm.Stats` targeting `dom0` and observe `vm-stats` events emitted with subject `vault` (and all other running VMs).

- **Duplicate check:**
  - **Already reported (and fixed upstream on `main` / `r44`).** Exact duplicate of `/srv/lanes/qubeswave/history.tsv:226` / `/srv/lanes/qubeswave/ref/tracker/advisories/02-outside-threat-model-worth-fixing/89-LOW-OPTIN-limited-gui-domain-sees-names-and-activity-of-other-qubes.md` (`ADV:89-LOW-OPTIN-limited-gui-domain-sees-names-and-activity-of-other-qubes`), which also documented the live proof on Qubes OS 4.3.2.

- **Other tree (`r44`) status:**
  - **Fixed in `r44`.** `r44/qubes-core-admin/qubes/ext/admin.py:177-190` adds `@qubes.ext.handler("admin-permission:admin.vm.Stats") def admin_vm_stats(...)` (upstream commit `4c9e3d0b`), returning a `filter_stats` callback that checks `self.policy_allows(vm, "admin.vm.Stats", "+", dest)` for every non-`AdminVM` caller.

- **Cross-repo variant check:**
  - `qubesidx.py similar r43:QubesAdminAPI.vm_stats` hits checked: `_send_stats_single` (`admin.py:2052`), `QubesHost.get_vm_stats` (`app.py:367`), `vm_current_state` (`admin.py:2132`, local scope per-VM), `vm_list` (`admin.py:128`, has `ext/admin.py` handler), `events` (`admin.py:1035`, has `ext/admin.py` handler).
  - `qubesidx.py query --tree r43 "admin API global read fire_event_for_permission apply_filters without extension handler"` hits checked: `admin.pool.volume.List` (`admin.py:816-827`) exhibits the same missing-extension-handler pattern in both `r43` and `r44` (already reported in `ADV:89`), and `admin.backup.Info` (`admin.py:2030-2050`) has a handler registered in `ext/admin.py` that is bypassed inside `Backup.get_backup_summary` (reported above as `LEAD Q43-D-0055-03`).

- **Confidence:** `high` — Confirmed in `r43` `qubes/ext/admin.py` (no `admin-permission:admin.vm.Stats` handler), fixed in `r44`, and previously verified live in tracker `ADV:89`.
