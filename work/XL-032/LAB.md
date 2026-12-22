# XL-032 Lab Verification Report

Skills loaded: `clear-human-communication`, `qubes-description-quality` (2026-12-21T15:30Z).

---

## X44-0243-02 (`tools/libs/light/libxl_qmp.c:1569-1646` in `r44`, `:1516-1593` in `r43`)

LAB X44-0243-02: reproduced

### Summary

`qmp_ev_callback_readable()` loops on `read()` until `EWOULDBLOCK` while `qmp_ev_handle_message()` ignores `LIBXL__QMP_MESSAGE_TYPE_EVENT` (`return 0`) and keeps every parsed JSON object on `ev->ao->gc` (`libxl_qmp.c:1590-1643`, `1678`, `1837-1839`). Because `CTX_LOCK` stays held across the entire callback (`libxl_event.c:1505-1519`), a peer that streams `{"event":"X"}\r\n` without answering the pending QMP command starves the 10 s `LIBXL_QMP_CMD_TIMEOUT` timer, freezes concurrent toolstack operations, and steadily grows process `VmRSS` until the stream stops.

Every prediction in `XV-025/VERIFY.md` reproduced 3/3 times in two independent nested Xen 4.22.0 environments:

1. **Full nested Qubes OS 4.4.1 (Rdevel)** (`virtxend` + `virsh` + `qubesd` + real Linux stubdom HVM `sys-net` + spare PCI NIC `0000:00:08.0` via `virsh -c xen:/// attach-device`):
   - **3/3 direct QMP socket runs (22 s bounded stream, socket kept open afterward):** `pci_add_timeout` (10 s) never fired during the stream; `virsh attach-device` stalled for `24.834-25.232 s` (vs `10.415 s` silent control). Concurrent `virsh -c xen:/// list`, `virsh -c xen:/// domstate qmp-hvm` (unrelated qube), and `qvm-pause qmp-hvm` (`qubesd` on unrelated qube) all hung for `20.829-21.228 s` (vs `0.203 s` for `virsh domstate` and `qvm-pause` in the silent control), then unblocked (`rc=0`) as soon as the stream stopped and drained. `virtxend` `VmRSS` grew monotonically within every run and across runs from `63,304 kB` to `95,764 kB` (`+32.5 MiB`). Thread snapshots at `t=12-13 s` caught either an `rpc-virtxend` worker (Runs 1-2) or the main `virtxend` event-loop thread `tid=2231` itself (Run 3) spinning at 100% CPU (`state=R`, `+99` user ticks/s) while the remaining threads blocked in `futex_do_wait`.
   - **Real cross-domain Xen vchan + dom0 `/usr/bin/vchan-socket-proxy` run (22 s stream from untrusted guest `work`):** directly answered `XF44-0243/FINDINGS.md`'s open throughput question. Guest `work` sent `65,024` events (`975,360` bytes) across Xen vchan (`ring-ref=201`, `event-channel=27`) through real dom0 `vchan-socket-proxy` into `/var/run/xen/qmp-libxl-27`, hitting backpressure every ~2 s because dom0's `qmp_ev_callback_readable()` was the bottleneck. `virsh attach-device` stalled for `32.641 s`, `virsh list`, `virsh domstate qmp-hvm`, and `qvm-pause qmp-hvm` all hung for `28.637-28.638 s`, and `virtxend` `VmRSS` climbed `108,584 -> 118,640 kB` (`+10,056 kB`, total `+55.3 MiB` from `63,304 kB`), then all resumed cleanly.
