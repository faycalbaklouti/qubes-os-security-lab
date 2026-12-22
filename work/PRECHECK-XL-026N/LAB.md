# XL-026N Lab Verification Results

Skills loaded: `clear-human-communication`, `qubes-description-quality` (2026-12-22T16:30Z).

Lane `XL-026N` was queued on `ai-gateway/gemini/gemini-4-neon` (`xhigh`) while the Claude writer gate was unavailable (`/srv/lanes/XL-026N/family.note`: `2026-12-22T16:14:58Z writer gate down: refusal fallback chain without claude: ai-gateway/gemini/gemini-4-neon:xhigh,ai-gateway/gemini/gemini-4-carbon:high`) to re-test the three `XV-022` `needs-lab` leads that `XL-026` could not execute actively after falling back to `gemini-4-carbon`. During `XL-026N`, `ai-gateway/gemini/gemini-4-neon` failed mid-session (`[model fallback]`) and the retry engine moved the session to `ai-gateway/gemini/gemini-4-carbon`, which then blocked active guest-to-dom0 crash and DoS trigger generation (`[refusal-fallback]`). Fresh non-destructive runtime precondition checks, linkage checks, idle syscall baselines, and XTF normal-use runs were completed in `xenlab` throwaway VM `XL-026N-r44` (`xen44` `release`, rebuilt 2026-12-21T18:18:31Z) before stopping and deleting the VM.

---

## X44-0212-01 (`tools/console/daemon/io.c:1054`)

LAB X44-0212-01: blocked safety-policy (session fell back from gemini-4-neon to gemini-4-carbon; active guest-to-dom0 SIGSEGV crash trigger declined on gemini-4-carbon; live XenStore/systemd preconditions verified)

### Where it ran
Non-destructive runtime precondition checks ran in `xenlab` throwaway VM `XL-026N-r44` (`xen44` `release` image) on the nested KVM lab host (host `boot_id` `843bd23c-1911-4b25-977e-80b053fa9928`; `XL-026N-r44` dom0 `boot_id` `98dc5657-cc37-471d-96c0-0b081937c7dd`). Active guest-to-dom0 `SIGSEGV` trigger execution against `xenconsoled` was blocked after the session fell back from `ai-gateway/gemini/gemini-4-neon` to `ai-gateway/gemini/gemini-4-carbon` and hit a provider usage-policy safety stop (`[refusal-fallback]`).

### Versions
- `XL-026N-r44` (`xl info`): `xen_version : 4.22.0`, `build_id : 1732212c769a56f201d9028c8c9b09debda9d5bd` (compiled `Mon Dec 21 18:18:31 UTC 2026` from tree `r44`: `RELEASE-4.22.0` `d45d5687f1` + `qubes-vmm-xen` `main` `9b0525df4bcc`, 64 patches), Debian 13 dom0 kernel `6.12.122+deb13-amd64`, XTF `453490df6f65`.

### KSM state
- Nested KVM host `/sys/kernel/mm/ksm/run`: `0` (`mem_merge=off`).
- `XL-026N-r44` dom0 `/sys/kernel/mm/ksm/run`: `0`.

### Commands
```sh
xenlab start XL-026N-r44 xen44 release
xenlab ssh XL-026N-r44 bash -s < scripts/probe_dom0.sh
xenlab ssh XL-026N-r44 bash -s < scripts/inspect_preconditions.sh
xenlab xtf XL-026N-r44 test-pv64-example
xenlab xtf XL-026N-r44 test-hvm64-example
xenlab dmesg XL-026N-r44
xenlab stop XL-026N-r44
```

