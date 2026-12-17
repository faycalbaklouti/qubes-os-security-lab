# Context for council round 2: tracker note and proof page for ENTRY-XEN-F02

Neither text goes to another project. The tracker note stays in our public audit tracker, and the proof page is published there. Kind and route are settled: the Claude re-verification (ENTRY-XEN-20261217-ver2) rated FINDING-02 bug:low, tracker note only, and the orchestrator's 17 Dec 22:02Z decision makes that verdict the one that counts. Non-security submissions are stopped (user decision, 14 Dec). The routing judge (Gemini 4 Neon) had proposed sec:low and a mail to security@xenproject.org; round 1 (plan) answered that.

Judge both texts for accuracy against the logs and sources below, and for what a reader needs first.

## Sources (checked by the writer)
- RELEASE-4.22.0 tools/xenstored/core.c 2329-2352: setup_structure() gives @releaseDomain { priv_domid, XS_PERM_NONE }, { DOMID_ANY, XS_PERM_READ }; RELEASE-4.19.6 core.c 2320: manual_node("@releaseDomain", NULL).
- RELEASE-4.22.0 watch.c 84-121: watch_permitted() lets any connection with read access get the event. domain.c 710-715 (do_check_domain, at shutdown, WATCH_DOM) and 685 (destroy_domain, WATCH_BOTH). domain.c 46-48 and 884: watch depth is in every new domain's features.
- docs/misc/xenstore.txt 257-258: "When a <path> is modified (including path creation, removal, contents change or permissions change) this generates an event"; 280-281: "<wspecial> events are sent to privileged callers or explicitly via SET_PERMS enabled domains only."
- qubes-core-admin fb2b66d8 qubes/vm/dispvm.py 1163-1175: DispVM.cleanup() calls await self.kill().
- Linux drivers/xen/xenbus/xenbus_dev_frontend.c xenbus_write_watch(): forwards only path and token.
- qubes-vmm-xen patch 1011 "Always allocate domid sequentially, and do not reuse them"; qubes-vmm-xen main has no patch touching tools/xenstored.
- libvchan vchan/init.c (client init) and qubes-vmm-xen-stubdom-linux helpers/vchan-socket-proxy.c both call xs_watch(xs, "@releaseDomain", "release").
- Cover letter v2 (xen-devel 2026-04 msg01410): "In order to allow guests to know that a Xenstore entry permission might have gone stale, allow unprivileged guests to receive @releaseDomain watch events. This doesn't open a security hole, as the only knowledge which can by gathered from that change is that a domain is gone, not that a domain with a specific domid is existing." and "We decided to delay this patch series until the watch depth feature has been committed, as with that feature available it is now possible for a guest to handle the death of a specific domain in a sane way." The corner case it fixes: a new guest that gets the domid of a removed guest inherits its permissions.
- XSA-115 fix 190ddd3403: special watches "should be allowed for privileged callers only, as they allow to gain information about presence of other guests on the host". QSB-063 quotes Xen: "non-sensitive domain and device lifecycle events". Qubes XSA table: "XSA-115 Yes | QSB-063".
- Our RFC of 11 Dec to xen-devel: lore message <email>, "[RFC PATCH] tools/xenstored: fix NULL dereference for DOMID_ANY from socket clients".