2. **Exact `r44` tree in `xenlab` (`XL-032-r44`, `xen44 release`)** (unstripped `libxenlight.so.4.22.0` + `gdb` + unmodified `xl`):
   - **3/3 shared-`libxl_ctx` runs (20 s bounded stream, socket kept open afterward):** `libxl_retrieve_domain_configuration()` stalled past the 10 s `LIBXL_QMP_CMD_TIMEOUT` until `22.305-22.795 s` (vs `10.012 s` silent control), Thread 2 (`libxl_event_check()`) blocked on `CTX_LOCK` for `20.305-20.794 s` (vs `0.000 s` silent control), and `VmRSS` climbed monotonically by `+15.4` to `+17.6 MiB` for `829-849 KiB` (`55,296-56,576` events).
   - **`gdb` backtraces at `t=12 s` on all 3 runs:** caught Thread 1 inside `libxl__ptr_add` <- `libxl__json_parse` <- `qmp_ev_fd_callback` (with `qmp_ev_callback_readable` and `qmp_ev_get_next_msg` inlined at `-O2`) while Thread 2 sat blocked in `pthread_mutex_lock` inside `libxl_event_check`.
   - **Unmodified shipped `xl -vvv list -l <domid>`:** stalled for `22.813 s` on the same 20 s stream before timing out with `rc=-9`.
   - Per-2 s event ingestion dropped from `20,480` events in `t=0..2 s` to `2,304` events in `t=18..20 s` (~9x slowdown from `libxl__ptr_add` quadratic scan, matching `X44-0236-01`).

### Where it ran

1. **Nested KVM lab host (`aws`):** `boot_id` `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`, `ksm_run=0`.
2. **Environment A — `xenlab` `XL-032-r44` (`xen44 release`):** throwaway KVM guest (`-machine q35,accel=kvm,mem-merge=off`, 4 vCPU, 8 GiB RAM), Debian 13.8 PV64 dom0 (`boot_id` `1e3bb1e1-09aa-4cda-b188-4365cc9cc9ad`, `ksm_run=0`).
   - Kit differences vs Qubes OS: Debian 13.8 dom0 (`xl` and `libxenlight.so.4.22.0` compiled with GCC 14.2.0 and linked against `libyajl.so.2`) rather than Qubes OS Fedora 41 dom0 with `virtxend`/`qubesd`; `scripts/mock_qmp_server` (`scripts/qmp_event_responder.py`) served `/var/run/xen/qmp-libxl-<domid>` directly and `scripts/test_qmp_starve.c` modeled `libvirtd`'s shared `libxl_ctx`.
3. **Environment B — Nested Qubes OS 4.4.1 (Rdevel) (`XL-032`):** throwaway qcow2 CoW overlay backed read-only by stopped stock disk `/srv/e2e/p855/vm/p855.qcow2` (`-machine q35,kernel-irqchip=split,accel=kvm,mem-merge=off`, 8 vCPU, 16 GiB RAM, emulated VT-d IOMMU, spare PCI NIC `e1000e` at `0000:00:08.0`), dom0 `boot_id` `45075eca-65bc-4683-9b79-bdcc25fe2535`, `ksm_run=0`.
   - Differences vs bare-metal Qubes OS: Xen runs nested inside KVM (timing numbers carry nested overhead); `gdb` is not installed in Qubes dom0 (symbolic backtraces came from Environment A, while Environment B captured live `/proc/<pid>/task/*/{state,utime,wchan,syscall}`, `VmRSS`, `virsh`, `qubesd`, `libxl` logs, and real `vchan-socket-proxy`). In `b3_vchan`, guest `work` (domid 24) ran `vchan-socket-proxy --mode=server` without `--reconnect-marker=1` because the template's guest package lacked that flag; dom0's `vchan-socket-proxy` ran without `--reconnect-marker=1` to match.

### Versions

- **Environment A (`xenlab XL-032-r44`, `logs/r44/versions.log`, `logs/r44/xl_dmesg.log`):**
  - `xl info`: `xen_version : 4.22.0`, `xen_scheduler : credit2`, `virt_caps : pv hvm hap gnttab-v1`, `build_id : 4d65352013e26a85327393fa0e6cd257e0600d1b` (exact tree `r44`: `RELEASE-4.22.0` + 64 `qubes-vmm-xen` `main` `9b0525df4bcc` patches; installed via `make install-tools`, so `rpm -q xen-hypervisor` is N/A on Debian 13.8).
  - `/usr/lib/libxenlight.so.4.22.0` (unstripped, `Build ID: 002d6af748973804371f205f6251970610e9da36`, linked against `libyajl.so.2`).
  - dom0 kernel `6.12.122+deb13-amd64`, `gcc (Debian 14.2.0-19) 14.2.0`, `GNU gdb (Debian 16.3-1) 16.3`, XTF `453490df6f65`.
