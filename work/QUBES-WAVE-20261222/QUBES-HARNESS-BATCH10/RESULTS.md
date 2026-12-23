# QUBES-HARNESS-BATCH10 Verification Results

Pinned source trees audited (read-only, verified clean `git status`):
- `r44`: `qubes-core-qrexec@b36b251`, `qubes-core-admin@f4313e5`, `qubes-core-qubesdb@ec6e829`, `qubes-app-linux-input-proxy@7d6ceb8` (`v1.0.47`), `qubes-vmm-xen-stubdom-linux@33cfacf`
- `r43`: `qubes-core-qrexec@205db68`, `qubes-core-admin@d092db8`, `qubes-core-qubesdb@ec6e829`, `qubes-vmm-xen-stubdom-linux@45b6b86` (`r43/qubes-app-linux-input-proxy` is absent from `<lanes>/qubeswave/trees/r43/`)

Host tools used: Python `3.12.3`, `gcc 13.3.0` (`-Wall -Wextra -fsanitize=address,undefined -O1 -g`), `BusyBox v1.36.1` inside `unshare -Urn`, real Linux `devpts` (`pty.openpty`), `socat`, `flock`.

## Per-Lead Summary Table

| # | lead_id | verdict | r44_affected | r43_affected | evidence_tier | decisive_lines | real_qubes_impact | remaining_live_gap |
|---|---|---|---|---|---|---|---|---|
| 1 | `Q44-G-0044-03` (`qubes-core-qrexec/qrexec/policy/parser.py:558`) | `reproduced-harness` | `yes` | `yes` | Source-bound Python (`qrexec.policy.parser.TypeVM`, `TagVM`, `StringPolicy`, `Request`) | `work/h01_q44_g_0044_03.log`: `DIRECT_MATCH alias='@adminvm' \| TypeVM=False \| TagVM=False \| AdminVM=True`; `TYPE_DENY_THEN_ALLOW` & `TAG_DENY_THEN_ALLOW`: `dom0` / `uuid:0000...` -> `AccessDenied`, `@adminvm` -> `AllowResolution(target='dom0')` (both `r44` & `r43`) | Opt-in / custom policy only (`guest -> dom0` policy bypass): if an administrator places `@type:AdminVM deny` or `@tag:<dom0-tag> deny` above a broader `* allow` / `* ask` rule, targeting `@adminvm` bypasses the deny and executes on `dom0`; no shipped default policy contains `@type:AdminVM` deny above `* allow`. Also breaks positive `@type:AdminVM allow` for `@adminvm`. | Live `qrexec-policy-daemon` invocation with custom policy file on dom0 |
| 2 | `Q44-G-0046-01` (`qubes-core-qrexec/qrexec/policy/parser.py:2129`) | `reproduced-harness` | `yes` | `yes` | Source-bound Python (`qrexec.policy.admin.PolicyAdmin`, `ValidateParser`, `FilePolicy`) | `work/h02_q44_g_0046_01.log`: `ABS_INCLUDE_4COL_BADACT` & `REL_INCLUDE_4COL_BADACT` -> `invalid action: SECRET_ACTION_TOKEN \| leaked_content=True`; `ABS_INCLUDE_DIR_LEAK` -> `invalid action: DIR_SECRET_ACT \| leaked_content=True`; `ABS_INCLUDE_MISSING` -> `not a file`; `ABS_INCLUDE_BINARY` -> `UnicodeDecodeError`; `ABS_INCLUDE_VALID_RULES` -> `ACCEPTED`, `FILEPOLICY_LOADED_AFTER_PERSIST: rules=4 services=['qubes.FromOutside', ...]` (both `r44` & `r43`) | Opt-in only (requires delegated `policy.Replace` / `policy.include.Replace` in `include/admin-policy-rwx`, empty by default): bypasses `PolicyAdmin._get_path` confinement to probe dom0 file/dir existence, leak tokens from outside files whose lines fail later syntax checks (e.g., 5th column), and persist external `!include` rules into `FilePolicy`. | Live `qubes-policy-admin` RPC call from a delegated policy-admin qube |
| 3 | `Q44-G-0090-02` (`qubes-core-admin/qubes/app.py:988`) | `reproduced-harness` *(Path B `vm.kernel` `/` traversal refuted by `_setter_kernel`)* | `yes` | `yes` | Source-bound Python (`qubes.app.validate_kernel`, `Qubes.default_kernel`, `qubes.vm.qubesvm._setter_kernel`) | `work/h03_q44_g_0090_02.log`: `Qubes.default_kernel: _setter=None`; `TRAV_EXISTING_DIR_NO_VML` & `ABS_EXISTING_FILE` -> `missing 'vmlinuz' file` vs `TRAV_MISSING_DIR` & `ABS_MISSING_FILE` -> `not installed`; `TRAV_DIR_WITH_VML` (`../outside_with_vmlinuz`) & `ABS_DIR_WITH_VML` -> `ACCEPTED`; `SETTER_KERNEL SLASH` -> `REJECTED: Kernel name cannot contain '/'`, while `DOT`/`DOTDOT` pass `_setter_kernel` (both `r44` & `r43`) | Opt-in / scoped Admin API (`admin.property.Set+default_kernel` in `admin-global-rwx`): arbitrary dom0 path-existence oracle and path traversal to any dom0 directory containing `vmlinuz` (propagating into VM `kernel_path` / `_default_kernelopts`). For `admin.vm.property.Set+kernel` (`@tag:backup-restore-mgmt`), `_setter_kernel` blocks `/`, leaving only `.` and `..`. | Live `qubesd` `admin.property.Set+default_kernel` call + VM boot using traversed kernel dir |
| 4 | `Q44-G-0054-01` (`qubes-core-qubesdb/daemon/buffer.c:63`) | `duplicate` *(already in `audit/tcb/historical-qsb-gap-components.md:32-58`, `audit/phase1/qubesdb.md:67-90`, `verification/02-gemini-4-carbon-c-boundary-review.md:285`, `advisories/02-outside-threat-model-worth-fixing/06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md`, `history.tsv:148`)* | `yes` | `yes` | Real C harness compiled with `gcc -Wall -Wextra -fsanitize=address,undefined` linking unmodified `daemon/buffer.c` | `work/h04_q44_g_0054_01.log`: `PRE_OVERFLOW: buffer_size=2147483644 data_offset=0 data_count=2147483588 free_bytes=56 next_size=72`; UBSan `daemon/buffer.c:63:31: runtime error: signed integer overflow: 72 + 2147483588 cannot be represented in type 'int'`; ASan `heap-buffer-overflow WRITE of size 72` at `daemon/buffer.c:78` (`0 bytes after 2147483644-byte region`) | Default-reachable `guest -> dom0` (`qubesdb-daemon` has no cap on `d->vchan_buffer` in `db-cmds.c`), already tracked as `qubes-core-qubesdb#88`. Practical reachability caveat: reaching `INT_MAX` requires ~2 GiB single buffer (~4 GiB peak during `malloc`+`memcpy` reallocation), so standard 4 GiB dom0 systems hit OOM kill before the integer wrap unless dom0 has >4 GiB free RAM/swap. | Live high-RAM dom0 `qubesdb-daemon` vchan backpressure test (already tracked upstream) |
| 5 | `Q44-G-0074-01` (`qubes-app-linux-input-proxy/src/input-proxy-sender.c:97`) | `reproduced-harness` | `yes` | `not-in-r43-tree` *(r44 is `v1.0.47`, matching `v1.0.47` cited for r43 in `audit/tcb/historical-qsb-gap-components.md:151`)* | Real C harness compiled with `gcc -Wall -Wextra -fsanitize=address,undefined` linking unmodified `src/input-proxy-sender.c` + `src/common.c` | `work/h05_q44_g_0074_01.log`: 0 compiler warnings, 0 ASan/UBSan errors; `EV_KEY/KEY_POWER_DOWN`, `EV_KEY/KEY_A_DOWN`, `EV_REP/REP_DELAY`, `EV_REP/REP_PERIOD`, `EV_SND/SND_BELL`, `EV_LED/LED_CAPSL_CTRL` -> `SUMMARY: sent=6 forwarded_unfiltered=6 child_exit=0` | **Opt-in `sys-gui-gpu` only** (`input-dom0-proxy` where dom0 runs root `input-proxy-sender` toward less-trusted `sys-gui-gpu`; in default `sys-usb -> dom0` mode sender is less trusted so reverse traffic crosses no security boundary). `input-proxy-sender.c` writes arbitrary reverse `struct input_event`s from stdin directly to dom0 `/dev/input/eventN` without filtering to `EV_LED`. | Live Linux kernel `evdev_write()` / `input_inject_event()` test confirming post-`EVIOCGRAB`-release `EV_REP` autorepeat / `KEY_POWER` delivery to dom0 VT/logind |
| 6 | `Q44-G-0086-02` (`qubes-vmm-xen-stubdom-linux/rootfs/init:139`) | `reproduced-harness` | `yes` | `yes` | Source-bound Python (`qubes/api/misc.py`, `CoreFeatures`) + verbatim `rootfs/init:139-148` run under real `BusyBox v1.36.1` (`sh`/`ip`/`grep`/`sed`) in `unshare -Urn` | `work/h06_q44_g_0086_02.log`: `CoreFeatures` stores `boot-mode.kernelopts.pwn='ifname=lo, ifname=-v,'`; `NO_NIC_LO` -> `CALLED_QEMU_IFUP argc=1 arg1=[lo]`; `NO_NIC_GREP_OPT_E` -> `CALLED_QEMU_IFUP argc=1 arg1=[-e lo]`; `NO_NIC_GREP_OPT_BAD` -> `grep: invalid option -- 'Z'`; `WITH_NIC_NEWLINE_SPLIT` -> `arg1=[evil_tok\nvif10.0-emu]` vs `CONTROL_NORMAL_NIC` -> `arg1=[vif10.0-emu]` (both `r44` & `r43`) | Default-reachable for HVM `StandaloneVM`/`TemplateVM` using a dom0 kernel, **stubdom-local availability/interface disruption only (no command execution, no dom0 break)**: `misc.py:69` blocks `/` and shell metacharacters and `qemu-ifup` quotes `"$1"`. Guest can inject `grep` options (`-e`, `-Z`, `-v`), disrupt stubdom `lo` (`netvm=None`), or break its own NIC bridging via newline-split `VIFNAME`. | Live HVM stubdomain boot verifying `libxl` `dm-argv` `-append` layout and `qemu-ifup` failure |
| 7 | `Q44-G-0094-03` + `Q44-G-0095-01` (`qubes-core-admin/qubes/device_protocol.py:630,918`) | `reproduced-harness` *(`Q44-G-0094-03` NEW; `Q44-G-0095-01` is `duplicate` of `Q44-G-0094-01` in `QUBES-HARNESS-BATCH1/RESULTS.md:14` and overlaps `U2-01` / `usb-proxy#66` at `history.tsv:433`, `docs/uncovered-territories-coverage-2026-12-12.md:36,127`)* | `yes` | `yes` | Source-bound Python (`qubes.device_protocol`, `qubes.ext.admin.AdminExtension`) | `work/h07_q44_g_0094_03_0095_01.log`: **NEW `0094-03`**: `from_str('1-1:1234:5678:_______:u030101')` -> `device_id='1234:5678:?******:u030101'`, `DeviceInfo.deserialize` degrades to `UnknownDevice`; `from_str('_:1234:5678')` -> `port_id='*'`; `from_qarg('_+_')` -> `str='*:*:*'` (bypasses `AnyPort` assert); **DUP `0095-01`**: `u0301010` vs `*******`/`u******` and `u0B0000` vs `u0b0000` -> `matches=False`, `on_device_attach=ALLOWED` (controls `DENIED`) | `Q44-G-0094-03`: reliability/parsing bug (USB serial containing `_______` breaks `DeviceInfo.deserialize` into `UnknownDevice`; `from_qarg('_+_')` constructs `*:*:*` `VirtualDevice`). `Q44-G-0095-01` (duplicate): `sys-usb` bypasses `devices_denied` on manual attach (per `qubes-issues#11323`/`RETRACTED-19`, maintainers view `devices_denied` as a UI accident guard since the backend already chooses advertised interfaces). | Live USB serial `_______` / `admin.vm.device.usb.Available` + `qvm-device usb ls` round-trip |
| 8 | `Q44-G-0095-03` (`qubes-core-admin/qubes/device_protocol.py:1533`) | `reproduced-harness` | `yes` | `yes` | Source-bound Python (`qubes.device_protocol.DeviceAssignment.deserialize`) + `qubes/api/admin.py` & `qubes/devices.py` code trace | `work/h08_q44_g_0095_03.log`: `PROBE frontend_domain='vault'` -> `DESERIALIZED (frontend_domain='vault')`; `PROBE frontend_domain='nonexistent-secret-qube'` -> `ProtocolError("'nonexistent-secret-qube'")` (both `r44` & `r43`); runs before `fire_event_for_permission()` in `admin.py:2054,2149`; `devices.py:283` stores `assignment` in `self._set` without resetting `frontend_domain` | Opt-in / scoped Admin API only (limited GuiVM or management VM with `admin.vm.device.<devclass>.Assign`/`.Attach` on at least one managed qube): unscoped qube-name existence oracle for arbitrary unmanaged qubes via `ProtocolError(str(KeyError))`, and `DeviceCollection.assign()` retains the caller-supplied `frontend_domain` object inside `dest`'s assignment set. | Live `qubesd` call from scoped GuiVM verifying `admin.vm.device.usb.Attach` error response & `qubes.xml` persistence |
| 9 | `Q44-G-0101-04` (`qubes-core-admin/qubes-rpc/admin.vm.Console:22`) | `reproduced-harness` | `yes` | `yes` | Unmodified `qubes-rpc/admin.vm.Console` executed with real `socat`, real `flock`, and real Linux `devpts` (`pty.openpty`) | `work/h09_q44_g_0101_04.log`: `PTY_ALLOC untrusted='/dev/pts/0' -> closed -> vault='/dev/pts/0' \| reused_same_path=True`; `LOCK_FILES_HELD=['untrusted.terminal.lock']`; `ATTACKER_READ_FROM_VAULT_PTY=b'VAULT_ROOT_CONSOLE_BANNER\n'`; `VAULT_PTY_RECEIVED_FROM_ATTACKER=b'VAULT_ROOT_CONSOLE_BANNER\r\nWHOAMI_FROM_ATTACKER\r\n'` (both `r44` & `r43`) | **Opt-in only** (not reachable in default single-dom0 setup where `include/admin-local-rwx` is empty; affects limited mgmt VM or scoped `sys-gui` with `admin.vm.Console` + `admin.vm.Kill` on a managed qube). Real confidentiality/integrity isolation break if attacker races `untrusted` death + unmanaged `vault` start: `socat` opens reused `/dev/pts/N` while holding only `untrusted.terminal.lock`. | Live Xen `xenconsoled` `@releaseDomain` + concurrent unmanaged qube start race-window timing measurement |
| 10 | `Q44-G-0056-04` (`qubes-core-qubesdb/daemon/db-core.c:250`) | `duplicate` *(already in `audit/phase1/qubesdb.md:159-180` Finding 8)* | `yes` | `yes` | Real C harness compiled with `gcc -Wall -Wextra -fsanitize=address,undefined` linking unmodified `daemon/db-core.c` + `daemon/buffer.c` | `work/h10_q44_g_0056_04.log`: 0 warnings, 0 ASan/LSan/UBSan errors; `RM_ROOT_RET=1 FIRE_WATCHES_RET=1 REMAINING_ENTRIES=(usb=0,usb_desc=0,audio=0)`; `WATCH[0] path=/ \| fired_count=1`; `WATCH[1..3]` (`/qubes-usb-devices`, `/qubes-usb-devices/1-1`, `/audio-input-request/`) -> `fired_count=0` | Reliability / notification-contract defect (duplicate of `audit/phase1/qubesdb.md:159-180`): removing a parent directory prefix deletes all descendant keys while silently skipping watches registered on deeper paths. Limited security impact under current dom0 watchers (backend VMs already control sentinel writes). | None beyond already-documented watch notification contract fix |
| 11 | `Q44-G-0053-04` (`qubes-core-qubesdb/client/qdb-client.c:466`) | `reproduced-harness` *(partial overlap on short-read framing in `audit/phase1/qubesdb.md:112-139` and `verify_path` `errno` in `patches/verified/saturation/s6-ipc-unpacker-usb-auth/qubes-core-qubesdb-main.patch:151-153,297`; mid-list `qdb_list` desync -> `qdb_read` `assert` crash is NEW)* | `yes` | `yes` | Real C harness compiled with `gcc -Wall -Wextra -fsanitize=address,undefined` linking unmodified `client/qdb-client.c` over real `AF_UNIX` `socketpair` | `work/h11_q44_g_0053_04.log`: 0 warnings, 0 ASan/UBSan errors; `CASE_EINTR_MID_LIST` (`errno=4(Interrupted system call)`) & `CASE_PARTIAL_HDR_MID_LIST` (`errno=0(Success)`): `qdb_list=(nil)`, `h->fd=3 h->connected=1`, next `qdb_read` aborts with `sig=6` (`qdb-client.c:408: qdb_read: Assertion 'hdr.type == QDB_RESP_READ' failed.`); `CASE_VERIFY_PATH_STALE_ERRNO: errno=2(ENOENT)` | Availability / reliability (`qubesd` `SIGABRT` crash, no confidentiality/integrity break): any mid-`qdb_list()` failure (`EINTR`, partial header read, or `malloc`/`strdup` OOM) leaves `h->fd` open with unread `QDB_RESP_LIST` frames, aborting the next `qdb_read`/`qdb_write`/`qdb_rm` on that handle. | Triggering `EINTR` or transient `malloc` OOM deterministically inside live dom0 `qubesd` (where `SA_RESTART` / local socket buffering apply) |
| 12 | `Q44-G-0039-02` (`qubes-core-qrexec/libqrexec/process_io.c:37`) | `reproduced-harness` | `yes` | `yes` | Real C harness compiled with `gcc -Wall -Wextra -fsanitize=address,undefined` linking unmodified `libqrexec/{process_io,remote,buffer,ioall,txrx-vchan,log,replace,write-stdin}.c` | `work/h12_q44_g_0039_02.log`: 0 warnings, 0 ASan/UBSan errors; `ATTACK_UNKNOWN_MSGTYPE` & `ATTACK_OVERSIZED_LEN` -> `exit=1 \| cleanup_kill_ran=0 \| fd0_nonblock=0->1 \| fd1_nonblock=0->1 \| local_pid_orphaned=1` (`process_io.c:39:handle_vchan_error: Error while vchan read, exiting`); `CONTROL_NORMAL_EXIT` -> `exit=0 \| cleanup_kill_ran=1 \| fd0_nonblock=0->0 \| fd1_nonblock=0->0 \| local_pid_orphaned=0` | Default-reachable `guest -> dom0` (`qrexec-client`) & cross-qube (`qrexec-client-vm`) cleanup/lifecycle bypass via 8 malformed vchan bytes: bypasses direct `qrexec-client -k -d <vm>` `admin.vm.Kill` (note: `qrexec_policy_exec.py:318` passes `-c <request_id>` so it takes the `qrexec_execute_vm` branch at `qrexec-client.c:360`, NOT `handshake_and_go`), leaves caller stdio (`FD 0`/`FD 1`) stuck in `O_NONBLOCK`, and orphans `local_pid`. | Live Xen vchan `qrexec-client -k -d <vm>` and `qvm-run -p` end-to-end confirmation |

