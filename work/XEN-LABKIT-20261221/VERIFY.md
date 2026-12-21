# XEN-LABKIT-20261221: verification

Both kit images boot with their release and with their debug hypervisor through `xenlab start`, and XTF's `test-pv64-example` and `test-hvm64-example` pass on all four boots. In the final run, `xenlab start` took 19 to 25 seconds until ssh answered. Over all 20 starts of the five verification runs it took 19 to 36 seconds.

Every run below used the lab host `aws` (hostname `<cloud-host>`, boot_id `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`) with QEMU 8.2.2. KSM was off: each log prints `ksm_run 0` at its start and end. The final runs used the installed script `/srv/qubes-lab/xenlab/bin/xenlab` with sha256 `996e562eb24d23351dec96cedc892debf1d7c6060573d0e23975623641198954`, which is the shipped version (a copy is in `kit/bin/xenlab` of this lane). The check scripts and every log are in `verify/`.

## Result

| VM | Image | Build | `xl dmesg` banner ends | ssh after | `xenlab start` wall time | test-pv64-example | test-hvm64-example |
|---|---|---|---|---|---:|---|---|
| v44r | xen44 (Xen 4.22.0) | release | `debug=n` | 18 s | 19.3 s | SUCCESS | SUCCESS |
| v44d | xen44 (Xen 4.22.0) | debug | `debug=y` | 18 s | 19.2 s | SUCCESS | SUCCESS |
| v43r | xen43 (Xen 4.19.6) | release | `debug=n` | 19 s | 20.1 s | SUCCESS | SUCCESS |
| v43d | xen43 (Xen 4.19.6) | debug | `debug=y` | 18 s | 24.7 s | SUCCESS | SUCCESS |

"ssh after" is what `xenlab start` reports: the seconds from QEMU's start to the first ssh answer from dom0. The wall time also covers creating the overlay and the config disk, and QEMU preallocating the VM's 8 GB of RAM.

## Start times of all verification runs

Each cell gives "ssh after" and the wall time of one `xenlab start`, in seconds.

| Run (script sha256) | v44r | v44d | v43r | v43d |
|---|---|---|---|---|
| 08:41 (first version) | 18 / 19.4 | 18 / 19.2 | 20 / 30.7 | 19 / 28.6 |
| 08:54 (`034bcff9`) | 18 / 19.2 | 18 / 19.4 | 18 / 19.9 | 24 / 36.1 |
| 08:56 (`83d3a8d3`) | 18 / 19.1 | 18 / 19.0 | 19 / 19.4 | 18 / 21.6 |
| 09:09 (`80b9ef76`) | 19 / 19.2 | 19 / 19.0 | 18 / 19.3 | 19 / 20.6 |
| 09:18 (`996e562e`, final) | 18 / 19.3 | 18 / 19.2 | 19 / 20.1 | 18 / 24.7 |

The wall times over 20 seconds all belong to the third or fourth VM of a run, started while two or three other kit VMs of 8 GB each were running. The likely cause is that preallocating the RAM had to reclaim page cache first. The single starts in the other checks took 18 or 19 seconds until ssh.

## The commands

`verify/verify.sh`, run on the lab host as `ubuntu` with `bash verify.sh > log 2>&1 < /dev/null`:

```
#!/bin/bash
# verify.sh - the XEN-LABKIT-20261221 verification run, through the xenlab commands only.
set -u

run() {
	echo "\$ $*"
	"$@" 2>&1
	echo "[exit $?]"
	echo
}

timed_start() {
	local t0 t1 port
	echo "\$ xenlab start $*"
	t0=$(date +%s.%N)
	port=$(xenlab start "$@" 2> /tmp/xenlab-start.$$)
	local rc=$?
	t1=$(date +%s.%N)
	cat /tmp/xenlab-start.$$
	rm -f /tmp/xenlab-start.$$
	echo "$port"
	echo "[exit $rc; wall time $(echo "$t1 - $t0" | bc) s]"
	echo
}

echo "=== host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) ksm_run $(cat /sys/kernel/mm/ksm/run) $(date -u +%FT%TZ)"
echo "=== $(qemu-system-x86_64 --version | head -1)"
echo "=== $(grep MemAvailable /proc/meminfo)"
echo

for vm in "v44r xen44 release" "v44d xen44 debug" "v43r xen43 release" "v43d xen43 debug"; do
	set -- $vm
	timed_start "$1" "$2" "$3"
done

run xenlab list

for name in v44r v44d v43r v43d; do
	echo "################ $name"
	run xenlab ssh "$name" 'xl info | grep -E "^(xen_version|xen_commandline|virt_caps|cc_compiler|total_memory|nr_cpus)"'
	run xenlab ssh "$name" 'xl dmesg | grep -m1 "Xen version"; uname -r; dpkg-query -W -f="\${Package} \${Version}\n" linux-image-amd64'
	run xenlab xtf "$name" test-pv64-example
	run xenlab xtf "$name" test-hvm64-example
	run xenlab ssh "$name" 'xl list'
done

echo "################ copy and dmesg"
echo "copied by xenlab copy" > /tmp/xenlab-copy.$$
run xenlab copy v44r /tmp/xenlab-copy.$$ /root/copied.txt
rm -f /tmp/xenlab-copy.$$
run xenlab ssh v44r cat /root/copied.txt
run bash -c 'xenlab dmesg v43d | tail -n 12'
run bash -c 'tr -d "\r" < /srv/qubes-lab/xenlab/run/v43d/serial.log | grep -a -m4 -E "GNU GRUB|Loading Xen|Xen version|Debian GNU/Linux 13"'

for name in v44r v44d v43r v43d; do
	run xenlab stop "$name"
done
run xenlab list
run bash -c 'ls /srv/qubes-lab/xenlab/run/*/disk.qcow2 2>&1'
echo "=== $(grep MemAvailable /proc/meminfo) ksm_run $(cat /sys/kernel/mm/ksm/run) $(date -u +%FT%TZ)"
```

