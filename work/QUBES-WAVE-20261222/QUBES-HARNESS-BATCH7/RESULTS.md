# QUBES-HARNESS-BATCH7 Verification Results

Host: `<lab-host>` (`Linux 6.8.0-155-generic x86_64`, `gcc 13.3.0`, `Python 3.12.3`, `scrypt`, `dash`, `bash`, `busybox`).
Pinned source trees verified (all 10 confirmed `git status --porcelain` clean before and after):
- `r44`: `qubes-app-linux-usb-proxy@7c09f19`, `qubes-core-admin@f4313e5`, `qubes-gui-daemon@cd07ead`, `qubes-core-qrexec@b36b251`, `qubes-desktop-linux-common@992d022`
- `r43`: `qubes-app-linux-usb-proxy@ae8b603` (`v4.3.8`), `qubes-core-admin@d092db8` (`v4.3.55`), `qubes-gui-daemon@89e98a4` (`v4.3.21`), `qubes-core-qrexec@205db68` (`v4.3.15`), `qubes-desktop-linux-common@3667bff` (`v4.3.1`)

Note on verdict accounting: All 12/12 leads (14 lead IDs) were executed with deterministic, source-bound harnesses under `work/` against BOTH `r44` and `r43` trees and reproduced their claimed code behavior. One item (`#7 Q43-D-0058-03`) is a pure duplicate of an archived phase-1 internal note (`ref/tracker/audit/phase1/core-admin.md:118-125`, `L5`, absent from `history.tsv`, unsubmitted upstream, still unfixed in `r44` and `r43`; harness-confirmed with a new nuance on `_`-to-space normalization in `BlockDevice` vs `USBDevice`). Three net-new items also carry explicitly documented partial overlaps (`#2 Q43-D-0034-04` overlaps an unsubmitted local patch for prefix validation while introducing the net-new `r44` GuiVM system-wide qrexec deny-all DoS; `#9 Q43-D-0055-02` + `Q43-D-0042-02` overlaps `L3` PTY control bytes and open PR `#1024` while reproducing net-new pre-registration `admin.backup.Cancel` bypass, unbounded `passphrase_vm` stdout OOM, stalled-target cancel survival explicitly listed "Not covered" by `#1024`, and pre-`try` `BrokenPipeError` `tmpdir` leak; `#12 Q44-G-0163-03` + `Q44-G-0078-01` pairs `AUDIT-DLC-81-NEON` F1 with the completely net-new `src/usb-import:120` untimed/unbounded `read`). Top-level ledger: **`11/12 reproduced-harness`, `0 refuted`, `1 duplicate`**.

## Per-Lead Summary Table