- **Environment B (Nested Qubes OS 4.4.1 Rdevel, `logs/qubes-r44/versions.log`, `logs/qubes-r44/xl_dmesg.log`):**
  - `/etc/qubes-release`: `Qubes release 4.4.1 (Rdevel)`
  - `rpm -q`:
    - `xen-hypervisor-4.22.0-1.18.fc41.x86_64`
    - `xen-libs-4.22.0-1.18.fc41.x86_64` (`/usr/lib64/libxenlight.so.4.22.0`, linked against `libyajl.so.2`)
    - `xen-runtime-4.22.0-1.18.fc41.x86_64`
    - `libvirt-daemon-driver-libxl-12.8.0-2.6.fc41.x86_64` (`virtxend`)
    - `libvirt-daemon-12.8.0-2.6.fc41.x86_64`
    - `qubes-core-dom0-4.4.1-1.99.fc41.noarch`
    - `qubes-utils-4.4.0-1.20.fc41.x86_64`
  - `xl info`: `xen_version : 4.22.0`, `xen_scheduler : credit2`, `virt_caps : pv hvm hvm_directio pv_directio hap iommu_hap_pt_share gnttab-v1`, `cc_compiler : gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)`, `build_id : 0996e8ad9f9b3b3cc52d4f59fe29404eec3576d5`.
  - dom0 kernel `6.18.68-1.qubes.34.fc41.x86_64`.

### KSM state

- Host `aws` (`boot_id` `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`): `cat /sys/kernel/mm/ksm/run` = `0`
- Nested `XL-032-r44` dom0 (`boot_id` `1e3bb1e1-09aa-4cda-b188-4365cc9cc9ad`): `cat /sys/kernel/mm/ksm/run` = `0` (QEMU launched with `mem-merge=off`)
- Nested Qubes OS 4.4.1 `XL-032` dom0 (`boot_id` `45075eca-65bc-4683-9b79-bdcc25fe2535`): `cat /sys/kernel/mm/ksm/run` = `0` (QEMU launched with `mem-merge=off`)

### Commands (exact commands to reproduce and to test a fix)

#### Exact `r44` tree (`xenlab xen44 release`)

```bash
xenlab start XL-FIX-r44 xen44 release
xenlab copy XL-FIX-r44 scripts/qmp_event_responder.py /root/qmp_event_responder.py
xenlab copy XL-FIX-r44 scripts/test_qmp_starve.c /root/test_qmp_starve.c
xenlab ssh XL-FIX-r44 '
  gcc -O2 -g -Wall -Wextra -o /root/test_qmp_starve /root/test_qmp_starve.c -lxenlight -lxentoollog -lpthread
  xl create -p /opt/xtf/tests/example/test-hvm64-example.cfg
  DOMID=$(xl domid test-hvm64-example)
  pkill -f "xen-domid $DOMID " || true; sleep 1; rm -f /var/run/xen/qmp-libxl-$DOMID
  python3 -u /root/qmp_event_responder.py --socket /var/run/xen/qmp-libxl-$DOMID --mode stream --duration 20 --linger 15 > /root/srv.log 2>&1 &
  SPID=$!; sleep 0.5
  /root/test_qmp_starve $DOMID > /root/client.log 2> /root/client.err &
  CPID=$!; sleep 12
  gdb -batch -ex "set pagination off" -ex "thread apply all bt 15" -p $CPID > /root/gdb.log 2>&1 || true
  wait $CPID || true; wait $SPID || true
  cat /root/client.log; cat /root/gdb.log
  xl destroy $DOMID
'
xenlab stop XL-FIX-r44
```

Expected after a fix: `libxl_retrieve_domain_configuration()` times out or returns at `<= 10 s` (or yields cleanly between chunks so the 10 s `LIBXL_QMP_CMD_TIMEOUT` fires on time), `max_ctxlock_block` stays near `0 s` instead of `~20 s`, and `VmRSS` stays bounded.

#### Full Qubes OS 4.4 (`virtxend` + `virsh` + `qubesd`)