## The main run, verbatim (`verify/final-verify-20261221T091803Z.log`)

```
=== host <cloud-host> boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88 ksm_run 0 2026-12-21T09:18:03Z
=== QEMU emulator version 8.2.2 (Debian 1:8.2.2+ds-0ubuntu1.20)
=== MemAvailable:   84076752 kB

$ xenlab start v44r xen44 release
xenlab: v44r (xen44 release) answers ssh on port 22401 after 18 s
22401
[exit 0; wall time 19.261964050 s]

$ xenlab start v44d xen44 debug
xenlab: v44d (xen44 debug) answers ssh on port 22402 after 18 s
22402
[exit 0; wall time 19.230434764 s]

$ xenlab start v43r xen43 release
xenlab: v43r (xen43 release) answers ssh on port 22403 after 19 s
22403
[exit 0; wall time 20.119410912 s]

$ xenlab start v43d xen43 debug
xenlab: v43d (xen43 debug) answers ssh on port 22404 after 18 s
22404
[exit 0; wall time 24.684191362 s]

$ xenlab list
NAME                     IMAGE  BUILD    STATE    PORT   STARTED
XEN-LABKIT-flow          xen43  debug    stopped  -      2026-12-21T09:13:43Z
XEN-LABKIT-stdin         xen44  release  stopped  -      2026-12-21T09:08:48Z
XL-005-a                 xen44  release  running  22400  2026-12-21T09:17:51Z
f44                      xen44  release  stopped  -      2026-12-21T09:11:12Z  XEN_ARGS=dom0_max_vcpus=2
race43                   xen43  release  stopped  -      2026-12-21T09:12:49Z
race44                   xen44  release  stopped  -      2026-12-21T09:12:30Z
rcheck44                 xen44  release  stopped  -      2026-12-21T09:11:33Z
v43d                     xen43  debug    running  22404  2026-12-21T09:19:02Z
v43r                     xen43  release  running  22403  2026-12-21T09:18:41Z
v44d                     xen44  debug    running  22402  2026-12-21T09:18:22Z
v44r                     xen44  release  running  22401  2026-12-21T09:18:03Z
running 5/8; MemAvailable 48 GB
[exit 0]

################ v44r
$ xenlab ssh v44r xl info | grep -E "^(xen_version|xen_commandline|virt_caps|cc_compiler|total_memory|nr_cpus)"
nr_cpus                : 4
virt_caps              : pv hvm hap gnttab-v1
total_memory           : 8191
xen_version            : 4.22.0
xen_commandline        : placeholder console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096
cc_compiler            : gcc (Debian 14.2.0-19) 14.2.0
[exit 0]

$ xenlab ssh v44r xl dmesg | grep -m1 "Xen version"; uname -r; dpkg-query -W -f="\${Package} \${Version}\n" linux-image-amd64
(XEN) [0000000303f2c2e8] Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 08:24:17 UTC 2026
6.12.122+deb13-amd64
linux-image-amd64 6.12.122-1
[exit 0]

$ xenlab xtf v44r test-pv64-example
Using logfile '/var/log/xen/console/guest-test-pv64-example.log'
Executing 'xl create -F tests/example/test-pv64-example.cfg'
[2026-12-21 09:19:27] Logfile Opened
[2026-12-21 09:19:27] --- Xen Test Framework ---
[2026-12-21 09:19:27] Environment: PV 64bit (Long mode 4 levels)
[2026-12-21 09:19:27] Hello World
[2026-12-21 09:19:27] Test result: SUCCESS

Combined test results:
test-pv64-example                        SUCCESS
[exit 0]

$ xenlab xtf v44r test-hvm64-example
Using logfile '/var/log/xen/console/guest-test-hvm64-example.log'
Executing 'xl create -F tests/example/test-hvm64-example.cfg'
[2026-12-21 09:19:28] Logfile Opened
[2026-12-21 09:19:28] --- Xen Test Framework ---
[2026-12-21 09:19:28] Environment: HVM 64bit (Long mode 4 levels)
[2026-12-21 09:19:28] Hello World
[2026-12-21 09:19:28] Test result: SUCCESS

Combined test results:
test-hvm64-example                       SUCCESS
[exit 0]

$ xenlab ssh v44r xl list
Name                                        ID   Mem VCPUs	State	Time(s)
Domain-0                                     0  2048     4     r-----      17.2
[exit 0]

################ v44d
$ xenlab ssh v44d xl info | grep -E "^(xen_version|xen_commandline|virt_caps|cc_compiler|total_memory|nr_cpus)"
nr_cpus                : 4
virt_caps              : pv hvm hap gnttab-v1
total_memory           : 8191
xen_version            : 4.22.0
xen_commandline        : placeholder console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096
cc_compiler            : gcc (Debian 14.2.0-19) 14.2.0
[exit 0]

$ xenlab ssh v44d xl dmesg | grep -m1 "Xen version"; uname -r; dpkg-query -W -f="\${Package} \${Version}\n" linux-image-amd64
(XEN) [0000000308cf909c] Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=y Mon Dec 21 08:24:35 UTC 2026
6.12.122+deb13-amd64
linux-image-amd64 6.12.122-1
[exit 0]

$ xenlab xtf v44d test-pv64-example
Using logfile '/var/log/xen/console/guest-test-pv64-example.log'
Executing 'xl create -F tests/example/test-pv64-example.cfg'
[2026-12-21 09:19:29] Logfile Opened
[2026-12-21 09:19:29] --- Xen Test Framework ---
[2026-12-21 09:19:29] Environment: PV 64bit (Long mode 4 levels)
[2026-12-21 09:19:29] Hello World
[2026-12-21 09:19:29] Test result: SUCCESS

Combined test results:
test-pv64-example                        SUCCESS
[exit 0]

$ xenlab xtf v44d test-hvm64-example
Using logfile '/var/log/xen/console/guest-test-hvm64-example.log'
Executing 'xl create -F tests/example/test-hvm64-example.cfg'
[2026-12-21 09:19:29] Logfile Opened
[2026-12-21 09:19:30] --- Xen Test Framework ---
[2026-12-21 09:19:30] Environment: HVM 64bit (Long mode 4 levels)
[2026-12-21 09:19:30] Hello World
[2026-12-21 09:19:30] Test result: SUCCESS

Combined test results:
test-hvm64-example                       SUCCESS
[exit 0]

$ xenlab ssh v44d xl list
Name                                        ID   Mem VCPUs	State	Time(s)
Domain-0                                     0  2048     4     r-----      17.2
[exit 0]

################ v43r
$ xenlab ssh v43r xl info | grep -E "^(xen_version|xen_commandline|virt_caps|cc_compiler|total_memory|nr_cpus)"
nr_cpus                : 4
virt_caps              : pv hvm hap gnttab-v1
total_memory           : 8191
xen_version            : 4.19.6
xen_commandline        : placeholder console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096
cc_compiler            : gcc (Debian 14.2.0-19) 14.2.0
[exit 0]

$ xenlab ssh v43r xl dmesg | grep -m1 "Xen version"; uname -r; dpkg-query -W -f="\${Package} \${Version}\n" linux-image-amd64
(XEN) [00000003114aa56e] Xen version 4.19.6 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 08:27:19 UTC 2026
6.12.122+deb13-amd64
linux-image-amd64 6.12.122-1
[exit 0]

$ xenlab xtf v43r test-pv64-example
Using logfile '/var/log/xen/console/guest-test-pv64-example.log'
Executing 'xl create -F tests/example/test-pv64-example.cfg'
[2026-12-21 09:19:31] Logfile Opened
[2026-12-21 09:19:31] --- Xen Test Framework ---
[2026-12-21 09:19:31] Environment: PV 64bit (Long mode 4 levels)
[2026-12-21 09:19:31] Hello World
[2026-12-21 09:19:31] Test result: SUCCESS

Combined test results:
test-pv64-example                        SUCCESS
[exit 0]

$ xenlab xtf v43r test-hvm64-example
Using logfile '/var/log/xen/console/guest-test-hvm64-example.log'
Executing 'xl create -F tests/example/test-hvm64-example.cfg'
[2026-12-21 09:19:31] Logfile Opened
[2026-12-21 09:19:31] --- Xen Test Framework ---
[2026-12-21 09:19:31] Environment: HVM 64bit (Long mode 4 levels)
[2026-12-21 09:19:31] Hello World
[2026-12-21 09:19:31] Test result: SUCCESS

Combined test results:
test-hvm64-example                       SUCCESS
[exit 0]

$ xenlab ssh v43r xl list
Name                                        ID   Mem VCPUs	State	Time(s)
Domain-0                                     0  2048     4     r-----      16.7
[exit 0]

################ v43d
$ xenlab ssh v43d xl info | grep -E "^(xen_version|xen_commandline|virt_caps|cc_compiler|total_memory|nr_cpus)"
nr_cpus                : 4
virt_caps              : pv hvm hap gnttab-v1
total_memory           : 8191
xen_version            : 4.19.6
xen_commandline        : placeholder console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096
cc_compiler            : gcc (Debian 14.2.0-19) 14.2.0
[exit 0]

$ xenlab ssh v43d xl dmesg | grep -m1 "Xen version"; uname -r; dpkg-query -W -f="\${Package} \${Version}\n" linux-image-amd64
(XEN) [0000000315e11730] Xen version 4.19.6 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=y Mon Dec 21 08:27:40 UTC 2026
6.12.122+deb13-amd64
linux-image-amd64 6.12.122-1
[exit 0]

$ xenlab xtf v43d test-pv64-example
Using logfile '/var/log/xen/console/guest-test-pv64-example.log'
Executing 'xl create -F tests/example/test-pv64-example.cfg'
[2026-12-21 09:19:32] Logfile Opened
[2026-12-21 09:19:32] --- Xen Test Framework ---
[2026-12-21 09:19:32] Environment: PV 64bit (Long mode 4 levels)
[2026-12-21 09:19:32] Hello World
[2026-12-21 09:19:32] Test result: SUCCESS

Combined test results:
test-pv64-example                        SUCCESS
[exit 0]

$ xenlab xtf v43d test-hvm64-example
Using logfile '/var/log/xen/console/guest-test-hvm64-example.log'
Executing 'xl create -F tests/example/test-hvm64-example.cfg'
[2026-12-21 09:19:32] Logfile Opened
[2026-12-21 09:19:32] --- Xen Test Framework ---
[2026-12-21 09:19:32] Environment: HVM 64bit (Long mode 4 levels)
[2026-12-21 09:19:32] Hello World
[2026-12-21 09:19:32] Test result: SUCCESS

Combined test results:
test-hvm64-example                       SUCCESS
[exit 0]

$ xenlab ssh v43d xl list
Name                                        ID   Mem VCPUs	State	Time(s)
Domain-0                                     0  2048     4     r-----      20.2
[exit 0]

################ copy and dmesg
$ xenlab copy v44r /tmp/xenlab-copy.3272825 /root/copied.txt
[exit 0]

$ xenlab ssh v44r cat /root/copied.txt
copied by xenlab copy
[exit 0]

$ bash -c xenlab dmesg v43d | tail -n 12
(XEN) [   20.323011] HVM d2 save: PIT
(XEN) [   20.326249] HVM d2 save: RTC
(XEN) [   20.329551] HVM d2 save: HPET
(XEN) [   20.332887] HVM d2 save: PMTIMER
(XEN) [   20.336493] HVM d2v0 save: MTRR
(XEN) [   20.340124] HVM d2 save: VIRIDIAN_DOMAIN
(XEN) [   20.344377] HVM d2v0 save: CPU_XSAVE
(XEN) [   20.348330] HVM d2v0 save: VIRIDIAN_VCPU
(XEN) [   20.352631] HVM d2v0 save: VMCE_VCPU
(XEN) [   20.356557] HVM d2v0 save: TSC_ADJUST
(XEN) [   20.361216] HVM d2v0 save: CPU_MSR
(XEN) [   20.365949] HVM restore d2: CPU 0
[exit 0]

$ bash -c tr -d "\r" < /srv/qubes-lab/xenlab/run/v43d/serial.log | grep -a -m4 -E "GNU GRUB|Loading Xen|Xen version|Debian GNU/Linux 13"
GNU GRUB  version 2.12-9+deb13u4
Loading Xen 4.19.6 debug ...
(XEN) [0000000315e11730] Xen version 4.19.6 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=y Mon Dec 21 08:27:40 UTC 2026
[    1.081113] Xen version: 4.19.6 (preserve-AD)
[exit 0]

$ xenlab stop v44r
xenlab: v44r stopped, overlay deleted; serial log kept in /srv/qubes-lab/xenlab/run/v44r
[exit 0]

$ xenlab stop v44d
xenlab: v44d stopped, overlay deleted; serial log kept in /srv/qubes-lab/xenlab/run/v44d
[exit 0]

$ xenlab stop v43r
xenlab: v43r stopped, overlay deleted; serial log kept in /srv/qubes-lab/xenlab/run/v43r
[exit 0]

$ xenlab stop v43d
xenlab: v43d stopped, overlay deleted; serial log kept in /srv/qubes-lab/xenlab/run/v43d
[exit 0]

$ xenlab list
NAME                     IMAGE  BUILD    STATE    PORT   STARTED
XEN-LABKIT-flow          xen43  debug    stopped  -      2026-12-21T09:13:43Z
XEN-LABKIT-stdin         xen44  release  stopped  -      2026-12-21T09:08:48Z
XL-005-a                 xen44  release  running  22400  2026-12-21T09:17:51Z
f44                      xen44  release  stopped  -      2026-12-21T09:11:12Z  XEN_ARGS=dom0_max_vcpus=2
race43                   xen43  release  stopped  -      2026-12-21T09:12:49Z
race44                   xen44  release  stopped  -      2026-12-21T09:12:30Z
rcheck44                 xen44  release  stopped  -      2026-12-21T09:11:33Z
v43d                     xen43  debug    stopped  -      2026-12-21T09:19:02Z
v43r                     xen43  release  stopped  -      2026-12-21T09:18:41Z
v44d                     xen44  debug    stopped  -      2026-12-21T09:18:22Z
v44r                     xen44  release  stopped  -      2026-12-21T09:18:03Z
running 1/8; MemAvailable 80 GB
[exit 0]

$ bash -c ls /srv/qubes-lab/xenlab/run/*/disk.qcow2 2>&1
/srv/qubes-lab/xenlab/run/XL-005-a/disk.qcow2
[exit 0]

=== MemAvailable:   84174620 kB ksm_run 0 2026-12-21T09:19:36Z
```

