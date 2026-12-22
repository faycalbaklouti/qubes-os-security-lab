# XL-029B Lab Verification Report

Skills loaded: `clear-human-communication`, `qubes-description-quality` `2026-12-22T04:58Z`.

Leads tested (from `R/XV-024/VERIFY.md` and `R/XF44-{0226,0229,0231}/FINDINGS.md`): `X44-0226-02`, `X44-0226-04`, `X44-0229-01`, `X44-0231-01`. All four are `libxl` dom0 toolstack defects present with identical logic in `r44` (Xen `4.22.0`) and `r43` (Xen `4.19.6`). This lane wrote no fix and queued no public submission.

## Shared environments, versions, and KSM state

1. **Nested KVM host (`aws`):** `hostname=xenlab`, `boot_id=843bd23c-1911-4b25-977e-80b053fa9928`, `/sys/kernel/mm/ksm/run=0` (`mem_merge=off` on every `xenlab` VM).
2. **`XL-029B-r44` (`xenlab` `xen44 release`, now stopped and deleted):**
   - `dom0_hostname=xen44`, `dom0_boot_id=2234e2ef-0b24-4225-aab0-7ef2db467a22`, `dom0_ksm=0` (`logs/r44-run-info.txt`, `logs/r44-probe.log`).
   - `image_sha512=78fc8a0fd36dd1abaf5d5319fa665cb21c7ac60141dcaaa7d0ea496e3f26d6d667fa7968b35e0361836481f7e69e9388bdd389bd11ac7c4a7921d5bab0e159f3`.
   - `xl info`: `xen_version : 4.22.0`, `xen_scheduler : credit2`, `virt_caps : pv hvm hap gnttab-v1`, `nr_cpus : 4`, `total_memory : 8191`, `cpu_mhz : 2999.954`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, `build_id : 1732212c769a56f201d9028c8c9b09debda9d5bd`.
   - `dom0` OS/kernel: Debian 13.8, `Linux xen44 6.12.122+deb13-amd64 #1 SMP PREEMPT_DYNAMIC Debian 6.12.122-1 (2026-12-15) x86_64`; `libxenlight.so.4.22.0` (built from `r44`, linked against `libyajl.so.2`, not stripped); `rpm -q xen-hypervisor`: N/A (installed via `make install-tools`).
3. **`XL-029B-r43` (`xenlab` `xen43 release`, now stopped and deleted):**
   - `dom0_hostname=xen43`, `dom0_boot_id=6f18cb68-68d3-40e8-8dec-c614a727c005`, `dom0_ksm=0` (`logs/r43-run-info.txt`, `logs/r43-parity.log`).
   - `image_sha512=6cc2b0cfaabb7ea9cc74bddde5440e81f9f60d24d671984ce773722687f448a477429def91ddf524d2cd0f7807da4fc6f18e4d322248d2cd8e06e29305c907bd`.
   - `xl info`: `xen_version : 4.19.6`, `xen_scheduler : credit2`, `virt_caps : pv hvm hap gnttab-v1`, `nr_cpus : 4`, `total_memory : 8191`, `cpu_mhz : 2999.952`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, `build_id : 0197736936f768bd466f80b4a49c0c845a8c27c2`.
   - `libxenlight.so.4.19` (built from `r43`, linked against `libyajl.so.2`); `rpm -q xen-hypervisor`: N/A.
4. **Bare-metal Qubes OS 4.3.2 (`perf2bm`, used under `/root/e2e/LOCK` for the timing-sensitive `X44-0226-02` run, cleaned up and lock released):**
   - `hostname=dom0`, `boot_id=e9a577f1-113b-43c8-89f9-a1968ce39ff8`, `/sys/kernel/mm/ksm/run=0`.
   - `rpm -q`: `xen-hypervisor-4.19.6-9.fc41.x86_64`, `xen-libs-4.19.6-9.fc41.x86_64`, `xen-runtime-4.19.6-9.fc41.x86_64`, `libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64`, `qubes-core-dom0-4.3.53-1.fc41.noarch`.
   - `xl info`: `xen_version : 4.19.6`, `virt_caps : pv hvm hvm_directio pv_directio hap iommu_hap_pt_share vmtrace gnttab-v1`, `nr_cpus : 6`, `total_memory : 32658`, `cpu_mhz : 3504`, `cc_compiler : gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)`, `build_id : 893686539984cf2275dd415f89754cb2c87dede0`.
5. **Kit differences vs Qubes OS:** `xenlab` runs Xen nested under KVM on Debian 13.8 dom0 (`gcc 14.2.0`, `xl`/`libxl` without `libvirtd`/`qubesd` or Linux stub domains, `qemu-xen` in dom0, no IOMMU). For `libvirtd`'s shared `cfg->ctx`, our C/Python harnesses allocate one shared `libxl_ctx` across two threads (Thread 1 runs the target `libxl` API; Thread 2 calls `libxl_event_check()` to measure `CTX_LOCK` contention), and `X44-0231-01` uses a local Unix-socket stand-in QMP server instead of a modified Linux stub domain over `vchan-socket-proxy`. None of the four target `libxl` source files carries Qubes-specific changes that alter these code paths except Qubes patch `0610` (`dm_dsps` in `libxl_dom_suspend.c`, which adds a second leaked fd/port for HVM stub domains under `X44-0226-04`).

---

## X44-0226-02 (`tools/libs/light/libxl_dom_suspend.c:306` with `libxl_event.c:904`, duplicate `X44-0229-02`)

LAB X44-0226-02: reproduced

### Summary of observations
`domain_suspend_common_wait_guest_evtchn()` calls `libxl__ev_evtchn_wait()` (which calls `xenevtchn_unmask()`) before `suspend_common_wait_guest_check()`, inside `evtchn_fd_callback()`'s unbounded `for (;;)` loop under `CTX_LOCK`.

- **Bare-metal Qubes OS 4.3.2 (`perf2bm`, `xen-libs-4.19.6-9.fc41`, KSM=0, no nested KVM preemption):** With an unprivileged PV64 XTF guest (`test-pv64-xl029b`) publishing an unbound port in `device/suspend/event-channel` and looping `EVTCHNOP_send` for 75 s, and the `libxl` caller (`scripts/bm_suspend_test.py`) running on CPU 0 (matching the `evtchn:python3` `xen-dyn-lateeoi` IRQ CPU, ~92k-94k IRQs/s), all 6 runs exceeded the 60 s `guest_timeout` (`XTL_INFO` runs: **`75.000 s` (`t2_block_s=16.397 s`)**, **`75.000 s` (`t2_block_s=72.000 s`, zero breakouts over the entire 75 s spin)**, and **`60.877 s` (`t2_block_s=0.749 s`)**; `XTL_DEBUG` runs: `60.202 s`, `63.405 s`, `60.462 s`). In the two 75.000 s runs, `guest did not suspend, timed out` fired only at the instant the guest stopped sending.
- **`r44` nested `xenlab` (`XL-029B-r44`, Xen `4.22.0`):** When co-located on the live `evtchn:libxl_suspend_h` IRQ CPU (`CPU2`, ~97k-116k IRQs/s, `99.8%` CPU), all 3 PV64 `XTL_INFO` runs exceeded 60 s (**`60.484 s`**, **`74.131 s` (`+14.13 s` past timeout)**, **`60.109 s`**), and a mid-run `gdb` snapshot caught Thread 1 directly inside `xenevtchn_unmask <- libxl__ev_evtchn_wait <- domain_suspend_common_wait_guest_evtchn <- evtchn_fd_callback <- afterpoll_internal <- libxl_domain_suspend_only`.
- **Important scheduling nuance observed:** In Linux 6.12 dom0, `/dev/xen/evtchn` binds the new event channel IRQ (`xen-dyn-lateeoi`) to one dom0 CPU (CPU 0 on `perf2bm`, CPU 2 on `XL-029B-r44`). When `libxl` runs on a different CPU than the evtchn IRQ (forcing a cross-CPU IPI on each unmask), or when nested L1 KVM preempts the guest vCPU for >10 us, `libxl__fd_poll_recheck()` (`poll(..., 1, 0)`) occasionally wins the race and returns `0`, letting the 60 s timer fire (`60.000-60.147 s`, `t2_block_s=0.000-0.891 s`, while still burning ~97-99.8% dom0 CPU at ~50k-120k domctls/s, and producing 3,014,913 debug log lines / 438 MB in 60 s if `XTL_DEBUG` is enabled). When `libxl` runs on the same CPU as the evtchn IRQ (default CPU 0 on bare-metal Qubes dom0), `EVTCHNOP_unmask` triggers synchronous upcall delivery before `write()` returns, starving `CTX_LOCK` and the 60 s timeout for the full spin duration.

