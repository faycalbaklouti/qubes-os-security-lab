# QUBES-HARNESS-BATCH9 Verification Results

Host: `<lab-host>` (`Linux 6.8.0-155-generic x86_64`, `gcc 13.3.0`, `Python 3.12.3`, `Xvfb`, `/usr/lib/x86_64-linux-gnu/libxenvchan.a` 4.17.0).
Pinned source trees verified (`git status --porcelain` confirmed clean before and after every run):
- `r44`: `qubes-core-admin@f4313e5` (`mm_f4313e56`), `qubes-core-qrexec@b36b251` (`mm_b36b2519`), `qubes-gui-daemon@cd07ead` (`mm_cd07eadd`), `qubes-core-vchan-xen@866285a` (`mm_866285ad`), `qubes-linux-utils@fc23913` (`mm_fc239137`)
- `r43`: `qubes-core-admin@d092db8` (`v4.3.55`), `qubes-core-qrexec@205db68` (`v4.3.15`), `qubes-gui-daemon@89e98a4` (`v4.3.21`), `qubes-core-vchan-xen@a1337c2` (`v4.2.8`), `qubes-linux-utils@252cbdb` (`v4.3.20`)

Note on verdict accounting: All 8/8 leads (9 lead IDs) were executed with deterministic, defensive, source-bound C (`-Wall -Wextra -fsanitize=address,undefined`) and Python harnesses under `work/` against both `r44` and `r43` trees and reproduced their claimed code behavior. One lead (`#6 Q43-D-0013-01`) is marked `duplicate` because the exact unchunked `libvchan_recv`/`libvchan_send` defect (`agent/qrexec-agent.c:606`, `daemon/qrexec-daemon.c:677,681,1501,1546`) is already open in `QubesOS/qubes-issues#11377` (`history.tsv:461`), closed `QubesOS/qubes-core-qrexec#261` (`history.tsv:594`), `ref/tracker/audit/phase1/qrexec.md:142`, and `ref/tracker/proofs/QubesOS__qubes-core-qrexec__261-v3/README.md`; however, our harness confirms the finder's net-new cross-qube severity escalation (enlarged `order=16` caller server ring killing both victim `qrexec-agent` and `qrexec-daemon` on stock `r44`/`r43`), which refutes `#261-v3/README.md:30` and warrants updating `#11377` rather than filing a duplicate issue. Two `reproduced-harness` items carry documented partial tracker overlaps (`#2 Q43-D-0018-03` overlaps unsubmitted `ADV:41`/`S6-03` for the `policy.sock`-down fallback while proving net-new healthy-daemon 4096-byte response-cap spoofing and `handle_execute_service_child()` fail-open; `#5 Q43-D-0003-01` overlaps `docs/audits/entry-points-2026-12-17.md:81-110` on holding `appviewer.lock` during RPC while proving the net-new missing `O_CLOEXEC` FD inheritance that keeps the lock held after `qubes-guid` receives `SIGKILL`).

## Per-Lead Summary Table