The last listing shows `XL-005-a/disk.qcow2`. That overlay belongs to lab lane XL-005, which had started its own kit VM at 09:17:51 and was still using it. The four test VMs' overlays were gone.

## Other checks on the same script

### Refusals and XEN_ARGS (`verify/final-extra-checks-20261221T091936Z.log`)

The VM-count and memory refusals ran on copies of the script with `MAX_VMS=1` or `MIN_AVAIL_GB=1000`. Those copies take the same code path as the real limits of 8 VMs and 12 GB. The count includes other lanes' VMs: XL-005-a was running, so the copy saw 2 VMs.

```
=== host <cloud-host> boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88 ksm_run 0 2026-12-21T09:19:36Z
$ XEN_ARGS=dom0_max_vcpus=2 xenlab start f44 xen44
xenlab: f44 (xen44 release) answers ssh on port 22401 after 18 s
22401
[exit 0]

$ xenlab start f44 xen44
xenlab: f44 already runs (xenlab stop f44)
[exit 1]

$ xenlab ssh f44 xl info xen_commandline; xl vcpu-list 0
placeholder console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 dom0_max_vcpus=2
Name                                ID  VCPU   CPU State   Time(s) Affinity (Hard / Soft)
Domain-0                             0     0    0   -b-       7.9  all / all
Domain-0                             0     1    1   r--       4.7  all / all
[exit 0]

$ grep -E ^(MAX_VMS|MIN_AVAIL_GB)= /tmp/xenlab-limit.3289003 /tmp/xenlab-mem.3289003
/tmp/xenlab-limit.3289003:MAX_VMS=1
/tmp/xenlab-limit.3289003:MIN_AVAIL_GB=12
/tmp/xenlab-mem.3289003:MAX_VMS=8
/tmp/xenlab-mem.3289003:MIN_AVAIL_GB=1000
[exit 0]

$ bash /tmp/xenlab-limit.3289003 start lim1 xen44
xenlab: 2 kit VMs already run, the limit is 1
[exit 1]

$ bash /tmp/xenlab-mem.3289003 start mem1 xen44
xenlab: MemAvailable is 72 GB; a start needs at least 1000 GB
[exit 1]

$ sudo xenlab list
NAME                     IMAGE  BUILD    STATE    PORT   STARTED
XEN-LABKIT-flow          xen43  debug    stopped  -      2026-12-21T09:13:43Z
XEN-LABKIT-stdin         xen44  release  stopped  -      2026-12-21T09:08:48Z
XL-005-a                 xen44  release  running  22400  2026-12-21T09:17:51Z
f44                      xen44  release  running  22401  2026-12-21T09:19:36Z  XEN_ARGS=dom0_max_vcpus=2
race43                   xen43  release  stopped  -      2026-12-21T09:12:49Z
race44                   xen44  release  stopped  -      2026-12-21T09:12:30Z
rcheck44                 xen44  release  stopped  -      2026-12-21T09:11:33Z
v43d                     xen43  debug    stopped  -      2026-12-21T09:19:02Z
v43r                     xen43  release  stopped  -      2026-12-21T09:18:41Z
v44d                     xen44  debug    stopped  -      2026-12-21T09:18:22Z
v44r                     xen44  release  stopped  -      2026-12-21T09:18:03Z
running 2/8; MemAvailable 72 GB
[exit 0]

$ xenlab stop f44
xenlab: f44 stopped, overlay deleted; serial log kept in /srv/qubes-lab/xenlab/run/f44
[exit 0]

$ xenlab list
NAME                     IMAGE  BUILD    STATE    PORT   STARTED
XEN-LABKIT-flow          xen43  debug    stopped  -      2026-12-21T09:13:43Z
XEN-LABKIT-stdin         xen44  release  stopped  -      2026-12-21T09:08:48Z
XL-005-a                 xen44  release  running  22400  2026-12-21T09:17:51Z
f44                      xen44  release  stopped  -      2026-12-21T09:19:36Z  XEN_ARGS=dom0_max_vcpus=2
race43                   xen43  release  stopped  -      2026-12-21T09:12:49Z
race44                   xen44  release  stopped  -      2026-12-21T09:12:30Z
rcheck44                 xen44  release  stopped  -      2026-12-21T09:11:33Z
v43d                     xen43  debug    stopped  -      2026-12-21T09:19:02Z
v43r                     xen43  release  stopped  -      2026-12-21T09:18:41Z
v44d                     xen44  debug    stopped  -      2026-12-21T09:18:22Z
v44r                     xen44  release  stopped  -      2026-12-21T09:18:03Z
running 1/8; MemAvailable 80 GB
[exit 0]
```