## Raw log: logs/r44-live-run.log
=== R4.4 FINDING-02 live run, start 2026-12-17T22:28:53Z
host=dom0 boot_id=2a470b50-5cf6-4b01-8848-acf6ae3e5d7a
Qubes release 4.4.1 (Rdevel)
[lab note, shortened: nested KVM test install of Qubes OS R4.4 from Qubes-devel.202612061907-x86_64.iso, the weekly devel build signed by the Qubes OS Weekly Builds Signing Key]
--- packages
xen-hypervisor-4.22.0-1.18.fc41.x86_64
xen-runtime-4.22.0-1.18.fc41.x86_64
xen-libs-4.22.0-1.18.fc41.x86_64
qubes-core-dom0-4.4.1-1.99.fc41.noarch
qubes-libvchan-xen-4.2.8-1.7.fc41.x86_64
Version     : 4.22.0
Release     : 1.18.fc41
Install Date: Thu 17 Dec 2026 03:08:59 PM UTC
Signature   : EdDSA/SHA256, Thu 10 Dec 2026 11:52:40 AM UTC, Key ID c7abbe591cbe626c
Source RPM  : xen-4.22.0-1.18.fc41.src.rpm
Build Date  : Tue 08 Dec 2026 12:00:00 AM UTC
Build Host  : reproducible
Version     : 4.22.0
Release     : 1.18.fc41
Signature   : EdDSA/SHA256, Thu 10 Dec 2026 11:52:39 AM UTC, Key ID c7abbe591cbe626c
Source RPM  : xen-4.22.0-1.18.fc41.src.rpm
Build Date  : Tue 08 Dec 2026 12:00:00 AM UTC
--- hypervisor
xen_major              : 4
xen_minor              : 22
xen_extra              : .0
xen_changeset          : 
xen_commandline        : placeholder console=vga,com1 com1=115200,8n1 dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096
cc_compile_date        : Tue Dec  8 00:00:00 UTC 2026
ksm_run=0
--- xenstored
xenstored pid=2128 exe=/usr/sbin/xenstored cmdline=/usr/sbin/xenstored --pid-file /var/run/xen/xenstored.pid 
no oxenstored installed
xen-runtime-4.22.0-1.18.fc41.x86_64
.M.......  g /var/run/xenstored
rpm -V xen-runtime: no change to xenstored files
5b463f35209b146dfcc6c13d60aa7e6cb7bdc173852cc65e126e23632abb21dc  /usr/sbin/xenstored
dom0 get-perms @releaseDomain: n0 r32757
dom0 get-perms @introduceDomain: n0
=== test qubes
untrusted|Halted|AppVM|fedora-44-xfce|-
vault|Halted|AppVM|fedora-44-xfce|-
work|Halted|AppVM|fedora-44-xfce|-
default_dispvm=default-dvm
=== start the watcher qube and the watcher (normal user, not told any other domid)
uid=1000(user) gid=1000(user) groups=1000(user),98(qubes) context=unconfined_u:unconfined_r:unconfined_t:s0-s0:c0.c1023
crw-rw----. 1 root qubes 10, 258 Dec 17 22:29 /dev/xen/xenbus
6.18.68-1.qubes.34.fc41.x86_64
9e110036174358e7351945f7574eac47b76b3284cab232705bfafdeba7406bfb  /home/user/xs_release_watch.py
started
22:29:34.517Z uid=1000 own_domid=10
22:29:34.525Z GET_PERMS @releaseDomain: n0|r32757|
22:29:34.531Z GET_PERMS @introduceDomain: error EACCES|
22:29:34.532Z WATCH @releaseDomain: OK|
22:29:34.699Z WATCH @releaseDomain/<domid> for domids 1-60 except 10: 59 set, failed: none
22:29:36.716Z initial firings when the watches were set (not events): 60
22:29:36.716Z READY
watcher domid=10, watch window 1-60
=== phase A (stock R4.4): start vault, then shut it down
vault domid=11
phase A shutdown starts 22:30:15.844Z
vault halted 22:30:20.727Z
22:30:19.209Z EVENT @releaseDomain/11|dom11|
22:30:19.221Z EVENT @releaseDomain|plain|
22:30:19.283Z EVENT @releaseDomain|plain|
22:30:19.283Z EVENT @releaseDomain/11|dom11|
=== phase B (stock R4.4): start and stop work, then one disposable call
work domid=12
phase B shutdown starts 22:30:59.094Z
work halted 22:31:04.297Z
22:31:02.463Z EVENT @releaseDomain/12|dom12|
22:31:02.473Z EVENT @releaseDomain|plain|
22:31:02.543Z EVENT @releaseDomain|plain|
22:31:02.544Z EVENT @releaseDomain/12|dom12|
disposable call starts 22:31:07.486Z
disposable ran in disp4877
disposable call done 22:31:11.252Z
Name                                        ID   Mem VCPUs	State	Time(s)
Domain-0                                     0  4080     4     r-----     248.9
sys-net                                      1   399     2     -b----     168.3
sys-net-dm                                   2   128     1     -b----       2.2
sys-usb                                      3   299     2     r-----     172.5
sys-usb-dm                                   4   128     1     -b----       2.2
sys-firewall                                 5  3984     2     r-----     246.4
untrusted                                   10   384     2     -b----      78.7
disp9678                                    13   400     1     r-----       6.0
22:31:09.338Z EVENT @releaseDomain|plain|
22:31:09.339Z EVENT @releaseDomain/6|dom6|
=== phase C (R4.3 permission restored by hand, stand-in fix): dom0 sets @releaseDomain to n0
dom0 set-perms @releaseDomain n0: OK
dom0 get-perms @releaseDomain: n0
22:29:34.525Z GET_PERMS @releaseDomain: n0|r32757|
22:29:34.531Z GET_PERMS @introduceDomain: error EACCES|
=== phase D (after): start vault, check qrexec in both qubes, shut vault down
vault domid=14 (inside the watch window: yes)
qrexec into vault: user 6.18.68-1.qubes.34.fc41.x86_64 
qrexec into untrusted: watcher-qube-ok
phase D shutdown starts 22:33:57.131Z
vault halted 22:34:02.627Z
vault|Halted
events after phase D shutdown start (expect none):
--- stop the watcher and print its whole log
22:29:34.517Z uid=1000 own_domid=10
22:29:34.525Z GET_PERMS @releaseDomain: n0|r32757|
22:29:34.531Z GET_PERMS @introduceDomain: error EACCES|
22:29:34.532Z WATCH @releaseDomain: OK|
22:29:34.699Z WATCH @releaseDomain/<domid> for domids 1-60 except 10: 59 set, failed: none
22:29:36.716Z initial firings when the watches were set (not events): 60
22:29:36.716Z READY
22:30:19.209Z EVENT @releaseDomain/11|dom11|
22:30:19.221Z EVENT @releaseDomain|plain|
22:30:19.283Z EVENT @releaseDomain|plain|
22:30:19.283Z EVENT @releaseDomain/11|dom11|
22:31:02.463Z EVENT @releaseDomain/12|dom12|
22:31:02.473Z EVENT @releaseDomain|plain|
22:31:02.543Z EVENT @releaseDomain|plain|
22:31:02.544Z EVENT @releaseDomain/12|dom12|
22:31:09.338Z EVENT @releaseDomain|plain|
22:31:09.339Z EVENT @releaseDomain/6|dom6|
22:31:19.112Z EVENT @releaseDomain|plain|
22:34:05.844Z DONE
PHASES tA=22:30:15.844Z tB=22:30:59.094Z tB2=22:31:07.486Z tC=22:31:19.483Z tD=22:33:57.131Z W=10 VA=11 WB=12 VD=14
Name                                        ID   Mem VCPUs	State	Time(s)
Domain-0                                     0  4080     4     r-----     287.5
sys-net                                      1   399     2     -b----     197.8
sys-net-dm                                   2   128     1     -b----       2.3
sys-usb                                      3   299     2     -b----     195.8
sys-usb-dm                                   4   128     1     -b----       2.3
sys-firewall                                 5  3869     2     r-----     377.8
disp9678                                    13   828     2     --p---     189.4
=== R4.4 FINDING-02 live run, end 2026-12-17T22:34:14Z