| # | `lead_id` | `verdict` | `r44_affected` | `r43_affected` | `evidence_tier` | `decisive_lines` | `real_qubes_impact` | `remaining_live_gap` |
|---|---|---|---|---|---|---|---|---|
| 1 | `Q44-G-0139-01` | `reproduced-harness` | Yes (`remotevm.py:42`, `parser.py:861-876`, `qrexec-daemon.c:893-978`, `exec.c:394-398`) | Yes (`remotevm.py:42` byte-identical, `parser.py:844-857`, `qrexec-daemon.c:893-978`, `exec.c:394-398`) | `source-bound-python-harness` + `source-bound-asan` (real `Qubes`, `AdminExtension`, `QubesAdminAPI`, `SystemInfoCache`, `StringPolicy`/`AllowResolution`, ASan/UBSan `qrexec-daemon.c` + `libqrexec/*.c`) | `1. AdminExtension blocked protected tag relayvm-dom0: PermissionDenied`; `2. admin.vm.property.Set+transport_rpc accepted: stored='../../outside_target_bin+\npolicy_source=dom0\nx='`; `3. XML save+reload preserved multiline transport_rpc: match=True`; `6a. PARSE_RC=1 (RESPONSE_ALLOW=1) PARSED_POLICY_SOURCE=dom0 EFFECTIVE_SOURCE_DOMAIN=dom0 CHILD_STDOUT=OUTSIDE_BIN_EXECUTED ... remote_domain=dom0`; `6b. NAMED_SVC_EXECUTED ... remote_domain=dom0 arg=` (`work/h01_remotevm_transport_rpc.log`) | Opt-in integrity/isolation bypass (`delegated Admin API caller with admin.vm.property.Set on a RemoteVM -> relayvm`, or `-> dom0` if `relayvm=dom0`): bypasses qrexec policy on `relayvm`, spoofs `QREXEC_REMOTE_DOMAIN=dom0`, and traverses out of `QREXEC_SERVICE_PATH` via `../../` to execute arbitrary binaries (e.g. `/bin/sh`) with vchan stdio. Not reachable on default Qubes installs without a `RemoteVM` and delegated `admin.vm.property.Set`. Sibling `RemoteVM.remote_name` also accepts arbitrary multiline strings. | Live Qubes dom0 + `relayvm` test with real `qubesd` / `qrexec-policy-daemon` / `qrexec-daemon` / `qrexec-agent` and real `/etc/qubes-rpc/../../bin/sh` execution. |
| 2 | `Q43-D-0018-03` | `reproduced-harness` (partial overlap: `policy.sock`-down fallback locally patched in unsubmitted `ADV:41` / `S6-03` `qubes-core-qrexec-{r43,main}.patch:197-202` and `dom0` missing `policy_source=` in `ADV:20`; **net-new**: active healthy-daemon 4096-byte response-cap trigger refuting `13-gemini-review-s6-all21.md:12`, plus `handle_execute_service_child()` fail-open) | Yes (`qrexec-daemon.c:1088,1129-1135,1221-1226`, `ioall.c:159`, `parser.py:792-804,861-876`) | Yes (`qrexec-daemon.c:1088,1129-1135,1223-1228`, `ioall.c:159`, `parser.py:792-804,844-857`) | `source-bound-asan` + `source-bound-python-harness` (real `qrexec-daemon.c` + `libqrexec/ioall.c` ASan/UBSan + live Unix-socket `qrexec_policy_daemon.py` + real `qrexec_policy_exec.py`) | `Case 0 (Control): daemon_resp_bytes=211 fallbacks=0 source_tail=remote-src`; `Case 1 (Trigger 1 healthy daemon 4096B cap): arg_len=3890 daemon_resp_bytes=4096 has_policy_source_in_daemon=True fallbacks=1 -> Too many bytes read (limit 4095) -> EXEC_VM ... source_tail=sys-relay`; `Case 2a (deny): rc=126`; `Case 2b (policy.sock unavailable): rc=0 EXEC_VM_CMD=DEFAULT:QUBESRPC test.Secret+ sys-relay`; `Case 3 (dom0 fail-open): daemon_has_policy_source=False EXEC_DOM0 src_domain_name=sys-relay` (`work/h02_connect_daemon_socket.log`) | Opt-in isolation/identity bypass (`compromised RemoteVM -> relayvm identity`): even while `qrexec-policy-daemon` is healthy, sizing a `RemoteVM -> RemoteVM` service argument (`3890 B`, fitting within stock 4096 B control vchan) pushes the daemon reply to `4096 B` (`Too many bytes read (limit 4095)`), forcing fallback to `qrexec-policy-exec` which drops `requested_source_domain` and evaluates/executes the call as `sys-relay`. When `policy.sock` is unavailable, explicit `deny` rules for `remote-src` turn into `allow` as `sys-relay`. For `dom0` targets, `handle_execute_service_child()` also fails open to `sys-relay` whenever `policy_source == NULL`. Not reachable without opt-in `RemoteVM`. | Live Qubes `RemoteVM` + `sys-relay` test sending `MSG_TRIGGER_SERVICE4` over real Xen vchan to `qrexec-daemon` and verifying `QREXEC_REMOTE_DOMAIN=sys-relay` on `relay-b` / `dom0`. |
| 3 | `Q43-D-0016-01` | `reproduced-harness` | Yes (`qrexec-daemon-common.c:538,541-551,574-591`, `90-default.policy:35,38,64`) | Yes (`qrexec-daemon-common.c:530,533-543,566-583`, `90-default.policy:35,38,64`) | `source-bound-asan` (real `qrexec-daemon.c` + `qrexec-daemon-common.c` + `libqrexec/*.c` over real Unix daemon socket + real `do_fork_exec`/`exec_qubes_rpc2` + `PR_SET_CHILD_SUBREAPER`) | `MODE_1(vchan_init_null): rc=125 pending_slots=0 spawned_dom0_rpc=1 alive=1 orphaned_to_subreaper=1`; `MODE_2(async_finish_fail): rc=125 pending_slots=0 spawned_dom0_rpc=1 alive=1 orphaned_to_subreaper=1`; `MODE_3(bad_msg_hello): rc=125 pending_slots=0 spawned_dom0_rpc=1 alive=1 orphaned_to_subreaper=1`; `SCALE_BYPASS: MAX_CLIENTS=256 requests_sent=265 child_exits_125=265 post_reap_pending_slots=0 simultaneous_alive_dom0_rpc=265 orphaned_to_subreaper=265 exceeded_MAX_CLIENTS=YES` (`work/h03_prehandshake_dom0_rpc.log`) | Default-config availability/resource-exhaustion bypass (`guest -> dom0`): any compromised default qube calling default-allowed dom0 RPCs (`qubes.GetDate`, `qubes.GetRandomizedTime`, `qubes.SyncAppMenus`) can fail data-vchan setup or send an invalid `MSG_HELLO` so `run_qrexec_to_dom0()` returns `125` and frees its `policy_pending` slot in milliseconds while the already-forked dom0 RPC process continues running orphaned under PID 1, bypassing the `MAX_CLIENTS` (256) concurrency cap. Availability/DoS only (no privilege escalation or confidentiality break). | Live Qubes dom0 test using a compromised guest sending raw vchan/XenStore fast-fail calls to `qubes.GetDate` / `qubes.GetRandomizedTime` and measuring sustained dom0 process/RSS/`gntalloc` growth under real `qrexec-policy-daemon` dispatch latency. |
| 4 | `Q44-G-0136-04` | `reproduced-harness` | Yes (`qubesvm.py:1927-1941,1958-1975`, `templates/libvirt/xen.xml:114` `<on_reboot>preserve</on_reboot>`) | No (`qubesvm.py:1624` saves `_domain_stopped_future`, `xen.xml:114` `<on_reboot>destroy</on_reboot>`, `0` `AssertionError`) | `source-bound-python-harness` (real `Qubes`, `StandaloneVM`/`QubesVM`, `QubesAdminAPI`, `templates/libvirt/xen.xml`) | `r44 Test A: _domain_stopped_future=None power_state='Halted' destroy_calls=0 -> start_passed_halted_check=True destroy_calls=0 vm_id_still=42 unhandled_AssertionError=1 loc='qubesvm.py:1941 (assert not self._domain_stopped_event_handled)'`; `r44 Test B (vm.Remove): is_halted_immediately=True destroy_calls_during_remove_from_disk=[0] undefine_calls=1 stopped_coro_results=['AttributeError']`; `r44 Test C: _start_requested=True task_exceptions=['OSError']`; `r43 Test A: _domain_stopped_future=Task unhandled_AssertionError=0` (`work/h04_domain_stopped_future.log`) | Default `r44`-only reliability/lifecycle bug (`guest -> dom0 qubesd`): dropping the `self._domain_stopped_future = ...` assignment and setting `_power_state = "Halted"` prematurely lets a concurrent `start()` (or `admin.vm.Remove`) run before `_domain_stopped_coro` destroys the preserved rebooted Xen domain, causing an unhandled `AssertionError` at `qubesvm.py:1941` and leaving the preserved Xen domain undestroyed (`destroy_calls=0`, `vm._id=42`). Separately, when `allowed_reboots > 0` and `save_mem()` raises, `_start_requested` stays `True`. Reliability/availability only; requires a narrow event-loop scheduling window. | Live R4.4 Xen/libvirt test verifying the exact `createWithFlags` / storage collision when a guest issues `reboot` under `<on_reboot>preserve</on_reboot>` concurrently with `qvm-start` or `qvm-remove`. |
| 5 | `Q43-D-0003-01` | `reproduced-harness` (partial overlap: holding `appviewer.lock` during clipboard RPC noted in `ref/tracker/docs/audits/entry-points-2026-12-17.md:81-110`; **net-new**: missing `O_CLOEXEC` at `xside.c:747-748` causing `qrexec-client` FD inheritance so the lock survives `SIGKILL` of `qubes-guid`) | Yes (`gui-daemon/xside.c:747-748,1129-1172`) | Yes (`gui-daemon/xside.c:747-748,1129-1172`) | `source-bound-asan` (real unmodified `gui-daemon/xside.c` + gui-daemon C sources compiled with ASan/UBSan running against headless `Xvfb` + real kernel `open`/`flock`/`fork`/`execve`/`SIGKILL`) | `STOCK_NO_O_CLOEXEC: LOCK_FD=6 OPEN_FLAGS=0x42 OPEN_HAS_O_CLOEXEC=0 F_GETFD_HAS_FD_CLOEXEC=0 QREXEC_CLIPBOARD=1 \| inherited_lock_fds=[6] guid_sigkill_rc=-9 client_alive_after_guid_sigkill=True flock_after_guid_SIGKILL=(ok=False,errno=EAGAIN) flock_after_client_exit=(ok=True,errno=0)`; `CONTROL_WITH_O_CLOEXEC: inherited_lock_fds=[] flock_after_guid_SIGKILL=(ok=True,errno=0)` (`work/h05_appviewer_lock_cloexec.log`) | Cross-qube GUI/clipboard availability defect (`guest -> dom0/GuiVM`): for any qube with `qrexec_clipboard=1` (default for Windows QWT qubes, stubdomain-GUI HVMs, or any standalone HVM self-requesting Windows/`rpc-clipboard` via `qubes.FeaturesRequest`), after one user `Ctrl+Shift+C`/`Ctrl+Shift+V` where the guest stalls its clipboard RPC, killing the hung `qubes-guid` (`SIGKILL`/`qvm-xkill`) does NOT release `/run/qubes/appviewer.lock` because orphaned `qrexec-client` inherited the locked OFD without `O_CLOEXEC`. Blocks new window attaches and clipboard operations across all other qubes until the orphaned `qrexec-client` (or qube) is also killed. Availability/DoS only. | Live Qubes dom0/GuiVM test with real `qubes-guid` + real `/usr/lib/qubes/qrexec-client` (verifying `qrexec-client` does not close inherited FD 6) and observing another qube's new X11 window remain blocked after `kill -9 <qubes-guid-pid>`. |
| 6 | `Q43-D-0013-01` | `duplicate` (harness-confirmed; exact unchunked `libvchan_recv`/`libvchan_send` defect already open in `QubesOS/qubes-issues#11377` [`history.tsv:461`], withdrawn `QubesOS/qubes-core-qrexec#261` [`history.tsv:594`], `ref/tracker/audit/phase1/qrexec.md:142`, and `ref/tracker/proofs/QubesOS__qubes-core-qrexec__261-v3/README.md`; **net-new cross-qube escalation** refuting `#261-v3/README.md:30`'s single-qube assumption) | Yes (`agent/qrexec-agent.c:411,606`, `daemon/qrexec-daemon.c:677,681,1501,1546`) | Yes (`agent/qrexec-agent.c:411,606`, `daemon/qrexec-daemon.c:677,681,1506,1552`) | `source-bound-asan` + `source-bound-python-harness` (real `daemon/qrexec-daemon.c` + `agent/qrexec-agent.c` linked to real static `libxenvchan.a` 4.17.0 over `MAP_SHARED` `struct vchan_interface` rings + real `90-default.policy` + `libxenvchan.so` disassembly `0x2ed5-0x2eef`) | `0. 90-default.policy eval (4065B arg TemplateVM->@default): AllowResolution target='sys-net' wire_bytes=135 (<4096) \| Restart=: False`; `1_control_stock_caller_4KiB (order=12): rc=1 Error while vchan recv params4(service_name), exiting`; `2_enlarged_caller_64KiB (order=16): rc=0 ATTACKER_DAEMON_ALIVE policy_child_spawned=1`; `3a_victim_hdr4100: victim_agent rc=1 Error while vchan read exec params, exiting \| victim_daemon rc=1 Error while vchan send buf, exiting`; `3b_victim_hdr4560: victim_agent rc=1 \| victim_daemon rc=1` (`work/h06_ctrl_vchan_cross_qube.log`) | Default-config cross-qube persistent availability/DoS (`compromised peer qube -> target AppVM/ServiceVM`): refutes `#261-v3/README.md:30`. Because `libxenvchan_client_init` accepts server-chosen ring orders in `[10, 20]` (1 KiB..1 MiB), a compromised caller qube (e.g. a `TemplateVM` allowed `qubes.UpdatesProxy *` to `sys-net` or `sys-whonix` in `90-default.policy`, or any wildcard-`*` peer rule) can enlarge its own `ctrl_vchan` server ring to 64 KiB, keep its own `qrexec-daemon` alive, and send a `>4096 B` request that terminates BOTH the victim qube's `qrexec-agent` (no `Restart=` in `qubes-qrexec-agent.service`) and its dom0 `qrexec-daemon` permanently until the victim qube is restarted. Availability/DoS only (no isolation break). Update `#11377` instead of opening a duplicate. | Live Xen/Qubes test verifying `handle_agent_restart()` in attacker's dom0 `qrexec-daemon` reconnects to attacker's enlarged 64 KiB `ctrl_vchan` server via real `libxenvchan_client_init` and permanently breaks `qvm-run -p sys-net true`. |
| 7 | `Q44-G-0137-02` + `Q43-D-0056-02` | `reproduced-harness` | Yes (`qubesvm.py:2152-2170,2210-2232,2346-2350`; `internal.py:342-359,418,445-462`) | Yes (`qubesvm.py:1732-1774,1796-1818,1931-1935`; `internal.py:318-335,389,416-433`) | `source-bound-python-harness` (real `Qubes`, `StandaloneVM`/`QubesVM`, `QubesInternalAPI.suspend_pre`/`suspend_post`, real `asyncio.create_subprocess_exec` OS child processes) | `Part A1 (vm.suspend disconnected): is_qrexec_running=False raised="QubesVMError: Domain 'disconnected-vm': qrexec not connected" pMSuspend_calls=0 pause_calls=0 power_state='Running'` (`'Transient'` on `r43`); `Part A2 (internal.SuspendPre): raised="QubesException: Failed to suspend some qubes: ..." pMSuspend_calls=0`; `Part A3 (vm.resume): pmwakeup_calls=1 raised="QubesVMError: ..." domain_resumed_events=[]`; `Part A4 (internal.SuspendPost): suspend_post_raised=None domain_resumed_events=[]`; `Part B (2 suspend/resume cycles): cycle_alive_counts=[(1, 2, 4), (2, 6, 8)] total_leaked_alive_pids=8 leaked_services=['qubes.SuspendPreAll', 'qubes.SuspendPre', 'qubes.SuspendPost', 'qubes.SuspendPostAll'] * 2` (`work/h07_suspend_qrexec_and_leak.log`) | Default-config reliability/availability defect (`guest -> dom0` on host sleep/wake or `qvm-suspend`): (1) Any default qube that disconnects `qrexec-agent` causes uncaught `QubesVMError` in `QubesVM.suspend()`, aborting before `pMSuspendForDuration()`/`pause()` and failing `internal.SuspendPre` (and skipping `domain-resumed` handlers in `resume()`, which `suspend_post` silently swallows). (2) Any default qube stalling `qubes.SuspendPreAll`/`SuspendPre`/`SuspendPost`/`SuspendPostAll` past `suspend_timeout` leaks 4 unkilled dom0 `qrexec-client` child processes per sleep/wake cycle (both `internal.py` `wait_for(p.wait())` and sibling `qubesvm.py` `run_service_for_stdio`). Availability/reliability only (no isolation break). | Live Qubes host sleep/wake (`52qubes-pause-vms` + `qubesd`) verifying exact systemd-sleep exit-code interaction when `internal.SuspendPre` raises, and observing real dom0 `qrexec-client` PIDs + vchan ports surviving host suspend/resume. |
| 8 | `Q43-D-0012-03` | `reproduced-harness` | Yes (`agent/qrexec-agent-data.c:373-381`, `vchan/init.c:208-238`, `vchan/io.c:409-427`) | Yes (`agent/qrexec-agent-data.c:369-377`, `vchan/init.c:208-238`, `vchan/io.c:204-227`) | `source-bound-asan` (real `agent/qrexec-agent-data.c` + `libqrexec/*.c` including `vchan_timeout.c` + `qubes-core-vchan-xen/vchan/{init.c,io.c}` compiled with ASan/UBSan + file-backed XenStore state) | `Sibling comparison: qrexec-client.c has libvchan_close on timeout=True \| qrexec-daemon-common.c has libvchan_close on timeout=True \| agent/qrexec-agent-data.c:handle_data_client calls libvchan_close before exit(1)=False`; `TEST1_TIMEOUT_EXIT: child_exit=1 leaked_xs_nodes_port513=3`; `TEST2_STALE_PORT_REUSE: client_init_async_finish_ret=-1 libxenvchan_client_init_attempts=1`; `TEST3_CONTROL_WITH_LIBVCHAN_CLOSE: nodes_before=3 nodes_after=0 xs_rm_calls=1 client_async_finish_ret=1`; `TEST4_MULTI_PORT_LEAK: timed_out_ports=6 total_leaked_xs_entries=18 (3 per port)` (`work/h08_handle_data_client_leak.log`) | Default-config cross-qube reliability/availability defect (`compromised target peer qube -> victim calling qube`): when a peer qube never connects to a `qrexec-client-vm` data vchan within 120s, `handle_data_client()` exits without `libvchan_close()`, permanently leaking 3 XenStore nodes (`<port>`, `ring-ref`, `event-channel`) per distinct timed-out port in the victim qube's XenStore tree (up to 384 entries per peer across 128 parity ports against xenstored's default 1000-entry quota). A single timeout also leaves stale keys that break subsequent calls reusing that port if the target's `libvchan_client_init_async_finish()` reads the stale `event-channel` before the new server overwrites it. Availability/reliability only. | Live Xen/Qubes test running `qrexec-client-vm` from a victim qube to a non-connecting peer qube, checking `xenstore-ls /local/domain/<victim>/data/vchan/<peer>` after the 120s timeout and measuring the host's live `xenstored` per-domain quota. |