With a running HVM qube that has IOMMU passthrough enabled (`sys-net`), an unassigned PCI device (`0000:00:08.0` bound to `pciback` in `/tmp/pci08.xml`), and an unrelated running qube (`qmp-hvm`):

```bash
DOMID=$(xl domid sys-net)
VPID=$(pidof virtxend)
pkill -f "qmp-libxl-${DOMID}$" && sleep 0.5 && rm -f /var/run/xen/qmp-libxl-$DOMID
python3 -u /root/xl032/qmp_event_responder.py --socket /var/run/xen/qmp-libxl-$DOMID --mode stream --duration 22 --linger 15 > /tmp/srv.log 2>&1 &
SPID=$!; sleep 0.5
python3 -u /root/xl032/qubes_r44_test.py --domain sys-net --unrelated qmp-hvm --xml /tmp/pci08.xml --vpid "$VPID" --duration 22 --out-prefix /tmp/run1
wait $SPID || true
qvm-unpause qmp-hvm
```

Cross-domain Xen vchan + `vchan-socket-proxy` variant (using untrusted guest `work` with `WORK_DOMID=$(xl domid work)`):

```bash
VCHAN_PATH="/local/domain/$WORK_DOMID/data/xl032-qmp-vchan"
xenstore-write "$VCHAN_PATH" "" && xenstore-chmod "$VCHAN_PATH" "b$WORK_DOMID" "r0"
qvm-run -u root --nogui work "setsid python3 -u /tmp/qmp_event_responder.py --socket /tmp/xl032-qmp.sock --mode stream --duration 22 --linger 15 > /tmp/b3_srv.log 2>&1 < /dev/null & sleep 0.5; setsid /usr/bin/vchan-socket-proxy -v --mode=server 0 $VCHAN_PATH /tmp/xl032-qmp.sock > /tmp/b3_proxy.log 2>&1 < /dev/null &" < /dev/null
/usr/bin/vchan-socket-proxy -v "$WORK_DOMID" "$VCHAN_PATH" "/var/run/xen/qmp-libxl-$DOMID" > /tmp/dom0_proxy.log 2>&1 < /dev/null &
```

### Decisive lines (verbatim)

#### 1. Xen console banners (`logs/r44/xl_dmesg.log` and `logs/qubes-r44/xl_dmesg.log`)

```text
(XEN) [00000003010171b0] Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 08:24:17 UTC 2026
(XEN) [0000000302f1e858] build-id: 4d65352013e26a85327393fa0e6cd257e0600d1b
```

```text
(XEN) Xen version 4.22.0 (mockbuild@[unknown]) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)) debug=n Tue Dec  8 00:00:00 UTC 2026
(XEN) build-id: 0996e8ad9f9b3b3cc52d4f59fe29404eec3576d5
```

#### 2. Environment A (`xenlab XL-032-r44`, exact `r44` tree) — Silent control vs 3 streaming runs + `gdb` + unmodified `xl`

Silent control (`logs/r44/silent_client.log`):

```text
[main  t= 0.000s] pid=1004 domid=3 starting libxl_retrieve_domain_configuration()
[probe t= 2.000s] calling libxl_event_check() (acquires CTX_LOCK)
[probe t= 2.000s] libxl_event_check() returned rc=-11 after 0.000s
...
[probe t=10.004s] calling libxl_event_check() (acquires CTX_LOCK)
[probe t=10.004s] libxl_event_check() returned rc=-11 after 0.000s
[main  t=10.012s] libxl_retrieve_domain_configuration() returned rc=-9
[main  t=10.505s] post-recovery libxl_list_domain() nb=2 elapsed=0.001s max_ctxlock_block=0.000s
```

3/3 streaming reproductions (`logs/r44/run{1,2,3}_client.log`, `run{1,2,3}_rss.log`, `xl_cli.timing`):