### Where it ran, versions, and KSM state
- `XL-029B-r44` (`xen44 release`, `dom0_boot_id=2234e2ef-0b24-4225-aab0-7ef2db467a22`, `dom0_ksm=0`, outer `aws` `ksm=0`, `mem_merge=off`): `logs/r44-x44-0226-02.log`, `logs/r44-x44-0226-02-cpu0.log`, `logs/r44-x44-0226-02-irqcpu.log`, `logs/r44-x44-0226-02-gdb-midrun.log`.
- Bare-metal Qubes OS 4.3.2 `perf2bm` (`boot_id=e9a577f1-113b-43c8-89f9-a1968ce39ff8`, `ksm=0`, `xen-hypervisor-4.19.6-9.fc41`, `xen-libs-4.19.6-9.fc41`): `logs/perf2bm-0226-02.log`, `logs/perf2bm-0226-02-cpu0.log`.

### Commands
Commands run on `XL-029B-r44`:
```sh
xenlab start XL-029B-r44 xen44 release
xenlab copy XL-029B-r44 scripts/xtf_xl029b /opt/xtf/tests/
xenlab ssh XL-029B-r44 "rm -rf /opt/xtf/tests/xl029b && mv /opt/xtf/tests/xtf_xl029b /opt/xtf/tests/xl029b && make -C /opt/xtf -j4" < /dev/null
xenlab copy XL-029B-r44 scripts/libxl_suspend_harness.c /root/libxl_suspend_harness.c
xenlab copy XL-029B-r44 scripts/run_x44_0226_02.sh /root/run_x44_0226_02.sh
xenlab copy XL-029B-r44 scripts/run_x44_0226_02_r44_irqcpu.sh /root/run_x44_0226_02_r44_irqcpu.sh
xenlab ssh XL-029B-r44 "bash /root/run_x44_0226_02.sh r44" < /dev/null
xenlab ssh XL-029B-r44 "bash /root/run_x44_0226_02_r44_irqcpu.sh r44" < /dev/null
```
Bare-metal `perf2bm` check (under `flock -x /root/e2e/LOCK`):
```sh
xl create -p -e /tmp/xl029b_bm/guest.cfg
xenstore-write /local/domain/$DOMID/data/mode evtchn-spin
xenstore-write /local/domain/$DOMID/data/spin_sec 75
xenstore-write /local/domain/$DOMID/data/tsc_mhz 3504
xl unpause $DOMID
taskset -c 0 python3 /tmp/xl029b_bm/bm_suspend_test.py $DOMID INFO 3.0
```
Commands for another lane to verify a fix on `xen44` (replace `/usr/src/xen-4.22.0` with `/usr/src/xen-4.19.6` on `xen43`):
```sh
xenlab start <lane>-fix xen44 release
xenlab copy <lane>-fix fix.patch /root/fix.patch
xenlab ssh <lane>-fix "cd /usr/src/xen-4.22.0 && patch -p1 < /root/fix.patch && make -C tools/libs/light -j4 install && ldconfig" < /dev/null
xenlab copy <lane>-fix scripts/xtf_xl029b /opt/xtf/tests/
xenlab ssh <lane>-fix "rm -rf /opt/xtf/tests/xl029b && mv /opt/xtf/tests/xtf_xl029b /opt/xtf/tests/xl029b && make -C /opt/xtf -j4" < /dev/null
xenlab copy <lane>-fix scripts/libxl_suspend_harness.c /root/libxl_suspend_harness.c
xenlab copy <lane>-fix scripts/run_x44_0226_02_r44_irqcpu.sh /root/run_x44_0226_02_r44_irqcpu.sh
xenlab ssh <lane>-fix "gcc -O2 -g -Wall -Wextra -o /root/libxl_suspend_harness /root/libxl_suspend_harness.c -lxenlight -lxentoollog -lpthread && bash /root/run_x44_0226_02_r44_irqcpu.sh fix" < /dev/null
xenlab stop <lane>-fix
```
Expected post-fix result: `t1_elapsed_s` stays at `~60.0 s` (`t1_rc=-8`, `guest did not suspend, timed out`) even during the 75 s spin on the evtchn IRQ CPU, `t2_block_s` stays near `0.000 s`, and normal-use evtchn suspend still returns `t1_rc=0` in `<0.1 s`.

### Decisive lines (verbatim)
Bare-metal Qubes OS 4.3.2 (`logs/perf2bm-0226-02-cpu0.log`):
```text
bm_hostname=dom0 bm_boot_id=e9a577f1-113b-43c8-89f9-a1968ce39ff8 bm_ksm=0
bm_cpu_mhz=3504
xen-hypervisor-4.19.6-9.fc41.x86_64
xen-libs-4.19.6-9.fc41.x86_64
=== BM CASE bm_cpu0_info_run1 domid=1038 state=ready:3 ===
 198:     460751          0          0          0          0          0 xen-dyn-lateeoi     -event     evtchn:python3
1397706 1397706   0 96.6       00:05 Rl   python3
BM_SUSPEND_RESULT domid=1038 lvl=INFO t1_rc=-8 t1_elapsed_s=75.000 t2_rc=-11 t2_block_s=16.397
[1397706] libxl: error: libxl_dom_suspend.c:469:suspend_common_wait_guest_timeout: Domain 1038:guest did not suspend, timed out
=== BM CASE bm_cpu0_info_run2 domid=1039 state=ready:3 ===
 198:     462409          0          0          0          0          0 xen-dyn-lateeoi     -event     evtchn:python3
BM_SUSPEND_RESULT domid=1039 lvl=INFO t1_rc=-8 t1_elapsed_s=75.000 t2_rc=-11 t2_block_s=72.000
[1397731] libxl: error: libxl_dom_suspend.c:469:suspend_common_wait_guest_timeout: Domain 1039:guest did not suspend, timed out
=== BM CASE bm_cpu0_info_run3 domid=1040 state=ready:3 ===
BM_SUSPEND_RESULT domid=1040 lvl=INFO t1_rc=-8 t1_elapsed_s=60.877 t2_rc=-11 t2_block_s=0.749
```