---

## Verbatim Decisive Outputs

### Lead 1 — `Q44-G-0044-03` (`work/h01_q44_g_0044_03.log`)
```text
================ TREE: r44 (<lanes>/qubeswave/trees/r44/qubes-core-qrexec) ================
DIRECT_MATCH alias='dom0'                                      | TypeVM=True | TagVM=True | AdminVM=True
DIRECT_MATCH alias='uuid:00000000-0000-0000-0000-000000000000' | TypeVM=True | TagVM=True | AdminVM=True
DIRECT_MATCH alias='@adminvm'                                  | TypeVM=False | TagVM=False | AdminVM=True
TYPE_DENY_THEN_ALLOW req_target='dom0'                                      -> AccessDenied(denied by policy __main__[in-memory]:2)
TYPE_DENY_THEN_ALLOW req_target='uuid:00000000-0000-0000-0000-000000000000' -> AccessDenied(denied by policy __main__[in-memory]:2)
TYPE_DENY_THEN_ALLOW req_target='@adminvm'                                  -> AllowResolution(target='dom0')
TAG_DENY_THEN_ALLOW  req_target='dom0'                                      -> AccessDenied(denied by policy __main__[in-memory]:2)
TAG_DENY_THEN_ALLOW  req_target='uuid:00000000-0000-0000-0000-000000000000' -> AccessDenied(denied by policy __main__[in-memory]:2)
TAG_DENY_THEN_ALLOW  req_target='@adminvm'                                  -> AllowResolution(target='dom0')
```
*(Identical output reproduced on `r43`.)*