## Raw log: logs/r43-control.log
=== R4.3 control for FINDING-02, start 2026-12-17T22:18:03Z
host=dom0 boot_id=e9a577f1-113b-43c8-89f9-a1968ce39ff8
Qubes release 4.3.2 (R4.3)
xen-hypervisor-4.19.6-9.fc41.x86_64
xen-runtime-4.19.6-9.fc41.x86_64
xen-libs-4.19.6-9.fc41.x86_64
qubes-core-dom0-4.3.53-1.fc41.noarch
xen_major              : 4
xen_minor              : 19
xen_extra              : .6
xen_changeset          : 
xen_commandline        : placeholder console=com1,vga com1=115200,8n1 dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 no-real-mode edd=off
ksm_run=0
xenstored pid=1475 exe=/usr/sbin/xenstored cmdline=/usr/sbin/xenstored --pid-file /var/run/xen/xenstored.pid 
xen-runtime-4.19.6-9.fc41.x86_64
.M.......  g /var/run/xenstored
rpm -V xen-runtime: no change to xenstored files
63b43a9ac1b526e64ab6aca84dc13ad1101189682c84c63e96372381181f6f0b  /usr/sbin/xenstored
dom0 get-perms @releaseDomain: n0
dom0 get-perms @introduceDomain: n0
=== qvm-create with the freed names
e2e-xenver-victim|Halted|AppVM|fedora-44-xfce|-
e2e-xenver-watch|Halted|AppVM|fedora-44-xfce|-
  vm-e2e-xenver-victim-private              
  vm-e2e-xenver-watch-private               