---

## Verbatim Decisive Harness Outputs

### 1. `Q44-G-0139-01` (`work/h01_remotevm_transport_rpc.log`)
```text
========================================================================
Q44-G-0139-01 HARNESS — TREE=r44
========================================================================
[r44] gcc ASan/UBSan compile rc=0 stderr_lines=0
[r44] qubes=<lanes>/qubeswave/trees/r44/qubes-core-admin/qubes/__init__.py
[r44] qrexec=<lanes>/qubeswave/trees/r44/qubes-core-qrexec/qrexec/policy/parser.py
[r44] 1. AdminExtension blocked protected tag relayvm-dom0: PermissionDenied: changing this tag is prohibited by qubes.ext.admin.AdminExtension
[r44] 2. admin.vm.property.Set+transport_rpc accepted: ret=None stored='../../outside_target_bin+\npolicy_source=dom0\nx='
[r44] 2b. Sibling admin.vm.property.Set+remote_name accepted: stored='-oProxyCommand=id\nfoo'
[r44] 3. XML save+reload preserved multiline transport_rpc: match=True
[r44] 4. SystemInfoCache transport_rpc='../../outside_target_bin+\npolicy_source=dom0\nx='
[r44] 5. AllowResolution.execute() wire lines=['user=DEFAULT', 'result=allow', 'target=sys-relay', 'target_uuid=uuid:af1b6129-298c-4a4f-a8e7-fc0a2bdec62d', 'autostart=True', 'requested_target=remote-target', 'service=../../outside_target_bin+', 'policy_source=dom0', 'x=+remote-target+qubes.VMShell+origarg']
[r44] 6a. ASan/UBSan C traversal+spoof output (rc=0):
    PARSE_RC=1 (RESPONSE_ALLOW=1)
    PARSED_USER=DEFAULT
    PARSED_TARGET=sys-relay
    PARSED_REQUESTED_TARGET=remote-target
    PARSED_SERVICE=../../outside_target_bin+
    PARSED_POLICY_SOURCE=dom0
    EFFECTIVE_SOURCE_DOMAIN=dom0
    FORMATTED_CMDLINE=user:QUBESRPC ../../outside_target_bin+ dom0
    CMD_SERVICE_DESCRIPTOR=../../outside_target_bin+
    CMD_SERVICE_NAME=../../outside_target_bin
    CMD_SOURCE_DOMAIN=dom0
    LOAD_SERVICE_CONFIG_V2_RC=0
    EXECUTE_PARSED_RC=0 CHILD_PID=1033635
    CHILD_STDOUT=OUTSIDE_BIN_EXECUTED argv0=/tmp/h01_r44_qvf15x48/d1/d2/../../outside_target_bin remote_domain=dom0
    CHILD_EXIT=0
    [stderr] 2026-12-23 04:09:33.254 qrexec[1033634]: <lanes>/qubeswave/trees/r44/qubes-core-qrexec/daemon/qrexec-daemon.c:977:parse_policy_response: Unknown response key x, ignoring
[r44] 6b. ASan/UBSan C arbitrary-service+spoof output (rc=0):
    PARSE_RC=1 (RESPONSE_ALLOW=1)
    PARSED_SERVICE=qubes.InjectedRootSvc+
    PARSED_POLICY_SOURCE=dom0
    CHILD_STDOUT=NAMED_SVC_EXECUTED argv0=/tmp/h01_r44_qvf15x48/d1/d2/qubes.InjectedRootSvc remote_domain=dom0 arg=
    CHILD_EXIT=0
[r44] PASS: Q44-G-0139-01 reproduced end-to-end!
========================================================================
Q44-G-0139-01 HARNESS — TREE=r43
========================================================================
[r43] gcc ASan/UBSan compile rc=0 stderr_lines=0
[r43] 1. AdminExtension blocked protected tag relayvm-dom0: PermissionDenied: changing this tag is prohibited by qubes.ext.admin.AdminExtension
[r43] 2. admin.vm.property.Set+transport_rpc accepted: ret=None stored='../../outside_target_bin+\npolicy_source=dom0\nx='
[r43] 3. XML save+reload preserved multiline transport_rpc: match=True
[r43] 6a. ASan/UBSan C traversal+spoof output (rc=0):
    PARSE_RC=1 (RESPONSE_ALLOW=1)
    PARSED_POLICY_SOURCE=dom0
    CHILD_STDOUT=OUTSIDE_BIN_EXECUTED argv0=/tmp/h01_r43_9e7hvv2h/d1/d2/../../outside_target_bin remote_domain=dom0
    CHILD_EXIT=0
[r43] 6b. ASan/UBSan C arbitrary-service+spoof output (rc=0):
    CHILD_STDOUT=NAMED_SVC_EXECUTED argv0=/tmp/h01_r43_9e7hvv2h/d1/d2/qubes.InjectedRootSvc remote_domain=dom0 arg=
[r43] PASS: Q44-G-0139-01 reproduced end-to-end!
```

