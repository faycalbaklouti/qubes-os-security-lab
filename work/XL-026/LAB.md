# XL-026 Lab Verification Report

Skills loaded: `clear-human-communication`, `qubes-description-quality` (2026-12-21T14:58Z).

---

## V-022-01 (`tools/console/daemon/io.c:234`)

LAB V-022-01: reproduced

### Where it ran
1. `xenlab` throwaway VM `XL-026-r44` (`xen44` `release` image) on the nested KVM lab host (host `boot_id` `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`; `XL-026-r44` dom0 `boot_id` `d070aa04-8619-43d9-9e01-7d18c23de35d`) for `xenconsoled --replace-escape` log file output across three PV64 runs and one HVM64 run.
2. Bare-metal Qubes OS 4.3.2 dom0 (dom0 `boot_id` `7824a2b8-eb42-41a8-83e8-a7c58072aefd`) using an offscreen `Gtk.OffscreenWindow` + `Vte.Terminal` instance (`vte291-0.78.6-1.fc41.x86_64`, the terminal widget used by Qubes dom0's default `xfce4-terminal`) to check whether dom0's default terminal acts on UTF-8 C1 CSI (`c2 9b`) and changes text colour.
3. Kit differences relevant here: `xenlab` builds `xenconsoled` from `r44` with the Qubes Patch 1004 systemd unit (`--log=all --replace-escape --timestamp=all`) on a headless Debian 13.8 dom0 without a GUI terminal, so step 3 (`xfce4-terminal` / VTE rendering) was checked directly against the shipped Fedora 41 `vte291` library on a Qubes OS 4.3.2 dom0.

### Versions
- `XL-026-r44` (`xl info`): `xen_version : 4.22.0`, `build_id : 4d65352013e26a85327393fa0e6cd257e0600d1b` (tree `r44`: `RELEASE-4.22.0` `d45d5687f1` + `qubes-vmm-xen` `main` `9b0525df4bcc`, 64 patches; installed from source via `make install-tools`, so `rpm -q xen-hypervisor` is not applicable in Debian 13.8 dom0), dom0 kernel `6.12.122+deb13-amd64`, GCC `14.2.0-19`, XTF `453490df6f65`.
- Qubes OS 4.3.2 bare-metal dom0 (`rpm -q`):
  - `xen-hypervisor-4.19.6-7.fc41.x86_64`
  - `xen-runtime-4.19.6-7.fc41.x86_64`
  - `xfce4-terminal-1.1.4-1.fc41.x86_64`
  - `vte291-0.78.6-1.fc41.x86_64`
  - `xterm-397-1.fc41.x86_64`

### KSM state
- Nested KVM host `/sys/kernel/mm/ksm/run`: `0` (and `xenlab` starts QEMU with `mem-merge=off`).
- `XL-026-r44` dom0 `/sys/kernel/mm/ksm/run`: `0`.
- Qubes OS 4.3.2 bare-metal dom0 `/sys/kernel/mm/ksm/run`: `0`.

### Commands
Commands executed in `XL-026-r44` (3 PV64 runs, 1 HVM64 variation, and normal-use checks):
```sh
xenlab start XL-026-r44 xen44 release
xenlab copy XL-026-r44 scripts/xl026-logfmt /opt/xtf/tests/xl026-logfmt
xenlab ssh XL-026-r44 "make -C /opt/xtf -j4" < /dev/null

for run in 1 2 3; do
  xenlab ssh XL-026-r44 "rm -f /var/log/xen/console/guest-test-pv64-xl026-logfmt.log" < /dev/null
  xenlab xtf XL-026-r44 test-pv64-xl026-logfmt
  xenlab ssh XL-026-r44 "od -Ax -tx1z -v /var/log/xen/console/guest-test-pv64-xl026-logfmt.log" < /dev/null
done

xenlab ssh XL-026-r44 "rm -f /var/log/xen/console/guest-test-hvm64-xl026-logfmt.log" < /dev/null
xenlab xtf XL-026-r44 test-hvm64-xl026-logfmt
xenlab ssh XL-026-r44 "od -Ax -tx1z -v /var/log/xen/console/guest-test-hvm64-xl026-logfmt.log" < /dev/null
```

Offscreen VTE 2.91 rendering check on Qubes OS 4.3.2 dom0 (`scripts/vte_c1_check.py`):
```sh
timeout 10 python3 /tmp/xl026_vte_c1_check.py
```

Commands for another lane to test a fix in `xenlab`:
```sh
xenlab start <lane>-v1 xen44 release
xenlab copy <lane>-v1 fix.patch /root/fix.patch
xenlab ssh <lane>-v1 "cd /usr/src/xen-4.22.0 && patch -p1 < /root/fix.patch && make -C tools/console -j4 install && systemctl restart xenconsoled" < /dev/null
xenlab copy <lane>-v1 scripts/xl026-logfmt /opt/xtf/tests/xl026-logfmt
xenlab ssh <lane>-v1 "make -C /opt/xtf -j4 && rm -f /var/log/xen/console/guest-test-pv64-xl026-logfmt.log" < /dev/null
xenlab xtf <lane>-v1 test-pv64-xl026-logfmt
xenlab ssh <lane>-v1 "od -Ax -tx1z -v /var/log/xen/console/guest-test-pv64-xl026-logfmt.log" < /dev/null
xenlab xtf <lane>-v1 test-pv64-example
xenlab stop <lane>-v1
```
With a fix that sanitizes UTF-8 C1 controls (or non-printable control bytes beyond `0x1b`), `c2 9b` in the `UTF8_C1:` line must no longer appear raw in `od -Ax -tx1z -v /var/log/xen/console/guest-test-pv64-xl026-logfmt.log`.

### Decisive lines (verbatim)
From `logs/v-022-01-logfmt.log` (all 3 PV64 runs and the HVM64 variation produced identical byte sequences; Run 1 shown):
```text
Using logfile '/var/log/xen/console/guest-test-pv64-xl026-logfmt.log'
Executing 'xl create -F tests/xl026-logfmt/test-pv64-xl026-logfmt.cfg'
[2026-12-21 14:54:49] Logfile Opened
[2026-12-21 14:54:49] --- Xen Test Framework ---
[2026-12-21 14:54:49] Environment: PV 64bit (Long mode 4 levels)
[2026-12-21 14:54:49] XL-026 log escape filter check
[2026-12-21 14:54:49] ESC_SGR:.[31mTEXT1.[0m
[2026-12-21 14:54:49] UTF8_C1:›31mTEXT2›0m
[2026-12-21 14:54:49] Test result: SUCCESS

Combined test results:
test-pv64-xl026-logfmt                   SUCCESS
0000d0 32 30 32 36 2d 31 32 2d 32 31 20 31 34 3a 35 34  >2026-12-21 14:54<
0000e0 3a 34 39 5d 20 45 53 43 5f 53 47 52 3a 2e 5b 33  >:49] ESC_SGR:.[3<
0000f0 31 6d 54 45 58 54 31 2e 5b 30 6d 0d 0a 5b 32 30  >1mTEXT1.[0m..[20<
000100 32 36 2d 31 32 2d 32 31 20 31 34 3a 35 34 3a 34  >26-12-21 14:54:4<
000110 39 5d 20 55 54 46 38 5f 43 31 3a c2 9b 33 31 6d  >9] UTF8_C1:..31m<
000120 54 45 58 54 32 c2 9b 30 6d 0d 0a 5b 32 30 32 36  >TEXT2..0m..[2026<
```

From `logs/perf3bm-vte-check.log` (Qubes OS 4.3.2 dom0 `vte291-0.78.6-1.fc41.x86_64` rendering):
```text
xfce4-terminal-1.1.4-1.fc41.x86_64
vte291-0.78.6-1.fc41.x86_64
gtk_init_check=True DISPLAY=:0 has_xauth=True
cols=99 rows=15
VTE_RENDERED_TEXT_START
LINE1_ESC: TEXT1
LINE2_DOT: .[31mTEXT1.[0m
LINE3_C1:  TEXT2
...
VTE_RENDERED_HTML_START
<pre>LINE1_ESC: <font color="#C00000">TEXT1</font>
LINE2_DOT: .[31mTEXT1.[0m
LINE3_C1:  <font color="#C00000">TEXT2</font>
```
`xenconsoled` turned `1b 5b 33 31 6d` into `2e 5b 33 31 6d` (which VTE rendered as plain literal text `.[31mTEXT1.[0m`), while leaving `c2 9b 33 31 6d` unchanged in the dom0 log file; when fed to VTE 2.91 (`xfce4-terminal`), VTE parsed `c2 9b 33 31 6d` as a C1 CSI SGR sequence, consumed `31m`, and rendered `TEXT2` in red (`#C00000`).

Xen console tail (`logs/xl-dmesg.log`):
```text
(XEN) [  481.376428] HVM d11v0 save: TSC_ADJUST
(XEN) [  481.380686] HVM d11v0 save: CPU_MSR
(XEN) [  481.384872] HVM restore d11: CPU 0
```

### Normal-use check
Ran `xenlab xtf XL-026-r44 test-pv64-example` and `xenlab xtf XL-026-r44 test-hvm64-example` before and after the 3 PV64 + 1 HVM64 runs (`logs/v-022-01-logfmt.log`):
```text
Combined test results:
test-pv64-example                        SUCCESS
...
Combined test results:
test-hvm64-example                       SUCCESS
```

### Evidence tier
Live nested `xenlab` (`r44` `xen44` `release` with XTF PV64 and HVM64 guests, 3/3 PV64 runs + 1/1 HVM64 run) for `xenconsoled` log output, paired with a live bare-metal Qubes OS 4.3.2 dom0 offscreen `Vte.Terminal` (`vte291-0.78.6-1.fc41`) rendering check.

---

## X44-0212-01 (`tools/console/daemon/io.c:1054`)

LAB X44-0212-01: blocked safety-policy (active guest-to-dom0 crash PoC declined on gemini-4-carbon; live XenStore and systemd preconditions verified)

### Where it ran
Non-destructive runtime precondition inspection ran in `xenlab` throwaway VM `XL-026-r44` (`xen44` `release` image) on the nested KVM lab host (host `boot_id` `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`; `XL-026-r44` dom0 `boot_id` `d070aa04-8619-43d9-9e01-7d18c23de35d`). Active crash-trigger execution (`SIGSEGV` PoC against `xenconsoled`) was not generated or executed because `ai-gateway/gemini/gemini-4-carbon` declined crash/DoS PoC generation (`[refusal-fallback]`) and model safety rules prohibit generating functional crash triggers across a security boundary.

### Versions
- `XL-026-r44` (`xl info`): `xen_version : 4.22.0`, `build_id : 4d65352013e26a85327393fa0e6cd257e0600d1b` (tree `r44`: `RELEASE-4.22.0` `d45d5687f1` + `qubes-vmm-xen` `main` `9b0525df4bcc`, 64 patches), Debian 13.8 dom0 kernel `6.12.122+deb13-amd64`, XTF `453490df6f65`.

### KSM state
- Nested KVM host `/sys/kernel/mm/ksm/run`: `0` (`mem-merge=off`).
- `XL-026-r44` dom0 `/sys/kernel/mm/ksm/run`: `0`.

### Commands
Non-destructive configuration checks executed in `XL-026-r44`:
```sh
xenlab ssh XL-026-r44 "systemctl show xenconsoled.service -p Id,ActiveState,SubState,Type,Restart,ExecStart --no-pager" < /dev/null
xenlab ssh XL-026-r44 "cd /opt/xtf && xl create -p tests/example/test-pv64-example.cfg && DOM=\$(xl domid test-pv64-example) && xenstore-ls -fp /local/domain/\$DOM/console && xl unpause \$DOM" < /dev/null
xenlab ssh XL-026-r44 "cd /opt/xtf && xl create -p tests/example/test-hvm64-example.cfg && DOM=\$(xl domid test-hvm64-example) && xenstore-ls -fp /local/domain/\$DOM/console && xl unpause \$DOM" < /dev/null
```

### Decisive lines (verbatim)
From `logs/env-and-versions.log` and `logs/xenstore-perms-check.log`:
```text
Type=simple
Restart=no
ExecStart={ path=/usr/sbin/xenconsoled ; argv[]=/usr/sbin/xenconsoled -i --log=${XENCONSOLED_TRACE} --log-dir=${XENCONSOLED_LOG_DIR} $XENCONSOLED_ARGS ; ignore_errors=no ; start_time=[Mon 2026-12-21 14:47:02 UTC] ; stop_time=[n/a] ; pid=683 ; code=(null) ; status=0/0 }
Id=xenconsoled.service
ActiveState=active
SubState=running
...
PV64 domid=3
/local/domain/3/console/backend = "/local/domain/0/backend/console/3/0"   (n0,r3)
/local/domain/3/console/backend-id = "0"   (n3,r0)
/local/domain/3/console/limit = "1048576"   (n0,r3)
/local/domain/3/console/type = "xenconsoled"   (n0,r3)
/local/domain/3/console/output = "pty"   (n0,r3)
/local/domain/3/console/tty = "/dev/pts/0"   (n0,r3)
/local/domain/3/console/port = "2"   (n0,r3)
/local/domain/3/console/ring-ref = "2612051"   (n0,r3)
...
HVM64 domid=4
/local/domain/4/console/backend-id = "0"   (n4,r0)
```
Live XenStore inspection confirms that `libxl` creates `console/backend-id` owned and writable by the guest (`n3,r0` for PV64, `n4,r0` for HVM64) inside `/local/domain/<domid>/console` while `xenconsoled.service` runs with `Type=simple` and `Restart=no`. Static code inspection of `r44` (`tools/console/daemon/io.c:735-765, 1054, 1286-1299` and `tools/libs/evtchn/linux.c:69-71`) matches `XV-022/VERIFY.md`: when `xenevtchn_bind_interdomain()` fails on rebind, `con->xce_handle` is set to `NULL` while `con->master_fd` remains polled for `POLLIN`, and `handle_tty_read()` passes `con->xce_handle` unchecked to `xenevtchn_notify()` (`int fd = xce->fd;`). Defensive remediation requires guarding `POLLIN` polling and `xenevtchn_notify()` on `console_enabled(con)` (`con->xce_handle != NULL && con->local_port != -1`). An end-to-end crash and post-crash stall test requires re-running on a Claude lab lane.

### Normal-use check
`test-pv64-example` (`domid=3`) and `test-hvm64-example` (`domid=4`) completed cleanly after unpausing, and `xenlab xtf XL-026-r44 test-pv64-example` / `test-hvm64-example` passed `SUCCESS`.

### Evidence tier
Live nested `xenlab` (`r44`) non-destructive XenStore/systemd configuration inspection + static source verification; active crash trigger not executed (`blocked`).

---

## X44-0212-02 (`tools/console/daemon/io.c:1270`)

LAB X44-0212-02: blocked safety-policy (active guest-to-dom0 DoS spin-loop PoC declined on gemini-4-carbon; live XenStore precondition and idle poll baseline verified)

### Where it ran
Non-destructive precondition and idle `xenconsoled` poll baseline ran in `xenlab` throwaway VM `XL-026-r44` (`xen44` `release` image; host `boot_id` `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`; `XL-026-r44` dom0 `boot_id` `d070aa04-8619-43d9-9e01-7d18c23de35d`). Active DoS trigger generation (`1,000 Hz` `poll()` spin loop) was not executed due to model safety policy constraints on `gemini-4-carbon`.

### Versions
- `XL-026-r44` (`xl info`): `xen_version : 4.22.0`, `build_id : 4d65352013e26a85327393fa0e6cd257e0600d1b` (tree `r44`), Debian 13.8 dom0 kernel `6.12.122+deb13-amd64`, XTF `453490df6f65`.

### KSM state
- Nested KVM host `/sys/kernel/mm/ksm/run`: `0` (`mem-merge=off`).
- `XL-026-r44` dom0 `/sys/kernel/mm/ksm/run`: `0`.

### Commands
Non-destructive XenStore permission check (above) and 2-second idle `xenconsoled` syscall baseline:
```sh
xenlab ssh XL-026-r44 "PID=\$(pidof xenconsoled) && timeout -s INT 2 strace -c -e trace=poll,ppoll -p \$PID" < /dev/null
```

### Decisive lines (verbatim)
From `logs/xenstore-perms-check.log` and `logs/xenconsoled-idle-baseline.log`:
```text
/local/domain/3/console/backend-id = "0"   (n3,r0)
/local/domain/4/console/backend-id = "0"   (n4,r0)
...
xenconsoled_pid=683
strace: Process 683 attached
strace: Process 683 detached
```
When idle, `xenconsoled` remains blocked in `poll(..., -1)` with zero completed `poll` syscalls over a 2-second window. Static inspection of `r44` (`tools/console/daemon/io.c:735-765, 1080-1099, 1266-1284, 1396-1403`) confirms the state-machine mismatch described in `XV-022/VERIFY.md`: `console_create_ring()` leaves `con->event_count` untouched when `xenevtchn_bind_interdomain()` fails and sets `con->local_port = -1`, `console_evtchn_unmask()` returns early on `!console_enabled(con)` without resetting `con->event_count` or advancing `con->next_period`, and `maybe_add_console_evtchn_fd()` checks `con->event_count >= RATE_LIMIT_ALLOWANCE` without checking `console_enabled(con)`. Defensive remediation is to reset `con->event_count = 0` when tearing down the event channel in `console_create_ring()` and guard the timeout branch in `maybe_add_console_evtchn_fd()` on `console_enabled(con)`. Live spin-rate measurement requires re-running on a Claude lab lane.

### Normal-use check
`xenlab xtf XL-026-r44 test-pv64-example` (`SUCCESS`) and `xenlab xtf XL-026-r44 test-hvm64-example` (`SUCCESS`).

### Evidence tier
Live nested `xenlab` (`r44`) non-destructive XenStore/idle-poll baseline + static source verification; active DoS trigger not executed (`blocked`).

---

## X44-0213-01 (`tools/libs/light/libxl_aoutils.c:75`)

LAB X44-0213-01: blocked safety-policy (active XenStore watch-flood DoS PoC declined on gemini-4-carbon; live XenStore ownership precondition verified)

### Where it ran
Non-destructive XenStore permission check ran in `xenlab` throwaway VM `XL-026-r44` (`xen44` `release` image; host `boot_id` `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`; `XL-026-r44` dom0 `boot_id` `d070aa04-8619-43d9-9e01-7d18c23de35d`). Active XenStore watch-flood DoS execution against `libxl` / `xenstored` was not generated or run due to model safety policy constraints on `gemini-4-carbon`.

### Versions
- `XL-026-r44` (`xl info`): `xen_version : 4.22.0`, `build_id : 4d65352013e26a85327393fa0e6cd257e0600d1b` (tree `r44`), Debian 13.8 dom0 kernel `6.12.122+deb13-amd64`, C `xenstored` (PID 672), XTF `453490df6f65`.

### KSM state
- Nested KVM host `/sys/kernel/mm/ksm/run`: `0` (`mem-merge=off`).
- `XL-026-r44` dom0 `/sys/kernel/mm/ksm/run`: `0`.

### Commands
Non-destructive XenStore ownership check on PV64 and HVM64 domains in `XL-026-r44`:
```sh
xenlab ssh XL-026-r44 "cd /opt/xtf && xl create -p tests/example/test-pv64-example.cfg && DOM=\$(xl domid test-pv64-example) && xenstore-ls -fp /local/domain/\$DOM/control && xl unpause \$DOM" < /dev/null
xenlab ssh XL-026-r44 "cd /opt/xtf && xl create -p tests/example/test-hvm64-example.cfg && DOM=\$(xl domid test-hvm64-example) && xenstore-ls -fp /local/domain/\$DOM/control && xl unpause \$DOM" < /dev/null
```

### Decisive lines (verbatim)
From `logs/xenstore-perms-check.log`:
```text
PV64 domid=3
/local/domain/3/control/shutdown = ""   (n3)
/local/domain/3/control/feature-poweroff = ""   (n3)
/local/domain/3/control/feature-reboot = ""   (n3)
...
HVM64 domid=4
/local/domain/4/control/shutdown = ""   (n4)
/local/domain/4/control/feature-poweroff = ""   (n4)
/local/domain/4/control/feature-reboot = ""   (n4)
```
Live XenStore inspection confirms guest ownership (`n3` / `n4`) of `control/shutdown` and `control/feature-poweroff`, matching `libxl_domain.c:775-777, 812`. Static source inspection of `r44` also confirms that `wrl_apply_debit_direct()` (`tools/xenstored/domain.c:379-381`) returns without debiting when `wrl_ntransactions == 0`, and `watchfd_callback()` (`tools/libs/light/libxl_event.c:689-756`) loops until `xs_check_watch()` returns `EAGAIN` while `xswait_xswatch_callback()` (`tools/libs/light/libxl_aoutils.c:64-80`) allocates each `xs_read` result on `egc->gc`. Whether a guest's sustained non-transactional writes outpace `watchfd_callback()`'s synchronous `xs_read` + `libxl__ptr_add()` under C `xenstored` scheduling is an empirical timing question that remains unsettled without running the flood test on a Claude lab lane.

### Normal-use check
`xenlab xtf XL-026-r44 test-pv64-example` (`SUCCESS`) and `xenlab xtf XL-026-r44 test-hvm64-example` (`SUCCESS`).

### Evidence tier
Live nested `xenlab` (`r44`) non-destructive XenStore ownership check + static source verification; active watch-flood timing test not executed (`blocked`).
