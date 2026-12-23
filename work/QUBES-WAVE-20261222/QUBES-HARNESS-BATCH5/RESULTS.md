# QUBES-HARNESS-BATCH5 Verification Results

Host: `<lab-host>` (`Linux 6.8.0-155-generic x86_64`, `gcc 13.3.0`, `Python 3.12.3`).
Pinned source trees verified (all confirmed `git status --porcelain` clean before and after):
- `r44`: `qubes-core-qrexec@b36b251` (`Enable nitpicky mode and fix warnings`), `qubes-core-admin@f4313e5` (`Merge remote-tracking branch 'origin/pr/1040'`)
- `r43`: `qubes-core-qrexec@205db68` (`version 4.3.15`), `qubes-core-admin@d092db8` (`version 4.3.55`)

Note on verdict accounting: All 12/12 leads were exercised with deterministic, defensive, source-bound harnesses under `work/` against both pinned `r44` and `r43` trees. Eleven leads are net-new (`reproduced-harness`), zero are `refuted`, and one (`#2 Q44-G-0108-01`) is a `duplicate` of previously tracked/submitted items (`QubesOS/qubes-issues#11317`, `QubesOS/qubes-core-admin#1010`, `ADV:02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md`, and `advisories/WORKAROUNDS.md:532-556`, which cover both `tag-created-vm-with` and `set-created-guivm`, still unfixed in `r44`/`r43` and harness-confirmed in `work/lead02_Q44-G-0108-01.log`). One net-new paired lead carries a documented partial overlap: `#10` pairs net-new `Q44-G-0030-01` (`handle_agent_hello()` bypassing `QREXEC_STARTUP_TIMEOUT`) with `Q44-G-0031-01` (`handle_agent_restart()` clearing `policy_pending[]` without killing policy children, previously noted in `ADV:25-LOW-qvm-template-u2f-and-defense-in-depth.md:199` and `h01-qrexec-c-result.json` for stale-ident reuse/OOB read rather than dom0 process/FD exhaustion).

## Per-Lead Summary Table