| # | `lead_id` | `verdict` | `r44_affected` | `r43_affected` | `evidence_tier` | `decisive_lines` | `real_qubes_impact` | `remaining_live_gap` |
|---|---|---|---|---|---|---|---|---|
| 1 | `Q43-D-0034-02` | `reproduced-harness` | Yes (`core3ext.py:364,561,661`) | Yes (`core3ext.py:363,589,689`) | `source-bound-python-harness` (real `r44`/`r43` `qubesusbproxy.core3ext`, `qubes.devices`, `qubes.ext.utils`) | `1. untrusted watched paths: ['/qubes-usb-devices']`; `2. dev_vault.attachment='vault', dev_dom0.attachment='dom0'`; `3. vault on_device_list_attached: [('untrusted:1-1:0000:0000::?******', {})]`; `4. Fake events fired on vault: ['async:device-attach:usb']`; `5. Cross-qube attach/detach bricking CONFIRMED: vault.get_attached_devices() raised ProtocolError: Invalid characters in interface encoding` (`work/h01_usb_connected_to_spoof.log`) | **Default Qubes OS (`guest -> dom0 / cross-qube`):** any ordinary compromised AppVM (not `sys-usb`) can spoof USB attachments onto `vault` or `dom0`, inject fake `device-attach:usb` events/notifications, and by also setting malformed `/interfaces` brick `qvm-usb attach`, `qvm-usb detach`, and `admin.vm.device.usb.Attached` on targeted victim qubes. | Confirm live `qui-devices` UI rendering of forged `dom0`/`vault` attachments and real `qvm-usb detach` failure on an attached `sys-usb` device. |
| 2 | `Q43-D-0034-04` | `reproduced-harness` (partial overlap: prefix/regex noted in unsent local patch `p5-ipc-userspace/qubes-app-linux-usb-proxy-main.patch:244`; `r44` system-wide qrexec deny-all DoS is net-new) | Yes (higher impact: `allow_usb_service` writes `/run/qubes/policy.d/50-usb-proxy-A-*.policy`, breaking all qrexec) | Yes (prefix collision + unvalidated `/etc/qubes-rpc/policy/qubes.USB+A` + `AttributeError` on `untrusted_qdb=None`) | `source-bound-python-harness` (real `r44`/`r43` `qubesusbproxy.core3ext` + `qrexec.policy.parser.FilePolicy`) | `1. prefix probe port_id='1-1' against 1-10 -> [('USBDevice', '1-1', '0000:0000::?******')]`; `2. uppercase port_id='A' -> [('USBDevice', 'A')] (usb_device_re.match('A')=False)`; `4b. r44 allow_usb_service('A', ...) created: ['50-usb-proxy-A-....policy', '90-default.policy']`; `4c. r44 system-wide qrexec deny-all CONFIRMED: FilePolicy raised AccessDenied: invalid filename` (`work/h02_usb_on_device_get_usb.log`) | Prefix collision (`1-1` matching `1-10`) affects default Qubes OS lookups. In `r44`, a compromised opt-in GuiVM (`sys-gui`) or delegated admin VM allowed `admin.vm.device.usb.Attach` can pass uppercase `port_id='A'` from its own QubesDB to create an invalid `/run/qubes/policy.d/50-usb-proxy-A-*.policy` filename, causing `qrexec-policy-daemon` to deny every qrexec call system-wide. | Verify live `qrexec-policy-daemon` reload behavior under `sys-gui` `admin.vm.device.usb.Attach+sys-gui+A+_` on R4.4. |
| 3 | `Q43-D-0034-01` | `reproduced-harness` | Yes (live post-detach port hijack, `qubesd` restart survival, stdio OOM; `/run` tmpfs prevents reboot survival) | Yes (same live hijack + OOM, PLUS persistent `/etc/qubes-rpc/policy/qubes.USB+<port_id>` surviving reboots) | `source-bound-python-harness` (real `r44`/`r43` `core3ext.on_device_attach_usb`, `on_device_detach_usb`, `QubesVM.run_service_for_stdio`, `qrexec.policy.parser`) | `0. AbstractQubesAPI.cancellable=False, 'cancellable' in vm_device_attach=False`; `1. Policy files while qubes.USBAttach held open: ['50-usb-proxy-1-1-...policy']` (`['qubes.USB+1-1']` in `r43`); `2. Policy files AFTER on_device_detach_usb completed: [same]`; `3. Post-detach policy evaluation ... AllowResolution (user=root)`; `4. QubesVM.run_service_for_stdio buffered 8388608 bytes stdout with zero cap/timeout` (`work/h03_usb_attach_policy_hold.log`) | **Default Qubes OS (`guest -> USBVM / dom0`):** a compromised frontend AppVM holding `qubes.USBAttach` open keeps `qubes.USB+<port_id>` allowed indefinitely even after `qvm-usb detach`, letting it silently re-attach the device or hijack any sensitive USB device (YubiKey, hardware wallet) later plugged into that physical port; unbounded stdio also enables `qubesd` OOM (which on R4.3 leaves the policy file persisted across reboots). | Confirm live `sys-usb` `usb-export` re-export of a swapped USB device on the same port after detach and R4.3 `qubesd` restart/reboot persistence. |
| 4 | `Q43-D-0053-02` | `reproduced-harness` | Yes (`admin.py:370,443`; `PROHIBITED_PROPERTIES` omits `guivm`/`audiovm`/`relayvm`/`template`) | Yes (`admin.py:309,364`; no `PROHIBITED_PROPERTIES`) | `source-bound-python-harness` (real `r44`/`r43` `QubesAdminAPI`, `AdminExtension`, `GUI`, `AUDIO`, `Relay`, `VMProperty`, `AppVM`) | `1. Direct admin.vm.tag.Set+guivm-dom0 DENIED as expected`; `2. admin.vm.property.Set+guivm b'dom0' on work SUCCEEDED -> tags=['audiovm-sys-audio', 'guivm-dom0']`; `2. ... +audiovm b'dom0' ... -> 'audiovm-dom0'`; `2. ... +relayvm b'vault' -> 'relayvm-vault'`; `3. Reset+guivm SUCCEEDED -> 'guivm-dom0'`; `4. Set+template b'secret-template' SUCCEEDED`; `5. Oracle probe b'vault' -> QubesPropertyValueError: wrong VM class: domains['vault'] is of type MiniVM and not TemplateVM`; `6. Reset+template error leaks default_template` (`work/h04_admin_property_set_bypass.log`) | **Paranoid restore (default policy) & opt-in scoped GuiVM/MgmtVM:** completely bypasses `PROTECTED_TAG_PREFIXES` (`guivm-*`/`audiovm-*`/`relayvm-*`) via `admin.vm.property.Set`/`Reset` (moving managed VMs onto `dom0` GUI/audio), lets a scoped caller attach out-of-scope TemplateVMs' root volumes, and exposes a hidden-qube existence and VM-class oracle. | Confirm live `admin-local-rwx` GuiVM boot of `work` with out-of-scope `secret-template` root volume and dom0 `qubes-guid` spawn after `guivm=dom0`. |
| 5 | `Q43-D-0041-02` | `reproduced-harness` | Yes (`backup.py:481`, AND `backup_info` moved to `scope="global"` / `admin-global-ro`!) | Yes (`backup.py:488`, `scope="local"`) | `source-bound-python-harness` (real `r44`/`r43` `qubes.backup.Backup.get_backup_summary`) | `secret-vault \| VM \| 500.0 MiB \| <-- The VM is running, backup will contain its state from before its start!`; `Total size: \| 510.0 MiB \|`; `CONFIRMED: secret-vault (name, size 500.0 MiB, running state, 510.0 MiB total) leaked despite exclusion from filtered_domains!` (`work/h05_backup_info_filter_bypass.log`) | **Opt-in scoped GuiVM/admin qube (automatically exposed in `r44` to `admin-global-ro` `sys-gui`):** `admin.backup.Info` leaks exact names, types, disk usage, live running status, snapshot flags, and aggregate size of all out-of-scope qubes selected by any backup profile because `get_backup_summary` only filters `vms_not_for_backup`. | Verify end-to-end `qrexec-client-vm dom0 admin.backup.Info+<profile>` from a restricted `admin-global-ro` `sys-gui` on live Qubes OS. |
| 6 | `Q43-D-0057-03` | `reproduced-harness` | Yes (`qubes/ext/admin.py:143`) | Yes (`qubes/ext/admin.py:118`) | `source-bound-python-harness` (real `r44`/`r43` `AdminExtension.admin_vm_list` + `qrexec.policy.parser.StringPolicy`) | `1. Policy (deny '+', allow '*'): admin.vm.List(arg='') -> secret-vault allowed=False`; `2. Policy (deny '+', allow '*'): admin.backup.Info(arg='myprofile') -> secret-vault allowed=True`; `3. Policy (allow '+' only): admin.vm.List(arg='') -> allowed-vm=True, admin.backup.Info(arg='myprofile') -> allowed-vm=False` (`work/h06_admin_vm_list_arg_forward.log`) | **Opt-in scoped admin/GuiVM with `+`-scoped `admin.vm.List` rules:** forwarding `admin.backup.Info`'s profile name as `"+" + arg` into the `admin.vm.List` policy check bypasses `admin.vm.List + <src> <secret> deny` rules above a `*` allow rule (leaking hidden unselected VMs) and falsely denies `admin.vm.List + ... allow` rules. | Verify live `qrexec-policy-daemon` / `qubesd` `admin.backup.Info+myprofile` with exact `+` deny rule in `/etc/qubes/policy.d/`. |
| 7 | `Q43-D-0058-03` | `duplicate` (harness-confirmed; exact match of archived `ref/tracker/audit/phase1/core-admin.md:118-125` `L5`, not in `history.tsv`, unsubmitted upstream, unfixed in `r44`/`r43`) | Yes (`block.py:112`, `device_protocol.py:116-126,224`) | Yes (`block.py:104`, `device_protocol.py:116-126,224`) | `source-bound-python-harness` (real `r44`/`r43` `BlockDevice`, `USBDevice`, `DeviceSerializer`, `DeviceInfo`) | `1. BlockDevice serial='devclass=' -> serialized=b"... serial='devclass=' ..."`; `2. unpack_properties -> serial='', devclass='' (OVERRIDDEN to empty!)`; `3. DeviceInfo.deserialize -> UnknownDevice`; `4. BlockDevice name='attachment=' -> unpack_properties: name='', attachment='' (INJECTED!)`; `6. Sibling USBDevice name='device_id=' -> unpack_properties: name='', device_id='', deserialize=UnknownDevice` (`work/h07_block_equals_property_override.log`) | Any compromised backend AppVM can corrupt serialized `BlockDevice` (and sibling `USBDevice`) wire properties via a trailing `=` in `desc`, overwriting non-underscore keys (`devclass`, `name`, `serial`, `interfaces`) to `""` or injecting empty `attachment=''` and downgrading the device to `UnknownDevice` on clients. (Harness nuance: `BlockDevice`'s `.replace("_", " ")` makes `device_id=` trigger `ProtocolError` on `' '` rather than silent override, while `USBDevice` preserves `_` and silently overrides `device_id`.) | Confirm client-side `qvm-block` / `qui-devices` rendering when `DeviceInfo.deserialize` returns `UnknownDevice`. |
| 8 | `Q43-D-0064-01` | `reproduced-harness` | Yes (`storage/__init__.py:714-723`) | Yes (`storage/__init__.py:709-718`) | `source-bound-python-harness` (real `r44`/`r43` `Storage.resize`, `QubesDaemonProtocol.send_exception`, `sanitize_stderr_for_log`) | `1. QubesVM.run_service filter_esc default = False`; `2. run_service_for_stdio kwargs={'input': b'private', 'user': 'root'} (filter_esc omitted -> False)`; `3. StoragePoolException repr='... \x1b]0;PWNED\x07\x1b[31mFAKE\x1b[0m\x00INJECTED_FIELD\r\ns'`; `5. NUL-delimited field count=6 (expected 4 for clean message, got 6 due to injected NUL)` (`work/h08_resizedisk_stderr_injection.log`) | **Default Qubes OS (`guest -> dom0`):** during any online volume resize (`qvm-volume resize` / Qube Settings), a compromised running qube's `qubes.ResizeDisk` stderr injects raw ANSI/OSC terminal escapes into dom0 CLI terminals/debug logs and raw NUL (`\x00`) bytes into `qubesd`'s `0x32` Admin API exception wire framing, splitting the response into extra NUL fields. | Confirm exact `qubes-core-admin-client` `_parse_qubesd_response()` failure/truncation and terminal escape rendering in live dom0 `qvm-volume resize`. |
| 9 | `Q43-D-0055-02` + `Q43-D-0042-02` | `reproduced-harness` (partial overlaps: `L3` in `audit/phase1/core-admin.md:99-107` for PTY control bytes; open PR `#1024` for healthy-target cancel — stalled-target cancel, pre-reg cancel bypass, stdout OOM, and pre-`try` `BrokenPipeError` leak are net-new) | Yes (`admin.py:2448,2530`; `backup.py:870-885,954-980`) | Yes (`admin.py:1910,1994`; `backup.py:879-893,955-981`) | `source-bound-python-harness` (real `r44`/`r43` `QubesAdminAPI`, `Backup.backup_do`, `launch_scrypt` + real `/usr/bin/scrypt` & `/usr/bin/tar`) | `A1. admin.backup.Cancel while passphrase_vm hangs -> QubesException: Backup operation not running`; `A2. Concurrent second backup_execute NOT blocked -> pass_calls=2`; `A3. passphrase_vm unbounded stdout buffered 8388608 bytes`; `A4. Real /usr/bin/scrypt PTY VKILL (0x15) CONFIRMED: 'backup-header!ignored\x15REAL' decrypted cleanly with bare 'REAL'!`; `A4. Real /usr/bin/scrypt PTY VSUSP (0x1a) CONFIRMED: scrypt suspended and hung`; `B1. Stalled target_vm CONFIRMED: backup_do() stayed HUNG after admin.backup.Cancel! tmpdir_exists=True, pinned_files=13`; `B2. Early target_vm exit CONFIRMED: unhandled BrokenPipeError, tmpdir leaked on disk=True` (`work/h09_backup_passphrase_and_target_hang.log`) | **Default backup-to-VM (`sys-usb`/AppVM) & opt-in `passphrase_vm` (`guest -> dom0`):** (a) compromised `passphrase_vm` hangs `backup_execute` uncancellably before `api_admin_running_backups` registration, OOMs `qubesd` via unbounded stdout, or injects PTY `0x15`/`0x1a` to strip `backup-header!` domain separation or suspend `scrypt`; (b) compromised `target_vm` stalling stdin defeats `admin.backup.Cancel` (even past PR `#1024`), pinning ~1 GiB in dom0 `/tmp` and locking the backup profile, or exits early to raise unhandled `BrokenPipeError` leaking `tmpdir`/`qubes.xml`. | Confirm live dom0 `/tmp` accumulation (~1 GiB) and `BackupAlreadyRunningError` profile lockout under `qvm-backup -d <vm>` and Qube Manager Cancel. |
| 10 | `Q44-G-0011-02` | `reproduced-harness` | Yes (`xside.c:4092-4162`, `shmoverride.c:91-113`) | Yes (`xside.c:3838-3908`, byte-identical) | `source-bound-asan` (real `r44`/`r43` `gui-daemon/xside.c` compiled with `gcc -Wall -Wextra -fsanitize=address,undefined`) | `1. Negotiated protocol=0x00010009 (1.9, MSG_MFNDUMP deprecated since 1.2) in_dom0=1: accepted 50/50 UNMAPPED windows`; `2. shm_args->type=1000 (SHM_ARGS_TYPE_MFNS=1000) count_per_win=98304 total_foreign_pages=4915200 (18.75 GiB virt, ~37.50 MiB dom0 L1 page tables)`; `3. gntdev_openat_calls=0 (completely bypassed /dev/xen/gntdev & Xen grant maptrack via privcmd xen_fd!)`; `4. Control in_dom0=0 (sys-gui): WIFEXITED=1 WEXITSTATUS=1` (`work/h10_gui_mfndump_harness.log`) | **Default dom0-GUI Qubes OS (`guest -> dom0`):** any compromised GUI qube can send deprecated `MSG_MFNDUMP` under protocol 1.9 for arbitrary numbers of unmapped windows, completely bypassing `/dev/xen/gntdev` and Xen grant maptrack via `/dev/xen/privcmd` (`xc_map_foreign_pages`), allowing unbounded growth of unswappable dom0 Xorg kernel L1 page tables (toward 4 GiB dom0 OOM) or Xorg `vm.max_map_count` (65,530) exhaustion. (Not applicable to `sys-gui`, where `!g->in_dom0` exits.) | Live bare-metal dom0 Xorg measurement of `VmPTE` / `/proc/meminfo` `PageTables` and `vm.max_map_count` ceiling under real Xen `xc_map_foreign_pages`. |
| 11 | `Q44-G-0024-01` | `reproduced-harness` | Yes (`agent/qrexec-agent.c:704-709,527-542`) | Yes (`agent/qrexec-agent.c:702-707,527-542`) | `source-bound-asan` (real `r44`/`r43` `qrexec-agent.c` + `qrexec-agent-data.c` + `libqrexec/*.c` compiled with `gcc -Wall -Wextra -fsanitize=address,undefined` and `--wrap=fork`) | `1. qrexec_cmd_use_fork_server(skip-service-descriptor=true) = 0`; `2. After 1 failed fork(): fork_fails=1 slot0={pid=-1, fd=-1, dom=5, port=513} MSG_CONNECTION_TERMINATED_sent=0`; `3. After reap_children(): leaked_minus1_slots=1 free_slots=255 pollable_slots=0 MSG_CONNECTION_TERMINATED_sent=0`; `4. After 256 failed fork() calls: leaked_minus1_slots=256 free_slots=0 MSG_CONNECTION_TERMINATED_sent=0`; `5. register_vchan_connection(12345, fd=77, dom=0, port=900) -> find_connection(12345)=-1` (`No free slot for child 12345`) (`work/h11_qrexec_agent_fork_leak.log`) | **Default Qubes OS (`cross-qube RPC -> victim qrexec-agent & dom0 qrexec-daemon`):** every failed `fork()` in `handle_new_process()` (reached by default services like `qubes.UpdatesProxy` with `skip-service-descriptor=true`) permanently leaks 1 of `MAX_FDS=256` `connection_info` slots as `{pid=-1, fd=-1}` (unreapable, unpollable) and never sends `MSG_CONNECTION_TERMINATED` to dom0 `qrexec-daemon`, permanently leaking its `used_vchan_ports` slot until all qrexec into/from the victim VM wedges. | Verify live `TasksMax` pressure in a default 400 MiB service qube (`sys-net`/`sys-whonix`) under concurrent `qubes.UpdatesProxy` bursts and observe `used_vchan_ports` exhaustion in dom0 `qrexec-daemon`. |
| 12 | `Q44-G-0163-03` + `Q44-G-0078-01` | `reproduced-harness` (partial overlap: `Q44-G-0163-03` matches internal `AUDIT-DLC-81-NEON` F1 on unmerged PR #81, unfixed in stock `r44`/`r43`; `Q44-G-0078-01` is completely net-new) | Yes (`qubesappmenusext/__init__.py:260`; `src/usb-import:120`) | Yes (`qubesappmenusext/__init__.py:246`; `src/usb-import:120` byte-identical) | `source-bound-python-harness` (`h12a`: real `r44`/`r43` `qubesappmenusext`) + `source-bound-shell-harness` (`h12b`: real `r44`/`r43` `src/usb-import` under `dash`, `bash`, `busybox sh`) | `h12a`: `1. PROHIBITED_FEATURES=... ('menu-update-pending-for' in list: False)`; `2. on_domain_start with menu-update-pending-for='dom0' raised AttributeError: 'AdminVM' object has no attribute 'guivm'`; `3. Feature persisted after crash: 'dom0'`; `5. Cross-GuiVM trigger CONFIRMED: dom0 rpc_calls=['qubes.UpdateAppMenusFor+vault'], stopped sys-gui-b menu-update-pending-for='secret-b'`; `h12b`: `[Hang] shell=dash/bash/busybox_sh blocked_in_read=True elapsed_ms=500`; `[Mem 1.5s stream] dash delta_kB=1588, bash delta_kB=1428, busybox_sh delta_kB=976 still_blocked=True` (`work/h12a_appmenus_pending_dos.log`, `work/h12b_usb_import_handshake.log`) | (a) **Paranoid restore / opt-in GuiVM:** unvalidated `menu-update-pending-for='dom0'` permanently boot-kills a VM on every start (feature never cleared before `QubesVM.start` kills it) and lets a GuiVM trigger `UpdateAppMenusFor` in `dom0` or mutate another stopped GuiVM's features. (b) **Default Qubes OS (`sys-usb -> frontend/stubdom & dom0`):** untimed, unbounded `read` in `src/usb-import:120` lets a compromised `sys-usb` hang USB attach/auto-attach indefinitely (holding dom0 `startup_lock`, `autoattach_locks`, and temporary qrexec allow policy) or grow `usb-import` RAM without bound until OOM in the frontend VM or 144 MiB HVM Linux stubdomain (`busybox ash`). | Live Qubes `qvm-start` kill observation for `menu-update-pending-for=dom0`, and live `sys-usb` -> HVM stubdomain OOM / dom0 `startup_lock` hold test for `src/usb-import`. |

---

## Verbatim Decisive Outputs (All 12 Leads, Both `r44` and `r43`)

### Lead 1 — `Q43-D-0034-02` (`work/h01_usb_connected_to_spoof.log`)
```text
================ [h01_usb_connected_to_spoof] TREE=r44 EXIT=0 ================
Loaded core3ext from: <lanes>/qubeswave/trees/r44/qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py
1. untrusted watched paths: ['/qubes-usb-devices']
2. dev_vault.attachment='vault', dev_dom0.attachment='dom0'
3. vault on_device_list_attached: [('untrusted:1-1:0000:0000::?******', {})]
   dom0  on_device_list_attached: [('untrusted:1-2:0000:0000::?******', {})]
4. Fake events fired on vault: ['async:device-attach:usb']
   Fake events fired on dom0:  ['async:device-attach:usb']
5. Cross-qube attach/detach bricking CONFIRMED: vault.get_attached_devices() raised ProtocolError: Invalid characters in interface encoding
6. usb_connected_to_re.match(b'vault\n') -> True (matched=b'vault')
PASS [r44]: Q43-D-0034-02 REPRODUCED

================ [h01_usb_connected_to_spoof] TREE=r43 EXIT=0 ================
Loaded core3ext from: <lanes>/qubeswave/trees/r43/qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py
1. untrusted watched paths: ['/qubes-usb-devices']
2. dev_vault.attachment='vault', dev_dom0.attachment='dom0'
5. Cross-qube attach/detach bricking CONFIRMED: vault.get_attached_devices() raised ProtocolError: Invalid characters in interface encoding
PASS [r43]: Q43-D-0034-02 REPRODUCED
```

### Lead 2 — `Q43-D-0034-04` (`work/h02_usb_on_device_get_usb.log`)
```text
================ [h02_usb_on_device_get_usb] TREE=r44 EXIT=0 ================
Loaded core3ext from: <lanes>/qubeswave/trees/r44/qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py
1. prefix probe port_id='1-1' against 1-10 -> [('USBDevice', '1-1', '0000:0000::?******')]
1. prefix probe port_id='1' against 1-10 -> [('USBDevice', '1', '0000:0000::?******')]
1. prefix probe port_id='' against 1-10 -> [('USBDevice', '', '0000:0000::?******')]
2. uppercase port_id='A' -> [('USBDevice', 'A')] (usb_device_re.match('A')=False)
3. VirtualDevice.from_qarg('sys-gui+A+_', 'usb', domains) -> backend='sys-gui', port_id='A'
4a. r44 baseline FilePolicy loaded cleanly: 1 rule(s)
4b. r44 allow_usb_service('A', ...) created: ['50-usb-proxy-A-8583af76224c4131aa3bd233ea08e8e0.policy', '90-default.policy']
4c. r44 system-wide qrexec deny-all CONFIRMED: FilePolicy raised AccessDenied: invalid filename: <lanes>/QUBES-HARNESS-BATCH7/work/h02_r44_pol__5ia165t/50-usb-proxy-A-8583af76224c4131aa3bd233ea08e8e0.policy
5. dom0 without untrusted_qdb attr raised AttributeError: 'FakeVM' object has no attribute 'untrusted_qdb'
6. vm with untrusted_qdb=None returned [] (guarded in r44)
PASS [r44]: Q43-D-0034-04 REPRODUCED

================ [h02_usb_on_device_get_usb] TREE=r43 EXIT=0 ================
1. prefix probe port_id='1-1' against 1-10 -> [('USBDevice', '1-1', '0000:0000::?******')]
2. uppercase port_id='A' -> [('USBDevice', 'A')] (usb_device_re.match('A')=False)
4. r43 uses modify_qrexec_policy -> unvalidated filename '/etc/qubes-rpc/policy/qubes.USB+A'
6. vm with untrusted_qdb=None raised AttributeError in r43: 'NoneType' object has no attribute 'list'
PASS [r43]: Q43-D-0034-04 REPRODUCED
```

### Lead 3 — `Q43-D-0034-01` (`work/h03_usb_attach_policy_hold.log`)
```text
================ [h03_usb_attach_policy_hold] TREE=r44 EXIT=0 ================
0. AbstractQubesAPI.cancellable=False, 'cancellable' in vm_device_attach=False
1. Policy files while qubes.USBAttach held open: ['50-usb-proxy-1-1-16fd1e0c99bb453db15b2480dd270ec6.policy']
   Policy contents: 'qubes.USB +1-1 untrusted sys-usb allow user=root'
2. Policy files AFTER on_device_detach_usb completed: ['50-usb-proxy-1-1-16fd1e0c99bb453db15b2480dd270ec6.policy']
3. Post-detach policy evaluation for untrusted -> sys-usb qubes.USB+1-1: AllowResolution (user=root)
4. QubesVM.run_service_for_stdio buffered 8388608 bytes stdout with zero cap/timeout
5. Policy files removed only after untrusted frontend exited: []
PASS [r44]: Q43-D-0034-01 REPRODUCED

================ [h03_usb_attach_policy_hold] TREE=r43 EXIT=0 ================
1. Policy files while qubes.USBAttach held open: ['qubes.USB+1-1']
   Policy contents: 'untrusted sys-usb allow,user=root'
2. Policy files AFTER on_device_detach_usb completed: ['qubes.USB+1-1']
3. Post-detach policy evaluation for untrusted -> sys-usb qubes.USB+1-1: AllowResolution (user=root)
4. QubesVM.run_service_for_stdio buffered 8388608 bytes stdout with zero cap/timeout
PASS [r43]: Q43-D-0034-01 REPRODUCED
```

### Lead 4 — `Q43-D-0053-02` (`work/h04_admin_property_set_bypass.log`)
```text
================ [h04_admin_property_set_bypass] TREE=r44 EXIT=0 ================
PROTECTED_TAG_PREFIXES = ('created-by-', 'guivm-', 'audiovm-', 'relayvm-')
PROHIBITED_PROPERTIES = ['allowed_reboots_counter', 'active_template']
Initial work.tags = ['audiovm-sys-audio', 'guivm-sys-gui']
1. Direct admin.vm.tag.Set+guivm-dom0 DENIED as expected: changing this tag is prohibited by qubes.ext.admin.AdminExtension
1. Direct admin.vm.tag.Set+audiovm-dom0 DENIED as expected: changing this tag is prohibited by qubes.ext.admin.AdminExtension
1. Direct admin.vm.tag.Set+relayvm-dom0 DENIED as expected: changing this tag is prohibited by qubes.ext.admin.AdminExtension
2. admin.vm.property.Set+guivm b'dom0' on work SUCCEEDED -> tags=['audiovm-sys-audio', 'guivm-dom0']
2. admin.vm.property.Set+audiovm b'dom0' on work SUCCEEDED -> tags=['audiovm-dom0', 'guivm-dom0']
2. admin.vm.property.Set+relayvm b'vault' on remote-1 SUCCEEDED -> tags=['relayvm-vault']
3. admin.vm.property.Reset+guivm SUCCEEDED -> work.tags=['audiovm-dom0', 'guivm-dom0']
4. admin.vm.property.Set+template b'secret-template' SUCCEEDED -> work.template=secret-template
5. Oracle probe b'nonexistent-vm' -> QubesPropertyValueError: Can't set template to non-existing qube nonexistent-vm
5. Oracle probe b'vault' -> QubesPropertyValueError: wrong VM class: domains['vault'] is of type MiniVM and not TemplateVM
6. Reset+template error leaks default_template: Cannot unset template. You can set it to the current default (fedora-normal) instead
PASS [r44]: Q43-D-0053-02 REPRODUCED

================ [h04_admin_property_set_bypass] TREE=r43 EXIT=0 ================
PROHIBITED_PROPERTIES = None
PASS [r43]: Q43-D-0053-02 REPRODUCED
```

### Lead 5 — `Q43-D-0041-02` (`work/h05_backup_info_filter_bypass.log`)
```text
================ [h05_backup_info_filter_bypass] TREE=r44 EXIT=0 ================
Loaded backup.py from: <lanes>/qubeswave/trees/r44/qubes-core-admin/qubes/backup.py
       allowed-vm |           VM |     10.0 MiB |
     secret-vault |           VM |    500.0 MiB | <-- The VM is running, backup will contain its state from before its start!
      Total size: |                   510.0 MiB |
VMs not selected for backup:
- unselected-allowed
CONFIRMED: secret-vault (name, size 500.0 MiB, running state, 510.0 MiB total) leaked despite exclusion from filtered_domains!
PASS [r44]: Q43-D-0041-02 REPRODUCED

================ [h05_backup_info_filter_bypass] TREE=r43 EXIT=0 ================
Loaded backup.py from: <lanes>/qubeswave/trees/r43/qubes-core-admin/qubes/backup.py
CONFIRMED: secret-vault (name, size 500.0 MiB, running state, 510.0 MiB total) leaked despite exclusion from filtered_domains!
PASS [r43]: Q43-D-0041-02 REPRODUCED
```

### Lead 6 — `Q43-D-0057-03` (`work/h06_admin_vm_list_arg_forward.log`)
```text
================ [h06_admin_vm_list_arg_forward] TREE=r44 EXIT=0 ================
Loaded ext/admin.py from: <lanes>/qubeswave/trees/r44/qubes-core-admin/qubes/ext/admin.py
1. Policy (deny '+', allow '*'): admin.vm.List(arg='') -> secret-vault allowed=False
2. Policy (deny '+', allow '*'): admin.backup.Info(arg='myprofile') -> secret-vault allowed=True
3. Policy (allow '+' only): admin.vm.List(arg='') -> allowed-vm=True, admin.backup.Info(arg='myprofile') -> allowed-vm=False
PASS [r44]: Q43-D-0057-03 REPRODUCED

================ [h06_admin_vm_list_arg_forward] TREE=r43 EXIT=0 ================
1. Policy (deny '+', allow '*'): admin.vm.List(arg='') -> secret-vault allowed=False
2. Policy (deny '+', allow '*'): admin.backup.Info(arg='myprofile') -> secret-vault allowed=True
3. Policy (allow '+' only): admin.vm.List(arg='') -> allowed-vm=True, admin.backup.Info(arg='myprofile') -> allowed-vm=False
PASS [r43]: Q43-D-0057-03 REPRODUCED
```

### Lead 7 — `Q43-D-0058-03` (`work/h07_block_equals_property_override.log`, duplicate of archived phase-1 `L5`)
```text
================ [h07_block_equals_property_override] TREE=r44 EXIT=0 ================
1. BlockDevice serial='devclass=' -> serialized=b"device_id=':None' port_id='xvdi' devclass='block' backend_domain='untrusted-back' name='my label' serial='devclass=' manufacturer='hosted by untrusted-back' interfaces='b******' _size='0'"
2. unpack_properties -> serial='', devclass='' (OVERRIDDEN to empty!)
3. DeviceInfo.deserialize -> UnknownDevice (device_id="None'")
4. BlockDevice name='attachment=' -> unpack_properties: name='', attachment='' (INJECTED!)
5. BlockDevice desc='device_id=' -> serial='device id=' ('_'->space) -> deserialize=UnknownDevice
6. Sibling USBDevice name='device_id=' -> unpack_properties: name='', device_id='', deserialize=UnknownDevice
PASS [r44]: Q43-D-0058-03 REPRODUCED

================ [h07_block_equals_property_override] TREE=r43 EXIT=0 ================
2. unpack_properties -> serial='', devclass='' (OVERRIDDEN to empty!)
4. BlockDevice name='attachment=' -> unpack_properties: name='', attachment='' (INJECTED!)
6. Sibling USBDevice name='device_id=' -> unpack_properties: name='', device_id='', deserialize=UnknownDevice
PASS [r43]: Q43-D-0058-03 REPRODUCED
```

### Lead 8 — `Q43-D-0064-01` (`work/h08_resizedisk_stderr_injection.log`)
```text
================ [h08_resizedisk_stderr_injection] TREE=r44 EXIT=0 ================
1. QubesVM.run_service filter_esc default = False
2. run_service_for_stdio kwargs={'input': b'private', 'user': 'root'} (filter_esc omitted -> False)
3. StoragePoolException repr='Online resize of volume private failed (you need to resize filesystem manually): \x1b]0;PWNED\x07\x1b[31mFAKE\x1b[0m\x00INJECTED_FIELD\r\ns'
4. Admin API send_exception wire=b'2\x00StoragePoolException\x00\x00Online resize of volume private failed (you need to resize filesystem manually): \x1b]0;PWNED\x07\x1b[31mFAKE\x1b[0m\x00INJECTED_FIELD\r\ns\x00'
5. NUL-delimited field count=6 (expected 4 for clean message, got 6 due to injected NUL)
6. Existing helper sanitize_stderr_for_log(payload)='_]0;PWNED__[31mFAKE_[0m_INJECTED_FIELD__%s'
PASS [r44]: Q43-D-0064-01 REPRODUCED

================ [h08_resizedisk_stderr_injection] TREE=r43 EXIT=0 ================
5. NUL-delimited field count=6 (expected 4 for clean message, got 6 due to injected NUL)
PASS [r43]: Q43-D-0064-01 REPRODUCED
```

### Lead 9 — `Q43-D-0055-02` + `Q43-D-0042-02` (`work/h09_backup_passphrase_and_target_hang.log`)
```text
================ [h09_backup_passphrase_and_target_hang] TREE=r44 EXIT=0 ================
A1. admin.backup.Cancel while passphrase_vm hangs -> QubesException: Backup operation not running (running_backups=[])
A2. Concurrent second backup_execute NOT blocked by BackupAlreadyRunningError -> pass_calls=2
A3. passphrase_vm unbounded stdout buffered 8388608 bytes in qubesd RAM
A4. Real /usr/bin/scrypt PTY VKILL (0x15) CONFIRMED: 'backup-header!ignored\x15REAL' decrypted cleanly with bare 'REAL'!
A4. Real /usr/bin/scrypt PTY VSUSP (0x1a) CONFIRMED: scrypt pid=631022 suspended and hung past timeout!
B1. Stalled target_vm CONFIRMED: backup_do() stayed HUNG after admin.backup.Cancel! tmpdir_exists=True, pinned_files=13 (before=13)
B2. Early target_vm exit CONFIRMED: unhandled BrokenPipeError ([Errno 32] Broken pipe), tmpdir leaked on disk=True
PASS [r44]: Q43-D-0055-02 + Q43-D-0042-02 REPRODUCED

================ [h09_backup_passphrase_and_target_hang] TREE=r43 EXIT=0 ================
A1. admin.backup.Cancel while passphrase_vm hangs -> QubesException: Backup operation not running (running_backups=[])
A4. Real /usr/bin/scrypt PTY VKILL (0x15) CONFIRMED: 'backup-header!ignored\x15REAL' decrypted cleanly with bare 'REAL'!
B1. Stalled target_vm CONFIRMED: backup_do() stayed HUNG after admin.backup.Cancel! tmpdir_exists=True, pinned_files=13 (before=13)
B2. Early target_vm exit CONFIRMED: unhandled BrokenPipeError ([Errno 32] Broken pipe), tmpdir leaked on disk=True
PASS [r43]: Q43-D-0055-02 + Q43-D-0042-02 REPRODUCED
```

### Lead 10 — `Q44-G-0011-02` (`work/h10_gui_mfndump_harness.log`)
```text
================ [h10_gui_mfndump_harness] TREE=r44 EXIT=0 ================
1. Negotiated protocol=0x00010009 (1.9, MSG_MFNDUMP deprecated since 1.2) in_dom0=1: accepted 50/50 UNMAPPED windows
2. shm_args->type=1000 (SHM_ARGS_TYPE_MFNS=1000) count_per_win=98304 total_foreign_pages=4915200 (18.75 GiB virt, ~37.50 MiB dom0 L1 page tables)
3. gntdev_openat_calls=0 (completely bypassed /dev/xen/gntdev & Xen grant maptrack via privcmd xen_fd!)
4. Control in_dom0=0 (sys-gui): handle_mfndump exited cleanly with WIFEXITED=1 WEXITSTATUS=1 (dom0-only confirmed)
PASS [r44]: Q44-G-0011-02 REPRODUCED (ASan+UBSan clean)

================ [h10_gui_mfndump_harness] TREE=r43 EXIT=0 ================
1. Negotiated protocol=0x00010009 (1.9, MSG_MFNDUMP deprecated since 1.2) in_dom0=1: accepted 50/50 UNMAPPED windows
2. shm_args->type=1000 (SHM_ARGS_TYPE_MFNS=1000) count_per_win=98304 total_foreign_pages=4915200 (18.75 GiB virt, ~37.50 MiB dom0 L1 page tables)
3. gntdev_openat_calls=0 (completely bypassed /dev/xen/gntdev & Xen grant maptrack via privcmd xen_fd!)
4. Control in_dom0=0 (sys-gui): handle_mfndump exited cleanly with WIFEXITED=1 WEXITSTATUS=1 (dom0-only confirmed)
PASS [r43]: Q44-G-0011-02 REPRODUCED (ASan+UBSan clean)
```

### Lead 11 — `Q44-G-0024-01` (`work/h11_qrexec_agent_fork_leak.log`)
```text
================ [h11_qrexec_agent_fork_leak] TREE=r44 EXIT=0 ================
1. qrexec_cmd_use_fork_server(skip-service-descriptor=true) = 0 (expected 0 -> direct handle_new_process)
2. After 1 failed fork(): fork_fails=1 slot0={pid=-1, fd=-1, dom=5, port=513} MSG_CONNECTION_TERMINATED_sent=0
3. After reap_children(): leaked_minus1_slots=1 free_slots=255 pollable_slots=0 MSG_CONNECTION_TERMINATED_sent=0
4. After 256 failed fork() calls: leaked_minus1_slots=256 free_slots=0 MSG_CONNECTION_TERMINATED_sent=0
5. After lifting fork() failure: register_vchan_connection(12345, fd=77, dom=0, port=900) -> find_connection(12345)=-1 (PERMANENTLY WEDGED!)
PASS [r44]: Q44-G-0024-01 REPRODUCED (ASan+UBSan clean)
[STDERR] .../agent/qrexec-agent.c:541:register_vchan_connection: No free slot for child 12345 (connection to 0:900)

================ [h11_qrexec_agent_fork_leak] TREE=r43 EXIT=0 ================
4. After 256 failed fork() calls: leaked_minus1_slots=256 free_slots=0 MSG_CONNECTION_TERMINATED_sent=0
5. After lifting fork() failure: register_vchan_connection(12345, fd=77, dom=0, port=900) -> find_connection(12345)=-1 (PERMANENTLY WEDGED!)
PASS [r43]: Q44-G-0024-01 REPRODUCED (ASan+UBSan clean)
```

### Lead 12 — `Q44-G-0163-03` + `Q44-G-0078-01` (`work/h12a_appmenus_pending_dos.log` & `work/h12b_usb_import_handshake.log`)
```text
================ [h12a_appmenus_pending_dos] TREE=r44 EXIT=0 ================
1. PROHIBITED_FEATURES=['deferred-netvm-original', 'preload-dispvm', 'preload-dispvm-completed', 'preload-dispvm-in-progress'] ('menu-update-pending-for' in list: False)
2. on_domain_start with menu-update-pending-for='dom0' raised AttributeError: 'AdminVM' object has no attribute 'guivm'
3. Feature persisted after crash (persistent boot-kill DoS): 'dom0'
4. QubesVM.start catches domain-start exceptions and kills VM: True
5. Cross-GuiVM trigger CONFIRMED: dom0 rpc_calls=['qubes.UpdateAppMenusFor+vault'], stopped sys-gui-b menu-update-pending-for='secret-b'
PASS [r44]: Q44-G-0163-03 REPRODUCED
================ [h12a_appmenus_pending_dos] TREE=r43 EXIT=0 ================
PASS [r43]: Q44-G-0163-03 REPRODUCED

================ [h12b_usb_import_handshake] TREE=r44 EXIT=0 ================
Target script: <lanes>/qubeswave/trees/r44/qubes-app-linux-usb-proxy/src/usb-import
  L120: read untrusted_devid untrusted_speed untrusted_extra
  [Hang] shell=dash       blocked_in_read=True elapsed_ms=500 (no timeout on line 120)
  [Hang] shell=bash       blocked_in_read=True elapsed_ms=500 (no timeout on line 120)
  [Hang] shell=busybox_sh blocked_in_read=True elapsed_ms=500 (no timeout on line 120)
  [Mem 1.5s stream] shell=dash       sent=1556480B base_VmRSS_kB=1940 final_VmRSS_kB=3528 delta_kB=1588 still_blocked=True
  [Mem 1.5s stream] shell=bash       sent=1392640B base_VmRSS_kB=3948 final_VmRSS_kB=5376 delta_kB=1428 still_blocked=True
  [Mem 1.5s stream] shell=busybox_sh sent=958464B base_VmRSS_kB=1712 final_VmRSS_kB=2688 delta_kB=976 still_blocked=True
PASS [r44]: Q44-G-0078-01 REPRODUCED
================ [h12b_usb_import_handshake] TREE=r43 EXIT=0 ================
PASS [r43]: Q44-G-0078-01 REPRODUCED
```
