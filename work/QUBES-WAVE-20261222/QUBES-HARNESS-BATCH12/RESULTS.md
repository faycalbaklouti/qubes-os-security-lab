# QUBES-HARNESS-BATCH12 Verification Results

Deterministic, defensive, source-bound verification harnesses run on `<lab-host>` against the exact unmodified pinned `r44` and `r43` source trees under `<lanes>/qubeswave/trees/` (all trees verified `git status` clean before and after). Duplicate checks were performed first against `<lanes>/qubeswave/history.tsv` and `<lanes>/qubeswave/ref/tracker/` (`advisories/`, `audit/`, `docs/`, `patches/`, `proofs/`, `work/`).

Pinned commits verified:
- `r44`: `qubes-core-admin@f4313e562fcf`, `qubes-gui-daemon@cd07eadd039f`, `qubes-core-qrexec@b36b25193bf1`, `qubes-vmm-xen-stubdom-linux@33cfacfd50a1` (QEMU `11.1.3`)
- `r43`: `qubes-core-admin@d092db8bd99f`, `qubes-gui-daemon@89e98a401e7d`, `qubes-core-qrexec@205db68abd6d`, `qubes-vmm-xen-stubdom-linux@45b6b8687b08` (QEMU `9.0.2`)

Host toolchain: `gcc 13.3.0` (`-Wall -Wextra -fsanitize=address,undefined -O1 -g`), `Python 3.12.3`, `GNU tar 1.35`, `unshare -Urm`.

## Summary Table

