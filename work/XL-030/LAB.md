# XL-030 Lab Verification Report

Skills loaded: `clear-human-communication`, `qubes-description-quality` (2026-12-21T15:08Z).

---

## V-024-01 (`tools/libs/light/libxl_qmp.c:1590` in `r44`, `:1516` in `r43`)

LAB V-024-01: reproduced

### Summary
`qmp_ev_callback_readable()` loops on `read()` until `EWOULDBLOCK` (`libxl_qmp.c:1590-1643` in `r44`, `:1516-1590` in `r43`) while `qmp_ev_handle_message()` ignores `LIBXL__QMP_MESSAGE_TYPE_EVENT` in every QMP state (`:1837-1839` in `r44`, `:1784-1786` in `r43`) without freeing the parsed `libxl__json_object` from `ao->gc`.

On both `r44` (Xen `4.22.0`) and `r43` (Xen `4.19.6-9`), streaming 15-byte `{"event":"X"}\r\n` messages on a paused HVM64 domain's `/var/run/xen/qmp-libxl-<domid>` socket reproduced every predicted effect 3/3 times:

1. `qmp_ev_callback_readable()` stayed inside its read/parse loop for the full 20 s stream without returning to `poll()`, preventing the 10 s `LIBXL_QMP_CMD_TIMEOUT` timer from firing until the server stopped sending and `read()` returned `EAGAIN`.
2. A second thread sharing the same `libxl_ctx` (`libxl_event_check()`, matching `libvirtd`'s shared `cfg->ctx`) blocked on `CTX_LOCK` (`pthread_mutex_lock`) for 18.48-18.95 s, compared to 0.000 s against a silent QMP server.
3. Process `VmRSS` climbed monotonically by ~15.7-16.2 MiB for ~780-810 KiB of QMP event bytes (~20x amplification retained in `ao->gc`).
4. Per-second event ingestion fell from ~12,500-13,100 events/s in second 1 to ~1,092-1,638 events/s by seconds 14-20, confirming compounding with `X44-0231-01` (`libxl__ptr_add` linear scan from index 0, `libxl_internal.c:56-61`).
5. The same stall reproduced on unmodified shipped `xl -vvv list -l <domid>` and in the `qmp_state_connecting` state before any QMP greeting was sent.

### Where it ran
1. Nested KVM lab host (`boot_id` `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`) running throwaway `xenlab` VMs:
   - `XL-030-r44` (`xen44` `release` image, dom0 `boot_id` `2b99d363-d219-4b7b-ab60-a2b168b86bdc`).
   - `XL-030-r43` (`xen43` `release` image, dom0 `boot_id` `a2ab5aa0-0a9c-4d76-b4b6-bd19a5ad2546`).
2. Read-only package check on bare-metal Qubes OS 4.3.2 dom0 (`boot_id` `e9a577f1-113b-43c8-89f9-a1968ce39ff8`) to confirm shipped `r43` package versions and `libyajl` linkage. No active test ran on bare metal.
3. Kit differences vs Qubes OS:
   - `xenlab` runs Xen nested under KVM with a Debian 13.8 PV64 dom0 (`xl` and `libxenlight.so` built with GCC 14.2.0 and linked against `libyajl.so.2`) rather than Qubes OS Fedora 41 dom0 (`libvirtd`, `qubesd`, GCC 14.3.1, and per-HVM Linux stub domains connected through `vchan-socket-proxy`).
   - Instead of a modified Linux stub domain forwarding bytes over `vchan-socket-proxy`, `scripts/mock_qmp_server.py` served the domain's `/var/run/xen/qmp-libxl-<domid>` Unix socket directly.
   - Instead of `libvirtd`, `scripts/test_qmp_ctxlock.c` opened one shared `libxl_ctx` across two threads (Thread 1 calling `libxl_retrieve_domain_configuration()`, Thread 2 calling `libxl_event_check()` to measure `CTX_LOCK` contention), and unmodified `xl -vvv list -l <domid>` exercised the shipped CLI path.
   - Neither `r44` nor `r43` carries any Qubes patch touching `libxl_qmp.c` or `libxl_internal.c`. Both `xenlab` images and bare-metal Qubes OS 4.3.2 link `libxenlight` against `libyajl.so.2`.

### Versions
- `XL-030-r44` (`logs/r44/versions.log`, `logs/r44-xl-dmesg.log`):
  - `xl info`: `xen_version : 4.22.0`, `xen_scheduler : credit2`, `virt_caps : pv hvm hap gnttab-v1`, `build_id : 4d65352013e26a85327393fa0e6cd257e0600d1b` (`RELEASE-4.22.0` + 64 `qubes-vmm-xen` `main` `9b0525df4bcc` patches; installed from source via `make install-tools`, so `rpm -q xen-hypervisor` is N/A on Debian 13.8 dom0).
  - `/usr/lib/libxenlight.so.4.22.0` (`BuildID[sha1]=002d6af748973804371f205f6251970610e9da36`, not stripped, linked against `libyajl.so.2`).
  - dom0 kernel `6.12.122+deb13-amd64`, `gcc (Debian 14.2.0-19) 14.2.0`, `GNU gdb (Debian 16.3-1) 16.3`, `Python 3.13.5`, XTF `453490df6f65`.
- `XL-030-r43` (`logs/r43/versions.log`, `logs/r43-xl-dmesg.log`):
  - `xl info`: `xen_version : 4.19.6`, `xen_scheduler : credit2`, `virt_caps : pv hvm hap gnttab-v1`, `build_id : 2b40b081744b307f192b91d250575de2a446fa9b` (`RELEASE-4.19.6` + 84 `qubes-vmm-xen` `release4.3` `60777e871b5a` rel 9 patches; `rpm -q xen-hypervisor` N/A on Debian 13.8 dom0).
  - `/lib/libxenlight.so.4.19` linked against `libyajl.so.2`.
  - dom0 kernel `6.12.122+deb13-amd64`, `gcc (Debian 14.2.0-19) 14.2.0`, XTF `453490df6f65`.
- Bare-metal Qubes OS 4.3.2 read-only reference (`logs/cleanup-and-ref.log`):
  - `xen-hypervisor-4.19.6-9.fc41.x86_64`
  - `xen-libs-4.19.6-9.fc41.x86_64` (`/usr/lib64/libxenlight.so.4.19` linked against `libyajl.so.2`)
  - `libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64`

### KSM state
- Nested KVM lab host `/sys/kernel/mm/ksm/run`: `0` (and `xenlab` launches QEMU with `mem-merge=off`).
- `XL-030-r44` dom0 `/sys/kernel/mm/ksm/run`: `0`.
- `XL-030-r43` dom0 `/sys/kernel/mm/ksm/run`: `0`.
- Bare-metal Qubes OS 4.3.2 reference dom0 `/sys/kernel/mm/ksm/run`: `0`.

### Commands
Commands executed on the lab host for `r44` and `r43`:
```sh
xenlab start XL-030-r44 xen44 release
xenlab copy XL-030-r44 scripts/mock_qmp_server.py /root/mock_qmp_server.py
xenlab copy XL-030-r44 scripts/test_qmp_ctxlock.c /root/test_qmp_ctxlock.c
xenlab copy XL-030-r44 scripts/run_v024_01.sh /root/run_v024_01.sh
xenlab copy XL-030-r44 scripts/strace_qmp_loop.sh /root/strace_qmp_loop.sh
xenlab ssh XL-030-r44 "bash /root/run_v024_01.sh r44" < /dev/null
xenlab ssh XL-030-r44 "bash /root/strace_qmp_loop.sh r44" < /dev/null
xenlab dmesg XL-030-r44
xenlab stop XL-030-r44

xenlab start XL-030-r43 xen43 release
xenlab copy XL-030-r43 scripts/mock_qmp_server.py /root/mock_qmp_server.py
xenlab copy XL-030-r43 scripts/test_qmp_ctxlock.c /root/test_qmp_ctxlock.c
xenlab copy XL-030-r43 scripts/run_v024_01.sh /root/run_v024_01.sh
xenlab copy XL-030-r43 scripts/strace_qmp_loop.sh /root/strace_qmp_loop.sh
xenlab ssh XL-030-r43 "bash /root/run_v024_01.sh r43" < /dev/null
xenlab ssh XL-030-r43 "bash /root/strace_qmp_loop.sh r43" < /dev/null
xenlab dmesg XL-030-r43
xenlab stop XL-030-r43
```

Commands for another lane to verify a fix against this reproducer in `xenlab` (use `/usr/src/xen-4.19.6` and `xen43` for `r43`):
```sh
xenlab start <lane>-fix xen44 release
xenlab copy <lane>-fix fix.patch /root/fix.patch
xenlab ssh <lane>-fix "cd /usr/src/xen-4.22.0 && patch -p1 < /root/fix.patch && make -C tools/libs/light -j4 install && ldconfig" < /dev/null
xenlab copy <lane>-fix scripts/mock_qmp_server.py /root/mock_qmp_server.py
xenlab copy <lane>-fix scripts/test_qmp_ctxlock.c /root/test_qmp_ctxlock.c
xenlab copy <lane>-fix scripts/run_v024_01.sh /root/run_v024_01.sh
xenlab copy <lane>-fix scripts/strace_qmp_loop.sh /root/strace_qmp_loop.sh
xenlab ssh <lane>-fix "bash /root/run_v024_01.sh fix" < /dev/null
xenlab ssh <lane>-fix "bash /root/strace_qmp_loop.sh fix" < /dev/null
xenlab stop <lane>-fix
```
With a fix to `qmp_ev_callback_readable()` (bounding messages/reads per callback and freeing ignored event objects), the 20 s event stream should no longer exceed the 10 s `LIBXL_QMP_CMD_TIMEOUT` (`t1_elapsed_s <= ~10 s` with `t1_rc=-9` or protocol error), `t2_blocked_s` should stay near `0 s`, `VmRSS` growth should remain bounded, `strace` should show `poll()` interleaved between QMP reads, and the normal-use checks (`test-hvm64-example`, real QEMU `xl list -l` and `test_qmp_ctxlock` returning `rc=0`) must still pass.

### Results overview (controls vs 3x stream runs and variations)

| Tree | Case | Client | Thread 1 `rc` / elapsed | Thread 2 `CTX_LOCK` block | `VmRSS` init -> peak (delta) | Events sent (bytes) |
|---|---|---|---:|---:|---:|---:|
| `r44` | Real QEMU (normal use) | `xl list -l` | `0` / `0.015 s` | N/A | N/A | N/A |
| `r44` | Real QEMU (normal use) | harness | `0` / `0.005 s` | `0.000 s` | `3736 -> 4440 kB (+704 kB)` | N/A |
| `r44` | `ctrl_normal_mock` | harness | `0` / `0.004 s` | `0.000 s` | `3656 -> 4500 kB (+844 kB)` | 0 |
| `r44` | `ctrl_silent_harness` | harness | `-9` / `10.004 s` | `0.000 s` | `3668 -> 4312 kB (+644 kB)` | 0 |
| `r44` | `ctrl_silent_xl` | `xl -vvv` | `-9` / `10.022 s` | N/A | N/A | 0 |
| `r44` | `defect_stream_run1` (`gdb` at 13 s) | harness | `-9` / `20.634 s` | `18.634 s` | `3672 -> 19704 kB (+16032 kB)` | `52958` (`794370 B`) |
| `r44` | `defect_stream_run2` | harness | `-9` / `20.481 s` | `18.481 s` | `3688 -> 19620 kB (+15932 kB)` | `52412` (`786180 B`) |
| `r44` | `defect_stream_run3` | harness | `-9` / `20.898 s` | `18.897 s` | `3676 -> 19432 kB (+15756 kB)` | `52139` (`782085 B`) |
| `r44` | `defect_stream_xl` (`gdb` at 13 s) | `xl -vvv` | `-9` / `20.585 s` | N/A | `17764 kB` at 13 s | `52958` (`794370 B`) |
| `r44` | `defect_pregreeting` (`connecting`) | harness | `-9` / `20.564 s` | `18.564 s` | `3576 -> 19380 kB (+15804 kB)` | `51866` (`777990 B`) |
| `r43` | Real QEMU (normal use) | `xl list -l` | `0` / `0.012 s` | N/A | N/A | N/A |
| `r43` | Real QEMU (normal use) | harness | `0` / `0.004 s` | `0.000 s` | `3628 -> 4468 kB (+840 kB)` | N/A |
| `r43` | `ctrl_silent_harness` | harness | `-9` / `10.012 s` | `0.000 s` | `3732 -> 4444 kB (+712 kB)` | 0 |
| `r43` | `ctrl_silent_xl` | `xl -vvv` | `-9` / `10.021 s` | N/A | N/A | 0 |
| `r43` | `defect_stream_run1` (`gdb` at 13 s) | harness | `-9` / `20.614 s` | `18.614 s` | `3740 -> 19952 kB (+16212 kB)` | `54050` (`810750 B`) |
| `r43` | `defect_stream_run2` | harness | `-9` / `20.946 s` | `18.946 s` | `3688 -> 19384 kB (+15696 kB)` | `52139` (`782085 B`) |
| `r43` | `defect_stream_run3` | harness | `-9` / `20.702 s` | `18.702 s` | `3540 -> 19296 kB (+15756 kB)` | `51866` (`777990 B`) |
| `r43` | `defect_stream_xl` (`gdb` at 13 s) | `xl -vvv` | `-9` / `20.868 s` | N/A | `17820 kB` at 13 s | `54050` (`810750 B`) |
| `r43` | `defect_pregreeting` (`connecting`) | harness | `-9` / `20.617 s` | `18.617 s` | `3628 -> 19784 kB (+16156 kB)` | `53504` (`802560 B`) |

Note: `libxl` `rc = -9` is `ERROR_TIMEDOUT`; `libxl_event_check()` returns `-11` (`ERROR_NOT_READY`) when no event is queued. `xl list -l` ignores individual domain retrieve errors (`xl_info.c:579`), so its process exit code stays `0` while `stderr` logs `libxl__ao_complete: ... complete, rc=-9`.

### Decisive lines (verbatim)

#### 1. `r44` silent control (`logs/r44/ctrl_silent_harness.client.out`)
```text
HARNESS_START pid=1020 domid=3 init_VmRSS=3668kB init_VmData=408kB
THREAD1_START t=0.000s domid=3
MEM_SAMPLE t=0.00s VmRSS=3960kB VmData=25248kB
THREAD2_CALL_CTX_LOCK t=2.001s
THREAD2_DONE rc=-11 blocked_s=0.000 at_t=2.001s
MEM_SAMPLE t=2.01s VmRSS=4312kB VmData=25248kB
MEM_SAMPLE t=8.02s VmRSS=4312kB VmData=25248kB
THREAD1_DONE rc=-9 elapsed_s=10.004 at_t=10.004s
HARNESS_SUMMARY t1_rc=-9 t1_elapsed_s=10.004 t2_rc=-11 t2_blocked_s=0.000 init_VmRSS_kB=3668 peak_VmRSS_kB=4312 rss_growth_kB=644
```

#### 2. `r44` defect run 1: timeout overrun, `CTX_LOCK` stall, RSS growth, and throughput decay (`logs/r44/defect_stream_run1.{server.log,client.out,gdb.log}`)
```text
SERVER_STREAM_START duration=20.0s event_len=15 req_sndbuf=4096 actual_sndbuf=8192
SERVER_TICK t=1.03s bytes_total=188307 events_total=12553 delta_events=12553
SERVER_TICK t=2.03s bytes_total=270207 events_total=18013 delta_events=5460
SERVER_TICK t=5.01s bytes_total=417627 events_total=27841 delta_events=2730
SERVER_TICK t=10.05s bytes_total=581427 events_total=38761 delta_events=1638
SERVER_TICK t=20.00s bytes_total=794367 events_total=52957 delta_events=1092
SERVER_STREAM_STOP elapsed=20.183s bytes_total=794370 events_total=52958
SERVER_PEER_EOF elapsed=20.628s
```
```text
HARNESS_START pid=1042 domid=3 init_VmRSS=3672kB init_VmData=408kB
THREAD1_START t=0.000s domid=3
THREAD2_CALL_CTX_LOCK t=2.001s
MEM_SAMPLE t=2.00s VmRSS=9844kB VmData=30728kB
MEM_SAMPLE t=6.01s VmRSS=14400kB VmData=35284kB
MEM_SAMPLE t=10.02s VmRSS=16356kB VmData=37240kB
MEM_SAMPLE t=16.05s VmRSS=18484kB VmData=39368kB
MEM_SAMPLE t=20.06s VmRSS=19704kB VmData=40588kB
THREAD1_DONE rc=-9 elapsed_s=20.634 at_t=20.634s
THREAD2_DONE rc=-11 blocked_s=18.634 at_t=20.634s
HARNESS_SUMMARY t1_rc=-9 t1_elapsed_s=20.634 t2_rc=-11 t2_blocked_s=18.634 init_VmRSS_kB=3672 peak_VmRSS_kB=19704 rss_growth_kB=16032
```
`gdb` snapshot at `t = 13 s` (3 s past the 10 s `LIBXL_QMP_CMD_TIMEOUT`):
```text
--- GDB SNAPSHOT at t=13s (past 10s LIBXL_QMP_CMD_TIMEOUT) pid=1042 ---
VmRSS:	   17476 kB
Thread 3 (Thread 0x7f2e4a9fd6c0 (LWP 1045) "test_qmp_ctxloc"):
#0  0x00007f2e4b709e00 in libxl.ptr_add () from /lib/libxenlight.so.4.22
#1  0x00007f2e4b709f3a in libxl.zalloc () from /lib/libxenlight.so.4.22
#2  0x00007f2e4b70e253 in json_callback_string () from /lib/libxenlight.so.4.22
#3  0x00007f2e4b37ab79 in ?? () from /lib/x86_64-linux-gnu/libyajl.so.2
#4  0x00007f2e4b70f2ac in libxl.json_parse () from /lib/libxenlight.so.4.22
#5  0x00007f2e4b7184c3 in qmp_ev_fd_callback () from /lib/libxenlight.so.4.22
#6  0x00007f2e4b71b3ff in afterpoll_internal () from /lib/libxenlight.so.4.22
#7  0x00007f2e4b71b59a in eventloop_iteration () from /lib/libxenlight.so.4.22
#8  0x00007f2e4b71c9ac in libxl.ao_inprogress () from /lib/libxenlight.so.4.22
#9  0x00007f2e4b73aafe in libxl_retrieve_domain_configuration () from /lib/libxenlight.so.4.22
#10 0x0000560e64fa5690 in thread1_fn (arg=0x7ffffc7149f0) at /root/test_qmp_ctxlock.c:63

Thread 2 (Thread 0x7f2e4a1fc6c0 (LWP 1046) "test_qmp_ctxloc"):
#0  0x00007f2e4b54ba5b in ?? () from /lib/x86_64-linux-gnu/libc.so.6
#1  0x00007f2e4b551b99 in pthread_mutex_lock () from /lib/x86_64-linux-gnu/libc.so.6
#2  0x00007f2e4b71c242 in libxl_event_check () from /lib/libxenlight.so.4.22
#3  0x0000560e64fa596f in thread2_fn (arg=0x7ffffc7149f0) at /root/test_qmp_ctxlock.c:93
```
(In the `-O2` shared library, static `qmp_ev_callback_readable` and `qmp_ev_get_next_msg` are inlined into `qmp_ev_fd_callback`.)

#### 3. `r44` `strace` of unmodified `xl -vvv list -l` proving the unbounded `read()` loop (`logs/r44-strace-summary.log`, `logs/r44/strace_stream.trace`)
```text
15:15:58.659178 poll([{fd=15, events=POLLIN}, {fd=12, events=POLLIN}], 2, 9994) = 1 ([{fd=15, revents=POLLIN}]) <0.000050>
15:15:58.659301 poll([{fd=15, events=POLLIN}], 1, 0) = 1 ([{fd=15, revents=POLLIN}]) <0.000046>
15:15:58.659418 read(15, "{\"event\":\"X\"}\r\n{\"event\":\"X\"}\r\n{\""..., 4096) = 4096 <0.000060>
15:15:58.660330 read(15, "\"event\":\"X\"}\r\n{\"event\":\"X\"}\r\n{\"e"..., 12287) = 4031 <0.000059>
15:15:58.662508 read(15, "}\r\n{\"event\":\"X\"}\r\n{\"event\":\"X\"}\r"..., 12276) = 8190 <0.000074>
...
15:16:13.536559 read(15, "}\r\n{\"event\":\"X\"}\r\n{\"event\":\"X\"}\r"..., 12276) = 8190 <0.000083>
15:16:13.913978 read(15, "}\r\n{\"event\":\"X\"}\r\n{\"event\":\"X\"}\r"..., 12276) = 8190 <0.000327>
15:16:14.298749 read(15, "}\r\n", 12276) = 3 <0.000138>
15:16:14.299880 read(15, 0x55abe5eeaa90, 12288) = -1 EAGAIN (Resource temporarily unavailable) <0.000088>
15:16:14.300085 poll([{fd=15, events=POLLIN}, {fd=12, events=POLLIN}], 2, 0) = 0 (Timeout) <0.000037>
15:16:14.300854 close(15)               = 0 <0.000070>
```
Between `15:15:58.659301` and `15:16:14.300085` (15.641 s, past the 10 s timeout), `xl` performed 87 consecutive non-`EAGAIN` `read(15, ...)` calls with 0 intervening `poll()` calls. Immediately (0.2 ms) after `read(15, ...)` finally returned `EAGAIN`, `libxl` returned to `poll(..., 0)`, fired the overdue 10 s timeout (`rc=-9`), and closed fd 15.

#### 4. `r44` unmodified `xl` `gdb` snapshot at `t = 13 s` (`logs/r44/defect_stream_xl.gdb.log`)
```text
Name:	xl
State:	R (running)
VmRSS:	   17764 kB
#0  0x00007f6d5faf5e00 in libxl.ptr_add () from /lib/libxenlight.so.4.22
#1  0x00007f6d5faf5f91 in libxl.calloc () from /lib/libxenlight.so.4.22
#2  0x00007f6d5facade0 in flexarray_make () from /lib/libxenlight.so.4.22
#3  0x00007f6d5fafa162 in json_callback_start_map () from /lib/libxenlight.so.4.22
#4  0x00007f6d5fa87a97 in ?? () from /lib/x86_64-linux-gnu/libyajl.so.2
#5  0x00007f6d5fafb2ac in libxl.json_parse () from /lib/libxenlight.so.4.22
#6  0x00007f6d5fb044c3 in qmp_ev_fd_callback () from /lib/libxenlight.so.4.22
#10 0x00007f6d5fb26afe in libxl_retrieve_domain_configuration () from /lib/libxenlight.so.4.22
#11 0x00005606e020f22b in list_domains_details ()
```

#### 5. `r44` pre-greeting (`qmp_state_connecting`) variation (`logs/r44/defect_pregreeting.{client.out,client.err}`)
No `QEMU version:` log line appeared because no QMP greeting was sent, yet `EVENT` messages were accepted and retained in `ao->gc`:
```text
libxl: debug: libxl_qmp.c:1377:qmp_ev_lock_aquired: Domain 3:Connecting to /var/run/xen/qmp-libxl-3
libxl: debug: libxl_domain.c:2363:libxl_retrieve_domain_configuration: Domain 3:ao 0x7f36c0000b70: inprogress: poller=0x7f36c0000c10, flags=i
libxl: debug: libxl_qmp.c:1973:libxl__ev_qmp_dispose: Domain 3: ev 0x7f36c0000cd0
libxl: debug: libxl_event.c:2067:libxl__ao_complete: ao 0x7f36c0000b70: complete, rc=-9
HARNESS_SUMMARY t1_rc=-9 t1_elapsed_s=20.564 t2_rc=-11 t2_blocked_s=18.564 init_VmRSS_kB=3576 peak_VmRSS_kB=19380 rss_growth_kB=15804
```

#### 6. `r43` confirmation (`logs/r43-run-full.log`, `logs/r43-strace-summary.log`)
```text
HARNESS_SUMMARY t1_rc=-9 t1_elapsed_s=10.012 t2_rc=-11 t2_blocked_s=0.000 init_VmRSS_kB=3732 peak_VmRSS_kB=4444 rss_growth_kB=712
HARNESS_SUMMARY t1_rc=-9 t1_elapsed_s=20.614 t2_rc=-11 t2_blocked_s=18.614 init_VmRSS_kB=3740 peak_VmRSS_kB=19952 rss_growth_kB=16212
HARNESS_SUMMARY t1_rc=-9 t1_elapsed_s=20.946 t2_rc=-11 t2_blocked_s=18.946 init_VmRSS_kB=3688 peak_VmRSS_kB=19384 rss_growth_kB=15696
HARNESS_SUMMARY t1_rc=-9 t1_elapsed_s=20.702 t2_rc=-11 t2_blocked_s=18.702 init_VmRSS_kB=3540 peak_VmRSS_kB=19296 rss_growth_kB=15756
```
`r43` `strace` (`logs/r43-strace-summary.log`, `logs/r43/strace_stream.trace`): 88 consecutive non-`EAGAIN` `read(15, ...)` calls from `15:19:11.286631` to `15:19:26.914673` (15.629 s) with 0 intervening `poll()` calls, followed by `EAGAIN` at `15:19:26.915653`, `poll(..., 0) = 0 (Timeout)` at `15:19:26.915799`, and `close(15)` at `15:19:26.916623`.

Xen console logs (`logs/r44-xl-dmesg.log`, `logs/r43-xl-dmesg.log`, `logs/r44-serial.log`, `logs/r43-serial.log`) showed clean Xen boot and HVM domain lifecycle with no hypervisor errors or crashes.

### Normal-use check
On both `XL-030-r44` and `XL-030-r43` before substituting the stand-in QMP socket:
- `/opt/xtf/xtf-runner --results-mode=logfile test-hvm64-example` booted an HVM64 guest and printed `Test result: SUCCESS` (`logs/r44/normal-xtf-hvm64.log`, `logs/r43/normal-xtf-hvm64.log`).
- On a paused HVM64 domain backed by real `qemu-xen` (`qemu-system-i386`, `QEMU version: 9.1.0` on `r44`, `8.0.5` on `r43`), `xl list -l <domid>` returned the full domain JSON config in `0.015 s` (`r44`) and `0.012 s` (`r43`), and `test_qmp_ctxlock <domid>` completed with `rc=0` in `0.005 s` (`r44`) and `0.004 s` (`r43`) (`logs/r44/normal-real-qemu.log`, `logs/r43/normal-real-qemu.log`).

### Evidence tier
Live pre-fix reproduction on real `r44` (Xen `4.22.0`) and `r43` (Xen `4.19.6-9`) Xen + `libxenlight` + `xl` in KSM-free nested `xenlab` VMs, with a stand-in Unix-domain QMP server in place of a Qubes Linux stub domain + `vchan-socket-proxy` and a two-thread shared-`libxl_ctx` harness (plus unmodified `xl`) in place of `libvirtd`. Full Qubes `libvirtd` + Linux stub domain + `vchan-socket-proxy` end-to-end forwarding was not run because `xenlab` has no `libvirtd` or stub domains.