```text
# Run 1
[main  t= 0.000s] pid=1012 domid=3 starting libxl_retrieve_domain_configuration()
[probe t= 2.000s] calling libxl_event_check() (acquires CTX_LOCK)
[main  t=22.305s] libxl_retrieve_domain_configuration() returned rc=-9
[probe t=22.305s] libxl_event_check() returned rc=-11 after 20.305s
[main  t=22.312s] post-recovery libxl_list_domain() nb=2 elapsed=0.006s max_ctxlock_block=20.305s
# Run 1 VmRSS: t=0s VmRSS=4280 kB -> t=10s VmRSS=16244 kB -> t=20s VmRSS=19664 kB (55296 events / 829440 B)

# Run 2
[main  t=22.795s] libxl_retrieve_domain_configuration() returned rc=-9
[probe t=22.795s] libxl_event_check() returned rc=-11 after 20.794s
[main  t=22.801s] post-recovery libxl_list_domain() nb=2 elapsed=0.006s max_ctxlock_block=20.794s
# Run 2 VmRSS: t=0s VmRSS=2228 kB -> t=10s VmRSS=16324 kB -> t=20s VmRSS=19856 kB (56576 events / 848640 B)

# Run 3
[main  t=22.791s] libxl_retrieve_domain_configuration() returned rc=-9
[probe t=22.791s] libxl_event_check() returned rc=-11 after 20.791s
[main  t=22.798s] post-recovery libxl_list_domain() nb=2 elapsed=0.006s max_ctxlock_block=20.791s
# Run 3 VmRSS: t=0s VmRSS=2992 kB -> t=10s VmRSS=16352 kB -> t=20s VmRSS=19828 kB (56320 events / 844800 B)

# Unmodified shipped xl -vvv list -l 3
unmodified xl -vvv list -l elapsed=22.813s
libxl: debug: libxl_event.c:2067:libxl__ao_complete: ao 0x56391a8f2bf0: complete, rc=-9
```

`gdb` backtrace at `t=12 s` (Run 1, `logs/r44/run1_gdb.log`; Runs 2 and 3 match in `run2_gdb.log` and `run3_gdb.log`):

```text
Thread 2 (Thread 0x7fe7f26506c0 (LWP 1015) "test_qmp_starve"):
#0  0x00007fe7f299da5b in ?? () from /lib/x86_64-linux-gnu/libc.so.6
#1  0x00007fe7f29a3b99 in pthread_mutex_lock () from /lib/x86_64-linux-gnu/libc.so.6
#2  0x00007fe7f2b6e242 in libxl_event_check () from /lib/libxenlight.so.4.22
#3  0x000056075a8695d4 in ctxlock_probe_thread (arg=0x7ffd28f95e70) at test_qmp_starve.c:37

Thread 1 (Thread 0x7fe7f26517c0 (LWP 1012) "test_qmp_starve"):
#0  0x00007fe7f2b5be09 in libxl.ptr_add () from /lib/libxenlight.so.4.22
#1  0x00007fe7f2b5bf91 in libxl.calloc () from /lib/libxenlight.so.4.22
#2  0x00007fe7f2b30de0 in flexarray_make () from /lib/libxenlight.so.4.22
#3  0x00007fe7f2b60162 in json_callback_start_map () from /lib/libxenlight.so.4.22
#4  0x00007fe7f27cca97 in ?? () from /lib/x86_64-linux-gnu/libyajl.so.2
#5  0x00007fe7f2b612ac in libxl.json_parse () from /lib/libxenlight.so.4.22
#6  0x00007fe7f2b6a4c3 in qmp_ev_fd_callback () from /lib/libxenlight.so.4.22
#7  0x00007fe7f2b6d3ff in afterpoll_internal () from /lib/libxenlight.so.4.22
#8  0x00007fe7f2b6d59a in eventloop_iteration () from /lib/libxenlight.so.4.22
#9  0x00007fe7f2b6e9ac in libxl.ao_inprogress () from /lib/libxenlight.so.4.22
#10 0x00007fe7f2b8cafe in libxl_retrieve_domain_configuration () from /lib/libxenlight.so.4.22
```

#### 3. Environment B (Nested Qubes OS 4.4.1 Rdevel, `virtxend` + `virsh` + `qubesd`)

Silent control (`logs/qubes-r44/b1_silent.log`):