| # | `lead_id` | `verdict` | `r43_affected` | `evidence_tier` | `decisive_lines` | `real_qubes_impact` | `remaining_live_gap` |
|---|---|---|---|---|---|---|---|
| 1 | `Q44-G-0045-02` | `reproduced-harness` | Yes (`r43` identical) | `source-bound-python-harness` + `source-bound-asan` (`libqrexec/exec.c`) | `PolicyAdmin.policy.include.Replace ACCEPTED: 'caller-vm target-vm allow user=testuser:echo_probe'`; `[colon-user] username=testuser command=echo_probe:QUBESRPC benign.Service+ caller-vm service_descriptor=(null)` | High (`sec`, opt-in `!include-service` delegation): qube with `policy.include.Replace+<file>` escapes single-service scope by injecting `:` in `user=`, forcing `libqrexec/exec.c` into legacy shell execution in any target VM allowed by that include; `ask` prompts do not show `user=`. | Live dom0 `qrexec-policy-daemon` -> `qrexec-daemon` -> target VM `qrexec-agent` execution check. |
| 2 | `Q44-G-0108-01` | `duplicate` (harness-confirmed; dup of `#11317`, `#1010`, `ADV:02`, `WORKAROUNDS.md:532-556`) | Yes (`r43` identical) | `source-bound-python-harness` | `on_feature_set_or_remove ALLOWED both 'tag-created-vm-with' and 'set-created-guivm' for non-AdminVM`; `child.tags=['backup-restore-mgmt', 'created-by-dom0', 'guivm-dom0'] child.guivm=dom0` | Medium (`sec`, opt-in non-AdminVM caller with `admin.vm.feature.Set` + `admin.vm.Create.*`/`CreateDisposable`): bypasses `PROTECTED_TAG_PREFIXES` and `guivm` property policy on created VMs. Already tracked & documented in `ADV:02` / `WORKAROUNDS.md`. | Already live-proven in prior tracker proofs (`#11317` / `#1032` / `ADV:02`). |
| 3 | `Q44-G-0108-03` | `reproduced-harness` | Yes (`r43` identical) | `source-bound-python-harness` | `BEFORE delete (domain-pre-delete): monitor_allowed=False, sys_gui_allowed=True`; `ON domain-delete: in_domains=False, in_sysinfo=False, rewritten_target='@default', monitor_allowed=True (DENY BYPASSED), sys_gui_allowed=False (ALLOWLIST DROPPED)` | Low/Medium (`sec`/correctness, opt-in non-AdminVM `admin.Events` subscribers): when `SystemInfoCache` is cold or invalidated before `filter_events` runs, `domain-delete` evaluates after `del self._dict[vm.qid]`, rewriting target to `@default`, bypassing explicit target `deny` rules and dropping `@tag:*` allowlist delete events. | Live `qubesd` `admin.Events` subscriber test verifying `SystemInfoCache` invalidation ordering on real `qvm-remove`. |
| 4 | `Q44-G-0044-02` | `reproduced-harness` | Yes (`r43` identical) | `source-bound-python-harness` | `probe @dispvm:secret-dvm -> ALLOW(target=dom0)`; `probe @dispvm:uuid:22222222-2222-2222-2222-222222222222 -> ALLOW(target=dom0)`; `probe @dispvm:secret-app -> DENY(not a template for dispvm: secret-app)`; `probe @dispvm:does-not-exist -> DENY(not a template for dispvm: does-not-exist)` | Low/Medium (`sec`, default install, zero interaction): any non-`anon-vm` qube can silently probe qube name/UUID existence and `template_for_dispvms=True` status via default `qubes.GetDate` rule because `DispVMTemplate.verify()` fails closed before policy evaluation. | Live `qrexec-client-vm @dispvm:<guess> qubes.GetDate` probe from a non-`anon-vm` AppVM. |
| 5 | `Q44-G-0113-03` | `reproduced-harness` | Yes (`ext/windows.py` 0 diff lines) | `source-bound-python-harness` | `StandaloneVM AFTER spoofed features-request: os='Windows', rpc-clipboard=True, maxmem=0, qrexec_timeout=6000, stubdom-qrexec=True, audio-model='ich6', timezone='localtime', no-monitor-layout=True` (identical for `TemplateVM`) | Medium (`sec`/hardening, default policy allows `@anyvm -> dom0` `qubes.FeaturesRequest`/`NotifyTools`): compromised Linux StandaloneVM or TemplateVM unilaterally enables `stubdom-qrexec`, `audio-model=ich6`, `timezone=localtime` (dom0 timezone leak), `rpc-clipboard`, `maxmem=0`, and `qrexec_timeout=6000`; TemplateVM features propagate to child VMs. | Live StandaloneVM and TemplateVM reboot/start check showing QEMU/audio/timezone/maxmem effects after spoofed `qubes.FeaturesRequest`. |
| 6 | `Q44-G-0115-04` | `reproduced-harness` | Yes (`r43` identical) | `source-bound-python-harness` | `Path A after high meminfo + clear_outdated_error_markers(): dom1.no_progress=False`; `Path A round 2 (re-stalls immediately): sleeps=5 (0.50s)`; `Path B (4 KiB trickle): sleeps=5 (0.50s), dom1.no_progress=False, dom1.slow_memset_react=True` | Low/Medium (availability DoS, default install, outside QSB threat model): any untrusted guest defeats `qmemman` `no_progress` exclusion via `meminfo` oscillation or 4 KiB trickle, repeatedly holding `GLOBAL_LOCK` for `0.5 s` per balance cycle and starving other VMs/qubesd memory requests. | Live dom0 `qmemmand` `GLOBAL_LOCK` latency measurement under a guest writing XenStore `memory/meminfo` / 1-page balloon trickle. |
| 7 | `Q44-G-0132-03` | `reproduced-harness` | **No (`r44`-only)** — `r43` `DispVM` has no `allowed_reboots` | `source-bound-python-harness` | `cloned DispVM(auto_cleanup=True) from template(allowed_reboots=3): auto_cleanup=True, allowed_reboots=3, is_default=False`; `reload load_properties(load_stage=4) CRASHED with QubesPropertyValueError: allowed_reboots cannot be enabled when qube has auto_cleanup=True` | High reliability / persistent DoS on R4.4: unnamed disposable (`auto_cleanup=True`) created from a disposable template with `allowed_reboots != 0` bypasses `setter_allowed_reboots` via `clone_properties()`, poisons `qubes.xml`, and crashes `qubesd` (`Qubes.load()`) on restart. | Live R4.4 `qubesd` restart after creating an unnamed disposable from a template with `allowed_reboots=3`. |
| 8 | `Q44-G-0112-01` + `Q44-G-0110-03` | `reproduced-harness` | Yes (`r43` accepts all 8 keys and `AbstractQubesAPI.__init__` rejects 8/8 with `ProtocolError`) | `source-bound-python-harness` | `AppVM accepted supported-rpc keys: ['supported-rpc.a/b', 'supported-rpc.a:b', 'supported-rpc.a@b']`; `StandaloneVM accepted keys: ['boot-mode.default-user.a/b:c@d', 'boot-mode.kernelopts.a/b:c@d', 'boot-mode.name.a/b:c@d', 'supported-feature.x/y:z@w', 'supported-service.svc/a:b@c']`; `AbstractQubesAPI.__init__ rejected 8/8 stored keys with ProtocolError` | Low/Medium (default policy allows `@anyvm -> dom0` `qubes.FeaturesRequest`): untrusted qube persists feature keys with `/`, `:`, `@` (allowed by `qubesdb` `verify_path`) into `qubes.xml`; dom0 Admin API tools (`qvm-features`, `qvm-clone`, feature removal) then fail with `ProtocolError`. | Live `qubesdb-write /features-request/supported-rpc.a/b 1` + `qrexec-client-vm dom0 qubes.FeaturesRequest` + `qvm-features`/`qvm-clone` check. |
| 9 | `Q44-G-0137-01` + `Q44-G-0093-01` | `reproduced-harness` | Yes (`r43` identical) | `source-bound-python-harness` | `9a run_service_for_stdio buffered unbounded stdout=16777216 bytes, stderr=4194304 bytes`; `9a cancel leak: after asyncio.wait_for timeout, child pid=618692 still_alive=True`; `9b deadlock (512 KiB stderr at t=0.5s): monitor_done=False, proc_returncode=None` | Medium availability DoS against dom0 `qubesd`: (9a) guest services called via `run_service_for_stdio`/`run_for_stdio` buffer unbounded stdout/stderr in `qubesd` and leak orphan `qrexec-client` processes on timeout cancellation; (9b) backup target VM writing >192 KiB to `qubes.Backup` stderr permanently deadlocks `Backup._monitor_process` / `backup_do`. | Live `qubesd` RSS measurement during `qubes.SuspendPre` / `qubes.Backup` stderr flood on a throwaway VM. |
| 10 | `Q44-G-0030-01` + `Q44-G-0031-01` | `reproduced-harness` (`0030-01` net-new; `0031-01` partial overlap with `ADV:25:199`) | Yes (`r43` identical) | `source-bound-asan` (real `daemon/qrexec-daemon.c` + `libqrexec`) | `10a control (no vchan connect, QREXEC_STARTUP_TIMEOUT=1): rc=3, elapsed=1.01s`; `10a repro (vchan connected, MSG_HELLO withheld, QREXEC_STARTUP_TIMEOUT=1): wedged_after=2.51s, still_running=True`; `10b after handle_agent_restart: wave1_still_alive=4/4, total_concurrent_alive_children=8/8` | Medium dom0 availability DoS (default install): (10a) guest withholding `MSG_HELLO` after vchan connect bypasses `QREXEC_STARTUP_TIMEOUT` indefinitely, wedging `QubesVM.start()` (`startup_lock`); (10b) guest cycling port-512 reconnect triggers `handle_agent_restart()` which forgets `policy_pending[]` without killing children, enabling unbounded dom0 process and `qrexec-policy-daemon` FD accumulation. | Live Xen vchan port-512 test against dom0 `qrexec-daemon` and `qubesd` `startup_lock` / `qrexec-policy-daemon` FD count. |
| 11 | `Q44-G-0050-01` + `Q44-G-0052-01` | `reproduced-harness` | Yes for both (`11b` `r43` has `MAX_ARGUMENT_LEN=64` vs `r44` `65000`, 1,015x amplification in `r44`) | `source-bound-python-harness` | `11a call_socket_service(guivm='sys-gui', 'policy.Ask') buffered unbounded bytes=16777232`; `11a notify(guivm='sys-gui') with hanging endpoint at t=0.4s: still_wedged=True`; `11b r44 x20 (65000B): policy_file=1300760 bytes, log_file=1301540 bytes, FilePolicy_reparse=0.5685s` (`r43` 64B: `2040 bytes`, `0.0008s`) | Medium dom0 availability DoS: (11a, opt-in non-dom0 GuiVM) compromised GuiVM OOMs or wedges `qrexec-policy-daemon` via `policy.Notify`/`policy.Ask`; (11b, any backend permitted `policy.RegisterArgument`, e.g. `sys-usb` U2F/CTAP) grows `60-registered-arguments.policy` and unrotated `/var/log/qubes/policy-register.log` without bound and stalls synchronous `PolicyCache` reloads (greatly amplified in `r44`). | Live dom0 `qrexec-policy-daemon` test with a non-dom0 GuiVM and live `policy.RegisterArgument` pyinotify reload latency test. |
| 12 | `Q44-G-0133-02` + `Q44-G-0113-01` | `reproduced-harness` | Yes (`r43` identical; `ext/utils.py` 0 diff lines) | `source-bound-python-harness` | `12a Path A (WaitForNetworkUplink rc=3): escaped_exc=CalledProcessError, internal_in_features=False, preload_in_progress=True, app_saved=0, refill_events=[]`; `12a Path B (paused + not is_fully_usable): get_preload()=True, unpaused=True, preload_in_progress=True`; `12b: 10 toggles spawned concurrent_prompts=10, stale_attach_calls_after_swap=10` | Medium reliability / UI-DoS / attach TOCTOU: (12a) preloaded DispVM with failing `WaitForNetworkUplink` or dead `qrexec-agent` leaks a running disposable with stale `preload-dispvm-in-progress` and stalls preload refill; (12b) compromised `sys-usb`/block backend toggling QubesDB port entries floods concurrent `device-agent.GUI` confirmation prompts and triggers stale attaches after a port's device swaps. | Live preloaded DispVM `WaitForNetworkUplink` failure test and live `sys-usb` QubesDB toggle test against `qubes-device-agent`. |