### Lead 2 — `Q44-G-0046-01` (`work/h02_q44_g_0046_01.log`)
```text
================ TREE: r44 (<lanes>/qubeswave/trees/r44/qubes-core-qrexec) ================
CASE ABS_INCLUDE_4COL_BADACT    | PolicyAdminSyntaxException: Policy change validation failed: .../outside/four_col_badact.txt:1: invalid action: SECRET_ACTION_TOKEN | leaked_content=True
CASE REL_INCLUDE_4COL_BADACT    | PolicyAdminSyntaxException: Policy change validation failed: .../outside/four_col_badact.txt:1: invalid action: SECRET_ACTION_TOKEN | leaked_content=True
CASE ABS_INCLUDE_MISSING        | PolicyAdminSyntaxException: Policy change validation failed: .../policy.d/30-probe.policy:1: not a file: .../outside/does_not_exist.txt | leaked_content=False
CASE ABS_INCLUDE_BINARY         | UnicodeDecodeError: 'utf-8' codec can't decode byte 0xff in position 0: invalid start byte | leaked_content=False
CASE ABS_INCLUDE_VALID_RULES    | ACCEPTED (out=None) | file_written=True
CASE ABS_INCLUDE_DIR_LEAK       | PolicyAdminSyntaxException: Policy change validation failed: .../outside/sub_policy_dir/10-leak.policy:1: invalid action: DIR_SECRET_ACT | leaked_content=True
FILEPOLICY_LOADED_AFTER_PERSIST: rules=4 services=['qubes.FromOutside', 'test.Svc', 'test.Ref', 'qubes.Test']
```
*(Identical behavior reproduced on `r43`, raising `PolicyAdminException`.)*