```text
[  0.000s] start domain=sys-net unrelated=qmp-hvm virtxend_pid=2231 initial_VmRSS=63280 kB
[  4.011s] launched concurrent probes: virsh-list, virsh-domstate, qvm-pause
[  4.211s] finished virsh-domstate rc=0 start=4.008s end=4.211s elapsed=0.203s stdout='running' stderr=''
[  4.211s] finished qvm-pause rc=0 start=4.009s end=4.211s elapsed=0.203s stdout='' stderr=''
[ 10.418s] finished attach-device rc=1 start=0.003s end=10.418s elapsed=10.415s stdout='' stderr='error: Failed to attach device from /tmp/pci08.xml\nerror: internal error: libxenlight failed to attach pci device 0000:00:08.0'
[ 10.419s] done final_VmRSS=63292 kB delta_VmRSS=12 kB
```

Direct QMP Runs 1-3 (`logs/qubes-r44/b2_run{1,2,3}.log`, `b2_run3_threads.log`, `b2_sys-net_libxl.log`):

```text
# Run 1 (domid 13, 57088 events / 856320 B)
[ 12.016s] checkpoint t=12.016s (>10s timeout) attach_running=True probes_running={'virsh-list': True, 'virsh-domstate': True, 'qvm-pause': True}
[ 25.236s] finished attach-device rc=1 start=0.004s end=25.236s elapsed=25.232s
[ 25.236s] finished virsh-list rc=0 start=4.008s end=25.236s elapsed=21.228s
[ 25.236s] finished virsh-domstate rc=0 start=4.008s end=25.236s elapsed=21.228s
[ 25.236s] finished qvm-pause rc=0 start=4.009s end=25.236s elapsed=21.228s
[ 25.237s] done final_VmRSS=66636 kB delta_VmRSS=3332 kB

# Run 2 (domid 15, 57088 events / 856320 B)
[ 12.018s] checkpoint t=12.018s (>10s timeout) attach_running=True probes_running={'virsh-list': True, 'virsh-domstate': True, 'qvm-pause': True}
[ 24.837s] finished attach-device rc=1 start=0.003s end=24.837s elapsed=24.834s
[ 24.837s] finished virsh-list rc=0 start=4.007s end=24.837s elapsed=20.830s
[ 24.837s] finished virsh-domstate rc=0 start=4.008s end=24.837s elapsed=20.829s
[ 24.838s] finished qvm-pause rc=0 start=4.009s end=24.838s elapsed=20.829s
[ 24.838s] done final_VmRSS=82608 kB delta_VmRSS=15972 kB

# Run 3 (domid 17, 56320 events / 844800 B)
[ 12.018s] checkpoint t=12.018s (>10s timeout) attach_running=True probes_running={'virsh-list': True, 'virsh-domstate': True, 'qvm-pause': True}
[ 24.840s] finished attach-device rc=1 start=0.003s end=24.840s elapsed=24.837s
[ 24.840s] finished virsh-list rc=0 start=4.007s end=24.840s elapsed=20.833s
[ 24.840s] finished virsh-domstate rc=0 start=4.008s end=24.840s elapsed=20.833s
[ 24.840s] finished qvm-pause rc=0 start=4.008s end=24.840s elapsed=20.832s
[ 24.841s] done final_VmRSS=95764 kB delta_VmRSS=13156 kB

# Run 3 virtxend main event-loop thread spinning while all rpc-virtxend workers block in futex (logs/qubes-r44/b2_run3_threads.log):
=== virtxend pid=2231 threads at t=0.000s ===
tid=2231 comm=virtxend state=S utime=14 stime=28 wchan=poll_schedule_timeout.constprop.0 syscall=271
=== virtxend pid=2231 threads at t=12.018s ===
tid=2231 comm=virtxend state=R utime=1167 stime=28 wchan=0 syscall=running
=== virtxend pid=2231 threads at t=13.024s ===
tid=2231 comm=virtxend state=R utime=1266 stime=28 wchan=0 syscall=running

# libxl log after stream stop (logs/qubes-r44/b2_sys-net_libxl.log):
2026-12-21 15:51:08.317+0000: libxl: libxl_pci.c:1772:device_pci_add_done: Domain 17:libxl__device_pci_add failed for PCI device 0:0:8.0 (rc -9)
```