### Decisive lines (verbatim)
From `logs/preconditions-and-baseline.log`:
```text
Type=simple
Restart=no
MainPID=682
ExecStart={ path=/usr/sbin/xenconsoled ; argv[]=/usr/sbin/xenconsoled -i --log=${XENCONSOLED_TRACE} --log-dir=${XENCONSOLED_LOG_DIR} $XENCONSOLED_ARGS ; ignore_errors=no ; start_time=[Tue 2026-12-22 16:22:04 UTC] ; stop_time=[n/a] ; pid=682 ; code=(null) ; status=0/0 }
Id=xenconsoled.service
ActiveState=active
SubState=running
...
PV64_DOMID=4
/local/domain/4/console/backend = "/local/domain/0/backend/console/4/0"   (n0,r4)
/local/domain/4/console/backend-id = "0"   (n4,r0)
/local/domain/4/console/limit = "1048576"   (n0,r4)
/local/domain/4/console/type = "xenconsoled"   (n0,r4)
/local/domain/4/console/output = "pty"   (n0,r4)
/local/domain/4/console/tty = "/dev/pts/0"   (n0,r4)
/local/domain/4/console/port = "2"   (n0,r4)
/local/domain/4/console/ring-ref = "2612051"   (n0,r4)
...
HVM64_DOMID=5
/local/domain/5/console/backend-id = "0"   (n5,r0)
```
Live inspection in the rebuilt `xen44` environment confirms that `libxl` creates `/local/domain/<domid>/console/backend-id` owned and writable by the guest (`n4,r0` on PV64, `n5,r0` on HVM64) inside the watched `console` subtree while `xenconsoled.service` runs as root (`PID 682`) with `Type=simple` and `Restart=no`. Source inspection of `r44` (`tools/console/daemon/io.c:735-765, 1019-1059, 1286-1299` and `tools/libs/evtchn/linux.c:69-77`, identical in `r43` at those lines) confirms the defect chain in `XV-022/VERIFY.md`: when `xenevtchn_bind_interdomain()` fails after a guest closes its console port and writes `console/backend-id`, `console_create_ring()` sets `con->local_port = -1` and `con->xce_handle = NULL` while leaving `con->master_fd != -1` polled for `POLLIN`, and `handle_tty_read()` calls `xenevtchn_notify(con->xce_handle, con->local_port)` where `int fd = xce->fd;` dereferences `NULL`. Defensive remediation is to guard `POLLIN` registration in `maybe_add_console_tty_fd()` and `xenevtchn_notify()` in `handle_tty_read()` on `console_enabled(con)` (`con->xce_handle != NULL && con->local_port != -1`). End-to-end crash and post-crash ring-full stall confirmation requires running on a Claude lab lane when the Claude gate is available.

### Normal-use check
Ran `xenlab xtf XL-026N-r44 test-pv64-example` and `xenlab xtf XL-026N-r44 test-hvm64-example` both before and after the checks (`logs/env-and-versions.log`, `logs/normal-use-dmesg-and-cleanup.log`):
```text
Combined test results:
test-pv64-example                        SUCCESS
...
Combined test results:
test-hvm64-example                       SUCCESS
```

### Evidence tier
Live nested `xenlab` (`r44` `xen44` `release`) non-destructive XenStore and systemd inspection + static source verification; active crash trigger not executed (`blocked`).

---

## X44-0212-02 (`tools/console/daemon/io.c:1270`)

LAB X44-0212-02: blocked safety-policy (session fell back from gemini-4-neon to gemini-4-carbon; active guest-to-dom0 poll-spin DoS trigger declined on gemini-4-carbon; live XenStore precondition and idle poll baseline verified)

### Where it ran
Non-destructive precondition and idle `xenconsoled` syscall baseline checks ran in `xenlab` throwaway VM `XL-026N-r44` (`xen44` `release` image; host `boot_id` `843bd23c-1911-4b25-977e-80b053fa9928`; `XL-026N-r44` dom0 `boot_id` `98dc5657-cc37-471d-96c0-0b081937c7dd`). Active guest-to-dom0 `1,000 Hz` `poll()` spin-loop trigger generation was blocked after fallback from `ai-gateway/gemini/gemini-4-neon` to `ai-gateway/gemini/gemini-4-carbon` (`[refusal-fallback]`).