### Lead 3 — `Q44-G-0090-02` (`work/h03_q44_g_0090_02.log`)
```text
================ TREE: r44 (<lanes>/qubeswave/trees/r44/qubes-core-admin) ================
Qubes.default_kernel: _setter=None, type=None
QubesVM.kernel:       _setter=<function _setter_kernel at ...>
VALIDATE_KERNEL TRAV_EXISTING_DIR_NO_VML   val='../outside_dir'                   -> Kernel '../outside_dir' not properly installed: missing 'vmlinuz' file
VALIDATE_KERNEL TRAV_MISSING_DIR           val='../definitely_missing_dir'        -> Kernel '../definitely_missing_dir' not installed
VALIDATE_KERNEL ABS_EXISTING_FILE          val='.../secret_file'                  -> Kernel '.../secret_file' not properly installed: missing 'vmlinuz' file
VALIDATE_KERNEL ABS_MISSING_FILE           val='.../no_such_file'                 -> Kernel '.../no_such_file' not installed
VALIDATE_KERNEL TRAV_DIR_WITH_VML          val='../outside_with_vmlinuz'          -> ACCEPTED (resolved=.../outside_with_vmlinuz)
SETTER_KERNEL   SLASH                      val='../outside_dir'                   -> setter REJECTED: Kernel name cannot contain '/'
SETTER_KERNEL   DOT                        val='.'                                -> setter='.' | validate_kernel=Kernel '.' not properly installed: missing 'vmlinuz' file
SETTER_KERNEL   DOTDOT                     val='..'                               -> setter='..' | validate_kernel=Kernel '..' not properly installed: missing 'vmlinuz' file
```
*(Identical output reproduced on `r43`.)*