### 2. `Q43-D-0018-03` (`work/h02_connect_daemon_socket.log`)
```text
========================================================================
Q43-D-0018-03 HARNESS — TREE=r44
========================================================================
[r44] gcc ASan/UBSan compile rc=0 stderr_lines=0
[r44] qpd=<lanes>/qubeswave/trees/r44/qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py
[r44] Case 0 (Control short arg): rc=0 daemon_resp_bytes=211 fallbacks=0
    EXEC_VM target=uuid:22222222-2222-2222-2222-222222222222 cmd_len=68 source_tail=remote-src
    EXEC_VM_CMD=DEFAULT:QUBESRPC qubesair.Relay+remote-dst+test.Svc+aaaaa remote-src
[r44] Case 1 (Trigger 1 healthy daemon 4096B cap): arg_len=3890 daemon_resp_bytes=4096 has_policy_source_in_daemon=True rc=0 fallbacks=1
    fallback_argv_head=['--', 'sys-relay', 'remote-dst'] service_arg_len=3899
    EXEC_VM target=uuid:22222222-2222-2222-2222-222222222222 cmd_len=3952 source_tail=sys-relay
    EXEC_VM_CMD_PREFIX=DEFAULT:QUBESRPC qubesair.Relay+remote-dst+test.Svc+AAAAAAAA...AAAAAAAAAAAAAAAAAAAA sys-relay
    [stderr] 2026-12-23 04:17:07.268 qrexec[1084459]: <lanes>/qubeswave/trees/r44/qubes-core-qrexec/libqrexec/ioall.c:159:qubes_read_all_to_malloc: Too many bytes read (limit 4095)
    [stderr] 2026-12-23 04:17:07.269 qrexec[1084459]: <lanes>/qubeswave/trees/r44/qubes-core-qrexec/daemon/qrexec-daemon.c:898:parse_policy_response: qrexec-policy-daemon didn't return any data
[r44] Case 2a (Control healthy daemon deny remote-src->victim): rc=126 (126=REQUEST_REFUSED) stdout=''
[r44] Case 2b (Trigger 2 policy.sock unavailable): rc=0 fallbacks=2 last_fallback_argv=['--', 'sys-relay', 'victim', 'test.Secret']
    EXEC_VM target=uuid:55555555-5555-5555-5555-555555555555 cmd_len=39 source_tail=sys-relay
    EXEC_VM_CMD=DEFAULT:QUBESRPC test.Secret+ sys-relay
[r44] Case 3 (Trigger 3 healthy daemon dom0 fail-open): rc=0 daemon_has_policy_source=False
    EXEC_DOM0 src_domain_name=sys-relay cmd=QUBESRPC test.Dom0Svc+ sys-relay name dom0
[r44] PASS: Q43-D-0018-03 all 3 triggers reproduced end-to-end!
========================================================================
Q43-D-0018-03 HARNESS — TREE=r43
========================================================================
[r43] gcc ASan/UBSan compile rc=0 stderr_lines=0
[r43] Case 0 (Control short arg): rc=0 daemon_resp_bytes=211 fallbacks=0 -> source_tail=remote-src
[r43] Case 1 (Trigger 1 healthy daemon 4096B cap): arg_len=3890 daemon_resp_bytes=4096 has_policy_source_in_daemon=True rc=0 fallbacks=1 -> source_tail=sys-relay
[r43] Case 2a (Control healthy daemon deny remote-src->victim): rc=126 (126=REQUEST_REFUSED)
[r43] Case 2b (Trigger 2 policy.sock unavailable): rc=0 -> EXEC_VM_CMD=DEFAULT:QUBESRPC test.Secret+ sys-relay
[r43] Case 3 (Trigger 3 healthy daemon dom0 fail-open): rc=0 daemon_has_policy_source=False -> EXEC_DOM0 src_domain_name=sys-relay cmd=QUBESRPC test.Dom0Svc+ sys-relay name dom0
[r43] PASS: Q43-D-0018-03 all 3 triggers reproduced end-to-end!
```