`r44` (`XL-029B-r44`, `logs/r44-x44-0226-02-irqcpu.log` and `logs/r44-x44-0226-02-gdb-midrun.log`):
```text
=== r44 PV64 X44-0226-02 IRQ-CPU run1 (75s spin, XTL_INFO) ===
guest_domid=77 state=ready:3 evtchn=3
detected_irq_cpu=2 pinned_guest_cpu=3
SUSPEND_RESULT domid=77 t1_rc=-8 t1_elapsed_s=60.484 t2_rc=-11 t2_block_s=0.067 rss_init_kb=3668 rss_peak_kb=4360 rss_delta_kb=692 lock_fds_before=0 lock_fds_after=1
=== r44 PV64 X44-0226-02 IRQ-CPU run2 (75s spin, XTL_INFO) ===
guest_domid=78 state=ready:3 evtchn=3
detected_irq_cpu=2 pinned_guest_cpu=3
SUSPEND_RESULT domid=78 t1_rc=-8 t1_elapsed_s=74.131 t2_rc=-11 t2_block_s=1.011 rss_init_kb=3636 rss_peak_kb=4384 rss_delta_kb=748 lock_fds_before=0 lock_fds_after=1
=== r44 PV64 X44-0226-02 IRQ-CPU run3 (75s spin, XTL_INFO) ===
guest_domid=79 state=ready:3 evtchn=3
detected_irq_cpu=2 pinned_guest_cpu=3
SUSPEND_RESULT domid=79 t1_rc=-8 t1_elapsed_s=60.109 t2_rc=-11 t2_block_s=1.113 rss_init_kb=3712 rss_peak_kb=4284 rss_delta_kb=572 lock_fds_before=0 lock_fds_after=1
```
Mid-run `gdb` backtrace during `r44` `run2` (`logs/r44-x44-0226-02-gdb-midrun.log`):
```text
  18818   18818   2 99.8       00:25 Rl   libxl_suspend_h
 69:          1          0    2899338          0  xen-dyn-lateeoi    -event     evtchn:libxl_suspend_h
#3  0x00007f695de2f5f6 in write () from /lib/x86_64-linux-gnu/libc.so.6
#4  0x00007f695dd2753a in xenevtchn_unmask () from /lib/libxenevtchn.so.1
#5  0x00007f695df89345 in libxl.ev_evtchn_wait () from /lib/libxenlight.so.4.22
#6  0x00007f695df8e9a2 in domain_suspend_common_wait_guest_evtchn () from /lib/libxenlight.so.4.22
#7  0x00007f695df89ce6 in evtchn_fd_callback () from /lib/libxenlight.so.4.22
#8  0x00007f695df8a3ff in afterpoll_internal () from /lib/libxenlight.so.4.22
#11 0x00007f695dfa78a0 in libxl_domain_suspend_only () from /lib/libxenlight.so.4.22
```

### Normal-use check
From `logs/r44-x44-0226-02.log` on `XL-029B-r44` (`ctrl_normal_suspend` and `ctrl_silent_timeout`), plus stock XTF `test-pv64-example` and `test-hvm64-example` (`SUCCESS` in `logs/r44-probe.log` and `logs/r44-x44-0231-01-single400k.log`):
```text
=== CASE ctrl_normal_suspend ===
guest_domid=38 state=ready:1:5 evtchn=5
SUSPEND_RESULT domid=38 t1_rc=0 t1_elapsed_s=0.004 t2_rc=-11 t2_block_s=0.000 rss_init_kb=3700 rss_peak_kb=3920 rss_delta_kb=220 lock_fds_before=0 lock_fds_after=1
=== CASE ctrl_silent_timeout ===
guest_domid=39 state=ready:5 evtchn=5
SUSPEND_RESULT domid=39 t1_rc=-8 t1_elapsed_s=60.061 t2_rc=-11 t2_block_s=0.000 rss_init_kb=3652 rss_peak_kb=4320 rss_delta_kb=668 lock_fds_before=0 lock_fds_after=1
2026-12-22 04:13:51 UTC libxl: error: libxl_dom_suspend.c:462:suspend_common_wait_guest_timeout: Domain 39:guest did not suspend, timed out
```

### Evidence tier
Live pre-fix observation on real shipped `libxenlight.so.4.22.0` (`r44`, nested `xenlab`) and real bare-metal Qubes OS 4.3.2 `libxenlight.so.4.19.0` (`perf2bm`, `xen-hypervisor-4.19.6-9.fc41`, `xen-libs-4.19.6-9.fc41`), using standalone two-thread `libxl` harnesses in place of `virtxend`/`libvirtd`.

---

## X44-0226-04 (`tools/libs/light/libxl_dom_suspend.c:118`)

LAB X44-0226-04: reproduced

### Summary of observations
`libxl__domain_suspend_dispose()` cancels the wait via `libxl__ev_evtchn_cancel()` without calling `xc_suspend_evtchn_release()`. On both `r44` (`XL-029B-r44`, 3/3 runs) and `r43` (`XL-029B-r43`, 1/1 parity run):

1. **Part A (`libxl_domain_suspend_only()` + `libxl_domain_resume()` on a persistent `libxl_ctx`, 5 cycles per run, 3/3 on `r44` + 1/1 on `r43`):** Each suspend/resume cycle leaked exactly **+1 open `/run/xen/suspend-evtchn-<domid>.lock` FD** (`0 -> 5`) in `/proc/<pid>/fd` and **+1 bound dom0 interdomain event channel** (`xl debug-keys e`: `dom0_s3_target: 4 -> 9`, `dom0_total_ports: 55 -> 60`). After the harness exited, `dom0_total_ports` returned to `55`, confirming those 5 ports belonged to `CTX->xce`.
2. **Cross-process lock failure (`locktest`):** While the persistent harness held its leaked `F_WRLCK` on `/run/xen/suspend-evtchn-<domid>.lock`, a second dom0 process calling `libxl_domain_suspend_only()` failed immediately (`rc=-3`, `0.000-0.001 s`) with `Can't "fcntl F_SETLK" lock file ... Resource temporarily unavailable`.
3. **Same-port reuse failure (`suspend_cancel=1`):** When the guest kept the same `device/suspend/event-channel` port across resume, cycle 2 failed immediately (`rc=-3`, `0.002 s`) with `failed to bind suspend event channel: -1` because dom0 never unbound the port from cycle 1.
4. **Part B (autonomous guest-initiated `SHUTDOWN_soft_reset` via `libxl_retrieve_domain_configuration()` + `libxl_domain_soft_reset()` + `libxl_domain_unpause()`, 10 cycles per run, 3/3 on `r44` + 1/1 on `r43`):** Every cycle leaked **+1 open `/run/xen/suspend-evtchn-<domid>.lock` FD** (`0 -> 10`) and **+1 dom0 event channel port** (`dom0_s2_unbound: 0 -> 10`, `dom0_total_ports: 55 -> 65`; Xen transitioned dom0's leaked ports from `s=3` to `s=2` unbound when `soft_reset` tore down the guest's event channels, leaving them allocated in dom0). Measured guest soft-reset cycle rate: **`9.54-9.64 Hz` (`~80-89 ms/cycle`) on `r44`** and **`15.87 Hz` (`~63 ms/cycle`) on `r43`** (at ~9.6-15.9 leaks/s, a single guest hits a 1024-FD soft limit in ~65-107 s).