### Lead 4 — `Q44-G-0054-01` (`duplicate`, verified in `work/h04_q44_g_0054_01.log`)
```text
PRE_OVERFLOW: buffer_size=2147483644 data_offset=0 data_count=2147483588 free_bytes=56 next_size=72
--- STDERR ---
<lanes>/qubeswave/trees/r44/qubes-core-qubesdb/daemon/buffer.c:63:31: runtime error: signed integer overflow: 72 + 2147483588 cannot be represented in type 'int'
    #0 ... in buffer_append <lanes>/qubeswave/trees/r44/qubes-core-qubesdb/daemon/buffer.c:63
==1207995==ERROR: AddressSanitizer: heap-buffer-overflow on address 0x7dc59aa017fc ...
WRITE of size 72 at 0x7dc59aa017fc thread T0
    #2 ... in buffer_append <lanes>/qubeswave/trees/r44/qubes-core-qubesdb/daemon/buffer.c:78
0x7dc59aa017fc is located 0 bytes after 2147483644-byte region [0x7dc51aa01800,0x7dc59aa017fc)
    #1 ... in buffer_append <lanes>/qubeswave/trees/r44/qubes-core-qubesdb/daemon/buffer.c:66
```

### Lead 5 — `Q44-G-0074-01` (`work/h05_q44_g_0074_01.log`)
```text
$ gcc -Wall -Wextra -fsanitize=address,undefined -O1 -g ... [rc=0]
FORWARDED[0] EV_KEY/KEY_POWER_DOWN  | type=0x01 code=116 value=1 | exact_verbatim=1
FORWARDED[1] EV_KEY/KEY_A_DOWN      | type=0x01 code=30 value=1 | exact_verbatim=1
FORWARDED[2] EV_REP/REP_DELAY       | type=0x14 code=0 value=10 | exact_verbatim=1
FORWARDED[3] EV_REP/REP_PERIOD      | type=0x14 code=1 value=5 | exact_verbatim=1
FORWARDED[4] EV_SND/SND_BELL        | type=0x12 code=1 value=1 | exact_verbatim=1
FORWARDED[5] EV_LED/LED_CAPSL_CTRL  | type=0x11 code=1 value=1 | exact_verbatim=1
SUMMARY: sent=6 forwarded_unfiltered=6 child_exit=0
```