### Rebuild, `xenlab reboot`, console mode and the serial console (`verify/final-readme-check-20261221T091956Z.log`)

```
xenlab: rcheck44 (xen44 release) answers ssh on port 22401 after 18 s
$ xenlab ssh rcheck44 xl dmesg | grep -m1 "Xen version"
(XEN) [00000003109aa1d8] Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 08:24:17 UTC 2026
[exit 0]

### rebuild the debug hypervisor after touching one source file, and install it
$ xenlab ssh rcheck44 cd /usr/src/xen-4.22.0 && touch xen/common/kernel.c && make -C xen O=/usr/src/xen-build/debug -j4 > /tmp/build.log 2>&1; echo "make rc=$?"; tail -2 /tmp/build.log; cp /usr/src/xen-build/debug/xen.gz "/boot/xen-4.22.0~debug.gz"
make rc=0
make[1]: Leaving directory '/usr/src/xen-build/debug'
make: Leaving directory '/usr/src/xen-4.22.0/xen'
[exit 0]

rebuild and install took 8 s

### boot the rebuilt debug hypervisor once
$ xenlab reboot rcheck44 debug
xenlab: rcheck44 rebooted into debug and answers ssh after 27 s
[exit 0]

$ xenlab ssh rcheck44 xl dmesg | grep -m1 "Xen version"; grep next_entry /boot/grub/grubenv
(XEN) [000000030a6550ff] Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=y Mon Dec 21 09:20:14 UTC 2026
next_entry=
[exit 0]

### a plain reboot goes back to the build chosen at start (release)
$ xenlab reboot rcheck44
xenlab: rcheck44 rebooted and answers ssh after 21 s
[exit 0]

$ xenlab ssh rcheck44 xl dmesg | grep -m1 "Xen version"
(XEN) [0000000319c110f7] Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 08:24:17 UTC 2026
[exit 0]

$ xenlab reboot rcheck44 fast
xenlab: build must be release or debug
[exit 1]

### rebuild and install one tools directory
$ xenlab ssh rcheck44 cd /usr/src/xen-4.22.0 && touch tools/xl/xl.c && make -C tools/xl -j4 > /tmp/xl.log 2>&1 && make -C tools/xl install >> /tmp/xl.log 2>&1; echo "rc=$?"; ls -la --time-style=+%T /usr/sbin/xl; xl info xen_version
rc=0
-rwxr-xr-x 1 root root 304024 09:21:11 /usr/sbin/xl
4.22.0
[exit 0]

### results mode override
$ xenlab xtf rcheck44 test-hvm64-example --results-mode=console
Executing 'xl create -p tests/example/test-hvm64-example.cfg'
Executing 'xl console test-hvm64-example'
Executing 'xl unpause test-hvm64-example'
--- Xen Test Framework ---
Environment: HVM 64bit (Long mode 4 levels)
Hello World
Test result: SUCCESS

Combined test results:
test-hvm64-example                       SUCCESS
[exit 0]

### serial console login
xen44 login: root
root@xen44:~# echo SERIAL-LOGIN-OK $(hostname)
SERIAL-LOGIN-OK xen44

$ xenlab stop rcheck44
xenlab: rcheck44 stopped, overlay deleted; serial log kept in /srv/qubes-lab/xenlab/run/rcheck44
[exit 0]
```