## Verbatim Decisive Harness Outputs

### Lead 1 — `Q44-G-0045-02` (`work/lead01_Q44-G-0045-02.log`)
Scripts: `work/h01_user_param_py.py`, `work/h01_exec_parse.c` (compiled with `-Wall -Wextra -fsanitize=address,undefined` against `libqrexec/exec.c`).
```text
=== PYTHON r44 (rc=0) ===
[r44] PolicyAdmin.policy.include.Replace ACCEPTED: 'caller-vm target-vm allow user=testuser:echo_probe'
[r44] FilePolicy loaded 1 rule(s); rule.action.user='testuser:echo_probe'
[r44] AllowResolution: target='target-vm', user='testuser:echo_probe'
[r44] FilePolicy (ask) rule.action.user='testuser:echo_probe'
[r44] qrexec-daemon formatted cmdline: 'testuser:echo_probe:QUBESRPC benign.Service+ caller-vm'
[r44] PASS: reproduced unvalidated user= with colon

=== C ASAN/UBSAN r44 (rc=0) ===
[control] username=testuser command=benign.Service+ caller-vm service_descriptor=benign.Service+
[colon-user] username=testuser command=echo_probe:QUBESRPC benign.Service+ caller-vm service_descriptor=(null)
PASS: parse_qubes_rpc_command splits colon-bearing user= into legacy shell path (service_descriptor=NULL)
```
(`r43` output identical, `rc=0` for both Python and C ASan/UBSan.)