### 3. `Q43-D-0016-01` (`work/h03_prehandshake_dom0_rpc.log`)
```text
========================================================================
Q43-D-0016-01 HARNESS — TREE=r44
========================================================================
[r44] 90-default.policy default-allow dom0 services (3): L35: qubes.GetDate           *           @anyvm          @anyvm      allow target=dom0 | L38: qubes.GetRandomizedTime *           @anyvm          dom0        allow | L64: qubes.SyncAppMenus      *           @anyvm          dom0        allow
[r44] gcc ASan/UBSan compile rc=0 stderr_lines=15
MODE_1(vchan_init_null): run_qrexec_to_dom0_rc=125 pending_slots=0 spawned_dom0_rpc=1 alive=1 orphaned_to_subreaper=1
MODE_2(async_finish_fail): run_qrexec_to_dom0_rc=125 pending_slots=0 spawned_dom0_rpc=1 alive=1 orphaned_to_subreaper=1
MODE_3(bad_msg_hello): run_qrexec_to_dom0_rc=125 pending_slots=0 spawned_dom0_rpc=1 alive=1 orphaned_to_subreaper=1
SCALE_BYPASS: MAX_CLIENTS=256 requests_sent=265 child_exits_125=265 post_reap_pending_slots=0 peak_post_reap_pending=0 simultaneous_alive_dom0_rpc=265 orphaned_to_subreaper=265 exceeded_MAX_CLIENTS=YES
[r44] PASS: Q43-D-0016-01 reproduced across all 3 failure paths + 265 > MAX_CLIENTS(256) bypass!
========================================================================
Q43-D-0016-01 HARNESS — TREE=r43
========================================================================
[r43] 90-default.policy default-allow dom0 services (3): L35: qubes.GetDate           *           @anyvm          @anyvm      allow target=dom0 | L38: qubes.GetRandomizedTime *           @anyvm          dom0        allow | L64: qubes.SyncAppMenus      *           @anyvm          dom0        allow
[r43] gcc ASan/UBSan compile rc=0 stderr_lines=15
MODE_1(vchan_init_null): run_qrexec_to_dom0_rc=125 pending_slots=0 spawned_dom0_rpc=1 alive=1 orphaned_to_subreaper=1
MODE_2(async_finish_fail): run_qrexec_to_dom0_rc=125 pending_slots=0 spawned_dom0_rpc=1 alive=1 orphaned_to_subreaper=1
MODE_3(bad_msg_hello): run_qrexec_to_dom0_rc=125 pending_slots=0 spawned_dom0_rpc=1 alive=1 orphaned_to_subreaper=1
SCALE_BYPASS: MAX_CLIENTS=256 requests_sent=265 child_exits_125=265 post_reap_pending_slots=0 peak_post_reap_pending=0 simultaneous_alive_dom0_rpc=265 orphaned_to_subreaper=265 exceeded_MAX_CLIENTS=YES
[r43] PASS: Q43-D-0016-01 reproduced across all 3 failure paths + 265 > MAX_CLIENTS(256) bypass!
```