### XTF console mode against logfile mode (`verify/final-race-check-20261221T092122Z.log`)

```
xenlab: race44 (xen44 release) answers ssh on port 22401 after 18 s
xenlab: race43 (xen43 release) answers ssh on port 22403 after 18 s
race44 console mode, 12 cold-cache runs of test-pv64-example: ok=12 fail=0
race44 logfile mode, 12 cold-cache runs of test-pv64-example: ok=12 fail=0
xenconsole: Could not read tty from store: No such file or directory
Error: Failed to obtain VM console
race43 console mode, 12 cold-cache runs of test-pv64-example: ok=11 fail=1
race43 logfile mode, 12 cold-cache runs of test-pv64-example: ok=12 fail=0
xenlab: race44 stopped, overlay deleted; serial log kept in /srv/qubes-lab/xenlab/run/race44
xenlab: race43 stopped, overlay deleted; serial log kept in /srv/qubes-lab/xenlab/run/race43
```

All runs of this check, plus the first count, which ran directly in the xen43 builder VM before the kit script existed:

| Where (script) | xen44 console | xen44 logfile | xen43 console | xen43 logfile |
|---|---|---|---|---|
| xen43 builder VM, `xtf-runner` directly | | | 10 of 12 passed | 12 of 12 passed |
| race-check (`83d3a8d3`) | 12 of 12 | 12 of 12 | 11 of 12 | 12 of 12 |
| race-check (`80b9ef76`) | 11 of 12 | 12 of 12 | 12 of 12 | 12 of 12 |
| race-check (`996e562e`) | 12 of 12 | 12 of 12 | 11 of 12 | 12 of 12 |