### Where it ran, versions, and KSM state
- `XL-029B-r44` (`xen44 release`, Xen `4.22.0`, `dom0_boot_id=2234e2ef-0b24-4225-aab0-7ef2db467a22`, `dom0_ksm=0`, outer `aws` `ksm=0`): `logs/r44-x44-0226-04.log`.
- `XL-029B-r43` (`xen43 release`, Xen `4.19.6`, `dom0_boot_id=6f18cb68-68d3-40e8-8dec-c614a727c005`, `dom0_ksm=0`, outer `aws` `ksm=0`): `logs/r43-parity.log`.

### Commands
Commands run on `XL-029B-r44` (and `run_r43_parity.sh` on `XL-029B-r43`):
```sh
xenlab start XL-029B-r44 xen44 release
xenlab copy XL-029B-r44 scripts/xtf_xl029b /opt/xtf/tests/
xenlab ssh XL-029B-r44 "rm -rf /opt/xtf/tests/xl029b && mv /opt/xtf/tests/xtf_xl029b /opt/xtf/tests/xl029b" < /dev/null
xenlab copy XL-029B-r44 scripts/libxl_suspend_harness.c /root/libxl_suspend_harness.c
xenlab copy XL-029B-r44 scripts/libxl_softreset_harness.c /root/libxl_softreset_harness.c
xenlab copy XL-029B-r44 scripts/run_x44_0226_04.sh /root/run_x44_0226_04.sh
xenlab ssh XL-029B-r44 "bash /root/run_x44_0226_04.sh r44" < /dev/null
```
Commands for another lane to verify a fix on `xen44` (use `/usr/src/xen-4.19.6` on `xen43`):
```sh
xenlab start <lane>-fix xen44 release
xenlab copy <lane>-fix fix.patch /root/fix.patch
xenlab ssh <lane>-fix "cd /usr/src/xen-4.22.0 && patch -p1 < /root/fix.patch && make -C tools/libs/light -j4 install && ldconfig" < /dev/null
xenlab copy <lane>-fix scripts/xtf_xl029b /opt/xtf/tests/
xenlab ssh <lane>-fix "rm -rf /opt/xtf/tests/xl029b && mv /opt/xtf/tests/xtf_xl029b /opt/xtf/tests/xl029b" < /dev/null
xenlab copy <lane>-fix scripts/libxl_suspend_harness.c /root/libxl_suspend_harness.c
xenlab copy <lane>-fix scripts/libxl_softreset_harness.c /root/libxl_softreset_harness.c
xenlab copy <lane>-fix scripts/run_x44_0226_04.sh /root/run_x44_0226_04.sh
xenlab ssh <lane>-fix "bash /root/run_x44_0226_04.sh fix" < /dev/null
xenlab stop <lane>-fix
```
Expected post-fix result: `lock_fds=0` after every suspend/resume and soft-reset cycle, `dom0_s3_target` and `dom0_total_ports` stay at baseline (`4` and `55`, `dom0_s2_unbound=0`), and `LOCKTEST_RESULT` does not fail on `fcntl F_SETLK`.

### Decisive lines (verbatim)
From `logs/r44-x44-0226-04.log` (Part A run 1, locktest, Part A2 reuse, Part B run 1-3):
```text
=== PART A SUSPEND/RESUME CYCLES run1 (5 cycles) ===
EVTCHN_CHECK label=sus_run1_before target_domid=22 dom0_s3_target=4 dom0_s2_unbound=0 dom0_total_ports=55
EVTCHN_CHECK label=sus_run1_after5_while_alive target_domid=22 dom0_s3_target=9 dom0_s2_unbound=0 dom0_total_ports=60
LOCKTEST_RESULT domid=22 rc=-3 elapsed_s=0.001
2026-12-22 04:03:23 UTC xc: error: Can't "fcntl F_SETLK" lock file for suspend event channel /var/run/xen/suspend-evtchn-22.lock: Resource temporarily unavailable: Internal error
2026-12-22 04:03:23 UTC libxl: warning: libxl_dom_suspend.c:59:libxl__domain_suspend_init_inner: Domain 22:Suspend event channel initialization failed
CYCLES_INIT pid=7419 domid=22 lock_fds=0
CYCLE_AFTER_SUSPEND cycle=1 rc=0 elapsed_s=0.004 lock_fds=1
CYCLE_AFTER_SUSPEND cycle=2 rc=0 elapsed_s=0.018 lock_fds=2
CYCLE_AFTER_SUSPEND cycle=3 rc=0 elapsed_s=0.013 lock_fds=3
CYCLE_AFTER_SUSPEND cycle=4 rc=0 elapsed_s=0.014 lock_fds=4
CYCLE_AFTER_SUSPEND cycle=5 rc=0 elapsed_s=0.016 lock_fds=5
LEAK_FD fd=15 target=/run/xen/suspend-evtchn-22.lock
LEAK_FD fd=16 target=/run/xen/suspend-evtchn-22.lock
LEAK_FD fd=17 target=/run/xen/suspend-evtchn-22.lock
LEAK_FD fd=18 target=/run/xen/suspend-evtchn-22.lock
LEAK_FD fd=19 target=/run/xen/suspend-evtchn-22.lock
EVTCHN_CHECK label=sus_run1_after_exit target_domid=22 dom0_s3_target=3 dom0_s2_unbound=0 dom0_total_ports=55

=== PART A2 REUSED-PORT SUSPEND CHECK (suspend_cancel=1) ===
CYCLE_AFTER_SUSPEND cycle=1 rc=0 elapsed_s=0.005 lock_fds=1
CYCLE_AFTER_RESUME cycle=1 resume_rc=0 lock_fds=1
CYCLE_AFTER_SUSPEND cycle=2 rc=-3 elapsed_s=0.002 lock_fds=1
2026-12-22 04:03:32 UTC xc: error: failed to bind suspend event channel: -1: Internal error
2026-12-22 04:03:32 UTC libxl: warning: libxl_dom_suspend.c:59:libxl__domain_suspend_init_inner: Domain 25:Suspend event channel initialization failed

=== PART B GUEST-INITIATED SOFT RESET CYCLES run1 (10 cycles) ===
EVTCHN_CHECK label=sr_run1_before target_domid=26 dom0_s3_target=4 dom0_s2_unbound=0 dom0_total_ports=55
EVTCHN_CHECK label=sr_run1_after10_while_alive target_domid=26 dom0_s3_target=4 dom0_s2_unbound=10 dom0_total_ports=65
SR_SUMMARY pid=7788 domid=26 cycles=10 total_s=1.044 rate_hz=9.582 lock_fds=10
SR_SUMMARY pid=7996 domid=27 cycles=10 total_s=1.037 rate_hz=9.639 lock_fds=10
SR_SUMMARY pid=8203 domid=28 cycles=10 total_s=1.048 rate_hz=9.543 lock_fds=10
```
From `logs/r43-parity.log` (`XL-029B-r43`, Xen `4.19.6`):
```text
R43_EVTCHN label=r43_sus_before target_domid=3 dom0_s3_target=4 dom0_s2_unbound=0 dom0_total_ports=55
R43_EVTCHN label=r43_sus_after5 target_domid=3 dom0_s3_target=9 dom0_s2_unbound=0 dom0_total_ports=60
LOCKTEST_RESULT domid=3 rc=-3 elapsed_s=0.000
CYCLES_FINAL pid=1768 domid=3 lock_fds=5
R43_EVTCHN label=r43_sr_before target_domid=4 dom0_s3_target=4 dom0_s2_unbound=0 dom0_total_ports=55
R43_EVTCHN label=r43_sr_after10 target_domid=4 dom0_s3_target=4 dom0_s2_unbound=10 dom0_total_ports=65
SR_SUMMARY pid=1846 domid=4 cycles=10 total_s=0.630 rate_hz=15.874 lock_fds=10
```