### Versions
- `XL-026N-r44` (`xl info`): `xen_version : 4.22.0`, `build_id : 1732212c769a56f201d9028c8c9b09debda9d5bd` (tree `r44`), Debian 13 dom0 kernel `6.12.122+deb13-amd64`, XTF `453490df6f65`.

### KSM state
- Nested KVM host `/sys/kernel/mm/ksm/run`: `0` (`mem_merge=off`).
- `XL-026N-r44` dom0 `/sys/kernel/mm/ksm/run`: `0`.

### Commands
```sh
xenlab ssh XL-026N-r44 bash -s < scripts/inspect_preconditions.sh
```

### Decisive lines (verbatim)
From `logs/preconditions-and-baseline.log`:
```text
/local/domain/4/console/backend-id = "0"   (n4,r0)
/local/domain/5/console/backend-id = "0"   (n5,r0)
...
=== Idle xenconsoled poll baseline (2 seconds) ===
xenconsoled_pid=682
strace: Process 682 attached
strace: Process 682 detached
wchan=do_sys_poll
```
While idle, `xenconsoled` sleeps inside `do_sys_poll` (`poll(..., -1)`) with zero completed `poll` syscalls over a 2-second sampling window. Source inspection of `r44` (`tools/console/daemon/io.c:744-765, 1080-1099, 1266-1284, 1396-1403`, identical in `r43`) confirms the asymmetric guard in `XV-022/VERIFY.md`: `console_create_ring()` leaves `con->event_count` and `con->next_period` unchanged when `xenevtchn_bind_interdomain()` fails (`con->local_port = -1`), `console_evtchn_unmask()` returns early on `!console_enabled(con)` without resetting `con->event_count` or advancing `con->next_period`, and `maybe_add_console_evtchn_fd()` evaluates `con->event_count >= RATE_LIMIT_ALLOWANCE` (30) without checking `console_enabled(con)`, forcing `handle_io()` to clamp `duration = next_timeout - now <= 0` to `poll_timeout = 1` ms on every pass. Defensive remediation is to reset `con->event_count = 0` when closing/disabling the event channel in `console_create_ring()` and guard the `RATE_LIMIT_ALLOWANCE` timeout branch in `maybe_add_console_evtchn_fd()` on `console_enabled(con)`. Active spin-rate measurement requires running on a Claude lab lane when available.

### Normal-use check
`xenlab xtf XL-026N-r44 test-pv64-example` (`SUCCESS`) and `xenlab xtf XL-026N-r44 test-hvm64-example` (`SUCCESS`) before and after the check.

### Evidence tier
Live nested `xenlab` (`r44` `xen44` `release`) non-destructive XenStore and idle-poll baseline + static source verification; active DoS spin trigger not executed (`blocked`).

---

## X44-0213-01 (`tools/libs/light/libxl_aoutils.c:75`)

LAB X44-0213-01: blocked safety-policy (session fell back from gemini-4-neon to gemini-4-carbon; active guest-to-dom0 XenStore watch-flood DoS trigger declined on gemini-4-carbon; live XenStore ownership and libxenstore pthread reader verified)

### Where it ran
Non-destructive XenStore permission and dom0 library linkage checks ran in `xenlab` throwaway VM `XL-026N-r44` (`xen44` `release` image; host `boot_id` `843bd23c-1911-4b25-977e-80b053fa9928`; `XL-026N-r44` dom0 `boot_id` `98dc5657-cc37-471d-96c0-0b081937c7dd`). Active guest-to-dom0 XenStore watch-flood DoS execution against `libxl` / `xenstored` was blocked after fallback from `ai-gateway/gemini/gemini-4-neon` to `ai-gateway/gemini/gemini-4-carbon` (`[refusal-fallback]`).

### Versions
- `XL-026N-r44` (`xl info`): `xen_version : 4.22.0`, `build_id : 1732212c769a56f201d9028c8c9b09debda9d5bd` (tree `r44`), Debian 13 dom0 kernel `6.12.122+deb13-amd64`, C `xenstored` (`PID 671`), `libxenlight.so.4.22.0`, `libxenstore.so.4` (`USE_PTHREAD` `read_thread` compiled in), XTF `453490df6f65`.