### Lead 6 — `Q44-G-0086-02` (`work/h06_q44_g_0086_02.log`)
```text
================ TREE: r44 ================
misc.py safe_set line: safe_set = string.ascii_letters + string.digits + "-.,_= "
  CoreFeatures stored on StandaloneVM: {'boot-mode.kernelopts.pwn': 'ifname=lo, ifname=-v,', 'boot-mode.name.pwn': 'Mode1', 'boot-mode.active': 'pwn'}
CASE NO_NIC_LO                | timeout=False rc=0 | stdout='FINAL_VIFNAME=[lo]' | stderr_head=[] | ifup='CALLED_QEMU_IFUP argc=1 arg1=[lo]'
CASE NO_NIC_GREP_OPT_V        | timeout=True rc=-9 | stdout='' | stderr_head=['BusyBox v1.36.1 (Ubuntu 1:1.36.1-6ubuntu3.1) multi-call binary.', ''] | ifup='NOT_CALLED'
CASE NO_NIC_GREP_OPT_E        | timeout=False rc=0 | stdout='FINAL_VIFNAME=[-e lo]' | stderr_head=[] | ifup='CALLED_QEMU_IFUP argc=1 arg1=[-e lo]'
CASE NO_NIC_GREP_OPT_BAD      | timeout=True rc=-9 | stdout='' | stderr_head=["grep: invalid option -- 'Z'", 'BusyBox v1.36.1 (Ubuntu 1:1.36.1-6ubuntu3.1) multi-call binary.'] | ifup='NOT_CALLED'
CASE WITH_NIC_NEWLINE_SPLIT   | timeout=False rc=0 | stdout='FINAL_VIFNAME=[evil_tok\nvif10.0-emu]' | stderr_head=[] | ifup='CALLED_QEMU_IFUP argc=1 arg1=[evil_tok\nvif10.0-emu]'
CASE CONTROL_NORMAL_NIC       | timeout=False rc=0 | stdout='FINAL_VIFNAME=[vif10.0-emu]' | stderr_head=[] | ifup='CALLED_QEMU_IFUP argc=1 arg1=[vif10.0-emu]'
```
*(Identical output reproduced on `r43`.)*