Cross-domain Xen vchan + real dom0 `/usr/bin/vchan-socket-proxy` run (`logs/qubes-r44/b3_vchan.log`, `b3_guest_srv.log`, `final_sys-net_libxl.log`):

```text
# Guest work (domid 24) streaming 22s over Xen vchan (ring-ref 201, event-channel 27) -> dom0 vchan-socket-proxy -> /var/run/xen/qmp-libxl-27:
[ 24.198s] stream stop after 22.001s: total_bytes=975360 total_events=65024; lingering open 15.0s
[ 34.583s] peer closed socket during linger

# dom0 virtxend + qubesd impact:
[  0.000s] start domain=sys-net unrelated=qmp-hvm virtxend_pid=2231 initial_VmRSS=108584 kB
[ 12.018s] checkpoint t=12.017s (>10s timeout) attach_running=True probes_running={'virsh-list': True, 'virsh-domstate': True, 'qvm-pause': True}
[ 32.645s] finished attach-device rc=1 start=0.003s end=32.644s elapsed=32.641s
[ 32.645s] finished virsh-list rc=0 start=4.007s end=32.645s elapsed=28.638s
[ 32.645s] finished virsh-domstate rc=0 start=4.007s end=32.645s elapsed=28.637s
[ 32.645s] finished qvm-pause rc=0 start=4.008s end=32.645s elapsed=28.637s
[ 32.645s] done final_VmRSS=118640 kB delta_VmRSS=10056 kB
2026-12-21 15:57:46.517+0000: libxl: libxl_pci.c:1772:device_pci_add_done: Domain 27:libxl__device_pci_add failed for PCI device 0:0:8.0 (rc -9)
```

### Normal-use check

1. **Environment A (`xenlab XL-032-r44`):**
   - Booted an untouched HVM64 XTF domain (`test-hvm64-example`, domid 2) with real `qemu-xen-4.22.0`. `xl list -l 2` queried QEMU over real `/var/run/xen/qmp-libxl-2` and returned valid JSON in `0.012 s` (`logs/r44/normal_xl_list.timing`, `normal_xl_list.json`). Unpausing the guest printed `Test result: SUCCESS` (`logs/r44/normal_xtf_console.log`).
   - Silent QMP control fired `LIBXL_QMP_CMD_TIMEOUT` on schedule at `10.012 s` with `max_ctxlock_block=0.000 s` (`logs/r44/silent_client.log`).
2. **Environment B (Nested Qubes OS 4.4.1 Rdevel):**
   - Untouched `sys-net` with its real Linux stub domain and real `vchan-socket-proxy`: `virsh -c xen:/// attach-device sys-net /tmp/pci08.xml` printed `Device attached successfully` in `0.351 s` before the reproduction runs and `0.363 s` after recovery (`logs/qubes-r44/post_recovery_pci_attach.log`).
   - Baseline and post-recovery `virsh -c xen:/// list` (`0.048 s` / `0.045 s`) and `qvm-check --running qmp-hvm` (`0.122 s`) succeeded cleanly (`logs/qubes-r44/post_recovery_virsh_list.log`, `post_recovery_qvm_check.log`).
   - Silent QMP control (`logs/qubes-r44/b1_silent.log`) timed out on schedule at `10.415 s` (`rc -9`), while unrelated `virsh domstate qmp-hvm` (`0.203 s`) and `qvm-pause qmp-hvm` (`0.203 s`) did not block and `virtxend` `VmRSS` stayed flat (`+12 kB`).

### Evidence tier

Live pre-fix end-to-end reproduction on both:
- exact `r44` tree (`xenlab xen44 release`, Xen `4.22.0`, unstripped `libxenlight.so.4.22.0` + `gdb` + unmodified `xl`), and
- nested Qubes OS 4.4.1 (Rdevel) (`xen-hypervisor-4.22.0-1.18.fc41`, `xen-libs-4.22.0-1.18.fc41`, `virtxend`, `qubesd`, `virsh`, real HVM with Linux stubdom, and cross-domain Xen vchan + `vchan-socket-proxy`).
All hosts and nested VMs ran KSM-free (`ksm_run=0`, `mem-merge=off`). No fix was written or tested.