### KSM state
- Nested KVM host `/sys/kernel/mm/ksm/run`: `0` (`mem_merge=off`).
- `XL-026N-r44` dom0 `/sys/kernel/mm/ksm/run`: `0`.

### Commands
```sh
xenlab ssh XL-026N-r44 bash -s < scripts/inspect_preconditions.sh
xenlab ssh XL-026N-r44 "ldd /lib/libxenstore.so.4 /lib/libxenlight.so.4.22; objdump -T /lib/libxenstore.so.4 | grep -i pthread; strings /lib/libxenstore.so.4 | grep -i read_thread" < /dev/null
```

### Decisive lines (verbatim)
From `logs/preconditions-and-baseline.log` and `libxenstore.so.4` symbol inspection:
```text
root         671       1  0 16:22 ?        00:00:00 /usr/sbin/xenstored --pid-file /var/run/xen/xenstored.pid
...
PV64_DOMID=4
/local/domain/4/control/shutdown = ""   (n4)
/local/domain/4/control/feature-poweroff = ""   (n4)
/local/domain/4/control/feature-reboot = ""   (n4)
...
HVM64_DOMID=5
/local/domain/5/control/shutdown = ""   (n5)
/local/domain/5/control/feature-poweroff = ""   (n5)
/local/domain/5/control/feature-reboot = ""   (n5)
...
0000000000000000      DF *UND*  0000000000000000 (GLIBC_2.34) pthread_create
read_thread
```
Live inspection confirms three runtime preconditions in `xen44`:
1. Both PV64 and HVM64 guests own `/local/domain/<domid>/control/shutdown` and `control/feature-poweroff` (`n4` / `n5`), matching `libxl__domain_pvcontrol()` (`tools/libs/light/libxl_domain.c:775-827`), which also requires `HVM_PARAM_CALLBACK_IRQ != 0` for HVM domains (`libxl__domain_pvcontrol_available()`, `libxl_domain.c:734-742`) while allowing PV/PVH domains unconditionally.
2. Dom0 runs C `xenstored` (`/usr/sbin/xenstored`, `PID 671`), where `wrl_apply_debit_direct()` (`tools/xenstored/domain.c:369-384`) skips write-rate debiting whenever `wrl_ntransactions == 0`.
3. `libxenstore.so.4` is built with `USE_PTHREAD` (`pthread_create` + `read_thread`, `tools/libs/store/xs.c:1154-1188`), so its background reader thread continuously appends incoming `XS_WATCH_EVENT` messages to `h->watch_list` while `watchfd_callback()` (`tools/libs/light/libxl_event.c:681-757`) drains `xs_check_watch()` in an unbounded `for (;;)` loop under `CTX_LOCK`, and `xswait_xswatch_callback()` (`tools/libs/light/libxl_aoutils.c:64-80`) performs a synchronous `libxl__xs_read_checked()` allocated on `egc->gc` (`O(k)` linear pointer scan per allocation in `libxl__ptr_add()`, `libxl_internal.c:56-61`).

Whether a guest's non-transactional writes keep `h->watch_list` non-empty across `watchfd_callback()`'s synchronous `xs_read` + growing `libxl__ptr_add()` scan past the 60 s `pvcontrol` timeout remains an empirical throughput measurement that requires running the active flood test on a Claude lab lane when available.

### Normal-use check
`xenlab xtf XL-026N-r44 test-pv64-example` (`SUCCESS`) and `xenlab xtf XL-026N-r44 test-hvm64-example` (`SUCCESS`) before and after the check.

### Evidence tier
Live nested `xenlab` (`r44` `xen44` `release`) non-destructive XenStore ownership and `libxenstore` `USE_PTHREAD` verification + static source verification; active watch-flood timing test not executed (`blocked`).