### Normal-use check
Control suspend without `device/suspend/event-channel` (`logs/r44-x44-0226-04.log`, Part C) completed cleanly with zero leaked FDs:
```text
=== PART C CONTROL: NORMAL-USE SUSPEND WITHOUT device/suspend/event-channel (0 leaked FDs) ===
SUSPEND_RESULT domid=29 t1_rc=0 t1_elapsed_s=0.005 t2_rc=-11 t2_block_s=0.000 rss_init_kb=3740 rss_peak_kb=3956 rss_delta_kb=216 lock_fds_before=0 lock_fds_after=0
```

### Evidence tier
Live pre-fix observation on real shipped `libxenlight.so.4.22.0` (`r44`) and `libxenlight.so.4.19` (`r43`) with Xen `4.22.0` / `4.19.6` hypervisor event-channel tables (`xl debug-keys e`) and `/proc/<pid>/fd`, using standalone persistent `libxl_ctx` harnesses matching `libvirtd`'s `libxl_domain_suspend_only` and `libxl_domain_soft_reset` call sequences. Note: `xenlab` runs `qemu-xen` in dom0 rather than a Linux stub domain, so the secondary `dm_dsps` leak path of Qubes patch `0610` was not separately exercised here.

---

## X44-0229-01 (`tools/libs/light/libxl_event.c:689` with `libxl_aoutils.c:75`)

LAB X44-0229-01: reproduced

### Summary of observations
`watchfd_callback()` drains `xs_check_watch()` in an unbounded `for (;;)` loop under `CTX_LOCK` while `xswait_xswatch_callback()` performs a blocking `xs_read()` and appends each allocation to `egc->gc` via `libxl__ptr_add()` (O(N^2) linear scan). Because C `xenstored` does not rate-limit unprivileged direct writes when no transaction is open, even plain 1:1 synchronous `XS_WRITE` calls completely overwhelm `watchfd_callback()`, bypass `xswait` timeouts, block `CTX_LOCK`, and grow `VmRSS` monotonically. Reproduced across every scenario predicted in `XV-024/VERIFY.md`:

1. **Guest rewriting `control/shutdown="suspend"` during `libxl_domain_suspend_only()` (3/3 on `r44`, 1/1 on `r43`, plus pipelined variation):**
   - `r44` `sync run1` (75 s of 1:1 `XS_WRITE`, `3,261,955` writes): **`t1_elapsed_s=300.877 s` (5.0x past 60 s timeout, 225 s past write stop!)**, **`t2_block_s=297.860 s`**, **`VmRSS: 3,660 -> 87,344 kB (+83,684 kB)`**; `gdb` at `t=65 s` caught Thread 1 in `libxl__ptr_add <- libxl__xs_read_checked <- xswait_xswatch_callback <- watchfd_callback` and Thread 2 blocked in `pthread_mutex_lock <- libxl_event_check`.
   - `r44` `sync run2` (35 s flood): **`t1_elapsed_s=70.860 s`**, **`t2_block_s=67.852 s`**, **`VmRSS +35,192 kB`**.
   - `r44` `sync run3` (35 s flood): **`t1_elapsed_s=74.279 s`**, **`t2_block_s=71.270 s`**, **`VmRSS +36,504 kB`**.
   - `r44` `pipe run1` (8-inflight pipelined, 35 s flood): **`t1_elapsed_s=71.859 s`**, **`t2_block_s=68.850 s`**, **`VmRSS +35,496 kB`**.
   - `r43` `sync` parity (35 s flood): **`t1_elapsed_s=74.097 s`**, **`t2_block_s=71.088 s`**, **`VmRSS +35,684 kB`**, `gdb` at `t=65 s` in `xs_read <- watchfd_callback` with Thread 2 blocked in `pthread_mutex_lock <- libxl_event_check`.
   - Note: each suspend run also returned `t1_rc=0` after logging `guest didn't acknowledge suspend, cancelling request` (`X44-0226-01` behavior once `watchfd_callback` finally drained).
2. **Unmodified shipped `xl shutdown -F` (`r44` Qubes `qvm-shutdown` path):** Under a 35 s `control/shutdown="poweroff"` flood, unmodified `xl shutdown -F` stalled for **`76.716 s`** (past the 60 s `xswait` timeout), grew to `VmRSS=41,496 kB`, and `gdb` at `t=65 s` caught `xl` inside `libxl__ptr_add <- libxl__xs_read_checked <- xswait_xswatch_callback <- watchfd_callback`.
3. **PVH Linux driver domain (`driver_domain = 1`) rewriting `/local/domain/<drv>/backend/vif/<client>/<devid>/state="1"` during `libxl_device_nic_add()` (3/3 on `r44`):** Against a 10 s `LIBXL_INIT_TIMEOUT`, a 15 s flood from a PVH Linux driver domain using `libxenstore` `xs_write` stalled `libxl_device_nic_add()` to **`19.286 s` (`t2_block_s=17.283 s`, `VmRSS +9,200 kB`)**, **`19.417 s` (`t2_block_s=17.414 s`, `VmRSS +9,548 kB`)**, and **`19.240 s` (`t2_block_s=17.237 s`, `VmRSS +9,428 kB`)**; `gdb` at `t=13 s` caught Thread 1 in `xs_read <- libxl__xs_read_checked <- xswait_xswatch_callback <- watchfd_callback <- afterpoll_internal <- libxl_device_nic_add` and Thread 2 in `pthread_mutex_lock <- libxl_event_check`.

### Where it ran, versions, and KSM state
- `XL-029B-r44` (`xen44 release`, Xen `4.22.0`, `dom0_boot_id=2234e2ef-0b24-4225-aab0-7ef2db467a22`, `dom0_ksm=0`, outer `aws` `ksm=0`): `logs/r44-x44-0229-01-run1.log`, `logs/r44-x44-0229-01-rest.log`, `logs/r44-x44-0229-01-vif.log`, `logs/r44-x44-0229-01-xl-shutdown.log`.
- `XL-029B-r43` (`xen43 release`, Xen `4.19.6`, `dom0_boot_id=6f18cb68-68d3-40e8-8dec-c614a727c005`, `dom0_ksm=0`, outer `aws` `ksm=0`): `logs/r43-parity.log`.