Console mode failed 5 of 84 runs, on both images, always with `xenconsole: Could not read tty from store`. Logfile mode passed all 84. This is why `xenlab xtf` uses logfile mode.

### Quick start with a custom test, stdin, and a dom0 crash (`verify/final-flow-check-20261221T092234Z.log`)

```
$ grep -n ^NAME kitcheck/Makefile
3:NAME      := kitcheck
[exit 0]

### Quick start with a custom test
$ xenlab start XEN-LABKIT-flow xen43 debug
xenlab: XEN-LABKIT-flow (xen43 debug) answers ssh on port 22401 after 18 s
22401
[exit 0]

$ xenlab copy XEN-LABKIT-flow ./kitcheck /opt/xtf/tests/kitcheck
[exit 0]

$ xenlab ssh XEN-LABKIT-flow make -C /opt/xtf -j4
[exit 0; 265 lines; the kitcheck ones:]
make[1]: Entering directory '/opt/xtf/tests/kitcheck'
/usr/bin/python3 /opt/xtf/build/mkcfg.py test-pv64-kitcheck.cfg "/opt/xtf/config/default-pv.cfg.in" "1 " "" ""
/usr/bin/python3 /opt/xtf/build/mkcfg.py test-pv32pae-kitcheck.cfg "/opt/xtf/config/default-pv.cfg.in" "1 " "" ""
/usr/bin/python3 /opt/xtf/build/mkcfg.py test-hvm64-kitcheck.cfg "/opt/xtf/config/default-hvm.cfg.in" "1 " "" ""
/usr/bin/python3 /opt/xtf/build/mkcfg.py test-hvm32pae-kitcheck.cfg "/opt/xtf/config/default-hvm.cfg.in" "1 " "" ""
/usr/bin/python3 /opt/xtf/build/mkcfg.py test-hvm32pse-kitcheck.cfg "/opt/xtf/config/default-hvm.cfg.in" "1 " "" ""

$ xenlab xtf XEN-LABKIT-flow test-hvm64-kitcheck
Using logfile '/var/log/xen/console/guest-test-hvm64-kitcheck.log'
Executing 'xl create -F tests/kitcheck/test-hvm64-kitcheck.cfg'
[2026-12-21 09:22:57] Logfile Opened
[2026-12-21 09:22:57] --- Xen Test Framework ---
[2026-12-21 09:22:57] Environment: HVM 64bit (Long mode 4 levels)
[2026-12-21 09:22:57] Hello World
[2026-12-21 09:22:57] Test result: SUCCESS

Combined test results:
test-hvm64-kitcheck                      SUCCESS
[exit 0]

$ xenlab xtf XEN-LABKIT-flow test-pv64-kitcheck
Using logfile '/var/log/xen/console/guest-test-pv64-kitcheck.log'
Executing 'xl create -F tests/kitcheck/test-pv64-kitcheck.cfg'
[2026-12-21 09:22:57] Logfile Opened
[2026-12-21 09:22:57] --- Xen Test Framework ---
[2026-12-21 09:22:57] Environment: PV 64bit (Long mode 4 levels)
[2026-12-21 09:22:57] Hello World
[2026-12-21 09:22:57] Test result: SUCCESS

Combined test results:
test-pv64-kitcheck                       SUCCESS
[exit 0]

$ du -h /srv/qubes-lab/xenlab/run/XEN-LABKIT-flow/disk.qcow2
7.1M	/srv/qubes-lab/xenlab/run/XEN-LABKIT-flow/disk.qcow2
[exit 0]

### xtf and dmesg inside a script read from stdin
test-pv64-example                        SUCCESS
(XEN) [   17.849704] HVM restore d1: CPU 0
STDIN-INTACT

### dom0 crash, then xenlab dmesg
$ timeout 15 xenlab ssh XEN-LABKIT-flow 'echo c > /proc/sysrq-trigger'
[exit 124]

$ timeout 120 xenlab dmesg XEN-LABKIT-flow | tail -n 8
[   16.900172] RAX: ffffffffffffffda RBX: 00007f1ae71a7b80 RCX: 00007f1ae7238247
[   16.907195] RDX: 0000000000000002 RSI: 00005563e1290e60 RDI: 0000000000000001
[   16.914213] RBP: 00005563e1290e60 R08: 0000000000000000 R09: 0000000000000000
[   16.921205] R10: 0000000000000000 R11: 0000000000000202 R12: 0000000000000002
[   16.928237] R13: 00007f1ae738f5c0 R14: 00007f1ae738cee0 R15: 0000000000000000
[   16.935263]  </TASK>
[   16.937473] Kernel Offset: disabled
(XEN) [   19.177488] Hardware Dom0 crashed: 'noreboot' set - not rebooting.
[exit 0; 5 s]

$ xenlab list
NAME                     IMAGE  BUILD    STATE    PORT   STARTED
XEN-LABKIT-flow          xen43  debug    running  22401  2026-12-21T09:22:34Z
XEN-LABKIT-stdin         xen44  release  stopped  -      2026-12-21T09:08:48Z
XL-004-a                 xen44  release  running  22402  2026-12-21T09:21:21Z
XL-005-a                 xen44  release  running  22400  2026-12-21T09:17:51Z
f44                      xen44  release  stopped  -      2026-12-21T09:19:36Z  XEN_ARGS=dom0_max_vcpus=2
race43                   xen43  release  stopped  -      2026-12-21T09:21:41Z
race44                   xen44  release  stopped  -      2026-12-21T09:21:22Z
rcheck44                 xen44  release  stopped  -      2026-12-21T09:19:56Z
v43d                     xen43  debug    stopped  -      2026-12-21T09:19:02Z
v43r                     xen43  release  stopped  -      2026-12-21T09:18:41Z
v44d                     xen44  debug    stopped  -      2026-12-21T09:18:22Z
v44r                     xen44  release  stopped  -      2026-12-21T09:18:03Z
running 3/8; MemAvailable 64 GB
[exit 0]

$ xenlab stop XEN-LABKIT-flow
xenlab: XEN-LABKIT-flow stopped, overlay deleted; serial log kept in /srv/qubes-lab/xenlab/run/XEN-LABKIT-flow
[exit 0]
```