### Lead 2 — `Q44-G-0108-01` (`duplicate`, harness-confirmed in `work/lead02_Q44-G-0108-01.log`)
Script: `work/h02_admin_features.py`.
```text
=== PYTHON r44 (rc=0) ===
[r44] on_feature_set_or_remove ALLOWED both 'tag-created-vm-with' and 'set-created-guivm' for non-AdminVM
[r44] child.tags=['backup-restore-mgmt', 'created-by-dom0', 'guivm-dom0'] child.guivm=dom0
[r44] PASS: reproduced non-AdminVM tag-created-vm-with & set-created-guivm bypass
```
(`r43` output identical, `rc=0`. Duplicate of `QubesOS/qubes-issues#11317`, `QubesOS/qubes-core-admin#1010`, `ADV:02`, `advisories/WORKAROUNDS.md:532-556`.)

### Lead 3 — `Q44-G-0108-03` (`work/lead03_Q44-G-0108-03.log`)
Script: `work/h03_domain_delete_events.py`.
```text
=== PYTHON r44 (rc=0) ===
[r44] BEFORE delete (domain-pre-delete): monitor_allowed=False, sys_gui_allowed=True
[r44] ON domain-delete: in_domains=False, in_sysinfo=False, rewritten_target='@default', monitor_allowed=True (DENY BYPASSED), sys_gui_allowed=False (ALLOWLIST DROPPED)
[r44] PASS: reproduced domain-delete @default rewrite
WARNING:root:qrexec: target 'secret-vm' does not exist, using @default instead
```
(`r43` output identical, `rc=0`. Note: `Emitter.__handlers__["domain-delete"]` is a Python `set`, so trigger depends on `SystemInfoCache` being cold or invalidated before `filter_events` executes, e.g., by `SystemInfoCache.on_domain_delete` firing first or an earlier event.)