=== start both qubes
domids: watcher=415 victim=416 (the watcher is not told the victim's domid)
uid=1000(user) gid=1000(user) groups=1000(user),98(qubes) context=unconfined_u:unconfined_r:unconfined_t:s0-s0:c0.c1023
crw-rw----. 1 root qubes 10, 258 Dec 17 22:18 /dev/xen/xenbus
6.18.66-2.qubes.fc41.x86_64
started
=== phase A: shut down the victim, 22:18:21.919Z
victim halted 22:18:23.978Z
=== watcher log (inside the watcher qube, normal user)
22:18:19.399Z uid=1000 own_domid=415
22:18:19.399Z GET_PERMS @releaseDomain: error EACCES|
22:18:19.399Z GET_PERMS @introduceDomain: error EACCES|
22:18:19.399Z WATCH @releaseDomain: OK|
22:18:19.405Z WATCH @releaseDomain/<domid> for domids 405-465 except 415: 60 set, failed: none
22:18:21.408Z initial firings when the watches were set (not events): 61
22:18:21.409Z READY
22:18:27.018Z DONE
events after READY: 0
=== remove both qubes
leftover xenver LVs: 0
no appvms dirs
leftover libvirt definitions: 0
Name                                        ID   Mem VCPUs	State	Time(s)
Domain-0                                     0  4080     6     r-----    8116.2
=== end 2026-12-17T22:18:42Z


## Raw log: logs/r44-dispvm-domid.txt
# R4.4 lab, dom0 state at the end of the aborted first run (taken at about 22:28Z, before the run in r44-live-run.log)
# command: pgrep -af [r]44_driver; qvm-ls --raw-data --fields NAME,STATE untrusted vault work; xl list
no-driver-running
untrusted|Running
vault|Halted
work|Running
Name                                        ID   Mem VCPUs	State	Time(s)
Domain-0                                     0  4080     4     r-----     191.4
sys-net                                      1   399     2     -b----     150.2
sys-net-dm                                   2   128     1     -b----       2.2
sys-usb                                      3   299     2     -b----     160.3
sys-usb-dm                                   4   128     1     -b----       2.1
sys-firewall                                 5  3984     2     r-----     203.3
disp4877                                     6   740     2     --p---      96.4
untrusted                                    7   384     2     r-----      84.0
work                                         9   384     2     r-----      56.1
EXIT=0

## Raw log: logs/r44-restore-default-crash.log (first 12 lines)
=== phase E (FINDING-03): restore the stock R4.4 permission with xenstore-chmod over the dom0 socket, 2026-12-17T22:36:00.822Z
host=dom0 boot_id=2a470b50-5cf6-4b01-8848-acf6ae3e5d7a
/usr/bin/xenstore-chmod
xen-runtime-4.22.0-1.18.fc41.x86_64
xenstored before: pid=2128
dom0 get-perms @releaseDomain: n0
xenstore-chmod: Error occurred setting permissions on '@releaseDomain': Bad file descriptor
xenstore-chmod exit=1
xenstored after: pid=none
Dec 17 22:36:00 dom0 systemd-coredump[9678]: Process 2128 (xenstored) of user 0 terminated abnormally with signal 11/SEGV, processing...
Dec 17 22:36:00 dom0 systemd[1]: Created slice system-systemd\x2dcoredump.slice - Slice /system/systemd-coredump.
Dec 17 22:36:00 dom0 audit[1]: SERVICE_START pid=1 uid=0 auid=4294967295 ses=4294967295 msg='unit=systemd-coredump@0-9678-0 comm="systemd" exe="/usr/lib/systemd/systemd" hostname=? addr=? terminal=? res=success'

## scripts/r44_phaseE.sh (the crash command)
#!/bin/bash
set -u
echo "=== phase E (FINDING-03): restore the stock R4.4 permission with xenstore-chmod over the dom0 socket, $(date -u +%FT%T.%3NZ)"
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
command -v xenstore-chmod; rpm -qf "$(command -v xenstore-chmod)"
pid=$(pidof xenstored); echo "xenstored before: pid=$pid"
python3 /root/xenver2/xs_dom0.py get-perms @releaseDomain
t0=$(date -u '+%F %T')
timeout 20 xenstore-chmod @releaseDomain n0 r32757; echo "xenstore-chmod exit=$?"
sleep 2
echo "xenstored after: pid=$(pidof xenstored || echo none)"
journalctl -b --no-pager --since "$t0" 2>/dev/null | grep -i -E "xenstored|segfault|core" | tail -12
coredumpctl --no-pager list /usr/sbin/xenstored 2>/dev/null | tail -3
timeout 10 systemctl status xenstored --no-pager 2>&1 | sed -n 1,8p
echo "=== phase E end $(date -u +%FT%T.%3NZ)"