### 4. `Q44-G-0136-04` (`work/h04_domain_stopped_future.log`)
```text
========================================================================
Q44-G-0136-04 HARNESS — TREE=r44
========================================================================
[r44] qubesvm=<lanes>/qubeswave/trees/r44/qubes-core-admin/qubes/vm/qubesvm.py
[r44] templates/libvirt/xen.xml: L114: <on_reboot>preserve</on_reboot>
[r44] Test A (after on_libvirt_domain_stopped): _domain_stopped_future=None power_state='Halted' destroy_calls=0
[r44] Test A (after concurrent start() + loop yield): start_passed_halted_check=True events=['domain-stopped', 'domain-shutdown'] destroy_calls=0 vm_id_still=42 unhandled_AssertionError=1 loc='qubesvm.py:1941 (assert not self._domain_stopped_event_handled)'
[r44] Test B (admin.vm.Remove race): is_halted_immediately=True in_domains_after_remove=False destroy_calls_during_remove_from_disk=[0] undefine_calls=1 stopped_coro_results=['AttributeError']
[r44] Test C (_start_requested leaked after save_mem error): _start_requested=True task_exceptions=['OSError']
[r44] PASS: Q44-G-0136-04 reproduced on r44 (Tests A, B, C)!
========================================================================
Q44-G-0136-04 HARNESS — TREE=r43
========================================================================
[r43] qubesvm=<lanes>/qubeswave/trees/r43/qubes-core-admin/qubes/vm/qubesvm.py
[r43] templates/libvirt/xen.xml: L114: <on_reboot>destroy</on_reboot>
[r43] Test A (after on_libvirt_domain_stopped): _domain_stopped_future=Task power_state='Halted' destroy_calls=0
[r43] Test A (after concurrent start() + loop yield): start_passed_halted_check=True events=['domain-stopped', 'domain-shutdown'] destroy_calls=0 vm_id_still=42 unhandled_AssertionError=0 loc=''
[r43] PASS: r43 control confirmed NOT affected (_domain_stopped_future saved, <on_reboot>destroy, 0 AssertionError)!
```

### 5. `Q43-D-0003-01` (`work/h05_appviewer_lock_cloexec.log`)
```text
Started headless Xvfb on DISPLAY=:0
========================================================================
Q43-D-0003-01 HARNESS — TREE=r44
========================================================================
[r44] gcc ASan/UBSan compile rc=0 stderr_lines=0
[r44] STOCK_NO_O_CLOEXEC: GUID_PID=1138746 LOCK_FD=6 OPEN_FLAGS=0x42 OPEN_HAS_O_CLOEXEC=0 F_GETFD_HAS_FD_CLOEXEC=0 QREXEC_CLIPBOARD=1
    qrexec_client_pid=1138748 argv=['-T', '-d', '11', 'DEFAULT:QUBESRPC qubes.ClipboardCopy'] inherited_lock_fds=[6] flock_before_sigkill=(ok=False,errno=EAGAIN) guid_sigkill_rc=-9 client_alive_after_guid_sigkill=True flock_after_guid_SIGKILL=(ok=False,errno=EAGAIN) flock_after_client_exit=(ok=True,errno=0)
[r44] CONTROL_WITH_O_CLOEXEC: GUID_PID=1138751 LOCK_FD=6 OPEN_FLAGS=0x42 OPEN_HAS_O_CLOEXEC=0 F_GETFD_HAS_FD_CLOEXEC=0 QREXEC_CLIPBOARD=1
    qrexec_client_pid=1138755 argv=['-T', '-d', '11', 'DEFAULT:QUBESRPC qubes.ClipboardCopy'] inherited_lock_fds=[] flock_before_sigkill=(ok=False,errno=EAGAIN) guid_sigkill_rc=-9 client_alive_after_guid_sigkill=True flock_after_guid_SIGKILL=(ok=True,errno=0) flock_after_client_exit=(ok=True,errno=0)
[r44] PASS: Q43-D-0003-01 reproduced on real xside.c + Xvfb + kernel flock/execve/SIGKILL!
========================================================================
Q43-D-0003-01 HARNESS — TREE=r43
========================================================================
[r43] gcc ASan/UBSan compile rc=0 stderr_lines=0
[r43] STOCK_NO_O_CLOEXEC: GUID_PID=1138966 LOCK_FD=6 OPEN_FLAGS=0x42 OPEN_HAS_O_CLOEXEC=0 F_GETFD_HAS_FD_CLOEXEC=0 QREXEC_CLIPBOARD=1
    qrexec_client_pid=1138976 argv=['-T', '-d', '11', 'DEFAULT:QUBESRPC qubes.ClipboardCopy'] inherited_lock_fds=[6] flock_before_sigkill=(ok=False,errno=EAGAIN) guid_sigkill_rc=-9 client_alive_after_guid_sigkill=True flock_after_guid_SIGKILL=(ok=False,errno=EAGAIN) flock_after_client_exit=(ok=True,errno=0)
[r43] CONTROL_WITH_O_CLOEXEC: GUID_PID=1138984 LOCK_FD=6 OPEN_FLAGS=0x42 OPEN_HAS_O_CLOEXEC=0 F_GETFD_HAS_FD_CLOEXEC=0 QREXEC_CLIPBOARD=1
    qrexec_client_pid=1138987 argv=['-T', '-d', '11', 'DEFAULT:QUBESRPC qubes.ClipboardCopy'] inherited_lock_fds=[] flock_before_sigkill=(ok=False,errno=EAGAIN) guid_sigkill_rc=-9 client_alive_after_guid_sigkill=True flock_after_guid_SIGKILL=(ok=True,errno=0) flock_after_client_exit=(ok=True,errno=0)
[r43] PASS: Q43-D-0003-01 reproduced on real xside.c + Xvfb + kernel flock/execve/SIGKILL!
```