### Lead 4 — `Q44-G-0044-02` (`work/lead04_Q44-G-0044-02.log`)
Script: `work/h04_dispvm_oracle.py` (loads pinned `qubes-rpc-policy/90-default.policy`).
```text
=== PYTHON r44 (rc=0) ===
[r44] probe @dispvm:secret-dvm                                   -> ALLOW(target=dom0)
[r44] probe @dispvm:uuid:22222222-2222-2222-2222-222222222222    -> ALLOW(target=dom0)
[r44] probe @dispvm:secret-app                                   -> DENY(not a template for dispvm: secret-app)
[r44] probe @dispvm:uuid:33333333-3333-3333-3333-333333333333    -> DENY(not a template for dispvm: uuid:33333333-3333-3333-3333-333333333333)
[r44] probe @dispvm:does-not-exist                               -> DENY(not a template for dispvm: does-not-exist)
[r44] probe secret-app                                           -> ALLOW(target=dom0)
[r44] PASS: reproduced DispVMTemplate.verify name & UUID oracle via real 90-default.policy
```
(`r43` output identical, `rc=0`.)

### Lead 5 — `Q44-G-0113-03` (`work/lead05_Q44-G-0113-03.log`)
Script: `work/h05_windows_ext.py`.
```text
=== PYTHON r44 (rc=0) ===
[r44] control AppVM (template!=None): os='Linux', maxmem=4000, qrexec_timeout=60
[r44] StandaloneVM AFTER spoofed features-request: os='Windows', rpc-clipboard=True, maxmem=0, qrexec_timeout=6000, stubdom-qrexec=True, audio-model='ich6', timezone='localtime', no-monitor-layout=True
[r44] TemplateVM AFTER spoofed features-request: os='Windows', rpc-clipboard=True, maxmem=0, qrexec_timeout=6000, stubdom-qrexec=True, audio-model='ich6', timezone='localtime', no-monitor-layout=True
[r44] PASS: reproduced WindowsFeatures overwrite on StandaloneVM and TemplateVM
```
(`r43` output identical, `rc=0`.)

### Lead 6 — `Q44-G-0115-04` (`work/lead06_Q44-G-0115-04.log`)
Script: `work/h06_qmemman_stuck.py`.
```text
=== PYTHON r44 (rc=0) ===
[r44] Path A round 1 (guest refuses): sleeps=5 (0.50s), dom1.no_progress=True
[r44] Path A after high meminfo + clear_outdated_error_markers(): dom1.no_progress=False
[r44] Path A round 2 (re-stalls immediately): sleeps=5 (0.50s), dom1.no_progress=True
[r44] Path B (4 KiB trickle): sleeps=5 (0.50s), dom1.no_progress=False, dom1.slow_memset_react=True
[r44] Path B round 2 (no meminfo change needed): sleeps=5 (0.50s), dom1.no_progress=False
[r44] PASS: reproduced both Path A (clear_outdated_error_markers) and Path B (4 KiB trickle) no_progress bypasses
```
(`r43` output identical, `rc=0`.)