### Commands
Commands run on `XL-029B-r44`:
```sh
xenlab ssh XL-029B-r44 "bash /root/run_x44_0229_01.sh r44" < /dev/null
xenlab ssh XL-029B-r44 "bash /root/run_x44_0229_01_rest.sh r44" < /dev/null
xenlab ssh XL-029B-r44 "bash /root/run_x44_0229_01_vif.sh r44" < /dev/null
```
Commands for another lane to verify a fix on `xen44` (use `/usr/src/xen-4.19.6` on `xen43`):
```sh
xenlab start <lane>-fix xen44 release
xenlab copy <lane>-fix fix.patch /root/fix.patch
xenlab ssh <lane>-fix "cd /usr/src/xen-4.22.0 && patch -p1 < /root/fix.patch && make -C tools/libs/light -j4 install && ldconfig" < /dev/null
xenlab copy <lane>-fix scripts/xtf_xl029b /opt/xtf/tests/
xenlab ssh <lane>-fix "rm -rf /opt/xtf/tests/xl029b && mv /opt/xtf/tests/xtf_xl029b /opt/xtf/tests/xl029b && make -C /opt/xtf -j4" < /dev/null
xenlab copy <lane>-fix scripts/libxl_suspend_harness.c /root/libxl_suspend_harness.c
xenlab copy <lane>-fix scripts/libxl_vif_harness.c /root/libxl_vif_harness.c
xenlab copy <lane>-fix scripts/guest_worker.c /root/guest_worker.c
xenlab copy <lane>-fix scripts/setup_pvh_linux.sh /root/setup_pvh_linux.sh
xenlab copy <lane>-fix scripts/run_x44_0229_01_rest.sh /root/run_x44_0229_01_rest.sh
xenlab copy <lane>-fix scripts/run_x44_0229_01_vif.sh /root/run_x44_0229_01_vif.sh
xenlab ssh <lane>-fix "gcc -O2 -g -Wall -Wextra -o /root/libxl_suspend_harness /root/libxl_suspend_harness.c -lxenlight -lxentoollog -lpthread && gcc -O2 -g -Wall -Wextra -o /root/libxl_vif_harness /root/libxl_vif_harness.c -lxenlight -lxentoollog -lpthread && bash /root/setup_pvh_linux.sh && bash /root/run_x44_0229_01_rest.sh fix && bash /root/run_x44_0229_01_vif.sh fix" < /dev/null
xenlab stop <lane>-fix
```
Expected post-fix result: `control/shutdown` flood times out at `~60 s` (and `backend/vif` flood at `~10 s`) with `t2_block_s` near `0 s` and bounded `VmRSS`, while normal-use PV-control ack and normal PVH driver-domain vif attach still succeed in `<0.1 s`.

### Decisive lines (verbatim)
`r44` `control/shutdown` 1:1 sync flood run 1 (`logs/r44-x44-0229-01-run1.log`):
```text
RSS_TICK t=5.0s vmrss_kb=8264
RSS_TICK t=30.0s vmrss_kb=29104
RSS_TICK t=60.0s vmrss_kb=61044
RSS_TICK t=75.0s vmrss_kb=77744
RSS_TICK t=215.1s vmrss_kb=87344
SUSPEND_RESULT domid=60 t1_rc=0 t1_elapsed_s=300.877 t2_rc=-11 t2_block_s=297.860 rss_init_kb=3660 rss_peak_kb=87344 rss_delta_kb=83684 lock_fds_before=0 lock_fds_after=0
2026-12-22 04:36:44 UTC libxl: error: libxl_dom_suspend.c:351:domain_suspend_common_pvcontrol_suspending: Domain 60:guest didn't acknowledge suspend, cancelling request
--- GDB SNAPSHOT at t=65s pid=16389 ---
VmRSS:     66664 kB
xswait_timeout_lines_at_65s=0
Thread 3:
#1  0x00007fde4a61ab99 in pthread_mutex_lock () from /lib/x86_64-linux-gnu/libc.so.6
#2  0x00007fde4a7e5242 in libxl_event_check () from /lib/libxenlight.so.4.22
Thread 1:
#0  0x00007fde4a7d2e09 in libxl.ptr_add () from /lib/libxenlight.so.4.22
#1  0x00007fde4a7cd3a0 in libxl.xs_read_checked () from /lib/libxenlight.so.4.22
#2  0x00007fde4a7d8b74 in xswait_xswatch_callback () from /lib/libxenlight.so.4.22
#3  0x00007fde4a7e39fa in watchfd_callback () from /lib/libxenlight.so.4.22
#4  0x00007fde4a7e43ff in afterpoll_internal () from /lib/libxenlight.so.4.22
#7  0x00007fde4a8018a0 in libxl_domain_suspend_only () from /lib/libxenlight.so.4.22
[2026-12-22 04:32:58] XL029B_XS_FLOOD_DONE mode=sync writes=3261955
```

`r44` unmodified `xl shutdown -F` (`logs/r44-x44-0229-01-xl-shutdown.log`):
```text
--- xl SNAPSHOT at t=65s pid=18447 ---
VmRSS:     41496 kB
#0  0x00007f33e1290e00 in libxl.ptr_add () from /lib/libxenlight.so.4.22
#1  0x00007f33e128b3a0 in libxl.xs_read_checked () from /lib/libxenlight.so.4.22
#2  0x00007f33e1296b74 in xswait_xswatch_callback () from /lib/libxenlight.so.4.22
#3  0x00007f33e12a19fa in watchfd_callback () from /lib/libxenlight.so.4.22
XL_SHUTDOWN_ELAPSED_S=76.716
libxl: error: libxl_domain.c:887:pvcontrol_cb: guest didn't acknowledge control request: -9
```

`r44` PVH driver-domain `backend/vif/<cid>/<devid>/state` flood (`logs/r44-x44-0229-01-vif.log`):
```text
VIF_RESULT op=add client=69 backend=68 devid=0 t1_rc=-9 t1_elapsed_s=10.021 t2_rc=-11 t2_block_s=0.000 rss_init_kb=3696 rss_peak_kb=4364 rss_delta_kb=668
VIF_RESULT op=add client=69 backend=68 devid=1 t1_rc=-9 t1_elapsed_s=19.286 t2_rc=-11 t2_block_s=17.283 rss_init_kb=3808 rss_peak_kb=13008 rss_delta_kb=9200
VIF_RESULT op=add client=69 backend=68 devid=2 t1_rc=-9 t1_elapsed_s=19.417 t2_rc=-11 t2_block_s=17.414 rss_init_kb=3672 rss_peak_kb=13220 rss_delta_kb=9548
VIF_RESULT op=add client=69 backend=68 devid=3 t1_rc=-9 t1_elapsed_s=19.240 t2_rc=-11 t2_block_s=17.237 rss_init_kb=3712 rss_peak_kb=13140 rss_delta_kb=9428
--- VIF GDB at t=13s (past 10s LIBXL_INIT_TIMEOUT) pid=18261 ---
Thread 3:
#1  0x00007fadb9117b99 in pthread_mutex_lock () from /lib/x86_64-linux-gnu/libc.so.6
#2  0x00007fadb92e2242 in libxl_event_check () from /lib/libxenlight.so.4.22
Thread 1:
#4  0x00007fadb904937c in xs_talkv () from /lib/libxenstore.so.4
#5  0x00007fadb9049b81 in xs_read () from /lib/libxenstore.so.4
#6  0x00007fadb92ca392 in libxl.xs_read_checked () from /lib/libxenlight.so.4.22
#7  0x00007fadb92d5b74 in xswait_xswatch_callback () from /lib/libxenlight.so.4.22
#8  0x00007fadb92e09fa in watchfd_callback () from /lib/libxenlight.so.4.22
#12 0x00007fadb92ee559 in libxl_device_nic_add () from /lib/libxenlight.so.4.22
```

