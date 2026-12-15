With privcmd restricted, a qube using current libvchan doesn't boot, because libvchan uses privcmd to check whether the peer domain is still alive.

Outside dom0 this queries the event channel driver (`IOCTL_EVTCHN_STATUS` on `/dev/xen/evtchn`), so nothing opens privcmd at start; without the ioctl, libxenctrl is opened on first use. dom0 (`control_d` in `/proc/xen/capabilities`) keeps opening libxenctrl at start, so #48's dying check and `@releaseDomain` watch are unchanged there; outside dom0 that watch was never set up, because domctl fails.

Tested on Qubes OS 4.3.2 (nested in KVM) with packages built from main, this branch, and this branch reverted:

| libvchan | VM kernel, privcmd | Result |
|---|---|---|
| main, or this branch reverted | with ioctl, restricted | doesn't boot |
| this branch | with ioctl, restricted | boots, no privcmd descriptor in the agents, a call into a killed peer ends after 10-11 s |
| this branch | stock, unrestricted (default) | as on main: the call ends after 10-11 s |

In dom0 all three builds behaved the same: qrexec-daemon, qubesdb-daemon and qubes-guid stayed idle when another qube stopped or theirs was paused, and exited within 2 s when their qube was killed with qrexec-daemon blocked on a full vchan. Stubdomains were not run. [Commands and logs](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/<TRACKER_SHA>/proofs/QubesOS__qubes-core-vchan-xen__49-rebase-866285a/README.md).