### stdin before and after the fix (`verify/stdin-check-*-before-after.log`)

These ran on two intermediate scripts. The first file shows `xenlab xtf` leaving stdin alone after the fix. In the second, `xenlab start` on `7db5f09f` swallowed the rest of a script read from stdin: nothing after it ran, so I stopped that VM by hand. On `80b9ef76`, every marker line printed.

```
##### stdin-check-20261221T090743Z-before-after.log
xenlab: XEN-LABKIT-stdin (xen44 release) answers ssh on port 22400 after 19 ssynced### after: xenlab sha256 7db5f09f30c17dc5
test-pv64-example                        SUCCESS
STDIN-INTACT
[bash -s exit 0]
xenlab: XEN-LABKIT-stdin stopped, overlay deleted; serial log kept in /srv/qubes-lab/xenlab/run/XEN-LABKIT-stdin
##### stdin-check-20261221T090911Z-before-after.log
### before (start without the fix)
xenlab sha256 7db5f09f30c17dc5
xenlab: XEN-LABKIT-stdin (xen44 release) answers ssh on port 22400 after 19 s[cleanup: xenlab: XEN-LABKIT-stdin stopped, overlay deleted; serial log kept in /srv/qubes-lab/xenlab/run/XEN-LABKIT-stdin]

### after (start with the fix)
xenlab sha256 80b9ef76311083c7
xenlab: XEN-LABKIT-stdin (xen44 release) answers ssh on port 22400 after 19 s
AFTER-START
test-pv64-example                        SUCCESS
AFTER-XTF
AFTER-COPY
<cloud-host>
AFTER-SSH
xen44 login: AFTER-DMESG
xenlab: XEN-LABKIT-stdin stopped, overlay deleted; serial log kept in /srv/qubes-lab/xenlab/run/XEN-LABKIT-stdin
AFTER-STOP
```