### Lead 7 — `Q44-G-0094-03` + `Q44-G-0095-01` (`work/h07_q44_g_0094_03_0095_01.log`)
```text
================ TREE: r44 ================
PART_0094_03_FROM_STR_7US: input='1-1:1234:5678:_______:u030101' -> device_id='1234:5678:?******:u030101'
PART_0094_03_DESERIALIZE: type=UnknownDevice device_id='1234:5678:?******:u030101' stderr="Unrecognized device identity '1234:5678:_______:u030101' expected '1234:5678:?******:u030101'"
PART_0094_03_PORT_US: input='_:1234:5678' -> port_id='*'
PART_0094_03_QARG_WILD: '_+_' -> backend='*', port_id='*', devid='*', str='*:*:*'
PART_0094_03_ANYPORT_GUARD: VirtualDevice(AnyPort, None) -> AssertionError_raised
PART_0095_01 LEN7_VS_STAR7            | repr='u0301010'   vs '*******' | matches=False | on_device_attach=ALLOWED
PART_0095_01 LEN7_VS_USTAR6           | repr='u0301010'   vs 'u******' | matches=False | on_device_attach=ALLOWED
PART_0095_01 UPPERHEX_VS_LOWER        | repr='u0B0000'    vs 'u0b0000' | matches=False | on_device_attach=ALLOWED
PART_0095_01 CONTROL_LEN6_VS_USTAR6   | repr='u030101'    vs 'u******' | matches=True | on_device_attach=DENIED(Device exposes a banned interface: Boot Interface Subclass)
```
*(Identical output reproduced on `r43`.)*

### Lead 8 — `Q44-G-0095-03` (`work/h08_q44_g_0095_03.log`)
```text
================ TREE: r44 (<lanes>/qubeswave/trees/r44/qubes-core-admin) ================
PROBE frontend_domain='vault'                    -> DESERIALIZED (frontend_domain='vault')
PROBE frontend_domain='nonexistent-secret-qube'  -> ProtocolError("'nonexistent-secret-qube'")
CHECK_ORDER bad_mode+vault -> ProtocolError("'INVALID_MODE' is not a valid AssignmentMode")
CHECK_EXTRA_KWARG          -> ProtocolError("DeviceAssignment.__init__() got an unexpected keyword argument 'bogus_kw'")
```
*(Identical output reproduced on `r43`.)*