No upstream kernel has the ioctl yet ([sent to xen-devel](https://lore.kernel.org/all/179702185684.2145175.6463388890604751600@proton.me/)); without it, a qube with restricted privcmd boots but a call into a killed peer still waits at 60 s.

Related to QubesOS/qubes-issues#9717

<details><summary>Before, upstream main 866285a: the qube with restricted privcmd doesn't boot; dom0 daemons behave normally</summary>

dom0 checks, then the checks in qubes based on the test template, as the scripts in `scripts/` of the proof folder print them. Qube names are mapped to role names.

```text
== dom0 run=main start 2026-12-14T10:31:34Z
dom0 boot_id=8c4341f8-ad21-4097-9129-f8a63e40e6ca hostname=dom0 uname=6.18.64-1.qubes.fc41.x86_64 xen=4.19.6 dom0_ksm=0
dom0 libvchan: qubes-libvchan-xen-4.2.8-1.fc41.main.x86_64 sha256=beef4c630403100908a8f19d78264ce6af59b175fe98b4b580e5c56f1768cb50
/proc/xen/capabilities: control_d
-- 1. qvm-start work, personal, untrusted and verify dom0 daemons loaded the swapped libvchan and armed #48 watch
qvm-start work exit=0 after 33 s
qvm-start personal exit=0 after 36 s
qvm-start untrusted exit=0 after 38 s
work xid=20 qrexec-daemon=26929 qubesdb-daemon=26918 qubes-guid=26956
qrexec-daemon pid=26929 maps=[/usr/lib64/libvchan-xen.so.1 ;] eventpoll=1 /dev/xen=[ 1 /dev/xen/evtchn, 1 /dev/xen/gntdev, 2 /dev/xen/hypercall, 4 /dev/xen/privcmd,]
qubesdb-daemon pid=26918 maps=[/usr/lib64/libvchan-xen.so.1 ;] eventpoll=1 /dev/xen=[ 1 /dev/xen/evtchn, 1 /dev/xen/gntalloc, 2 /dev/xen/hypercall, 4 /dev/xen/privcmd,]
qubes-guid pid=26956 maps=[/usr/lib64/libvchan-xen.so.1 ;] eventpoll=1 /dev/xen=[ 1 /dev/xen/evtchn, 2 /dev/xen/gntdev, 2 /dev/xen/hypercall, 4 /dev/xen/privcmd,]
-- 2. qubes.WaitForSession and 50 MB qvm-run each way on work
WaitForSession exit=0 after 0 s
50MB dom0->qube exit=0 time=3s src=0f71657a22921588022aee2d79e947ef7391b7c53f1a22c8f431379a6c1d5ebb dst=0f71657a22921588022aee2d79e947ef7391b7c53f1a22c8f431379a6c1d5ebb match=YES
50MB qube->dom0 exit=0 time=3s back=0f71657a22921588022aee2d79e947ef7391b7c53f1a22c8f431379a6c1d5ebb match=YES
-- 3. qvm-copy-to-vm between qubes (work -> personal)
a478f93d00064b46eb881a45c6544202a828609b78de4e41a9d995584821e3a8  /tmp/copytest.bin
In order to avoid typing target qube name twice, use qvm-copy/qvm-move instead of qvm-copy-to-vm/qvm-move-to-vm.
sent 0/4096 KB
sent 4096/4096 KB
qvm-copy-exit=0
a478f93d00064b46eb881a45c6544202a828609b78de4e41a9d995584821e3a8  /home/user/QubesIncoming/work/copytest.bin
-- 4. GUI window in work via qubes-guid
dom0 window for work: 0x01c00192  0 dom0 V49-GUI-TEST
GUI_WINDOW_OPEN_FOR_SCREENSHOT run=main
qubes-guid still alive: YES
-- 5. shut down untrusted; no libvchan user in dom0 may spin or exit early (CPU ticks over 9 s, CLK_TCK=100)
untrusted shutdown exit=0 after 5 s
pid=2082 cpu_ticks_9s=0 cmd=/usr/bin/qubesdb-daemon 0 dom0 
pid=26918 cpu_ticks_9s=0 cmd=/usr/sbin/qubesdb-daemon 20 work 
pid=26929 cpu_ticks_9s=0 cmd=/usr/sbin/qrexec-daemon -q -u 68c95240-dad1-41bf-a82b-690cdb1027c2 -- 20 work user 
pid=26956 cpu_ticks_9s=1 cmd=/usr/bin/qubes-guid -N work -c 0x73d216 -i /usr/share/icons/hicolor/128x128/devices/
pid=27074 cpu_ticks_9s=0 cmd=/usr/sbin/qrexec-daemon -q -u 68c95240-dad1-41bf-a82b-690cdb1027c2 -- 20 work user 
pid=27103 cpu_ticks_9s=0 cmd=/usr/sbin/qubesdb-daemon 21 personal 
pid=27108 cpu_ticks_9s=0 cmd=/usr/sbin/qrexec-daemon -q -u e536bb3c-372e-44d3-b290-da66c2f50146 -- 21 personal user 
pid=27113 cpu_ticks_9s=0 cmd=/usr/sbin/qrexec-daemon -q -u 68c95240-dad1-41bf-a82b-690cdb1027c2 -- 20 work user 
pid=27142 cpu_ticks_9s=0 cmd=/usr/bin/qubes-guid -N personal -c 0x73d216 -i /usr/share/icons/hicolor/128x128/devices/
pid=27255 cpu_ticks_9s=0 cmd=/usr/sbin/qrexec-daemon -q -u e536bb3c-372e-44d3-b290-da66c2f50146 -- 21 personal user 
pid=27293 cpu_ticks_9s=0 cmd=/usr/sbin/qrexec-daemon -q -u e536bb3c-372e-44d3-b290-da66c2f50146 -- 21 personal user 
dom0 top after untrusted shutdown (2 samples, 4 s apart):
top - 10:34:25 up  4:24,  5 users,  load average: 0.05, 0.06, 0.02
Tasks: 359 total,   1 running, 358 sleeping,   0 stopped,   0 zombie
%Cpu(s):  0.0 us,  0.1 sy,  0.0 ni, 99.2 id,  0.1 wa,  0.1 hi,  0.0 si,  0.4 st 
MiB Mem :   3878.9 total,    361.4 free,    984.9 used,   2622.7 buff/cache     
MiB Swap:   7918.0 total,   7918.0 free,      0.0 used.   2894.0 avail Mem 

    PID USER      PR  NI    VIRT    RES    SHR S  %CPU  %MEM     TIME+ COMMAND
  13108 root      20   0       0      0      0 I   0.2   0.0   0:02.31 kworker/u24:5-events_unbound
  22568 root      20   0       0      0      0 I   0.2   0.0   0:00.48 kworker/u24:0-kcryptd-252:0-1
  27792 root      20   0  233364   5380   3284 R   0.2   0.1   0:00.02 top
      1 root      20   0   23640  15444  10576 S   0.0   0.4   1:03.64 systemd
      2 root      20   0       0      0      0 S   0.0   0.0   0:00.85 kthreadd
      3 root      20   0       0      0      0 S   0.0   0.0   0:00.02 pool_workqueue_release
      4 root       0 -20       0      0      0 I   0.0   0.0   0:00.00 kworker/R-rcu_gp
      5 root       0 -20       0      0      0 I   0.0   0.0   0:00.00 kworker/R-sync_wq
      6 root       0 -20       0      0      0 I   0.0   0.0   0:00.00 kworker/R-kvfree_rcu_reclaim
work qrexec-daemon alive=YES personal qrexec-daemon alive=YES
work qvm-run after untrusted shutdown: ok
personal qvm-run after untrusted shutdown: ok
-- 6. pause and resume work; none of its dom0 daemons may exit or spin
after qvm-pause (5 s): state=Paused qrexec-daemon=alive qubes-guid=alive qubesdb-daemon=alive qrexec-daemon_cpu_ticks_while_paused=0
after qvm-unpause: state=Running qrexec-daemon=alive qubes-guid=alive qubesdb-daemon=alive cmd=after-unpause-ok
-- 7. #48 check: qrexec-client -w 5 to a live qube that never connects times out after 5 s
work qrexec-daemon syscall before SIGSTOP: 271 0x7ffc25739d90 0x5 0x7ffc257398f0 0x7ffc25739a30 0x8 0x0 0x7ffc257398d0 0x765089be8010
qrexec-client -w 5 exit=125 after 5 s
  qcw5: 2026-12-14 10:34:41.660 qrexec-client[27835]: vchan_timeout.c:46:qubes_wait_for_vchan_connection_with_timeout: vchan connection timeout
  qcw5: 2026-12-14 10:34:41.660 qrexec-client[27835]: qrexec-client.c:408:main: qrexec connection timeout
-- 8. #48 check: fill work control vchan until qrexec-daemon blocks, kill personal (no effect), then kill work
work qrexec-daemon pid=26929 alive=YES syscall=7 0x7ffc25739910 0x2 0xffffffff 0x7ffc25739a30 0x0 0x0 0x7ffc257398e0 0x765089be7add wchan=poll_schedule_timeout.constprop.0
-- 8a. kill another qube (personal) while work qrexec-daemon is blocked
after personal kill: work qrexec-daemon alive=YES cpu_ticks_5s=0 syscall=7 0x7ffc25739910 0x2 0xffffffff 0x765084000df0 0x0 0x0 0x7ffc257398e0 0x765089be7add
xl list after personal kill:
Name                                        ID   Mem VCPUs	State	Time(s)
Domain-0                                     0  4080     6     r-----    7337.2
work                                  20   884     2     -b----      84.7
-- 8b. kill work while qrexec-daemon is blocked on full control vchan (and qubes-guid/qubesdb-daemon connected)
after work kill: qrexec-daemon_gone=1624ms qubes-guid_gone=1624ms qubesdb-daemon_gone=1624ms xl_clean=1624ms
Name                                        ID   Mem VCPUs	State	Time(s)
Domain-0                                     0  4080     6     r-----    7339.7
-- 9. restart untrusted after shutdown to verify clean restart
untrusted restart exit=0 after 30 s; cmd=restarted-ok
untrusted final shutdown exit=0
dom0 top at the end of the dom0 checks:
top - 10:35:50 up  4:25,  5 users,  load average: 0.31, 0.13, 0.04
Tasks: 320 total,   1 running, 319 sleeping,   0 stopped,   0 zombie
%Cpu(s):  0.1 us,  0.4 sy,  0.0 ni, 98.6 id,  0.6 wa,  0.2 hi,  0.0 si,  0.1 st 
MiB Mem :   3878.9 total,    355.2 free,    989.2 used,   2624.2 buff/cache     
MiB Swap:   7918.0 total,   7918.0 free,      0.0 used.   2889.7 avail Mem 

    PID USER      PR  NI    VIRT    RES    SHR S  %CPU  %MEM     TIME+ COMMAND
   1065 root      20   0   34712  10600   8296 S   0.7   0.3   0:28.92 systemd-udevd
   2083 root      20   0  432560  45940  22188 S   0.5   1.2   0:16.00 qmemmand
    782 root      20   0       0      0      0 S   0.2   0.0   0:12.57 dmcrypt_write/252:0
   3220 root      20   0    2812   1244   1112 S   0.2   0.0   0:22.91 meminfo-writer
   6065 user      20   0  602820  62688  36716 S   0.2   1.6   0:09.69 qui-domains
== dom0 run=main done 2026-12-14T10:35:50Z
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/<TRACKER_SHA>/proofs/QubesOS__qubes-core-vchan-xen__49-rebase-866285a/raw/dom0-base.log

```text
== VM run=main template=fedora-44-main start 2026-12-14T10:35:51Z
dom0 boot_id=8c4341f8-ad21-4097-9129-f8a63e40e6ca hostname=dom0 uname=6.18.64-1.qubes.fc41.x86_64 xen=4.19.6 dom0_ksm=0
dom0 libvchan: qubes-libvchan-xen-4.2.8-1.fc41.main.x86_64 sha256=beef4c630403100908a8f19d78264ce6af59b175fe98b4b580e5c56f1768cb50

=== test-default (run=main): template=fedora-44-main kernel=6.18.64-1.fc41 qrexec_timeout=240
qvm-start exit=0 after 32 s
guest boot_id=9f3da323-354f-46b6-beed-31a07740ce53 kernel=6.18.64-1.qubes.fc41.x86_64 cmdline_privcmd=xen_privcmd.unrestricted
xen_evtchn: path=/lib/modules/6.18.64-1.qubes.fc41.x86_64/kernel/drivers/xen/xen-evtchn.ko sig=Build time autogenerated kernel key taint=
libvchan: qubes-libvchan-xen-4.2.8-1.fc44.main.x86_64 sha256=3a34fcbb112a604516fb6eec3801f52a22fc3bec699b48a6a3e17bc0cd3ea1a7
qubesdb-read /name: test-default
gui-agent: active; Xorg: not-running
qrexec-agent pid 621: /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc, 2 /dev/xen/hypercall, 4 /dev/xen/privcmd, | eventpoll_fds=0 xenbus_fds=0
qubesdb-daemon pid 259: /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntdev, 2 /dev/xen/hypercall, 4 /dev/xen/privcmd, | eventpoll_fds=0 xenbus_fds=0
qubes-gui pid 630: /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc, 2 /dev/xen/hypercall, 4 /dev/xen/privcmd, | eventpoll_fds=0 xenbus_fds=0
-- GUI window from test-default (the qube's GUI agent uses this libvchan)
dom0 window for test-default: 0x02200188  0 dom0 V49-VMGUI-test-default
VM_GUI_WINDOW_OPEN_FOR_SCREENSHOT tag=test-default
-- waiting-state check (vchan-wait-test): fds at init (t=2s), then kill peer at t=4s
peer peer domid=25
vchan-wait-test t=2s pid=1081 /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc, 2 /dev/xen/hypercall, 4 /dev/xen/privcmd, | eventpoll=0 xenbus=0
peer killed for waiting-state check at 10:37:15
vchan-wait-test exit=0 (124=timeout 25s)
  vwt: waiting for a client from domain 25
  vwt: libvchan_wait returned -1 after 10 s; libvchan_is_open: 0
-- connected peer-death check: test-default -> peer test.V49Hold, kill peer after 6 s
peer killed at 10:38:09
caller exit=255 after 10 s (124 = still waiting at 60 s)
  out: 2026-12-14 10:38:11.678 qrexec-client-vm[1107]: process_io.c:251:qrexec_process_io: vchan connection closed early (fds: 1 -1 -1, status: -1 -1)
-- normal call after peer restart (test-default -> peer test.V49Count, 3 MB)
3000000
fwd_3MB exit=0
-- reverse call (vchan client role in test-default): peer -> test-default test.V49Count, 3 MB
3000000
rev_3MB exit=0
-- qvm-copy from test-default to peer (4 MB)
974a3023ec041a58343fd67b2dda0174ab66c3694f5039630604b104e3b67d53  /tmp/vcopy.bin
In order to avoid typing target qube name twice, use qvm-copy/qvm-move instead of qvm-copy-to-vm/qvm-move-to-vm.
sent 0/3907 KB
sent 3907/3907 KB
vm qvm-copy exit=0
974a3023ec041a58343fd67b2dda0174ab66c3694f5039630604b104e3b67d53  /home/user/QubesIncoming/test-default/vcopy.bin
-- dom0 -> qube calls: ok ok ok ok ok 
shutdown exit=0 after 5 s

=== test-ioctl-restricted (run=main): template=fedora-44-main kernel=6.18.64-1.fc41-ioctl-r qrexec_timeout=150
Error: Cannot connect to qrexec agent for 150 seconds, see /var/log/xen/console/guest-test-ioctl-restricted.log for details
qvm-start exit=1 after 154 s
qube state: Halted
-- console tail (/var/log/xen/console/guest-test-ioctl-restricted.log):
[2026-12-14 10:39:20] [   16.891625] Failed to set sysctl parameter 'vm.mem_profiling=1': parameter not found
[2026-12-14 10:39:25] [   21.836614] xen_evtchn: loading out-of-tree module taints kernel.
[2026-12-14 10:39:25] [   21.844786] xen_evtchn: module verification failed: signature and/or required key missing - tainting kernel
[2026-12-14 10:39:25] [   21.975747] xen:xen_evtchn: Event-channel device installed
[2026-12-14 10:39:25] [   21.437495] systemd-modules-load[224]: Inserted module 'xen_evtchn'
[2026-12-14 10:39:26] [   22.226012] xen:xen_privcmd: No target domain found, blocking all hypercalls
[2026-12-14 10:39:26] [   21.672948] systemd-modules-load[224]: Inserted module 'xen_privcmd'
[2026-12-14 10:39:26] [   21.734372] systemd-modules-load[224]: .[0;1;39mFailed to insert module 'xen_pciback': No such device.[0m
[2026-12-14 10:39:26] [   21.778401] systemd-modules-load[224]: .[0;1;39mFailed to insert module 'xen_acpi_processor': No such device.[0m
[2026-12-14 10:39:26]          Starting .[0;1;39mqubes-db.service.[0m - Qubes DB agent...

[2026-12-14 10:39:26] [   21.888667] systemd[1]: Starting qubes-db.service - Qubes DB agent...
[2026-12-14 10:39:26] [   22.045555] systemd[1]: Started qubes-db.service - Qubes DB agent.
[2026-12-14 10:39:26] [.[0;32m  OK  .[0m] Started .[0;1;39mqubes-db.service.[0m - Qubes DB agent.

[2026-12-14 10:39:26] [   22.051710] systemd[1]: Starting qubes-sysinit.service - Init Qubes Services settings...
[2026-12-14 10:39:26]          Starting .[0;1;39mqubes-sysinit.service.[0m - Init Qubes Services settings...

[2026-12-14 10:39:27] [   22.755508] systemd[1]: Finished qubes-sysinit.service - Init Qubes Services settings.
[2026-12-14 10:39:27] [.[0;32m  OK  .[0m] Finished .[0;1;39mqubes-sysinit.service.[0m - Init Qubes Services settings.

[2026-12-14 10:41:26] .M
.[K[.[0;1;31m*.[0m.[0;31m*    .[0m] Job qubes-mount-dirs.service/start running (2min 1s / no limit)

[2026-12-14 10:41:26] .M
.[K[.[0m.[0;31m*     .[0m] Job qubes-mount-dirs.service/start running (2min 2s / no limit)

[2026-12-14 10:41:27] .M
.[K[.[0;1;31m*.[0m.[0;31m*    .[0m] Job qubes-mount-dirs.service/start running (2min 2s / no limit)

[2026-12-14 10:41:27] .M
.[K[.[0;31m*.[0;1;31m*.[0m.[0;31m*   .[0m] Job qubes-mount-dirs.service/start running (2min 3s / no limit)

[2026-12-14 10:41:28] .M
.[K[ .[0;31m*.[0;1;31m*.[0m.[0;31m*  .[0m] Job qubes-mount-dirs.service/start running (2min 3s / no limit)

[2026-12-14 10:41:28] .M
.[K[  .[0;31m*.[0;1;31m*.[0m.[0;31m* .[0m] Job qubes-mount-dirs.service/start running (2min 4s / no limit)

[2026-12-14 10:41:29] .M
.[K[   .[0;31m*.[0;1;31m*.[0m.[0;31m*.[0m] Job qubes-mount-dirs.service/start running (2min 4s / no limit)

[2026-12-14 10:41:29] .M
.[K[    .[0;31m*.[0;1;31m*.[0m] Job qubes-mount-dirs.service/start running (2min 5s / no limit)

[2026-12-14 10:41:30] .M
.[K[     .[0;31m*.[0m] Job qubes-mount-dirs.service/start running (2min 5s / no limit)

[2026-12-14 10:41:30] .M
.[K[    .[0;31m*.[0;1;31m*.[0m] Job qubes-mount-dirs.service/start running (2min 6s / no limit)

[2026-12-14 10:41:31] .M
.[K[   .[0;31m*.[0;1;31m*.[0m.[0;31m*.[0m] Job qubes-mount-dirs.service/start running (2min 6s / no limit)

[2026-12-14 10:41:31] .M
.[K[  .[0;31m*.[0;1;31m*.[0m.[0;31m* .[0m] Job qubes-mount-dirs.service/start running (2min 7s / no limit)

[2026-12-14 10:41:32] .M
.[K[ .[0;31m*.[0;1;31m*.[0m.[0;31m*  .[0m] Job qubes-mount-dirs.service/start running (2min 7s / no limit)

[2026-12-14 10:41:32] .M
.[K[.[0;31m*.[0;1;31m*.[0m.[0;31m*   .[0m] Job qubes-mount-dirs.service/start running (2min 8s / no limit)

[2026-12-14 10:41:33] .M
.[K[.[0;1;31m*.[0m.[0;31m*    .[0m] Job qubes-mount-dirs.service/start running (2min 8s / no limit)

dom0 top at the end of the VM checks:
top - 10:41:49 up  4:31,  5 users,  load average: 0.11, 0.14, 0.08
Tasks: 318 total,   1 running, 317 sleeping,   0 stopped,   0 zombie
%Cpu(s):  0.0 us,  0.1 sy,  0.0 ni, 99.7 id,  0.0 wa,  0.0 hi,  0.0 si,  0.1 st 
MiB Mem :   3878.9 total,    345.8 free,    992.8 used,   2630.1 buff/cache     
MiB Swap:   7918.0 total,   7918.0 free,      0.0 used.   2886.1 avail Mem 

    PID USER      PR  NI    VIRT    RES    SHR S  %CPU  %MEM     TIME+ COMMAND
   5896 user      20   0 1737744  87048  66504 S   0.2   2.2   0:07.14 xfwm4
   6065 user      20   0  602820  62708  36716 S   0.2   1.6   0:09.90 qui-domains
      1 root      20   0   23640  15444  10576 S   0.0   0.4   1:04.03 systemd
      2 root      20   0       0      0      0 S   0.0   0.0   0:00.85 kthreadd
      3 root      20   0       0      0      0 S   0.0   0.0   0:00.02 pool_workqueue_release
== VM run=main done 2026-12-14T10:41:49Z
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/<TRACKER_SHA>/proofs/QubesOS__qubes-core-vchan-xen__49-rebase-866285a/raw/vm-base.log

</details>

<details><summary>After, this branch: the qube with restricted privcmd boots with no privcmd descriptor; dom0 behaves as on main</summary>

dom0 checks, then the checks in qubes based on the test template, as the scripts in `scripts/` of the proof folder print them. Qube names are mapped to role names.

```text
== dom0 run=pr49 start 2026-12-14T10:41:49Z
dom0 boot_id=8c4341f8-ad21-4097-9129-f8a63e40e6ca hostname=dom0 uname=6.18.64-1.qubes.fc41.x86_64 xen=4.19.6 dom0_ksm=0
dom0 libvchan: qubes-libvchan-xen-4.2.8-1.fc41.pr49.x86_64 sha256=297ed24988cdb23c5fe974d1102de9e79f22fa6d52e089ac9b12f420a301f2b4
/proc/xen/capabilities: control_d
-- 1. qvm-start work, personal, untrusted and verify dom0 daemons loaded the swapped libvchan and armed #48 watch
qvm-start work exit=0 after 33 s
qvm-start personal exit=0 after 32 s
qvm-start untrusted exit=0 after 34 s
work xid=29 qrexec-daemon=37958 qubesdb-daemon=37948 qubes-guid=37983
qrexec-daemon pid=37958 maps=[/usr/lib64/libvchan-xen.so.1 ;] eventpoll=1 /dev/xen=[ 1 /dev/xen/evtchn, 1 /dev/xen/gntdev, 2 /dev/xen/hypercall, 4 /dev/xen/privcmd,]
qubesdb-daemon pid=37948 maps=[/usr/lib64/libvchan-xen.so.1 ;] eventpoll=1 /dev/xen=[ 1 /dev/xen/evtchn, 1 /dev/xen/gntalloc, 2 /dev/xen/hypercall, 4 /dev/xen/privcmd,]
qubes-guid pid=37983 maps=[/usr/lib64/libvchan-xen.so.1 ;] eventpoll=1 /dev/xen=[ 1 /dev/xen/evtchn, 2 /dev/xen/gntdev, 2 /dev/xen/hypercall, 4 /dev/xen/privcmd,]
-- 2. qubes.WaitForSession and 50 MB qvm-run each way on work
WaitForSession exit=0 after 0 s
50MB dom0->qube exit=0 time=2s src=cbb5f6ffe2946dddd8a9eba3f0633f27a1ab947df7bba9a2a90bc38189a2a512 dst=cbb5f6ffe2946dddd8a9eba3f0633f27a1ab947df7bba9a2a90bc38189a2a512 match=YES
50MB qube->dom0 exit=0 time=2s back=cbb5f6ffe2946dddd8a9eba3f0633f27a1ab947df7bba9a2a90bc38189a2a512 match=YES
-- 3. qvm-copy-to-vm between qubes (work -> personal)
89bccb915b7f74d393aec2d3a5792e040db4295dfc4f18a6983c7f38cb4c32eb  /tmp/copytest.bin
In order to avoid typing target qube name twice, use qvm-copy/qvm-move instead of qvm-copy-to-vm/qvm-move-to-vm.
sent 0/4096 KB
sent 4096/4096 KB
qvm-copy-exit=0
89bccb915b7f74d393aec2d3a5792e040db4295dfc4f18a6983c7f38cb4c32eb  /home/user/QubesIncoming/work/copytest.bin
-- 4. GUI window in work via qubes-guid
dom0 window for work: 0x01c00192  0 dom0 V49-GUI-TEST
GUI_WINDOW_OPEN_FOR_SCREENSHOT run=pr49
qubes-guid still alive: YES
-- 5. shut down untrusted; no libvchan user in dom0 may spin or exit early (CPU ticks over 9 s, CLK_TCK=100)
untrusted shutdown exit=0 after 5 s
pid=2082 cpu_ticks_9s=0 cmd=/usr/bin/qubesdb-daemon 0 dom0 
pid=37948 cpu_ticks_9s=0 cmd=/usr/sbin/qubesdb-daemon 29 work 
pid=37958 cpu_ticks_9s=0 cmd=/usr/sbin/qrexec-daemon -q -u cf8a27d8-2f8b-4867-a7df-44fd5a9af738 -- 29 work user 
pid=37983 cpu_ticks_9s=0 cmd=/usr/bin/qubes-guid -N work -c 0x73d216 -i /usr/share/icons/hicolor/128x128/devices/
pid=38199 cpu_ticks_9s=0 cmd=/usr/sbin/qubesdb-daemon 30 personal 
pid=38205 cpu_ticks_9s=0 cmd=/usr/sbin/qrexec-daemon -q -u ab702e15-cb09-4275-a98f-bd0ac43dcab2 -- 30 personal user 
pid=38207 cpu_ticks_9s=0 cmd=/usr/sbin/qrexec-daemon -q -u cf8a27d8-2f8b-4867-a7df-44fd5a9af738 -- 29 work user 
pid=38216 cpu_ticks_9s=0 cmd=/usr/sbin/qrexec-daemon -q -u cf8a27d8-2f8b-4867-a7df-44fd5a9af738 -- 29 work user 
pid=38244 cpu_ticks_9s=0 cmd=/usr/bin/qubes-guid -N personal -c 0x73d216 -i /usr/share/icons/hicolor/128x128/devices/
pid=38464 cpu_ticks_9s=0 cmd=/usr/sbin/qrexec-daemon -q -u ab702e15-cb09-4275-a98f-bd0ac43dcab2 -- 30 personal user 
pid=38471 cpu_ticks_9s=0 cmd=/usr/sbin/qrexec-daemon -q -u ab702e15-cb09-4275-a98f-bd0ac43dcab2 -- 30 personal user 
dom0 top after untrusted shutdown (2 samples, 4 s apart):
top - 10:44:14 up  4:33,  5 users,  load average: 0.17, 0.19, 0.10
Tasks: 360 total,   1 running, 359 sleeping,   0 stopped,   0 zombie
%Cpu(s):  0.0 us,  0.1 sy,  0.0 ni, 99.1 id,  0.1 wa,  0.2 hi,  0.1 si,  0.5 st 
MiB Mem :   3878.9 total,    342.7 free,    992.3 used,   2634.0 buff/cache     
MiB Swap:   7918.0 total,   7918.0 free,      0.0 used.   2886.6 avail Mem 

    PID USER      PR  NI    VIRT    RES    SHR S  %CPU  %MEM     TIME+ COMMAND
  37962 root      20   0       0      0      0 S   0.2   0.0   0:00.04 29.xvdb-0
      1 root      20   0   23640  15444  10576 S   0.0   0.4   1:04.18 systemd
      2 root      20   0       0      0      0 S   0.0   0.0   0:00.86 kthreadd
      3 root      20   0       0      0      0 S   0.0   0.0   0:00.02 pool_workqueue_release
      4 root       0 -20       0      0      0 I   0.0   0.0   0:00.00 kworker/R-rcu_gp
      5 root       0 -20       0      0      0 I   0.0   0.0   0:00.00 kworker/R-sync_wq
      6 root       0 -20       0      0      0 I   0.0   0.0   0:00.00 kworker/R-kvfree_rcu_reclaim
      7 root       0 -20       0      0      0 I   0.0   0.0   0:00.00 kworker/R-slub_flushwq
      8 root       0 -20       0      0      0 I   0.0   0.0   0:00.00 kworker/R-netns
work qrexec-daemon alive=YES personal qrexec-daemon alive=YES
work qvm-run after untrusted shutdown: ok
personal qvm-run after untrusted shutdown: ok
-- 6. pause and resume work; none of its dom0 daemons may exit or spin
after qvm-pause (5 s): state=Paused qrexec-daemon=alive qubes-guid=alive qubesdb-daemon=alive qrexec-daemon_cpu_ticks_while_paused=0
after qvm-unpause: state=Running qrexec-daemon=alive qubes-guid=alive qubesdb-daemon=alive cmd=after-unpause-ok
-- 7. #48 check: qrexec-client -w 5 to a live qube that never connects times out after 5 s
work qrexec-daemon syscall before SIGSTOP: 271 0x7fff74a1e5d0 0x5 0x7fff74a1e130 0x7fff74a1e270 0x8 0x0 0x7fff74a1e110 0x7d23e5f4a010
qrexec-client -w 5 exit=125 after 5 s
  qcw5: 2026-12-14 10:44:31.485 qrexec-client[39011]: vchan_timeout.c:46:qubes_wait_for_vchan_connection_with_timeout: vchan connection timeout
  qcw5: 2026-12-14 10:44:31.485 qrexec-client[39011]: qrexec-client.c:408:main: qrexec connection timeout
-- 8. #48 check: fill work control vchan until qrexec-daemon blocks, kill personal (no effect), then kill work
work qrexec-daemon pid=37958 alive=YES syscall=7 0x7fff74a1e150 0x2 0xffffffff 0x7fff74a1e270 0x0 0x0 0x7fff74a1e120 0x7d23e5f49add wchan=poll_schedule_timeout.constprop.0
-- 8a. kill another qube (personal) while work qrexec-daemon is blocked
after personal kill: work qrexec-daemon alive=YES cpu_ticks_5s=0 syscall=7 0x7fff74a1e150 0x2 0xffffffff 0x7d23e0000df0 0x0 0x0 0x7fff74a1e120 0x7d23e5f49add
xl list after personal kill:
Name                                        ID   Mem VCPUs	State	Time(s)
Domain-0                                     0  4080     6     r-----    7508.5
work                                  29   884     2     -b----      76.8
-- 8b. kill work while qrexec-daemon is blocked on full control vchan (and qubes-guid/qubesdb-daemon connected)
after work kill: qrexec-daemon_gone=1735ms qubes-guid_gone=1735ms qubesdb-daemon_gone=1735ms xl_clean=1735ms
Name                                        ID   Mem VCPUs	State	Time(s)
Domain-0                                     0  4080     6     r-----    7511.5
-- 9. restart untrusted after shutdown to verify clean restart
untrusted restart exit=0 after 29 s; cmd=restarted-ok
untrusted final shutdown exit=0
dom0 top at the end of the dom0 checks:
top - 10:45:37 up  4:35,  5 users,  load average: 0.43, 0.26, 0.13
Tasks: 319 total,   1 running, 318 sleeping,   0 stopped,   0 zombie
%Cpu(s):  0.0 us,  0.1 sy,  0.0 ni, 99.8 id,  0.0 wa,  0.0 hi,  0.0 si,  0.0 st 
MiB Mem :   3878.9 total,    331.6 free,   1001.5 used,   2635.6 buff/cache     
MiB Swap:   7918.0 total,   7918.0 free,      0.0 used.   2877.4 avail Mem 

    PID USER      PR  NI    VIRT    RES    SHR S  %CPU  %MEM     TIME+ COMMAND
   2150 root      20   0  377120  58384  25104 S   0.2   1.5   1:15.71 qubesd
   3220 root      20   0    2812   1244   1112 S   0.2   0.0   0:23.35 meminfo-writer
  21196 root      20   0       0      0      0 I   0.2   0.0   0:00.17 kworker/4:2-mm_percpu_wq
  42946 root      20   0  233364   5368   3276 R   0.2   0.1   0:00.02 top
      1 root      20   0   23640  15444  10576 S   0.0   0.4   1:04.27 systemd
== dom0 run=pr49 done 2026-12-14T10:45:38Z
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/<TRACKER_SHA>/proofs/QubesOS__qubes-core-vchan-xen__49-rebase-866285a/raw/dom0-pr.log

```text
== VM run=pr49 template=fedora-44-pr49 start 2026-12-14T10:45:38Z
dom0 boot_id=8c4341f8-ad21-4097-9129-f8a63e40e6ca hostname=dom0 uname=6.18.64-1.qubes.fc41.x86_64 xen=4.19.6 dom0_ksm=0
dom0 libvchan: qubes-libvchan-xen-4.2.8-1.fc41.pr49.x86_64 sha256=297ed24988cdb23c5fe974d1102de9e79f22fa6d52e089ac9b12f420a301f2b4

=== test-ioctl-restricted (run=pr49): template=fedora-44-pr49 kernel=6.18.64-1.fc41-ioctl-r qrexec_timeout=240
qvm-start exit=0 after 32 s
guest boot_id=f4012982-9f69-432d-9f67-1d26c42c79c3 kernel=6.18.64-1.qubes.fc41.x86_64 cmdline_privcmd=restricted
xen_evtchn: path=/lib/modules/6.18.64-1.qubes.fc41.x86_64/kernel/drivers/xen/xen-evtchn.ko sig= taint=OE
libvchan: qubes-libvchan-xen-4.2.8-1.fc44.pr49.x86_64 sha256=97f8e64a5b29bcffede961d907af920e5d5a76497d06b2cab4fcb6bc8669a926
qubesdb-read /name: test-ioctl-restricted
gui-agent: active; Xorg: not-running
qrexec-agent pid 616: /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc, | eventpoll_fds=0 xenbus_fds=0
qubesdb-daemon pid 258: /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntdev, | eventpoll_fds=0 xenbus_fds=0
qubes-gui pid 629: /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc, | eventpoll_fds=0 xenbus_fds=0
-- GUI window from test-ioctl-restricted (the qube's GUI agent uses this libvchan)
dom0 window for test-ioctl-restricted: 0x01c00188  0 dom0 V49-VMGUI-test-ioctl-restricted
VM_GUI_WINDOW_OPEN_FOR_SCREENSHOT tag=test-ioctl-restricted
-- waiting-state check (vchan-wait-test): fds at init (t=2s), then kill peer at t=4s
peer peer domid=34
vchan-wait-test t=2s pid=1076 /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc, | eventpoll=0 xenbus=0
peer killed for waiting-state check at 10:47:06
vchan-wait-test exit=0 (124=timeout 25s)
  vwt: waiting for a client from domain 34
  vwt: libvchan_wait returned -1 after 10 s; libvchan_is_open: 0
-- connected peer-death check: test-ioctl-restricted -> peer test.V49Hold, kill peer after 6 s
peer killed at 10:47:52
caller exit=255 after 11 s (124 = still waiting at 60 s)
  out: 2026-12-14 10:47:55.144 qrexec-client-vm[1102]: process_io.c:251:qrexec_process_io: vchan connection closed early (fds: 1 -1 -1, status: -1 -1)
-- normal call after peer restart (test-ioctl-restricted -> peer test.V49Count, 3 MB)
3000000
fwd_3MB exit=0
-- reverse call (vchan client role in test-ioctl-restricted): peer -> test-ioctl-restricted test.V49Count, 3 MB
3000000
rev_3MB exit=0
-- qvm-copy from test-ioctl-restricted to peer (4 MB)
43c23129372a909c64b92fcc41b48ce709f8ae2e38b4818b901eacda6b49826f  /tmp/vcopy.bin
In order to avoid typing target qube name twice, use qvm-copy/qvm-move instead of qvm-copy-to-vm/qvm-move-to-vm.
sent 0/3907 KB
sent 3907/3907 KB
vm qvm-copy exit=0
43c23129372a909c64b92fcc41b48ce709f8ae2e38b4818b901eacda6b49826f  /home/user/QubesIncoming/test-ioctl-restricted/vcopy.bin
-- dom0 -> qube calls: ok ok ok ok ok 
shutdown exit=0 after 5 s

=== test-restricted (run=pr49): template=fedora-44-pr49 kernel=6.18.64-1.fc41-r qrexec_timeout=240
qvm-start exit=0 after 30 s
guest boot_id=f3d1c39d-7c6c-441b-9907-143ca6cd2bf2 kernel=6.18.64-1.qubes.fc41.x86_64 cmdline_privcmd=restricted
xen_evtchn: path=/lib/modules/6.18.64-1.qubes.fc41.x86_64/kernel/drivers/xen/xen-evtchn.ko sig=Build time autogenerated kernel key taint=
libvchan: qubes-libvchan-xen-4.2.8-1.fc44.pr49.x86_64 sha256=97f8e64a5b29bcffede961d907af920e5d5a76497d06b2cab4fcb6bc8669a926
qubesdb-read /name: test-restricted
gui-agent: active; Xorg: not-running
qrexec-agent pid 616: /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc, 2 /dev/xen/hypercall, 3 /dev/xen/privcmd, | eventpoll_fds=0 xenbus_fds=0
qubesdb-daemon pid 263: /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntdev, 2 /dev/xen/hypercall, 3 /dev/xen/privcmd, | eventpoll_fds=0 xenbus_fds=0
qubes-gui pid 629: /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc, 2 /dev/xen/hypercall, 3 /dev/xen/privcmd, | eventpoll_fds=0 xenbus_fds=0
-- GUI window from test-restricted (the qube's GUI agent uses this libvchan)
dom0 window for test-restricted: 0x02200188  0 dom0 V49-VMGUI-test-restricted
VM_GUI_WINDOW_OPEN_FOR_SCREENSHOT tag=test-restricted
-- waiting-state check (vchan-wait-test): fds at init (t=2s), then kill peer at t=4s
peer peer domid=36
vchan-wait-test t=2s pid=1063 /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc, | eventpoll=0 xenbus=0
peer killed for waiting-state check at 10:49:41
vchan-wait-test t=14s pid=1063 /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc, 2 /dev/xen/hypercall, 3 /dev/xen/privcmd,
vchan-wait-test exit=124 (124=timeout 25s)
  vwt: waiting for a client from domain 36
-- connected peer-death check: test-restricted -> peer test.V49Hold, kill peer after 6 s
peer killed at 10:50:48
caller exit=124 after 60 s (124 = still waiting at 60 s)
-- normal call after peer restart (test-restricted -> peer test.V49Count, 3 MB)
3000000
fwd_3MB exit=0
-- reverse call (vchan client role in test-restricted): peer -> test-restricted test.V49Count, 3 MB
3000000
rev_3MB exit=0
-- qvm-copy from test-restricted to peer (4 MB)
43d5fbbfa7de22b50a55aa42be454bab78438233005289c82d4ba542e0d25e4a  /tmp/vcopy.bin
In order to avoid typing target qube name twice, use qvm-copy/qvm-move instead of qvm-copy-to-vm/qvm-move-to-vm.
sent 0/3907 KB
sent 3907/3907 KB
vm qvm-copy exit=0
43d5fbbfa7de22b50a55aa42be454bab78438233005289c82d4ba542e0d25e4a  /home/user/QubesIncoming/test-restricted/vcopy.bin
-- dom0 -> qube calls: ok ok ok ok ok 
shutdown exit=0 after 6 s

=== test-default (run=pr49): template=fedora-44-pr49 kernel=6.18.64-1.fc41 qrexec_timeout=240
qvm-start exit=0 after 32 s
guest boot_id=8a935a7b-fff6-4ed1-93ff-c03bc75827bd kernel=6.18.64-1.qubes.fc41.x86_64 cmdline_privcmd=xen_privcmd.unrestricted
xen_evtchn: path=/lib/modules/6.18.64-1.qubes.fc41.x86_64/kernel/drivers/xen/xen-evtchn.ko sig=Build time autogenerated kernel key taint=
libvchan: qubes-libvchan-xen-4.2.8-1.fc44.pr49.x86_64 sha256=97f8e64a5b29bcffede961d907af920e5d5a76497d06b2cab4fcb6bc8669a926
qubesdb-read /name: test-default
gui-agent: active; Xorg: not-running
qrexec-agent pid 618: /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc, 2 /dev/xen/hypercall, 4 /dev/xen/privcmd, | eventpoll_fds=0 xenbus_fds=0
qubesdb-daemon pid 262: /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntdev, 2 /dev/xen/hypercall, 4 /dev/xen/privcmd, | eventpoll_fds=0 xenbus_fds=0
qubes-gui pid 630: /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc, 2 /dev/xen/hypercall, 4 /dev/xen/privcmd, | eventpoll_fds=0 xenbus_fds=0
-- GUI window from test-default (the qube's GUI agent uses this libvchan)
dom0 window for test-default: 0x02200188  0 dom0 V49-VMGUI-test-default
VM_GUI_WINDOW_OPEN_FOR_SCREENSHOT tag=test-default
-- waiting-state check (vchan-wait-test): fds at init (t=2s), then kill peer at t=4s
peer peer domid=39
vchan-wait-test t=2s pid=1061 /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc, | eventpoll=0 xenbus=0
peer killed for waiting-state check at 10:53:25
vchan-wait-test exit=0 (124=timeout 25s)
  vwt: waiting for a client from domain 39
  vwt: libvchan_wait returned -1 after 10 s; libvchan_is_open: 0
-- connected peer-death check: test-default -> peer test.V49Hold, kill peer after 6 s
peer killed at 10:54:12
caller exit=255 after 11 s (124 = still waiting at 60 s)
  out: 2026-12-14 10:54:14.150 qrexec-client-vm[1091]: process_io.c:251:qrexec_process_io: vchan connection closed early (fds: 1 -1 -1, status: -1 -1)
-- normal call after peer restart (test-default -> peer test.V49Count, 3 MB)
3000000
fwd_3MB exit=0
-- reverse call (vchan client role in test-default): peer -> test-default test.V49Count, 3 MB
3000000
rev_3MB exit=0
-- qvm-copy from test-default to peer (4 MB)
ee22dc5f3f940b112b63a8625bb38900f519c1b3701c8d49a507d38176d89041  /tmp/vcopy.bin
In order to avoid typing target qube name twice, use qvm-copy/qvm-move instead of qvm-copy-to-vm/qvm-move-to-vm.
sent 0/3907 KB
sent 3907/3907 KB
vm qvm-copy exit=0
ee22dc5f3f940b112b63a8625bb38900f519c1b3701c8d49a507d38176d89041  /home/user/QubesIncoming/test-default/vcopy.bin
-- dom0 -> qube calls: ok ok ok ok ok 
shutdown exit=0 after 5 s

=== test-ioctl (run=pr49): template=fedora-44-pr49 kernel=6.18.64-1.fc41-ioctl qrexec_timeout=240
qvm-start exit=0 after 31 s
guest boot_id=88435f04-86c0-45c4-9064-2710e5d46276 kernel=6.18.64-1.qubes.fc41.x86_64 cmdline_privcmd=xen_privcmd.unrestricted
xen_evtchn: path=/lib/modules/6.18.64-1.qubes.fc41.x86_64/kernel/drivers/xen/xen-evtchn.ko sig= taint=OE
libvchan: qubes-libvchan-xen-4.2.8-1.fc44.pr49.x86_64 sha256=97f8e64a5b29bcffede961d907af920e5d5a76497d06b2cab4fcb6bc8669a926
qubesdb-read /name: test-ioctl
gui-agent: active; Xorg: not-running
qrexec-agent pid 621: /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc, | eventpoll_fds=0 xenbus_fds=0
qubesdb-daemon pid 259: /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntdev, | eventpoll_fds=0 xenbus_fds=0
qubes-gui pid 629: /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc, | eventpoll_fds=0 xenbus_fds=0
-- GUI window from test-ioctl (the qube's GUI agent uses this libvchan)
dom0 window for test-ioctl: 0x02200188  0 dom0 V49-VMGUI-test-ioctl
VM_GUI_WINDOW_OPEN_FOR_SCREENSHOT tag=test-ioctl
-- waiting-state check (vchan-wait-test): fds at init (t=2s), then kill peer at t=4s
peer peer domid=42
vchan-wait-test t=2s pid=1070 /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc, | eventpoll=0 xenbus=0
peer killed for waiting-state check at 10:55:56
vchan-wait-test exit=0 (124=timeout 25s)
  vwt: waiting for a client from domain 42
  vwt: libvchan_wait returned -1 after 10 s; libvchan_is_open: 0
-- connected peer-death check: test-ioctl -> peer test.V49Hold, kill peer after 6 s
peer killed at 10:56:44
caller exit=255 after 10 s (124 = still waiting at 60 s)
  out: 2026-12-14 10:56:46.418 qrexec-client-vm[1102]: process_io.c:251:qrexec_process_io: vchan connection closed early (fds: 1 -1 -1, status: -1 -1)
-- normal call after peer restart (test-ioctl -> peer test.V49Count, 3 MB)
3000000
fwd_3MB exit=0
-- reverse call (vchan client role in test-ioctl): peer -> test-ioctl test.V49Count, 3 MB
3000000
rev_3MB exit=0
-- qvm-copy from test-ioctl to peer (4 MB)
1dac6279a0c3da62350b52c304d64bf22b58bc57498dc82fe2f7466413ed4313  /tmp/vcopy.bin
In order to avoid typing target qube name twice, use qvm-copy/qvm-move instead of qvm-copy-to-vm/qvm-move-to-vm.
sent 0/3907 KB
sent 3907/3907 KB
vm qvm-copy exit=0
1dac6279a0c3da62350b52c304d64bf22b58bc57498dc82fe2f7466413ed4313  /home/user/QubesIncoming/test-ioctl/vcopy.bin
-- dom0 -> qube calls: ok ok ok ok ok 
shutdown exit=0 after 5 s
dom0 top at the end of the VM checks:
top - 10:57:45 up  4:47,  5 users,  load average: 0.30, 0.28, 0.20
Tasks: 321 total,   1 running, 320 sleeping,   0 stopped,   0 zombie
%Cpu(s):  0.1 us,  0.2 sy,  0.0 ni, 99.6 id,  0.0 wa,  0.1 hi,  0.0 si,  0.1 st 
MiB Mem :   3878.9 total,    320.6 free,    997.8 used,   2650.2 buff/cache     
MiB Swap:   7918.0 total,   7918.0 free,      0.0 used.   2881.1 avail Mem 

    PID USER      PR  NI    VIRT    RES    SHR S  %CPU  %MEM     TIME+ COMMAND
   3220 root      20   0    2812   1244   1112 S   0.2   0.0   0:24.13 meminfo-writer
  54455 root      20   0  233364   5344   3248 R   0.2   0.1   0:00.02 top
      1 root      20   0   23640  15444  10576 S   0.0   0.4   1:05.23 systemd
      2 root      20   0       0      0      0 S   0.0   0.0   0:00.87 kthreadd
      3 root      20   0       0      0      0 S   0.0   0.0   0:00.02 pool_workqueue_release
== VM run=pr49 done 2026-12-14T10:57:45Z
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/<TRACKER_SHA>/proofs/QubesOS__qubes-core-vchan-xen__49-rebase-866285a/raw/vm-pr.log

</details>

<details><summary>This branch with its commit reverted: the qube with restricted privcmd hangs again; dom0 as on main</summary>

dom0 checks, then the checks in qubes based on the test template, as the scripts in `scripts/` of the proof folder print them. Qube names are mapped to role names.

```text
== dom0 run=reverted start 2026-12-14T10:57:45Z
dom0 boot_id=8c4341f8-ad21-4097-9129-f8a63e40e6ca hostname=dom0 uname=6.18.64-1.qubes.fc41.x86_64 xen=4.19.6 dom0_ksm=0
dom0 libvchan: qubes-libvchan-xen-4.2.8-1.fc41.reverted.x86_64 sha256=5ba7276468418a9be6738fc055528fe53310a5426af7e7426e878a4aa6e658ef
/proc/xen/capabilities: control_d
-- 1. qvm-start work, personal, untrusted and verify dom0 daemons loaded the swapped libvchan and armed #48 watch
qvm-start work exit=0 after 51 s
qvm-start personal exit=0 after 45 s
qvm-start untrusted exit=0 after 38 s
work xid=46 qrexec-daemon=55788 qubesdb-daemon=55777 qubes-guid=55816
qrexec-daemon pid=55788 maps=[/usr/lib64/libvchan-xen.so.1 ;] eventpoll=1 /dev/xen=[ 1 /dev/xen/evtchn, 1 /dev/xen/gntdev, 2 /dev/xen/hypercall, 4 /dev/xen/privcmd,]
qubesdb-daemon pid=55777 maps=[/usr/lib64/libvchan-xen.so.1 ;] eventpoll=1 /dev/xen=[ 1 /dev/xen/evtchn, 1 /dev/xen/gntalloc, 2 /dev/xen/hypercall, 4 /dev/xen/privcmd,]
qubes-guid pid=55816 maps=[/usr/lib64/libvchan-xen.so.1 ;] eventpoll=1 /dev/xen=[ 1 /dev/xen/evtchn, 2 /dev/xen/gntdev, 2 /dev/xen/hypercall, 4 /dev/xen/privcmd,]
-- 2. qubes.WaitForSession and 50 MB qvm-run each way on work
WaitForSession exit=0 after 0 s
50MB dom0->qube exit=0 time=2s src=f6749494477ffb36a8f33359801e716f91829526d04c790d0e75a401d2d9cf24 dst=f6749494477ffb36a8f33359801e716f91829526d04c790d0e75a401d2d9cf24 match=YES
50MB qube->dom0 exit=0 time=2s back=f6749494477ffb36a8f33359801e716f91829526d04c790d0e75a401d2d9cf24 match=YES
-- 3. qvm-copy-to-vm between qubes (work -> personal)
b3036b4e9bfe522c91ffec44da2fcb9ace0eadd3d0a2f5357e59f955019c862e  /tmp/copytest.bin
In order to avoid typing target qube name twice, use qvm-copy/qvm-move instead of qvm-copy-to-vm/qvm-move-to-vm.
sent 0/4096 KB
sent 4096/4096 KB
qvm-copy-exit=0
b3036b4e9bfe522c91ffec44da2fcb9ace0eadd3d0a2f5357e59f955019c862e  /home/user/QubesIncoming/work/copytest.bin
-- 4. GUI window in work via qubes-guid
dom0 window for work: 0x02200192  0 dom0 V49-GUI-TEST
GUI_WINDOW_OPEN_FOR_SCREENSHOT run=reverted
qubes-guid still alive: YES
-- 5. shut down untrusted; no libvchan user in dom0 may spin or exit early (CPU ticks over 9 s, CLK_TCK=100)
untrusted shutdown exit=0 after 5 s
pid=2082 cpu_ticks_9s=0 cmd=/usr/bin/qubesdb-daemon 0 dom0 
pid=55777 cpu_ticks_9s=0 cmd=/usr/sbin/qubesdb-daemon 46 work 
pid=55788 cpu_ticks_9s=0 cmd=/usr/sbin/qrexec-daemon -q -u 757c92c5-22ab-4476-8470-d3c281a07c31 -- 46 work user 
pid=55816 cpu_ticks_9s=1 cmd=/usr/bin/qubes-guid -N work -c 0x73d216 -i /usr/share/icons/hicolor/128x128/devices/
pid=55956 cpu_ticks_9s=0 cmd=/usr/sbin/qubesdb-daemon 47 personal 
pid=55964 cpu_ticks_9s=1 cmd=/usr/sbin/qrexec-daemon -q -u a9c4fb33-771a-4c51-b314-b99021d60631 -- 47 personal user 
pid=55966 cpu_ticks_9s=0 cmd=/usr/sbin/qrexec-daemon -q -u 757c92c5-22ab-4476-8470-d3c281a07c31 -- 46 work user 
pid=55974 cpu_ticks_9s=0 cmd=/usr/sbin/qrexec-daemon -q -u 757c92c5-22ab-4476-8470-d3c281a07c31 -- 46 work user 
pid=56001 cpu_ticks_9s=0 cmd=/usr/bin/qubes-guid -N personal -c 0x73d216 -i /usr/share/icons/hicolor/128x128/devices/
pid=56223 cpu_ticks_9s=0 cmd=/usr/sbin/qrexec-daemon -q -u a9c4fb33-771a-4c51-b314-b99021d60631 -- 47 personal user 
pid=56232 cpu_ticks_9s=0 cmd=/usr/sbin/qrexec-daemon -q -u a9c4fb33-771a-4c51-b314-b99021d60631 -- 47 personal user 
dom0 top after untrusted shutdown (2 samples, 4 s apart):
top - 11:00:48 up  4:50,  5 users,  load average: 0.11, 0.28, 0.21
Tasks: 363 total,   1 running, 362 sleeping,   0 stopped,   0 zombie
%Cpu(s):  0.0 us,  0.1 sy,  0.0 ni, 99.4 id,  0.1 wa,  0.1 hi,  0.1 si,  0.2 st 
MiB Mem :   3878.9 total,    333.9 free,    981.1 used,   2654.1 buff/cache     
MiB Swap:   7918.0 total,   7918.0 free,      0.0 used.   2897.9 avail Mem 

    PID USER      PR  NI    VIRT    RES    SHR S  %CPU  %MEM     TIME+ COMMAND
  56001 user      20   0   78636   5528   4564 S   0.2   0.1   0:00.03 qubes-guid
      1 root      20   0   23640  15444  10576 S   0.0   0.4   1:05.44 systemd
      2 root      20   0       0      0      0 S   0.0   0.0   0:00.87 kthreadd
      3 root      20   0       0      0      0 S   0.0   0.0   0:00.02 pool_workqueue_release
      4 root       0 -20       0      0      0 I   0.0   0.0   0:00.00 kworker/R-rcu_gp
      5 root       0 -20       0      0      0 I   0.0   0.0   0:00.00 kworker/R-sync_wq
      6 root       0 -20       0      0      0 I   0.0   0.0   0:00.00 kworker/R-kvfree_rcu_reclaim
      7 root       0 -20       0      0      0 I   0.0   0.0   0:00.00 kworker/R-slub_flushwq
      8 root       0 -20       0      0      0 I   0.0   0.0   0:00.00 kworker/R-netns
work qrexec-daemon alive=YES personal qrexec-daemon alive=YES
work qvm-run after untrusted shutdown: ok
personal qvm-run after untrusted shutdown: ok
-- 6. pause and resume work; none of its dom0 daemons may exit or spin
after qvm-pause (5 s): state=Paused qrexec-daemon=alive qubes-guid=alive qubesdb-daemon=alive qrexec-daemon_cpu_ticks_while_paused=0
after qvm-unpause: state=Running qrexec-daemon=alive qubes-guid=alive qubesdb-daemon=alive cmd=after-unpause-ok
-- 7. #48 check: qrexec-client -w 5 to a live qube that never connects times out after 5 s
work qrexec-daemon syscall before SIGSTOP: 271 0x7ffe5098a390 0x5 0x7ffe50989ef0 0x7ffe5098a030 0x8 0x0 0x7ffe50989ed0 0x73865472a010
qrexec-client -w 5 exit=125 after 5 s
  qcw5: 2026-12-14 11:01:05.639 qrexec-client[56787]: vchan_timeout.c:46:qubes_wait_for_vchan_connection_with_timeout: vchan connection timeout
  qcw5: 2026-12-14 11:01:05.640 qrexec-client[56787]: qrexec-client.c:408:main: qrexec connection timeout
-- 8. #48 check: fill work control vchan until qrexec-daemon blocks, kill personal (no effect), then kill work
work qrexec-daemon pid=55788 alive=YES syscall=7 0x7ffe50989f10 0x2 0xffffffff 0x7ffe5098a030 0x0 0x0 0x7ffe50989ee0 0x738654729add wchan=poll_schedule_timeout.constprop.0
-- 8a. kill another qube (personal) while work qrexec-daemon is blocked
after personal kill: work qrexec-daemon alive=YES cpu_ticks_5s=0 syscall=7 0x7ffe50989f10 0x2 0xffffffff 0x738650000df0 0x0 0x0 0x7ffe50989ee0 0x738654729add
xl list after personal kill:
Name                                        ID   Mem VCPUs	State	Time(s)
Domain-0                                     0  4080     6     r-----    7873.1
work                                  46   884     2     -b----     121.0
-- 8b. kill work while qrexec-daemon is blocked on full control vchan (and qubes-guid/qubesdb-daemon connected)
after work kill: qrexec-daemon_gone=1800ms qubes-guid_gone=1800ms qubesdb-daemon_gone=1800ms xl_clean=1800ms
Name                                        ID   Mem VCPUs	State	Time(s)
Domain-0                                     0  4080     6     r-----    7876.5
-- 9. restart untrusted after shutdown to verify clean restart
untrusted restart exit=0 after 36 s; cmd=restarted-ok
untrusted final shutdown exit=0
dom0 top at the end of the dom0 checks:
top - 11:03:11 up  4:52,  5 users,  load average: 0.76, 0.46, 0.29
Tasks: 322 total,   1 running, 321 sleeping,   0 stopped,   0 zombie
%Cpu(s):  0.1 us,  0.4 sy,  0.0 ni, 99.3 id,  0.0 wa,  0.1 hi,  0.0 si,  0.1 st 
MiB Mem :   3878.9 total,    336.0 free,    976.8 used,   2655.8 buff/cache     
MiB Swap:   7918.0 total,   7918.0 free,      0.0 used.   2902.1 avail Mem 

    PID USER      PR  NI    VIRT    RES    SHR S  %CPU  %MEM     TIME+ COMMAND
   2083 root      20   0  432560  45944  22188 S   0.2   1.2   0:17.43 qmemmand
   3220 root      20   0    2812   1244   1112 S   0.2   0.0   0:24.75 meminfo-writer
  60586 root      20   0  233364   5456   3364 R   0.2   0.1   0:00.03 top
      1 root      20   0   23640  15444  10576 S   0.0   0.4   1:06.26 systemd
      2 root      20   0       0      0      0 S   0.0   0.0   0:00.87 kthreadd
== dom0 run=reverted done 2026-12-14T11:03:11Z
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/<TRACKER_SHA>/proofs/QubesOS__qubes-core-vchan-xen__49-rebase-866285a/raw/dom0-rev.log

```text
== VM run=reverted template=fedora-44-reverted start 2026-12-14T11:03:11Z
dom0 boot_id=8c4341f8-ad21-4097-9129-f8a63e40e6ca hostname=dom0 uname=6.18.64-1.qubes.fc41.x86_64 xen=4.19.6 dom0_ksm=0
dom0 libvchan: qubes-libvchan-xen-4.2.8-1.fc41.reverted.x86_64 sha256=5ba7276468418a9be6738fc055528fe53310a5426af7e7426e878a4aa6e658ef

=== test-default (run=reverted): template=fedora-44-reverted kernel=6.18.64-1.fc41 qrexec_timeout=240
qvm-start exit=0 after 37 s
guest boot_id=73875759-b64b-4083-825e-f2752efa1e59 kernel=6.18.64-1.qubes.fc41.x86_64 cmdline_privcmd=xen_privcmd.unrestricted
xen_evtchn: path=/lib/modules/6.18.64-1.qubes.fc41.x86_64/kernel/drivers/xen/xen-evtchn.ko sig=Build time autogenerated kernel key taint=
libvchan: qubes-libvchan-xen-4.2.8-1.fc44.reverted.x86_64 sha256=24bea6289c7df08e7ab8185b8a836f362338ffc39ba7e040a4d19b7374efb550
qubesdb-read /name: test-default
gui-agent: active; Xorg: not-running
qrexec-agent pid 618: /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc, 2 /dev/xen/hypercall, 4 /dev/xen/privcmd, | eventpoll_fds=0 xenbus_fds=0
qubesdb-daemon pid 261: /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntdev, 2 /dev/xen/hypercall, 4 /dev/xen/privcmd, | eventpoll_fds=0 xenbus_fds=0
qubes-gui pid 629: /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc, 2 /dev/xen/hypercall, 4 /dev/xen/privcmd, | eventpoll_fds=0 xenbus_fds=0
-- GUI window from test-default (the qube's GUI agent uses this libvchan)
dom0 window for test-default: 0x02200188  0 dom0 V49-VMGUI-test-default
VM_GUI_WINDOW_OPEN_FOR_SCREENSHOT tag=test-default
-- waiting-state check (vchan-wait-test): fds at init (t=2s), then kill peer at t=4s
peer peer domid=51
vchan-wait-test t=2s pid=1073 /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc, 2 /dev/xen/hypercall, 4 /dev/xen/privcmd, | eventpoll=0 xenbus=0
peer killed for waiting-state check at 11:04:50
vchan-wait-test exit=0 (124=timeout 25s)
  vwt: waiting for a client from domain 51
  vwt: libvchan_wait returned -1 after 10 s; libvchan_is_open: 0
-- connected peer-death check: test-default -> peer test.V49Hold, kill peer after 6 s
peer killed at 11:05:38
caller exit=255 after 10 s (124 = still waiting at 60 s)
  out: 2026-12-14 11:05:40.673 qrexec-client-vm[1099]: process_io.c:251:qrexec_process_io: vchan connection closed early (fds: 1 -1 -1, status: -1 -1)
-- normal call after peer restart (test-default -> peer test.V49Count, 3 MB)
3000000
fwd_3MB exit=0
-- reverse call (vchan client role in test-default): peer -> test-default test.V49Count, 3 MB
3000000
rev_3MB exit=0
-- qvm-copy from test-default to peer (4 MB)
87259ebb1760f95bd20fd9a38500c61d064d734de95a00feb4422d402d65bc34  /tmp/vcopy.bin
In order to avoid typing target qube name twice, use qvm-copy/qvm-move instead of qvm-copy-to-vm/qvm-move-to-vm.
sent 0/3907 KB
sent 3907/3907 KB
vm qvm-copy exit=0
87259ebb1760f95bd20fd9a38500c61d064d734de95a00feb4422d402d65bc34  /home/user/QubesIncoming/test-default/vcopy.bin
-- dom0 -> qube calls: ok ok ok ok ok 
shutdown exit=0 after 6 s

=== test-ioctl-restricted (run=reverted): template=fedora-44-reverted kernel=6.18.64-1.fc41-ioctl-r qrexec_timeout=150
Error: Cannot connect to qrexec agent for 150 seconds, see /var/log/xen/console/guest-test-ioctl-restricted.log for details
qvm-start exit=1 after 154 s
qube state: Halted
-- console tail (/var/log/xen/console/guest-test-ioctl-restricted.log):
[2026-12-14 11:08:55] .M
.[K[ .[0;31m*.[0;1;31m*.[0m.[0;31m*  .[0m] Job qubes-sysinit.service/start running (1min 56s / no limit)

[2026-12-14 11:08:56] .M
.[K[  .[0;31m*.[0;1;31m*.[0m.[0;31m* .[0m] Job qubes-sysinit.service/start running (1min 56s / no limit)

[2026-12-14 11:08:56] .M
.[K[   .[0;31m*.[0;1;31m*.[0m.[0;31m*.[0m] Job qubes-sysinit.service/start running (1min 57s / no limit)

[2026-12-14 11:08:57] .M
.[K[    .[0;31m*.[0;1;31m*.[0m] Job qubes-sysinit.service/start running (1min 57s / no limit)

[2026-12-14 11:08:57] .M
.[K[     .[0;31m*.[0m] Job qubes-sysinit.service/start running (1min 58s / no limit)

[2026-12-14 11:08:58] .M
.[K[    .[0;31m*.[0;1;31m*.[0m] Job qubes-sysinit.service/start running (1min 58s / no limit)

[2026-12-14 11:08:58] .M
.[K[   .[0;31m*.[0;1;31m*.[0m.[0;31m*.[0m] Job qubes-sysinit.service/start running (1min 59s / no limit)

[2026-12-14 11:08:59] .M
.[K[  .[0;31m*.[0;1;31m*.[0m.[0;31m* .[0m] Job qubes-sysinit.service/start running (1min 59s / no limit)

[2026-12-14 11:08:59] .M
.[K[ .[0;31m*.[0;1;31m*.[0m.[0;31m*  .[0m] Job qubes-sysinit.service/start running (2min / no limit)

[2026-12-14 11:09:00] .M
.[K[.[0;31m*.[0;1;31m*.[0m.[0;31m*   .[0m] Job qubes-sysinit.service/start running (2min / no limit)

[2026-12-14 11:09:00] .M
.[K[.[0;1;31m*.[0m.[0;31m*    .[0m] Job qubes-sysinit.service/start running (2min 1s / no limit)

[2026-12-14 11:09:01] .M
.[K[.[0m.[0;31m*     .[0m] Job qubes-sysinit.service/start running (2min 1s / no limit)

[2026-12-14 11:09:01] .M
.[K[.[0;1;31m*.[0m.[0;31m*    .[0m] Job qubes-sysinit.service/start running (2min 2s / no limit)

[2026-12-14 11:09:02] .M
.[K[.[0;31m*.[0;1;31m*.[0m.[0;31m*   .[0m] Job qubes-sysinit.service/start running (2min 2s / no limit)

[2026-12-14 11:09:02] .M
.[K[ .[0;31m*.[0;1;31m*.[0m.[0;31m*  .[0m] Job qubes-sysinit.service/start running (2min 3s / no limit)

[2026-12-14 11:09:03] .M
.[K[  .[0;31m*.[0;1;31m*.[0m.[0;31m* .[0m] Job qubes-sysinit.service/start running (2min 3s / no limit)

[2026-12-14 11:09:03] .M
.[K[   .[0;31m*.[0;1;31m*.[0m.[0;31m*.[0m] Job qubes-sysinit.service/start running (2min 4s / no limit)

[2026-12-14 11:09:04] .M
.[K[    .[0;31m*.[0;1;31m*.[0m] Job qubes-sysinit.service/start running (2min 4s / no limit)

[2026-12-14 11:09:04] .M
.[K[     .[0;31m*.[0m] Job qubes-sysinit.service/start running (2min 5s / no limit)

[2026-12-14 11:09:05] .M
.[K[    .[0;31m*.[0;1;31m*.[0m] Job qubes-sysinit.service/start running (2min 5s / no limit)

[2026-12-14 11:08:58] .M
.[K[    .[0;31m*.[0;1;31m*.[0m] Job qubes-sysinit.service/start running (1min 58s / no limit)

[2026-12-14 11:08:58] .M
.[K[   .[0;31m*.[0;1;31m*.[0m.[0;31m*.[0m] Job qubes-sysinit.service/start running (1min 59s / no limit)

[2026-12-14 11:08:59] .M
.[K[  .[0;31m*.[0;1;31m*.[0m.[0;31m* .[0m] Job qubes-sysinit.service/start running (1min 59s / no limit)

[2026-12-14 11:08:59] .M
.[K[ .[0;31m*.[0;1;31m*.[0m.[0;31m*  .[0m] Job qubes-sysinit.service/start running (2min / no limit)

[2026-12-14 11:09:00] .M
.[K[.[0;31m*.[0;1;31m*.[0m.[0;31m*   .[0m] Job qubes-sysinit.service/start running (2min / no limit)

[2026-12-14 11:09:00] .M
.[K[.[0;1;31m*.[0m.[0;31m*    .[0m] Job qubes-sysinit.service/start running (2min 1s / no limit)

[2026-12-14 11:09:01] .M
.[K[.[0m.[0;31m*     .[0m] Job qubes-sysinit.service/start running (2min 1s / no limit)

[2026-12-14 11:09:01] .M
.[K[.[0;1;31m*.[0m.[0;31m*    .[0m] Job qubes-sysinit.service/start running (2min 2s / no limit)

[2026-12-14 11:09:02] .M
.[K[.[0;31m*.[0;1;31m*.[0m.[0;31m*   .[0m] Job qubes-sysinit.service/start running (2min 2s / no limit)

[2026-12-14 11:09:02] .M
.[K[ .[0;31m*.[0;1;31m*.[0m.[0;31m*  .[0m] Job qubes-sysinit.service/start running (2min 3s / no limit)

[2026-12-14 11:09:03] .M
.[K[  .[0;31m*.[0;1;31m*.[0m.[0;31m* .[0m] Job qubes-sysinit.service/start running (2min 3s / no limit)

[2026-12-14 11:09:03] .M
.[K[   .[0;31m*.[0;1;31m*.[0m.[0;31m*.[0m] Job qubes-sysinit.service/start running (2min 4s / no limit)

[2026-12-14 11:09:04] .M
.[K[    .[0;31m*.[0;1;31m*.[0m] Job qubes-sysinit.service/start running (2min 4s / no limit)

[2026-12-14 11:09:04] .M
.[K[     .[0;31m*.[0m] Job qubes-sysinit.service/start running (2min 5s / no limit)

[2026-12-14 11:09:05] .M
.[K[    .[0;31m*.[0;1;31m*.[0m] Job qubes-sysinit.service/start running (2min 5s / no limit)

dom0 top at the end of the VM checks:
top - 11:09:21 up  4:59,  5 users,  load average: 0.47, 0.32, 0.27
Tasks: 319 total,   1 running, 318 sleeping,   0 stopped,   0 zombie
%Cpu(s):  0.0 us,  0.2 sy,  0.0 ni, 99.7 id,  0.0 wa,  0.0 hi,  0.0 si,  0.0 st 
MiB Mem :   3878.9 total,    329.5 free,    977.7 used,   2661.4 buff/cache     
MiB Swap:   7918.0 total,   7918.0 free,      0.0 used.   2901.2 avail Mem 

    PID USER      PR  NI    VIRT    RES    SHR S  %CPU  %MEM     TIME+ COMMAND
  65487 root      20   0  233364   5368   3276 R   0.5   0.1   0:00.03 top
   1065 root      20   0   34712  10600   8296 S   0.2   0.3   0:30.37 systemd-udevd
  57509 root      20   0       0      0      0 I   0.2   0.0   0:00.08 kworker/3:2-mm_percpu_wq
  61469 root      20   0       0      0      0 I   0.2   0.0   0:02.03 kworker/u24:1-flush-252:4
      1 root      20   0   23640  15444  10576 S   0.0   0.4   1:06.62 systemd
== VM run=reverted done 2026-12-14T11:09:21Z
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/<TRACKER_SHA>/proofs/QubesOS__qubes-core-vchan-xen__49-rebase-866285a/raw/vm-rev.log

</details>

<details><summary>Build checks: gcc and clang with -Werror and ASan/UBSan, -DCONFIG_STUBDOM, Xen 4.22 headers, Debian 13</summary>

`build-method/checks-f44.sh`, `checks-xen422.sh` and `checks-deb13.sh` with the repository's `-Wall -Wextra -Werror`.

```text
Fedora Linux 44 (Container Image); gcc (GCC) 16.2.1 20261029 (Red Hat 16.2.1-3); clang version 22.1.8 (Fedora 22.1.8-4.fc44); xencontrol 4.21.0
BUILD 866285a (866285adb878) cc=gcc extra=[]: OK
BUILD 866285a (866285adb878) cc=gcc extra=[-DHAVE_RELEASE_DOMAIN_DOMID_WATCH]: OK
BUILD 866285a (866285adb878) cc=gcc extra=[-fsanitize=address,undefined]: OK
BUILD 866285a (866285adb878) cc=clang extra=[]: OK
BUILD 866285a (866285adb878) cc=clang extra=[-DHAVE_RELEASE_DOMAIN_DOMID_WATCH]: OK
BUILD 866285a (866285adb878) cc=clang extra=[-fsanitize=address,undefined]: OK
SYMBOLS 866285a: 17 exported libvchan_* symbols; new vs 866285a: 
SYNTAX -DCONFIG_STUBDOM 866285a io.c: OK
SYNTAX -DCONFIG_STUBDOM 866285a init.c: OK
BUILD pr49 (aa5f0b995a50) cc=gcc extra=[]: OK
BUILD pr49 (aa5f0b995a50) cc=gcc extra=[-DHAVE_RELEASE_DOMAIN_DOMID_WATCH]: OK
BUILD pr49 (aa5f0b995a50) cc=gcc extra=[-fsanitize=address,undefined]: OK
BUILD pr49 (aa5f0b995a50) cc=clang extra=[]: OK
BUILD pr49 (aa5f0b995a50) cc=clang extra=[-DHAVE_RELEASE_DOMAIN_DOMID_WATCH]: OK
BUILD pr49 (aa5f0b995a50) cc=clang extra=[-fsanitize=address,undefined]: OK
SYMBOLS pr49: 18 exported libvchan_* symbols; new vs 866285a: libvchan__use_xc_at_init 
SYNTAX -DCONFIG_STUBDOM pr49 io.c: OK
SYNTAX -DCONFIG_STUBDOM pr49 init.c: OK
BUILD pr49-reverted (fdcaab59fa8e) cc=gcc extra=[]: OK
BUILD pr49-reverted (fdcaab59fa8e) cc=gcc extra=[-DHAVE_RELEASE_DOMAIN_DOMID_WATCH]: OK
BUILD pr49-reverted (fdcaab59fa8e) cc=gcc extra=[-fsanitize=address,undefined]: OK
BUILD pr49-reverted (fdcaab59fa8e) cc=clang extra=[]: OK
BUILD pr49-reverted (fdcaab59fa8e) cc=clang extra=[-DHAVE_RELEASE_DOMAIN_DOMID_WATCH]: OK
BUILD pr49-reverted (fdcaab59fa8e) cc=clang extra=[-fsanitize=address,undefined]: OK
SYMBOLS pr49-reverted: 17 exported libvchan_* symbols; new vs 866285a: 
SYNTAX -DCONFIG_STUBDOM pr49-reverted io.c: OK
SYNTAX -DCONFIG_STUBDOM pr49-reverted init.c: OK
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/<TRACKER_SHA>/proofs/QubesOS__qubes-core-vchan-xen__49-rebase-866285a/build-logs/checks-f44.log

```text
xen source: RELEASE-4.22.0 d45d5687f144
pkg-config dir: /x/tools/pkg-config
pkg-config xencontrol: 4.22.0
BUILD xen-4.22.0 866285a (866285adb878): OK; defines: -DHAVE_RELEASE_DOMAIN_DOMID_WATCH -DHAVE_XC_DOMAIN_GETINFO_SINGLE 
BUILD xen-4.22.0 pr49 (aa5f0b995a50): OK; defines: -DHAVE_RELEASE_DOMAIN_DOMID_WATCH -DHAVE_XC_DOMAIN_GETINFO_SINGLE 
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/<TRACKER_SHA>/proofs/QubesOS__qubes-core-vchan-xen__49-rebase-866285a/build-logs/checks-xen422.log

```text
Debian GNU/Linux 13 (trixie); gcc (Debian 14.2.0-19) 14.2.0; xencontrol 4.20.0
BUILD debian13 866285a (866285adb878): OK
BUILD debian13 pr49 (aa5f0b995a50): OK
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/<TRACKER_SHA>/proofs/QubesOS__qubes-core-vchan-xen__49-rebase-866285a/build-logs/checks-deb13.log

</details>

Written with AI assistance.