| # | lead_id | verdict | r44_affected | r43_affected | evidence_tier | decisive_lines | real_qubes_impact | remaining_live_gap |
|---|---|---|---|---|---|---|---|---|
| 1 | `Q43-D-0053-06` (`qubes-core-admin/qubes/api/admin.py:747` r43 / `:984` r44) | `reproduced-harness` | yes | yes | Unmodified `QubesAdminAPI.pool_add` + `LinuxKernel`/`FilePool`/`ReflinkPool`/`ZFSPool` + `lxml` `app.save()` (`work/h01_pool_add.log`) | `[1A]` `linux-kernel` `pool_add` + `pool_volume_list` returns `['private_dir', 'secret_ssh_key', 'vault_passphrase.txt']`; `[1B]` `file` & `file-reflink` (`setup_check=False`) create `['appvms', 'vm-templates']` in arbitrary dom0 dir; `[1C]` `zfs` invokes `list ... -V`, `create ... -p -V`, `set org.qubes-os:part-of-qvm-pool=true volmode=dev tank/hostdata` (no `--`); `[1D]` `.`/`..`/`-dash` accepted (`""` rejected by `Pool.__init__` `AssertionError`; `admin.pool.Remove` does not call `pool.destroy()`); `[1E]` `dir_path=/tmp/\x01bad` stays in `app.pools` and wedges all future `app.save()` with `lxml` `ValueError` (both `r44` & `r43`). | Opt-in / `admin-global-rwx` caller (shipped `sys-gui`/`sys-gui-gpu`/`sys-gui-vnc` or full MgmtVM) -> dom0: crosses Admin API boundary into arbitrary dom0 directory listing, arbitrary dom0 mkdir/writes, root `zfs` CLI option injection/dataset takeover (when ZFS is installed), and persistent `qubesd` XML-save DoS. Not reachable from ordinary `@anyvm` AppVMs. | Confirm live on dom0 whether `qubes.xml` save failure affects `qubesd` restart/reload and test real `zfs` binary behavior on `-V` / leading-dash options. |
| 2 | `Q43-D-0004-02` (`qubes-gui-daemon/gui-daemon/xside.c:1140` r43 / `:1221` r44) | `reproduced-harness` | yes | yes | Unmodified `xside.c` compiled `-Wall -Wextra -fsanitize=address,undefined` in `unshare -Urm` (`work/h02_clipboard_rpc.log`) | 0 compiler warnings, 0 ASan/UBSan errors; `BEFORE_RPC: .bin='TRUSTED_PERSONAL_TEXT' .source='personal'`; `MID_RPC: .bin='ATTACKER_PAYLOAD_FROM_UNTRUSTED_HVM' .source='personal'`; `AFTER_SIGTERM: guid_exited=1 guid_status=0 .bin='ATTACKER_PAYLOAD_FROM_UNTRUSTED_HVM' .source='personal'`, `META_HAS_PERSONAL=1 CLEARED_ZERO=1`; `PASTE_IN_VAULT: policy_queried_src='personal' policy_queried_dst='vault' allowed=1 pasted='ATTACKER_PAYLOAD_FROM_UNTRUSTED_HVM'` (both `r44` & `r43`). Related lock-hold DoS was `ENTRY-GUI-AUDIO-20261217` L1; unatomic `.bin`/`.source` policy bypass is new. | Guest (`qrexec_clipboard=1`: Windows qube, stubdom-GUI HVM, or standalone qube self-enabling `rpc-clipboard=1` via `qubes.FeaturesRequest`) -> dom0/GuiVM -> higher-trust peer qube (`vault`): bypasses `qubes.ClipboardPaste` deny policy (`untrusted-hvm -> vault`) by spoofing previous `.source` (`personal`). Requires prior unpasted copy from trusted qube + user `Ctrl+Shift+C` in attacker qube + `qubes-guid` receiving `SIGTERM`/`SIGKILL` before `qrexec-client` exits. | Verify live on Qubes dom0 whether `qvm-kill` sends `SIGTERM` to `qubes-guid` before Xen domain teardown closes `qrexec-client` vchan, and whether `qui-clipboard` reads `.bin` without `appviewer.lock`. |
| 3 | `Q43-D-0013-03` (`qubes-core-qrexec/agent/qrexec-agent.c:541` r43 & r44) | `reproduced-harness` | yes | yes | Unmodified `agent/qrexec-agent.c` compiled `-Wall -Wextra -fsanitize=address,undefined` (`work/h03_agent_maxfds.log`) | ASan/UBSan clean; after 256 slots filled (`MAX_FDS=256`): `[3A]` `MSG_SERVICE_CONNECT` (#257, `7:777`) logs `No free slot`, `tracked_in_table=0 still_open_leaked=1 term_count=0`; `[3B]` `try_fork_server` (#258, `8:888`) logs `No free slot`, `leaked_delta=1 term_count=0`; `[3C]` `handle_new_process` (#259, `9:999`) exits + `reap_children()` -> `term_count=0` (never sends `MSG_CONNECTION_TERMINATED`); `[CONTROL]` `release_connection(0)` -> `term_count=1 (dom=5 port=512)` (both `r44` & `r43`). | Availability/reliability (`cross-qube RPC -> target AppVM/ServiceVM & dom0 qrexec-daemon`): once concurrent incoming + outgoing connections in a qube exceed `MAX_FDS=256`, every overflow call leaks socket FDs in `qrexec-agent` (until `RLIMIT_NOFILE`) and permanently leaks the allocated vchan port in dom0 `qrexec-daemon`'s `used_vchan_ports[256]`. Requires peers with allowed RPC services holding >=256 concurrent connections (or outgoing+incoming mix >256). | Verify live in a Qubes ServiceVM with >256 concurrent qrexec connections that dom0 `qrexec-daemon`'s `used_vchan_ports` stays permanently occupied until agent restart. |
| 4 | `Q44-G-0021-02` (`qubes-gui-daemon/shmoverride/shmoverride.c:572` r44 & r43) | `duplicate` | yes | yes | Unmodified `shmoverride.c` compiled `-Wall -Wextra -fsanitize=address,undefined` (`work/h04_shmoverride.log`) | **Duplicate of `audit/phase1/gui-daemon.md:133`** (`a failed init sets shm_args = NULL (597) but keeps global_buf (504), so a later fstat/mmap on a gntdev descriptor dereferences NULL (427, 194); the check at 575 is inverted`). Confirmed via ASan/UBSan on both `r44` & `r43`: `shm_args=(nil) global_buf.st_rdev=261`, `fstat()` -> UBSan null-ptr + ASan `SEGV on 0x000000000004` at `assign_off` (`shmoverride.c:427`), `mmap(PROT_READ, MAP_SHARED, fd, 0)` -> UBSan null-ptr + ASan `SEGV on 0x000000000004` at `mmap` (`shmoverride.c:194`). | Availability only (`bug:low`, not VM-reachable under default dom0 where `try_init()` succeeds): affects an Xorg/Xwayland instance whose `shmoverride.so` `try_init()` failed after `fstat(/dev/xen/gntdev)` (e.g. non-root GuiVM without `privcmd` or `shm.id` lock collision), crashing Xorg on any subsequent `fstat`/`PROT_READ mmap` of `/dev/xen/gntdev`. | Confirm live in a non-root `sys-gui` Xorg/Xwayland process when `shm.id.0` is locked or `privcmd` returns `EACCES`. |
| 5 | `Q44-G-0083-01` (`qubes-vmm-xen-stubdom-linux/qemu/patches/0003-xen-mapcache-Keep-released-DMA-mappings-cached.patch:44`) | `reproduced-harness` | yes | no (`0003` absent in `r43`, QEMU `9.0.2`) | Exact QEMU `v11.1.3` `hw/xen/xen-mapcache.c` (verified git blob `85cf0cf359` -> `ca6065c832` with `r44` patch `0003`) compiled `-Wall -Wextra -fsanitize=address,undefined` (`work/h05_xen_mapcache.log`) | Control (`v11.1.3` without `0003`): `[5A-AFTER-UNLOCK]` `chain_len=0 p1_mapped=0 p2_mapped=0 ram_remove=3`; `[5B]` `head2_lock=0 underflow=0 chain_present=0`. With `r44` patch `0003`: `[5A-AFTER-UNLOCK]` `chain_len=2 p1_mapped=1 p2_mapped=1 ram_remove=0`; `[5A-AFTER-FULL-INVALIDATE]` `chain_len=2 head_vaddr=(nil) p1_still_mapped=1 p2_still_mapped=1`; `[5B-AFTER-FREE-Q1]` `head2_lock=4294967295 (UINT32_MAX underflow=1) chain_present=1 chain_lock=1`. Previously marked clean in `audit/tcb/linux-xen-vchan-qemu-tcb.md:244`. | Default R4.4 HVM qube (`guest -> own <qube>-dm` Linux stubdomain): guest-driven colliding DMA leaks chained foreign mappings permanently past unlock and `xen_invalidate_map_cache()` (stubdom VMA/memory exhaustion & stale GFN pinning), and triggers `uint32_t` lock underflow to `UINT32_MAX` on same-`(paddr_index, size)` chained release. Confined to guest's own stubdomain (self-DoS / stale DMA; no dom0 escape). | Verify live in an R4.4 HVM stubdomain (`qemu-system-i386` 11.1.3) that concurrent guest DMA triggers chained bucket allocation and `/proc/<qemu>/maps` growth across `IOREQ_TYPE_INVALIDATE`. |
| 6 | `Q44-G-0046-02` (`qubes-core-qrexec/qrexec/policy/parser.py:1998` r44 / `:1965` r43) | `duplicate` | yes | yes | Unmodified `PolicyAdmin`, `ValidateParser`, `FilePolicy` (`work/h06_policy_include.log`) | **Duplicate of `audit/phase1/qrexec.md:147`** on include-cycle `RecursionError` (`no include-cycle check; a hand-edited cycle raises RecursionError and every call is refused`); **NOT** duplicate of `EXP-U17-02` (`proofs/...validateparser-include-bounds`, which covered out-of-policy-dir path traversal). Reproduced both `[6A]`/`[6B]` uncaught `RecursionError` on `!include 30-cycle.policy` & `!include-dir .` AND new `[6C]` DAG bomb facet: `1158 B` on disk -> `81920` rules, `ValidateParser` peak `298 KB` vs `FilePolicy` peak `94116 KB` (>300x amplification, both `r44` & `r43`). | Opt-in only (requires delegated `policy.Replace` / `policy.include.Replace` in `include/admin-policy-rwx`, empty by default and already documented as full system control). Availability DoS against `qubes-policy-admin` (`RecursionError`) and dom0 `qrexec-policy-daemon` (exponential memory exhaustion on reload). | Measure live `qrexec-policy-daemon` RSS/OOM threshold in dom0 on a multi-level DAG if policy delegation hardening is pursued. |
| 7 | `Q44-G-0107-03` (`qubes-core-admin/qubes/api/internal.py:103` r44 & r43) | `reproduced-harness` | yes | yes | Unmodified `Qubes`, `GUI` extension, `SystemInfoCache`, `admin.property.Reset`, `internal.GetSystemInfo` (`work/h07_sysinfo_guivm.log`) | `[7A-SET-SYSGUI]` `real_work_guivm=sys-gui sysinfo_guivm=sys-gui sysinfo_tags=['guivm-sys-gui']`; `[7B-AFTER-RESET]` (`admin.property.Reset+default_guivm`) `real_default_guivm=dom0 real_work_guivm=dom0 STALE_sysinfo_guivm=sys-gui STALE_sysinfo_tags=['guivm-sys-gui']`; `[7C-AFTER-CACHE-FLUSH]` `sysinfo_guivm=dom0 STALE_work_tags=['guivm-sys-gui']`; `[7D-CONTROL-EXPLICIT-SET-DOM0]` `sysinfo_guivm=dom0 sysinfo_tags=['guivm-dom0']` (both `r44` & `r43`). | Opt-in `sys-gui` configuration after admin runs `qubes-prefs -D default_guivm`: decommissioned `sys-gui` retains stale `guivm` routing for qrexec `ask` prompts/notifications until an unrelated cached VM event fires, AND retains stale `guivm-sys-gui` tags permanently (retaining `@tag:guivm-sys-gui` scoped Admin API access even after cache flush). | Verify live in dom0 with `sys-gui` that an `ask` prompt after `qubes-prefs -D default_guivm` still routes to `sys-gui` and that `@tag:guivm-sys-gui` policies continue matching `work`. |
| 8 | `Q44-G-0121-01` + `Q44-G-0122-02` (`qubes-core-admin/qubes/storage/lvm.py:318,1002` r44 & r43) | `reproduced-harness` | yes | yes | Unmodified `qubes.storage.lvm` (`init_cache_coro`, `reset_cache_coro`, `_parse_lvm_cache`, `ThinVolume`) with real `lvs --reportformat=json` subprocess shim (`work/h08_lvm_size_cache.log`) | `[8A-FRESH]` `snap_in_cache=True is_dirty=True`; `[8A-CLOBBERED]` (slower concurrent `reset_cache_coro()` finishes later) `snap_in_cache=False is_dirty=False time_bumped=True`; `[8B-SILENT-SKIP]` `_commit()` returns `False lvm_cmds=[]`; `[8B-DATA-LOSS-START]` `vol.start()` runs `['remove', 'qubes_dom0/vm-victim-private-snap']` (`destroyed_uncommitted_snap=True`); `[8C-IMPORT-GUARD]` `abort_if_import_in_progress()` `RAISED StoragePoolException` before clobber -> `BYPASSED (no exception)` after clobber (both `r44` & `r43`). | Default Qubes OS `lvm_thin` pool (`guest -> dom0 qubesd` & cross-qube storage integrity): concurrent `@dispvm` lifecycles (allowed under default `90-default.policy`) or `@tag:backup-restore-mgmt` volume ops spawn unserialized `lvs` refreshes that can overwrite `size_cache` out of order, causing silent commit skip, uncommitted snapshot deletion on next start, or bypassing `abort_if_import_in_progress()`. Timing-sensitive in live `qubesd` (integrity/reliability, no code execution). | Measure real-world `lvs` completion-order inversion probability under heavy concurrent `@dispvm` churn + victim shutdown on a live `lvm_thin` dom0. |
| 9 | `Q44-G-0050-02` (`qubes-core-qrexec/qrexec/tools/qrexec_policy_exec.py:105` r44 & r43) | `reproduced-harness` | yes | yes | Unmodified `qrexec_policy_daemon.handle_client_connection`, `qrexec_policy_exec.handle_request`, `AgentAskResolution.execute`, `call_socket_service` over real UNIX socket (`work/h09_policy_ask.log`) | `[9A]` remote non-zero -> `socket_resp=b'' unhandled=CalledProcessError`; `[9B]` remote non-UTF-8 -> `socket_resp=b'' unhandled=UnicodeDecodeError`; `[9C]` local agent socket missing -> `socket_resp=b'' unhandled=FileNotFoundError`; `[9D]` `logged_verbatim=['invalid ask response for test.Ask: bogus\nFAKE_ENTRY allowed to dom0\x1b[31mRED\x1b[0m']`; `[9E]` RemoteVM deny -> `notified=[('dom0', {..., 'source': 'relay-vm'})]` instead of `sys-gui`/`remote-app`; `[9F]` unknown source deny -> `socket_resp=b'' unhandled=KeyError: 'vanished-vm'` (both `r44` & `r43`). Note: unsent tracker patch `03-qubes-core-qrexec-guivm-ask-scope.diff:752` only caught `(OSError, QubesMgmtException)`. | Opt-in non-dom0 GuiVM (for `9A`/`9B`/`9D`), opt-in RemoteVM (for `9E`), or default dom0 when `qrexec-policy-agent` socket is absent (`9C`): unhandled exceptions return 0 bytes on `policy.sock`, triggering `qrexec-daemon` `RESPONSE_MALFORMED` fallback fork/exec of `/usr/bin/qrexec-policy-exec` (availability amplification); `9D` injects newlines/ANSI into dom0's policy log; `9E` misroutes RemoteVM deny notifications. | Confirm live in dom0 that `qrexec-daemon` logs `RESPONSE_MALFORMED` and double-invokes `policy.Ask` via fallback `qrexec-policy-exec` on non-zero GuiVM exit. |
| 10 | `Q44-G-0052-02` + `Q44-G-0052-03` (`qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:98,137` r44 & r43) | `reproduced-harness` | yes | yes | Unmodified `qrexec.policy.parser` (`FilePolicy`, `Request`) + unmodified `policy.RegisterArgument` + `qrexec_policy_exec.handle_request` (`work/h10_register_argument.log`) | `[10A-ORACLE]` (`Q44-G-0052-03`): halted existing `vault` + fresh arg -> `AllowResolution notify=False req_target='vault' script_rc=0`; duplicate arg -> `script_rc=1`; nonexistent `nonexistent-secret-qube` -> `AllowResolution notify=False req_target='@default' script_rc=1 stderr="KeyError: 'QREXEC_REQUESTED_TARGET'"`. `[10B-NONATOMIC]` (`Q44-G-0052-02`): `RLIMIT_FSIZE` truncated append leaves `file_tail='u2f.Authenticate +'` -> `FilePolicy` raises `PolicySyntaxError: ...:2: wrong number of fields` -> unrelated allowed `qubes.UnrelatedService+` (`work -> personal`) returns `'result=deny'` (both `r44` & `r43`). Note: `h02-qrexec-policy-result.json:178` mentioned `@`-target `KeyError` only in passing as an injection defense, not as a qube-name oracle. | Opt-in (`policy.RegisterArgument` denied by default in `90-default.policy`; enabled for `sys-usb -> @anyvm` when U2F proxy is configured via Global Config): `[10A]` gives compromised `sys-usb` a silent (zero dom0 notification) qube-name existence oracle (including halted qubes) and registered-argument existence oracle; `[10B]` leaves all qrexec calls system-wide denied if `60-registered-arguments.policy` append truncates on ENOSPC/interruption. | Confirm live with U2F proxy enabled on dom0 that `qrexec-client-vm` in `sys-usb` receives exit `0` vs `1` with zero desktop notifications. |
| 11 | `Q44-G-0092-03` (`qubes-core-admin/qubes/backup.py:128` r44 / `:135` r43) | `duplicate` | yes | yes | Unmodified `qubes.backup.SendWorker` (`work/h11_sendworker_backup.log`) | **Exact duplicate of both sub-defects** in `work/RESUBMIT-CODE-core-admin-w2c/PR-1024/TRACKER-NOTE.md:25-60` and `proofs/QubesOS__qubes-core-admin__1024/README.md:47-50`, `scripts/sender-return-codes.py:1-45`, `sender-return-codes.txt:3-6`. Confirmed on both `r44` & `r43`: `[11A-SIGPIPE]` `raised=None chunk1_deleted_as_success=True`; `[11B-CANCEL-LEAK]` `cancelled=True alive_before=True alive_after_cancel=True` (running `tar` PID orphaned after `SendWorker.run()` cancellation). | Reliability/integrity (`bug:low`, default `qvm-backup` to target VM): signal-killed `tar` (`retcode < 0`, e.g. `SIGPIPE = -13`) is treated as success (deleting chunks; a custom target command exiting 0 without draining stdin causes false-success backup), and task cancellation orphans a still-running `tar` subprocess while `shutil.rmtree(self.tmpdir)` runs. | Already tested live in `proofs/QubesOS__qubes-core-admin__1024/` on Qubes 4.3.2. |
| 12 | `Q44-G-0103-02` (`qubes-core-admin/qubes/api/admin.py:599` r44 / `:472` r43) | `duplicate` | yes | yes | Unmodified `QubesAdminAPI.vm_volume_clone_from` (`work/h12_pending_clone.log`) | **Duplicate of `docs/audits/dom0-core-and-xen-notes-2026-12-13.md:75`** (`the tokens never expire while qubesd runs`) and **`work/EXP-U23/covered-clean.md:63`** (`Pending tokens never expire (memory only)`). Confirmed on both `r44` & `r43`: `calls=1000 unique_tokens=1000 token_len=32 table_len_before_del=1000 table_len_after_vm_delete=1000 deleted_vol_pinned=True`. | Opt-in only (`admin-local-rwx` caller with `admin.vm.volume.CloneFrom`, e.g. scoped GuiVM/MgmtVM; not reachable from default AppVMs or `backup-restore-mgmt`). Availability-only memory leak in dom0 `qubesd` (also pins deleted `Volume` objects against GC). | Measure live `qubesd` RSS growth per 100k `CloneFrom` calls if a cap/TTL hardening PR is desired. |

---

## Verbatim Decisive Outputs (by Lead)

### Lead 1 — `Q43-D-0053-06` (`reproduced-harness`, `work/h01_pool_add.log`)
```text
================ TREE: r44 (<lanes>/qubeswave/trees/r44/qubes-core-admin) ================
[1A] linux-kernel pool_add + pool_volume_list: ['private_dir', 'secret_ssh_key', 'vault_passphrase.txt']
[1B] file pool_add created dir=True subdirs=['appvms', 'vm-templates']
[1B2] file-reflink pool_add created dir=True subdirs=['appvms', 'vm-templates']
[1C] ZFS commands invoked verbatim:
    ZFS_ARGV: list -H -o name,org.qubes-os:part-of-qvm-pool -V
    ZFS_ARGV: create -o mountpoint=none -o volmode=dev -o org.qubes-os:part-of-qvm-pool=true -p -V
    ZFS_ARGV: list -H -o name,org.qubes-os:part-of-qvm-pool tank/hostdata
    ZFS_ARGV: set org.qubes-os:part-of-qvm-pool=true volmode=dev tank/hostdata
[1D] pool_name='' -> REJECTED (AssertionError: Name needs to be an non empty string)
[1D] pool_name='.' -> ACCEPTED (in app.pools=True)
[1D] pool_name='..' -> ACCEPTED (in app.pools=True)
[1D] pool_name='-dash' -> ACCEPTED (in app.pools=True)
[1E] xmlpoison pool_add raised ValueError: All strings must be XML compatible: Unicode or ASCII, no NULL bytes or control characters
[1E] 'xmlpoison' still persisted in app.pools: True
[1E] subsequent app.save() WEDGED with ValueError: All strings must be XML compatible: Unicode or ASCII, no NULL bytes or control characters
```
Identical output reproduced on `r43`. Note two sub-claim clarifications verified from source: `pool_name=''` is rejected by `Pool.__init__` (`AssertionError`, not accepted into `app.pools`), and `admin.pool.Remove` calls `Qubes.remove_pool()` which removes the pool from config without invoking `pool.destroy()`.

### Lead 2 — `Q43-D-0004-02` (`reproduced-harness`, `work/h02_clipboard_rpc.log`)
```text
=== BUILD r44 (rc=0) ===
--- RUN r44 (rc=0) ---
STDOUT:
BEFORE_RPC: .bin='TRUSTED_PERSONAL_TEXT' .source='personal'
MID_RPC: .bin='ATTACKER_PAYLOAD_FROM_UNTRUSTED_HVM' .source='personal' guid_pid=1851176 qclient_pid=1851177
AFTER_SIGTERM: guid_exited=1 guid_status=0 .bin='ATTACKER_PAYLOAD_FROM_UNTRUSTED_HVM' .source='personal'
AFTER_SIGTERM_META_HAS_PERSONAL=1 CLEARED_ZERO=1
PASTE_IN_VAULT: policy_queried_src='personal' policy_queried_dst='vault' allowed=1 pasted_len=35 pasted='ATTACKER_PAYLOAD_FROM_UNTRUSTED_HVM'
=== BUILD r43 (rc=0) ===
--- RUN r43 (rc=0) ---
STDOUT:
BEFORE_RPC: .bin='TRUSTED_PERSONAL_TEXT' .source='personal'
MID_RPC: .bin='ATTACKER_PAYLOAD_FROM_UNTRUSTED_HVM' .source='personal' guid_pid=1851220 qclient_pid=1851221
AFTER_SIGTERM: guid_exited=1 guid_status=0 .bin='ATTACKER_PAYLOAD_FROM_UNTRUSTED_HVM' .source='personal'
AFTER_SIGTERM_META_HAS_PERSONAL=1 CLEARED_ZERO=1
PASTE_IN_VAULT: policy_queried_src='personal' policy_queried_dst='vault' allowed=1 pasted_len=35 pasted='ATTACKER_PAYLOAD_FROM_UNTRUSTED_HVM'
```

### Lead 3 — `Q43-D-0013-03` (`reproduced-harness`, `work/h03_agent_maxfds.log`)
```text
=== BUILD r44 (rc=0) ===
--- RUN r44 (rc=0) ---
STDOUT:
SETUP: MAX_FDS=256 used_slots=256 term_count=0
[3A] MSG_SERVICE_CONNECT (#257): sv0=3 tracked_in_table=0 still_open_leaked=1 term_count=0 fds_before=5
[3B] try_fork_server (#258): fds_before=5 fds_after_call_plus_acc=7 fds_after_peer_close=6 leaked_delta=1 term_count=0
[3C] handle_new_process (#259) after child exit + reap_children(): term_count=0 (dom=0 port=0)
[CONTROL] release_connection(slot 0, dom=5 port=512): term_count=1 (dom=5 port=512)
STDERR:
[QREXEC_LOG lvl=4 <lanes>/qubeswave/trees/r44/qubes-core-qrexec/agent/qrexec-agent.c:541 register_vchan_connection] No free slot for child -1 (connection to 7:777)
[QREXEC_LOG lvl=4 <lanes>/qubeswave/trees/r44/qubes-core-qrexec/agent/qrexec-agent.c:541 register_vchan_connection] No free slot for child -1 (connection to 8:888)
[QREXEC_LOG lvl=4 <lanes>/qubeswave/trees/r44/qubes-core-qrexec/agent/qrexec-agent.c:541 register_vchan_connection] No free slot for child 1822390 (connection to 9:999)
```
Identical output reproduced on `r43` (ASan/UBSan clean).

### Lead 4 — `Q44-G-0021-02` (`duplicate`, `work/h04_shmoverride.log`)
Duplicate citation:
- `<lanes>/qubeswave/ref/tracker/audit/phase1/gui-daemon.md:133`

```text
=== BUILD r44 (rc=0) ===
--- RUN r44 mode=fstat rc=1 ---
MODE=fstat shm_args=(nil) global_buf.st_rdev=261 xc_close_null_calls=0
shmoverride: running without override
<lanes>/qubeswave/trees/r44/qubes-gui-daemon/shmoverride/shmoverride.c:427:21: runtime error: member access within null pointer of type 'struct shm_args_hdr'
==1820507==ERROR: AddressSanitizer: SEGV on unknown address 0x000000000004
    #0 in assign_off <lanes>/qubeswave/trees/r44/qubes-gui-daemon/shmoverride/shmoverride.c:427
    #1 in fstat <lanes>/qubeswave/trees/r44/qubes-gui-daemon/shmoverride/shmoverride.c:458
--- RUN r44 mode=mmap rc=1 ---
<lanes>/qubeswave/trees/r44/qubes-gui-daemon/shmoverride/shmoverride.c:194:21: runtime error: member access within null pointer of type 'struct shm_args_hdr'
==1820508==ERROR: AddressSanitizer: SEGV on unknown address 0x000000000004
    #0 in mmap <lanes>/qubeswave/trees/r44/qubes-gui-daemon/shmoverride/shmoverride.c:194
```
Identical ASan/UBSan crash reproduced on `r43`.

### Lead 5 — `Q44-G-0083-01` (`reproduced-harness`, `work/h05_xen_mapcache.log`)
Blob hash verification against `r44/qubes-vmm-xen-stubdom-linux/qemu/patches/0003-xen-mapcache-Keep-released-DMA-mappings-cached.patch`:
- Upstream QEMU `v11.1.3` `hw/xen/xen-mapcache.c` git blob: `85cf0cf359ca5ea80adaf64b63b9d49ba6bf9554` (exact match to patch `index 85cf0cf359`)
- Post-patch `0003` git blob: `ca6065c8327669b15270ce85a0c6a2e17549f302` (exact match to patch `..ca6065c832`)

```text
--- RUN v11.1.3_ORIG_NO_0003 (rc=0) ---
INIT: nr_buckets=32768 bucket_size=1048576
[5A-LOCKED] chain_len=2 head_lock=1 p1_mapped=1 p2_mapped=1
[5A-AFTER-UNLOCK] chain_len=0 head_mapped=0 p1_mapped=0 p2_mapped=0 ram_remove=3
[5A-AFTER-FULL-INVALIDATE] chain_len=0 head_vaddr=(nil) p1_still_mapped=0 p2_still_mapped=0
[5B-SETUP] head2_paddr=11 head2_lock=1 chain_len=1 chain_lock=1
[5B-AFTER-FREE-Q0] head2_paddr=0 head2_lock=0 head2_vaddr=(nil) chain_lock=1
[5B-AFTER-FREE-Q1] head2_lock=0 (UINT32_MAX=4294967295 underflow=0) chain_present=0 chain_lock=0

--- RUN v11.1.3_R44_PATCH_0003 (rc=0) ---
INIT: nr_buckets=32768 bucket_size=1048576
[5A-LOCKED] chain_len=2 head_lock=1 p1_mapped=1 p2_mapped=1
[5A-AFTER-UNLOCK] chain_len=2 head_mapped=1 p1_mapped=1 p2_mapped=1 ram_remove=0
[5A-AFTER-FULL-INVALIDATE] chain_len=2 head_vaddr=(nil) p1_still_mapped=1 p2_still_mapped=1
[5B-SETUP] head2_paddr=11 head2_lock=1 chain_len=1 chain_lock=1
[5B-AFTER-FREE-Q0] head2_paddr=11 head2_lock=0 head2_vaddr=0x7fa05c572000 chain_lock=1
[5B-AFTER-FREE-Q1] head2_lock=4294967295 (UINT32_MAX=4294967295 underflow=1) chain_present=1 chain_lock=1
```

### Lead 6 — `Q44-G-0046-02` (`duplicate`, `work/h06_policy_include.log`)
Duplicate citation:
- `<lanes>/qubeswave/ref/tracker/audit/phase1/qrexec.md:147` (include-cycle `RecursionError`; confirmed **not** overlapping with `EXP-U17-02` at `proofs/QubesOS__qubes-core-qrexec__validateparser-include-bounds/README.md`, which addressed out-of-policy-dir path traversal)

```text
================ TREE: r44 (<lanes>/qubeswave/trees/r44/qubes-core-qrexec) ================
[6A] self-include raised RecursionError: maximum recursion depth exceeded
[6B] !include-dir . raised RecursionError: maximum recursion depth exceeded
[6C] DAG bomb (6 levels x 4 fanout x 20 rules): disk_bytes=1158 expected_rules=81920 actual_rules=81920 validate_cur_kb=197 validate_peak_kb=298 filepolicy_cur_kb=94062 filepolicy_peak_kb=94116

================ TREE: r43 (<lanes>/qubeswave/trees/r43/qubes-core-qrexec) ================
[6A] self-include raised RecursionError: maximum recursion depth exceeded
[6B] !include-dir . raised RecursionError: maximum recursion depth exceeded
[6C] DAG bomb (6 levels x 4 fanout x 20 rules): disk_bytes=1158 expected_rules=81920 actual_rules=81920 validate_cur_kb=168 validate_peak_kb=304 filepolicy_cur_kb=94063 filepolicy_peak_kb=94117
```

### Lead 7 — `Q44-G-0107-03` (`reproduced-harness`, `work/h07_sysinfo_guivm.log`)
```text
================ TREE: r44 (<lanes>/qubeswave/trees/r44/qubes-core-admin) ================
[7A-SET-SYSGUI] real_work_guivm=sys-gui sysinfo_guivm=sys-gui sysinfo_tags=['guivm-sys-gui']
[7B-AFTER-RESET] real_default_guivm=dom0 real_work_guivm=dom0 STALE_sysinfo_guivm=sys-gui STALE_sysinfo_tags=['guivm-sys-gui']
[7C-AFTER-CACHE-FLUSH] sysinfo_guivm=dom0 STALE_work_tags=['guivm-sys-gui']
[7D-CONTROL-EXPLICIT-SET-DOM0] sysinfo_guivm=dom0 sysinfo_tags=['guivm-dom0']
```
Identical output reproduced on `r43`.

### Lead 8 — `Q44-G-0121-01` + `Q44-G-0122-02` (`reproduced-harness`, `work/h08_lvm_size_cache.log`)
```text
================ TREE: r44 (<lanes>/qubeswave/trees/r44/qubes-core-admin) ================
[8A-FRESH] snap_in_cache=True is_dirty=True cache_keys=['qubes_dom0/vm-pool', 'qubes_dom0/vm-victim-private', 'qubes_dom0/vm-victim-private-snap']
[8A-CLOBBERED] snap_in_cache=False is_dirty=False time_bumped=True cache_keys=['qubes_dom0/vm-pool', 'qubes_dom0/vm-victim-private']
[8B-SILENT-SKIP] _commit() returned False lvm_cmds=[]
[8B-DATA-LOSS-START] vol.start() ran lvm_cmds=[['remove', 'qubes_dom0/vm-victim-private-snap'], ['clone', 'qubes_dom0/vm-victim-private', 'qubes_dom0/vm-victim-private-snap']] destroyed_uncommitted_snap=True
[8C-IMPORT-GUARD] before_clobber=RAISED StoragePoolException: Import operation in progress on qubes_dom0/vm-victim-private | after_clobber=BYPASSED (no exception)
```
Identical output reproduced on `r43`.

### Lead 9 — `Q44-G-0050-02` (`reproduced-harness`, `work/h09_policy_ask.log`)
```text
================ TREE: r44 (<lanes>/qubeswave/trees/r44/qubes-core-qrexec) ================
[9A-REMOTE-NONZERO] socket_resp=b'' unhandled=CalledProcessError: Command '[.../fake_qrexec_client', '-d', 'sys-gui', 'DEFAULT:QUBESRPC policy.Ask dom0']' returned non-zero exit status 42.
[9B-REMOTE-NONUTF8] socket_resp=b'' unhandled=UnicodeDecodeError: 'utf-8' codec can't decode byte 0xff in position 0: invalid start byte
[9C-LOCAL-AGENT-DOWN] socket_resp=b'' unhandled=FileNotFoundError: [Errno 2] No such file or directory
[9D-LOG-INJECTION] socket_resp=b'result=deny' logged_verbatim=['invalid ask response for test.Ask: bogus\nFAKE_ENTRY allowed to dom0\x1b[31mRED\x1b[0m']
[9E-REMOTEVM-DENY-MISATTR] socket_resp=b'result=deny' notified=[('dom0', {'resolution': 'deny', 'service': 'test.Deny', 'argument': '+', 'source': 'relay-vm', 'target': 'vault'})] (expected guivm='sys-gui', source='remote-app')
[9F-DENY-KEYERROR] socket_resp=b'' unhandled=KeyError: 'vanished-vm'
```
Identical output reproduced on `r43`.

### Lead 10 — `Q44-G-0052-02` + `Q44-G-0052-03` (`reproduced-harness`, `work/h10_register_argument.log`)
```text
================ TREE: r44 (<lanes>/qubeswave/trees/r44/qubes-core-qrexec) ================
[10A-ORACLE] probe='vault' arg=fresh_key_001 policy_res=AllowResolution notify=False req_target='vault' script_rc=0 stderr_last=''
[10A-ORACLE] probe='vault' arg=fresh_key_001 policy_res=AllowResolution notify=False req_target='vault' script_rc=1 stderr_last=''
[10A-ORACLE] probe='nonexistent-secret-qube' arg=fresh_key_002 policy_res=AllowResolution notify=False req_target='@default' script_rc=1 stderr_last="KeyError: 'QREXEC_REQUESTED_TARGET'"
[10B-NONATOMIC] trunc_rc=1 file_tail='u2f.Authenticate +' reload_err='PolicySyntaxError: .../60-registered-arguments.policy:2: wrong number of fields' unrelated_allowed_call_now='result=deny'
```
Identical output reproduced on `r43`.

### Lead 11 — `Q44-G-0092-03` (`duplicate`, `work/h11_sendworker_backup.log`)
Duplicate citations:
- `<lanes>/qubeswave/ref/tracker/work/RESUBMIT-CODE-core-admin-w2c/PR-1024/TRACKER-NOTE.md:25-60` (both `retcode < 0` SIGPIPE-as-success and orphaned `tar` on cancellation)
- `<lanes>/qubeswave/ref/tracker/proofs/QubesOS__qubes-core-admin__1024/README.md:47-50`
- `<lanes>/qubeswave/ref/tracker/proofs/QubesOS__qubes-core-admin__1024/scripts/sender-return-codes.py:1-45` and `sender-return-codes.txt:3-6`

```text
================ TREE: r44 (<lanes>/qubeswave/trees/r44/qubes-core-admin) ================
[11A-SIGPIPE] raised=None chunk1_deleted_as_success=True
[11B-CANCEL-LEAK] tar_pid=1913630 cancelled=True alive_before=True alive_after_cancel=True
```
Identical output reproduced on `r43`.

### Lead 12 — `Q44-G-0103-02` (`duplicate`, `work/h12_pending_clone.log`)
Duplicate citations:
- `<lanes>/qubeswave/ref/tracker/docs/audits/dom0-core-and-xen-notes-2026-12-13.md:75`
- `<lanes>/qubeswave/ref/tracker/work/EXP-U23/covered-clean.md:63`

```text
================ TREE: r44 (<lanes>/qubeswave/trees/r44/qubes-core-admin) ================
[12A-UNBOUNDED] calls=1000 unique_tokens=1000 token_len=32 table_len_before_del=1000 table_len_after_vm_delete=1000 deleted_vol_pinned=True
```
Identical output reproduced on `r43`.