## Script versions

| sha256 | Change from the version before | Used by |
|---|---|---|
| first version | | verify, extra-checks and readme-check at 08:41 to 08:51 |
| `034bcff9` | shellcheck fixes (`-chardev` quoting, an unused loop variable, defaults in `list`) | verify at 08:54 |
| `83d3a8d3` | remaining shellcheck warnings | all checks at 08:56 to 09:01, flow-check at 09:04 |
| `7db5f09f` | `xtf` and `dmesg` no longer read stdin | stdin checks at 09:07 and 09:09 (before) |
| `80b9ef76` | `start` no longer reads stdin | stdin check at 09:09 (after), all checks at 09:09 to 09:14 |
| `996e562e` | `xenlab reboot`, and `start` and `reboot` wait for a new `boot_id` | all checks at 09:18 to 09:23 (final) |

`xenlab reboot` came from the 80b9ef76 readme-check. There, the check rebooted with `systemctl reboot` over ssh and then waited for ssh. The wait returned after 1 second because the old boot still answered, so the next steps ran one reboot behind. `xenlab reboot` waits until ssh answers with a different `boot_id`. In the final check it took 27 and 21 seconds.

## Not exercised

- The `BOOT_TIMEOUT` path of `start` and `reboot` (the end of the serial log, then the error), and QEMU dying during a boot.
- The interactive shell of `xenlab ssh NAME`, which needs a terminal.
- Eight real kit VMs at once, and the 12 GB floor under real memory pressure. Both refusals ran with changed constants, as described above.
- A complete image rebuild with the final `mkimage.sh` and `provision.sh`. They contain fixes that I applied by hand in the builder VMs: source ownership after the copy, removal of cloud-init's netplan file, and the disabled timers.
- `xenlab reboot` on a VM whose dom0 is dead. It refuses with "doesn't answer ssh"; `xenlab stop` and `xenlab start` are the way out.