### Lead 9 — `Q44-G-0101-04` (`work/h09_q44_g_0101_04.log`)
```text
================ TREE: r44 (<lanes>/qubeswave/trees/r44/qubes-core-admin/qubes-rpc/admin.vm.Console) ================
PTY_ALLOC untrusted='/dev/pts/0' -> closed -> vault='/dev/pts/0' | reused_same_path=True
LOCK_FILES_HELD=['untrusted.terminal.lock']
ATTACKER_READ_FROM_VAULT_PTY=b'VAULT_ROOT_CONSOLE_BANNER\n'
VAULT_PTY_RECEIVED_FROM_ATTACKER=b'VAULT_ROOT_CONSOLE_BANNER\r\nWHOAMI_FROM_ATTACKER\r\n'
================ TREE: r43 (<lanes>/qubeswave/trees/r43/qubes-core-admin/qubes-rpc/admin.vm.Console) ================
PTY_ALLOC untrusted='/dev/pts/0' -> closed -> vault='/dev/pts/0' | reused_same_path=True
LOCK_FILES_HELD=['untrusted.terminal.lock']
ATTACKER_READ_FROM_VAULT_PTY=b'VAULT_ROOT_CONSOLE_BANNER\n'
VAULT_PTY_RECEIVED_FROM_ATTACKER=b'VAULT_ROOT_CONSOLE_BANNER\r\nWHOAMI_FROM_ATTACKER\r\n'
```

### Lead 10 — `Q44-G-0056-04` (`duplicate`, verified in `work/h10_q44_g_0056_04.log`)
```text
$ gcc -Wall -Wextra -fsanitize=address,undefined -O1 -g ... [compile rc=0]
RM_ROOT_RET=1 FIRE_WATCHES_RET=1 REMAINING_ENTRIES=(usb=0,usb_desc=0,audio=0)
WATCH[0] path=/                        | fired_count=1 | last_path=/
WATCH[1] path=/qubes-usb-devices       | fired_count=0 | last_path=
WATCH[2] path=/qubes-usb-devices/1-1   | fired_count=0 | last_path=
WATCH[3] path=/audio-input-request/    | fired_count=0 | last_path=
[run rc=0]
```

### Lead 11 — `Q44-G-0053-04` (`work/h11_q44_g_0053_04.log`)
```text
$ gcc -Wall -Wextra -fsanitize=address,undefined -O1 -g -pthread ... [compile rc=0]
CASE_EINTR_MID_LIST: qdb_list=(nil) errno=4(Interrupted system call) h->fd=3 h->connected=1
CASE_EINTR_MID_LIST: child_result signaled=1 sig=6 exited=0 code=-1
CASE_PARTIAL_HDR_MID_LIST: qdb_list=(nil) errno=0(Success) h->fd=3 h->connected=1
CASE_PARTIAL_HDR_MID_LIST: child_result signaled=1 sig=6 exited=0 code=-1
CASE_VERIFY_PATH_STALE_ERRNO: ret=(nil) errno=2(No such file or directory)
--- STDERR ---
h11_q44_g_0053_04: <lanes>/qubeswave/trees/r44/qubes-core-qubesdb/client/qdb-client.c:408: qdb_read: Assertion `hdr.type == QDB_RESP_READ' failed.
```

### Lead 12 — `Q44-G-0039-02` (`work/h12_q44_g_0039_02.log`)
```text
$ gcc -Wall -Wextra -D_GNU_SOURCE -fsanitize=address,undefined -O1 -g ... [compile rc=0]
CASE ATTACK_UNKNOWN_MSGTYPE   | exit=1 | cleanup_kill_ran=0 | fd0_nonblock=0->1 | fd1_nonblock=0->1 | local_pid_orphaned=1
CASE ATTACK_OVERSIZED_LEN     | exit=1 | cleanup_kill_ran=0 | fd0_nonblock=0->1 | fd1_nonblock=0->1 | local_pid_orphaned=1
CASE CONTROL_NORMAL_EXIT      | exit=0 | cleanup_kill_ran=1 | fd0_nonblock=0->0 | fd1_nonblock=0->0 | local_pid_orphaned=0
--- STDERR ---
... remote.c:140:handle_remote_data_v2: unknown msg -559038737
... process_io.c:39:handle_vchan_error: Error while vchan read, exiting
... remote.c:67:handle_remote_data_v2: Too big data chunk received: 4294967295 > 4096
... process_io.c:39:handle_vchan_error: Error while vchan read, exiting
```