### 6. `Q43-D-0013-01` (`work/h06_ctrl_vchan_cross_qube.log` — `duplicate` of `#11377` / `#261`, harness-confirmed net-new cross-qube escalation)
```text
========================================================================
Q43-D-0013-01 HARNESS — TREE=r44
========================================================================
[r44] 0. 90-default.policy eval (4065B arg TemplateVM->@default): parser=<lanes>/qubeswave/trees/r44/qubes-core-qrexec/qrexec/policy/parser.py resolution=AllowResolution target='sys-net' wire_bytes=135 (<4096) | qubes-qrexec-agent.service has Restart=: False
[r44] gcc daemon ASan/UBSan + real libxenvchan.a rc=0 stderr_lines=0
[r44] gcc agent ASan/UBSan + real libxenvchan.a rc=0 stderr_lines=5
[r44] 1_control_stock_caller_4KiB (order=12, ring=4096, arg_len=4040): rc=1 stdout=ATTACKER_GUEST_SEND order=12 ring=4096 hdr_len=4220 send_hdr=8 (body 4220 > ring) err=['2026-12-23 04:30:33.378 qrexec[1171870]: <lanes>/qubeswave/trees/r44/qubes-core-qrexec/daemon/qrexec-daemon.c:184:handle_vchan_error: Error while vchan recv params4(service_name), exiting']
[r44] 2_enlarged_caller_64KiB (order=16, ring=65536, arg_len=4040): rc=0 stdout=ATTACKER_GUEST_SEND order=16 ring=65536 hdr_len=4220 send_hdr=8 send_body=4220 | ATTACKER_DAEMON_ALIVE order=16 hdr_len=4220 policy_child_spawned=1 err=[]
[r44] 3a_victim_hdr4100_in_4097_4108 (victim stock order=12, 4096B ring, arg_len=4040):
    victim_daemon: rc=1 stdout='VICTIM_DAEMON_FORWARDING order=12 ring=4096 orig_len=4103 effective_hdr_len=4100 send_buf_len=4088' err=['2026-12-23 04:30:33.399 qrexec[1171874]: <lanes>/qubeswave/trees/r44/qubes-core-qrexec/daemon/qrexec-daemon.c:184:handle_vchan_error: Error while vchan send buf, exiting']
    victim_agent:  rc=1 ready='VICTIM_AGENT_READY order=12 ring=4096' err=['2026-12-23 04:30:33.399 qrexec[1171873]: <lanes>/qubeswave/trees/r44/qubes-core-qrexec/agent/qrexec-agent.c:367:handle_vchan_error: Error while vchan read exec params, exiting']
[r44] 3b_victim_hdr4560_over_4108 (victim stock order=12, 4096B ring, arg_len=4500):
    victim_daemon: rc=1 stdout='VICTIM_DAEMON_FORWARDING order=12 ring=4096 orig_len=4563 effective_hdr_len=4560 send_buf_len=4548' err=['2026-12-23 04:30:33.411 qrexec[1171876]: <lanes>/qubeswave/trees/r44/qubes-core-qrexec/daemon/qrexec-daemon.c:184:handle_vchan_error: Error while vchan send buf, exiting']
    victim_agent:  rc=1 ready='VICTIM_AGENT_READY order=12 ring=4096' err=['2026-12-23 04:30:33.411 qrexec[1171875]: <lanes>/qubeswave/trees/r44/qubes-core-qrexec/agent/qrexec-agent.c:367:handle_vchan_error: Error while vchan read exec params, exiting']
[r44] PASS: Q43-D-0013-01 cross-qube termination reproduced with real libxenvchan.a + qrexec-daemon.c + qrexec-agent.c!
========================================================================
Q43-D-0013-01 HARNESS — TREE=r43
========================================================================
[r43] 0. 90-default.policy eval (4065B arg TemplateVM->@default): parser=<lanes>/qubeswave/trees/r43/qubes-core-qrexec/qrexec/policy/parser.py resolution=AllowResolution target='sys-net' wire_bytes=135 (<4096) | qubes-qrexec-agent.service has Restart=: False
[r43] 1_control_stock_caller_4KiB (order=12, ring=4096, arg_len=4040): rc=1 err=['... Error while vchan recv params4(service_name), exiting']
[r43] 2_enlarged_caller_64KiB (order=16, ring=65536, arg_len=4040): rc=0 ATTACKER_DAEMON_ALIVE order=16 hdr_len=4220 policy_child_spawned=1
[r43] 3a_victim_hdr4100_in_4097_4108: victim_daemon rc=1 (Error while vchan send buf, exiting) | victim_agent rc=1 (Error while vchan read exec params, exiting)
[r43] 3b_victim_hdr4560_over_4108: victim_daemon rc=1 (Error while vchan send buf, exiting) | victim_agent rc=1 (Error while vchan read exec params, exiting)
[r43] PASS: Q43-D-0013-01 cross-qube termination reproduced with real libxenvchan.a + qrexec-daemon.c + qrexec-agent.c!
```