### Lead 7 — `Q44-G-0132-03` (`work/lead07_Q44-G-0132-03.log`)
Script: `work/h07_dispvm_allowed_reboots.py`.
```text
=== PYTHON r44 (rc=0) ===
[r44] control direct setattr(auto_cleanup=True, allowed_reboots=3) -> QubesPropertyValueError: allowed_reboots cannot be enabled when qube has auto_cleanup=True
[r44] cloned DispVM(auto_cleanup=True) from template(allowed_reboots=3): auto_cleanup=True, allowed_reboots=3, is_default=False
[r44] serialized qubes.xml snippet: <domain><properties><property name="auto_cleanup">True</property><property name="allowed_reboots">3</property></properties></domain>
[r44] reload load_properties(load_stage=4) CRASHED with QubesPropertyValueError: allowed_reboots cannot be enabled when qube has auto_cleanup=True
[r44] PASS: reproduced DispVM allowed_reboots clone bypass & qubes.xml reload crash

=== PYTHON r43 (rc=0) ===
[r43] NOT_AFFECTED: DispVM has no 'allowed_reboots' property in this tree
```

### Lead 8 — `Q44-G-0112-01` + `Q44-G-0110-03` (`work/lead08_Q44-G-0112-01_0110-03.log`)
Script: `work/h08_feature_key_chars.py`.
```text
=== PYTHON r44 (rc=0) ===
[r44] AppVM accepted supported-rpc keys: ['supported-rpc.a/b', 'supported-rpc.a:b', 'supported-rpc.a@b']
[r44] StandaloneVM accepted keys: ['boot-mode.default-user.a/b:c@d', 'boot-mode.kernelopts.a/b:c@d', 'boot-mode.name.a/b:c@d', 'supported-feature.x/y:z@w', 'supported-service.svc/a:b@c']
[r44] admin._validate_feature_name rejected 8/8 stored keys with ProtocolError
[r44] AbstractQubesAPI.__init__ rejected 8/8 stored keys with ProtocolError
[r44] PASS: reproduced unvalidated feature keys (/, :, @) accepted via qubes.FeaturesRequest and rejected by Admin API

=== PYTHON r43 (rc=0) ===
[r43] AppVM accepted supported-rpc keys: ['supported-rpc.a/b', 'supported-rpc.a:b', 'supported-rpc.a@b']
[r43] StandaloneVM accepted keys: ['boot-mode.default-user.a/b:c@d', 'boot-mode.kernelopts.a/b:c@d', 'boot-mode.name.a/b:c@d', 'supported-feature.x/y:z@w', 'supported-service.svc/a:b@c']
[r43] AbstractQubesAPI.__init__ rejected 8/8 stored keys with ProtocolError
[r43] PASS: reproduced unvalidated feature keys (/, :, @) accepted via qubes.FeaturesRequest and rejected by Admin API
```

### Lead 9 — `Q44-G-0137-01` + `Q44-G-0093-01` (`work/lead09_Q44-G-0137-01_0093-01.log`)
Script: `work/h09_stdio_and_backup_pipe.py`.
```text
=== PYTHON r44 (rc=0) ===
[r44] 9a run_service_for_stdio buffered unbounded stdout=16777216 bytes, stderr=4194304 bytes
[r44] 9a run_for_stdio buffered unbounded stdout=16777216 bytes, stderr=4194304 bytes
[r44] 9a cancel leak: after asyncio.wait_for timeout, child pid=618692 still_alive=True
[r44] 9b control (1 KiB stderr): exited cleanly with QubesException len=1039
[r44] 9b deadlock (512 KiB stderr at t=0.5s): monitor_done=False, proc_returncode=None
[r44] PASS: reproduced 9a (unbounded stdio + cancel orphan) and 9b (Backup._monitor_process stderr PIPE deadlock)
```
(`r43` output identical, `rc=0`.)