### Normal-use check
Normal-use PV-control suspend ack (`logs/r44-x44-0229-01-run1.log`), stock PVH Linux `manage.c` suspend (`logs/r44-x44-0229-01-rest.log`), normal PVH driver-domain vif attach with `xen-netback` loaded (`logs/r44-x44-0229-01-rest.log`), and silent driver-domain vif 10 s timeout (`logs/r44-x44-0229-01-vif.log`) all passed cleanly:
```text
SUSPEND_RESULT domid=59 t1_rc=0 t1_elapsed_s=0.008 t2_rc=-11 t2_block_s=0.000 rss_init_kb=3768 rss_peak_kb=3860 rss_delta_kb=92 lock_fds_before=0 lock_fds_after=0
SUSPEND_RESULT domid=65 t1_rc=0 t1_elapsed_s=0.002 t2_rc=-11 t2_block_s=0.000 rss_init_kb=3700 rss_peak_kb=4384 rss_delta_kb=684 lock_fds_before=0 lock_fds_after=0
VIF_RESULT op=add client=67 backend=66 devid=0 t1_rc=0 t1_elapsed_s=0.010 t2_rc=-11 t2_block_s=0.000 rss_init_kb=3752 rss_peak_kb=4408 rss_delta_kb=656
```

### Evidence tier
Live pre-fix observation on real shipped `libxenlight.so.4.22.0` (`r44`), `libxenlight.so.4.19` (`r43`), unmodified `xl shutdown -F`, and C `xenstored` in nested `xenlab` VMs, with real unprivileged HVM64 XTF and PVH Linux guests/driver domains.

---

## X44-0231-01 (`tools/libs/light/libxl_internal.c:56`, paired with `V-024-01` at `libxl_qmp.c:1590`)

LAB X44-0231-01: reproduced

### Summary of observations
`libxl__ptr_add()` scans `gc->alloc_ptrs[0 .. alloc_maxsize-1]` from index 0 on every allocation. Tested through `libxl_retrieve_domain_configuration()` (`query-cpus-fast`, the QMP command `libvirtd` issues on guest soft reset) on both `r44` (`XL-029B-r44`, 3/3 runs) and `r43` (`XL-029B-r43`, parity):