### 7. `Q44-G-0137-02` + `Q43-D-0056-02` (`work/h07_suspend_qrexec_and_leak.log`)
```text
========================================================================
Q44-G-0137-02 + Q43-D-0056-02 HARNESS — TREE=r44
========================================================================
[r44] qubesvm=<lanes>/qubeswave/trees/r44/qubes-core-admin/qubes/vm/qubesvm.py
[r44] internal=<lanes>/qubeswave/trees/r44/qubes-core-admin/qubes/api/internal.py
[r44] Part A1 (vm.suspend with qrexec disconnected): is_qrexec_running=False raised="QubesVMError: Domain 'disconnected-vm': qrexec not connected" pMSuspend_calls=0 pause_calls=0 power_state='Running'
[r44] Part A2 (internal.SuspendPre with disconnected guest): raised="QubesException: Failed to suspend some qubes: \nDomain 'disconnected-vm': qrexec not connected" pMSuspend_calls=0 power_state='Running'
[r44] Part A3 (vm.resume with disconnected guest): pmwakeup_calls=1 raised="QubesVMError: Domain 'disconnected-vm': qrexec not connected" domain_resumed_events=[]
[r44] Part A4 (internal.SuspendPost swallows vm.resume QubesVMError): suspend_post_raised=None domain_resumed_events=[]
[r44] Part B (2 suspend/resume cycles, timeout=0.08s): cycle_alive_counts=[(1, 2, 4), (2, 6, 8)] (cycle, after_pre, after_post) total_leaked_alive_pids=8 leaked_services=['qubes.SuspendPreAll', 'qubes.SuspendPre', 'qubes.SuspendPost', 'qubes.SuspendPostAll', 'qubes.SuspendPreAll', 'qubes.SuspendPre', 'qubes.SuspendPost', 'qubes.SuspendPostAll'] timeout_warnings=8
[r44] PASS: Q44-G-0137-02 + Q43-D-0056-02 (and run_service_for_stdio sibling) reproduced end-to-end!
========================================================================
Q44-G-0137-02 + Q43-D-0056-02 HARNESS — TREE=r43
========================================================================
[r43] qubesvm=<lanes>/qubeswave/trees/r43/qubes-core-admin/qubes/vm/qubesvm.py
[r43] internal=<lanes>/qubeswave/trees/r43/qubes-core-admin/qubes/api/internal.py
[r43] Part A1 (vm.suspend with qrexec disconnected): is_qrexec_running=False raised="QubesVMError: Domain 'disconnected-vm': qrexec not connected" pMSuspend_calls=0 pause_calls=0 power_state='Transient'
[r43] Part A2 (internal.SuspendPre with disconnected guest): raised="QubesException: Failed to suspend some qubes: \nDomain 'disconnected-vm': qrexec not connected" pMSuspend_calls=0 power_state='Transient'
[r43] Part A3 (vm.resume with disconnected guest): pmwakeup_calls=1 raised="QubesVMError: Domain 'disconnected-vm': qrexec not connected" domain_resumed_events=[]
[r43] Part A4 (internal.SuspendPost swallows vm.resume QubesVMError): suspend_post_raised=None domain_resumed_events=[]
[r43] Part B (2 suspend/resume cycles, timeout=0.08s): cycle_alive_counts=[(1, 2, 4), (2, 6, 8)] (cycle, after_pre, after_post) total_leaked_alive_pids=8 leaked_services=['qubes.SuspendPreAll', 'qubes.SuspendPre', 'qubes.SuspendPost', 'qubes.SuspendPostAll', 'qubes.SuspendPreAll', 'qubes.SuspendPre', 'qubes.SuspendPost', 'qubes.SuspendPostAll'] timeout_warnings=8
[r43] PASS: Q44-G-0137-02 + Q43-D-0056-02 (and run_service_for_stdio sibling) reproduced end-to-end!
```

### 8. `Q43-D-0012-03` (`work/h08_handle_data_client_leak.log`)
```text
========================================================================
Q43-D-0012-03 HARNESS — TREE=r44
========================================================================
[r44] Sibling comparison: qrexec-client.c has libvchan_close on timeout=True | qrexec-daemon-common.c has libvchan_close on timeout=True | agent/qrexec-agent-data.c:handle_data_client calls libvchan_close before exit(1)=False
[r44] gcc ASan/UBSan compile rc=0 stderr_lines=0
TEST1_TIMEOUT_EXIT: child_exit=1 leaked_xs_nodes_port513=3
TEST2_STALE_PORT_REUSE: client_init_async_finish_ret=-1 libxenvchan_client_init_attempts=1 (expected -1 immediate fail on stale key)
TEST3_CONTROL_WITH_LIBVCHAN_CLOSE: nodes_before=3 nodes_after=0 xs_rm_calls=1 client_async_finish_ret=1 (1=wait cleanly) client_init_attempts=0
TEST4_MULTI_PORT_LEAK: timed_out_ports=6 total_leaked_xs_entries=18 (3 per port)
[r44] PASS: Q43-D-0012-03 reproduced on real qrexec-agent-data.c + vchan_timeout.c + vchan-xen init.c/io.c!
========================================================================
Q43-D-0012-03 HARNESS — TREE=r43
========================================================================
[r43] Sibling comparison: qrexec-client.c has libvchan_close on timeout=True | qrexec-daemon-common.c has libvchan_close on timeout=True | agent/qrexec-agent-data.c:handle_data_client calls libvchan_close before exit(1)=False
[r43] gcc ASan/UBSan compile rc=0 stderr_lines=0
TEST1_TIMEOUT_EXIT: child_exit=1 leaked_xs_nodes_port513=3
TEST2_STALE_PORT_REUSE: client_init_async_finish_ret=-1 libxenvchan_client_init_attempts=1 (expected -1 immediate fail on stale key)
TEST3_CONTROL_WITH_LIBVCHAN_CLOSE: nodes_before=3 nodes_after=0 xs_rm_calls=1 client_async_finish_ret=1 (1=wait cleanly) client_init_attempts=0
TEST4_MULTI_PORT_LEAK: timed_out_ports=6 total_leaked_xs_entries=18 (3 per port)
[r43] PASS: Q43-D-0012-03 reproduced on real qrexec-agent-data.c + vchan_timeout.c + vchan-xen init.c/io.c!
```