### Lead 10 — `Q44-G-0030-01` + `Q44-G-0031-01` (`work/lead10_Q44-G-0030-01_0031-01.log`)
Scripts: `work/h10_vchan_stub.c`, `work/h10_daemon_driver.py` (compiled real `daemon/qrexec-daemon.c` + `daemon/qrexec-daemon-common.c` + `libqrexec/*.c` with `-Wall -Wextra -fsanitize=address,undefined` into `work/h10_qrexec_daemon_{r44,r43}`).
```text
=== C ASAN/UBSAN qrexec-daemon r44 (rc=0) ===
[r44] MSG_TRIGGER_SERVICE3=0x212
[r44] 10a control (no vchan connect, QREXEC_STARTUP_TIMEOUT=1): rc=3, elapsed=1.01s
[r44] 10a repro (vchan connected, MSG_HELLO withheld, QREXEC_STARTUP_TIMEOUT=1): wedged_after=2.51s, still_running=True
[r44] 10b wave1 (before handle_agent_restart): spawned_policy_children=4 pids=[648003, 648005, 648006, 648007]
[r44] 10b after handle_agent_restart: wave1_still_alive=4/4, total_concurrent_alive_children=8/8
[r44] PASS: reproduced 10a (handle_agent_hello bypasses QREXEC_STARTUP_TIMEOUT) and 10b (handle_agent_restart leaks policy children) with ASan/UBSan clean
```
(`r43` output identical, `rc=0`, ASan/UBSan clean.)

### Lead 11 — `Q44-G-0050-01` + `Q44-G-0052-01` (`work/lead11_Q44-G-0050-01_0052-01.log`)
Script: `work/h11_policy_exec_and_register.py`.
```text
=== PYTHON r44 (rc=0) ===
[r44] 11a call_socket_service(guivm='sys-gui', 'policy.Ask') buffered unbounded bytes=16777232
[r44] 11a notify(guivm='sys-gui') completed after buffering 16 MiB without size cap
[r44] 11a notify(guivm='sys-gui') with hanging endpoint at t=0.4s: still_wedged=True
[r44] 11b policy.RegisterArgument x20 (MAX_ARGUMENT_LEN=65000B): policy_file=1300760 bytes (20 rules), log_file=1301540 bytes, reg_time=5.023s, FilePolicy_reparse=0.5685s
[r44] PASS: reproduced 11a (unbounded read + no timeout) and 11b (unbounded policy/log growth, MAX_ARGUMENT_LEN=65000)

=== PYTHON r43 (rc=0) ===
[r43] 11a call_socket_service(guivm='sys-gui', 'policy.Ask') buffered unbounded bytes=16777232
[r43] 11a notify(guivm='sys-gui') completed after buffering 16 MiB without size cap
[r43] 11a notify(guivm='sys-gui') with hanging endpoint at t=0.4s: still_wedged=True
[r43] 11b policy.RegisterArgument x20 (MAX_ARGUMENT_LEN=64B): policy_file=2040 bytes (20 rules), log_file=2820 bytes, reg_time=0.018s, FilePolicy_reparse=0.0008s
[r43] PASS: reproduced 11a (unbounded read + no timeout) and 11b (unbounded policy/log growth, MAX_ARGUMENT_LEN=64)
```

### Lead 12 — `Q44-G-0133-02` + `Q44-G-0113-01` (`work/lead12_Q44-G-0133-02_0113-01.log`)
Script: `work/h12_preload_and_device_utils.py`.
```text
=== PYTHON r44 (rc=0) ===
[r44] 12a Path A (WaitForNetworkUplink rc=3): escaped_exc=CalledProcessError, internal_in_features=False, preload_in_progress=True, preload_requested=False, app_saved=0, refill_events=[]
[r44] 12a Path B (paused + not is_fully_usable): get_preload()=True, unpaused=True, preload_in_progress=True, internal_in_features=True, refill_events=[]
[r44] 12b prompt flood & TOCTOU: 10 toggles spawned concurrent_prompts=10, stale_attach_calls_after_swap=10, first_attached=('work', '1-1', 'dev-id-A')
[r44] PASS: reproduced 12a (get_preload/use_preload leak) and 12b (concurrent prompt flood + attach TOCTOU)
```
(`r43` output identical, `rc=0`.)