1. **Single QMP message scaling (isolating `X44-0231-01` from `V-024-01`'s multi-read loop):** Sending ONE valid QMP event `{"event":"X","data":[0,0,...]}\r\n` (within the 1 MiB `QMP_MAX_SIZE_RX_BUF` cap) scaled at ~4x per 2x element count:
   - `32,768` elems (`65,560 B`): `0.148 s` (`r44`)
   - `65,536` elems (`131,096 B`): `0.562 s` (`r44`, `3.80x`) / `0.566 s` (`r43`)
   - `131,072` elems (`262,168 B`): `2.483 s` (`r44`, `4.42x`) / `2.406 s` (`r43`, `4.25x`)
   - `262,144` elems (`524,312 B`): `9.934 s`, `10.269 s`, `9.861 s` (`r44`, `4.00x`, `t2_block_s=9.56-9.97 s`, `VmRSS +14.5 MiB`) / `9.708 s` (`r43`, `4.03x`)
   - `400,000` elems (`800,024 B`, `events=1`, no reply): **`22.375 s`, `23.042 s`, `22.246 s` (`r44`)** and **`23.960 s` (`r43`)** — **>2.2x past the 10 s `LIBXL_QMP_CMD_TIMEOUT` from ONE single QMP message**, blocking Thread 2 on `CTX_LOCK` for **`21.95-22.74 s` (`r44`) / `23.66 s` (`r43`)** with `VmRSS +20.1 MiB`, and `gdb` at `t=12 s` caught Thread 1 in `libxl__ptr_add <- libxl__zalloc <- json_callback_number <- libyajl <- libxl__json_parse`.
2. **Multi-event stream scaling (`{"event":"X"}\r\n` before reply, paired with `V-024-01`):**
   - `128 KiB` (`8,738` events): `0.470 s`, `t2_block_s=0.170 s`, `VmRSS +3,328 kB` (`r44`)
   - `256 KiB` (`17,476` events): `1.827 s` (`3.89x`), `t2_block_s=1.527 s`, `VmRSS +6,180 kB` (`r44`)
   - `512 KiB` (`34,952` events): `7.374 s` (`4.04x`), `t2_block_s=7.074 s`, `VmRSS +11,872 kB` (`r44`)
   - `1 MiB` (`1,048,575 B`, `69,905` events): **`34.824 s`, `34.983 s`, `32.228 s` (`r44`, `4.37-4.74x` as `alloc_ptrs` spills cache)** and **`33.057 s` (`r43`)** — **>3.2x past the 10 s QMP timeout per 1 MiB**, blocking Thread 2 on `CTX_LOCK` for **`31.93-34.68 s` (`r44`) / `32.76 s` (`r43`)**, growing `VmRSS` by **`+23.3-23.5 MiB`**, and `gdb` at `t=12 s` caught Thread 1 in `libxl__ptr_add <- libxl__zalloc <- json_callback_start_map <- libyajl <- libxl__json_parse <- qmp_ev_fd_callback <- afterpoll_internal`.

### Where it ran, versions, and KSM state
- `XL-029B-r44` (`xen44 release`, Xen `4.22.0`, `libxenlight.so.4.22.0` linked against `libyajl.so.2`, `dom0_ksm=0`, outer `aws` `ksm=0`): `logs/r44-x44-0231-01.log`, `logs/r44-x44-0231-01-single400k.log`.
- `XL-029B-r43` (`xen43 release`, Xen `4.19.6`, `libxenlight.so.4.19` linked against `libyajl.so.2`, `dom0_ksm=0`, outer `aws` `ksm=0`): `logs/r43-parity.log`.

### Commands
Commands run on `XL-029B-r44`:
```sh
xenlab copy XL-029B-r44 scripts/qmp_ptradd_server.py /root/qmp_ptradd_server.py
xenlab copy XL-029B-r44 scripts/libxl_qmp_harness.c /root/libxl_qmp_harness.c
xenlab copy XL-029B-r44 scripts/run_x44_0231_01.sh /root/run_x44_0231_01.sh
xenlab ssh XL-029B-r44 "bash /root/run_x44_0231_01.sh r44" < /dev/null
```
Commands for another lane to verify a fix on `xen44` (use `/usr/src/xen-4.19.6` on `xen43`):
```sh
xenlab start <lane>-fix xen44 release
xenlab copy <lane>-fix fix.patch /root/fix.patch
xenlab ssh <lane>-fix "cd /usr/src/xen-4.22.0 && patch -p1 < /root/fix.patch && make -C tools/libs/light -j4 install && ldconfig" < /dev/null
xenlab copy <lane>-fix scripts/qmp_ptradd_server.py /root/qmp_ptradd_server.py
xenlab copy <lane>-fix scripts/libxl_qmp_harness.c /root/libxl_qmp_harness.c
xenlab copy <lane>-fix scripts/run_x44_0231_01.sh /root/run_x44_0231_01.sh
xenlab ssh <lane>-fix "bash /root/run_x44_0231_01.sh fix" < /dev/null
xenlab stop <lane>-fix
```
Expected post-fix result: fixing `libxl__ptr_add()` to O(1) drops `single_256k` (~10 s -> <0.1 s), `single_400k_noreply` (~22 s -> `~10.0 s` normal timeout with `t2_block_s ~ 0 s`), and `multi_1m` (~34 s -> linear ~0.2-0.5 s), while real QEMU `xl list -l` and `libxl_qmp_harness` still return `rc=0`.

### Decisive lines (verbatim)
From `logs/r44-x44-0231-01.log` and `logs/r44-x44-0231-01-single400k.log`:
```text
=== CASE ctrl_silent ===
RESULT domid=4 t1_rc=-9 t1_elapsed_s=10.012 t2_rc=-11 t2_block_s=0.000 rss_init_kb=3596 rss_peak_kb=4348 rss_delta_kb=752
=== CASE single_32k ===
RESULT domid=4 t1_rc=0 t1_elapsed_s=0.148 t2_rc=-11 t2_block_s=0.000 rss_init_kb=3644 rss_peak_kb=5796 rss_delta_kb=2152
=== CASE single_64k ===
RESULT domid=4 t1_rc=0 t1_elapsed_s=0.562 t2_rc=-11 t2_block_s=0.261 rss_init_kb=3736 rss_peak_kb=7604 rss_delta_kb=3868
=== CASE single_128k ===
RESULT domid=4 t1_rc=0 t1_elapsed_s=2.483 t2_rc=-11 t2_block_s=2.183 rss_init_kb=3632 rss_peak_kb=11164 rss_delta_kb=7532
=== CASE single_256k_run1 ===
RESULT domid=4 t1_rc=0 t1_elapsed_s=9.934 t2_rc=-11 t2_block_s=9.634 rss_init_kb=3624 rss_peak_kb=18088 rss_delta_kb=14464
=== single_400k_noreply run1 (800KB single QMP message, no reply) ===
SERVER_SENT_PAYLOAD bytes=800024 events=1 send_s=0.003
RESULT domid=71 t1_rc=-9 t1_elapsed_s=22.375 t2_rc=-11 t2_block_s=22.076 rss_init_kb=3660 rss_peak_kb=23844 rss_delta_kb=20184
RESULT domid=71 t1_rc=-9 t1_elapsed_s=23.042 t2_rc=-11 t2_block_s=22.742 rss_init_kb=3720 rss_peak_kb=23848 rss_delta_kb=20128
RESULT domid=71 t1_rc=-9 t1_elapsed_s=22.246 t2_rc=-11 t2_block_s=21.946 rss_init_kb=3704 rss_peak_kb=23896 rss_delta_kb=20192
--- GDB SNAPSHOT at t=12s (past 10s LIBXL_QMP_CMD_TIMEOUT) pid=18525 ---
#0  0x00007f8cf17e2e0d in libxl.ptr_add () from /lib/libxenlight.so.4.22
#1  0x00007f8cf17e2f3a in libxl.zalloc () from /lib/libxenlight.so.4.22
#2  0x00007f8cf17e7335 in json_callback_number () from /lib/libxenlight.so.4.22
#3  0x00007f8cf1453971 in ?? () from /lib/x86_64-linux-gnu/libyajl.so.2
#4  0x00007f8cf17e82ac in libxl.json_parse () from /lib/libxenlight.so.4.22

=== CASE multi_128k ===
RESULT domid=4 t1_rc=0 t1_elapsed_s=0.470 t2_rc=-11 t2_block_s=0.170 rss_init_kb=3588 rss_peak_kb=6916 rss_delta_kb=3328
=== CASE multi_256k ===
RESULT domid=4 t1_rc=0 t1_elapsed_s=1.827 t2_rc=-11 t2_block_s=1.527 rss_init_kb=3732 rss_peak_kb=9912 rss_delta_kb=6180
=== CASE multi_512k ===
RESULT domid=4 t1_rc=0 t1_elapsed_s=7.374 t2_rc=-11 t2_block_s=7.074 rss_init_kb=3696 rss_peak_kb=15568 rss_delta_kb=11872
=== CASE multi_1m_run1 ===
SERVER_SENT_PAYLOAD bytes=1048575 events=69905 send_s=28.011
RESULT domid=4 t1_rc=0 t1_elapsed_s=34.824 t2_rc=-11 t2_block_s=34.524 rss_init_kb=3708 rss_peak_kb=26972 rss_delta_kb=23264
RESULT domid=4 t1_rc=0 t1_elapsed_s=34.983 t2_rc=-11 t2_block_s=34.682 rss_init_kb=3612 rss_peak_kb=26952 rss_delta_kb=23340
RESULT domid=4 t1_rc=0 t1_elapsed_s=32.228 t2_rc=-11 t2_block_s=31.928 rss_init_kb=3596 rss_peak_kb=27128 rss_delta_kb=23532
--- GDB SNAPSHOT at t=12s pid=1462 ---
#1  0x00007f225d225b99 in pthread_mutex_lock () from /lib/x86_64-linux-gnu/libc.so.6
#2  0x00007f225d3f0242 in libxl_event_check () from /lib/libxenlight.so.4.22
#0  0x00007f225d3dde00 in libxl.ptr_add () from /lib/libxenlight.so.4.22
#1  0x00007f225d3ddf3a in libxl.zalloc () from /lib/libxenlight.so.4.22
#2  0x00007f225d3e2147 in json_callback_start_map () from /lib/libxenlight.so.4.22
#4  0x00007f225d3e32ac in libxl.json_parse () from /lib/libxenlight.so.4.22
#5  0x00007f225d3ec4c3 in qmp_ev_fd_callback () from /lib/libxenlight.so.4.22
#6  0x00007f225d3ef3ff in afterpoll_internal () from /lib/libxenlight.so.4.22
```

Xen console tail (`logs/r44-xenlab-dmesg.log` and `logs/r43-xenlab-dmesg.log`):
```text
(XEN) [ 3607.018687] HVM d73v0 save: TSC_ADJUST
(XEN) [ 3607.019352] HVM d73v0 save: CPU_MSR
(XEN) [ 3607.020093] HVM restore d73: CPU 0
```

### Normal-use check
Real QEMU `xl list -l` and `libxl_qmp_harness` (`logs/r44-x44-0231-01.log`, `logs/r43-parity.log`) and stock XTF baselines (`test-pv64-example`, `test-hvm64-example`) all passed cleanly:
```text
=== NORMAL-USE CHECK: REAL QEMU ===
normal_xl_list_elapsed_s=0.010
RESULT domid=4 t1_rc=0 t1_elapsed_s=0.004 t2_rc=-11 t2_block_s=0.000 rss_init_kb=3616 rss_peak_kb=3828 rss_delta_kb=212
=== CASE ctrl_normal_mock ===
RESULT domid=4 t1_rc=0 t1_elapsed_s=0.003 t2_rc=-11 t2_block_s=0.000 rss_init_kb=3676 rss_peak_kb=4288 rss_delta_kb=612
```

### Evidence tier
Live pre-fix observation on real shipped `libxenlight.so.4.22.0` (`r44`) and `libxenlight.so.4.19` (`r43`) linked against `libyajl.so.2`, using a Unix-socket stand-in QMP server on a live paused HVM64 domain's `/var/run/xen/qmp-libxl-<domid>` socket and a two-thread shared-`libxl_ctx` harness in place of `libvirtd` + `vchan-socket-proxy`.
