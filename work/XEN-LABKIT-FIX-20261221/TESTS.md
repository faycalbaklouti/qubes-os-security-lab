# Tests of the fixed Xen lab kit (XEN-LABKIT-FIX-20261221)

Every point of the review was run against the fixed copy in `/srv/qubes-lab/xenlab-fix/` on the lab host, next to the live kit and without touching it. Where the original script could show the failure safely, it ran first. The full logs are in `tests/` of this lane folder, one per phase (`tA-static-*.log` to `tF-final-*.log`), with the files they name. The test scripts are in `scripts/`.

## How the tests ran

| | |
|---|---|
| Host | the lab host `aws` (`<cloud-host>`), boot_id `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`, driven from aws2 (`qubes-lab-aws2`, boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`) |
| Software | QEMU 8.2.2 (`1:8.2.2+ds-0ubuntu1.20`), bash 5.2.21, the kit's images `xen44.qcow2` and `xen43.qcow2` (read only) |
| KSM | off: `ksm/run 0` in every `list` line and every recorded `info` |
| Capacity | `lab-capacity.sh 16` said `CAPACITY OK` before each phase with VMs |
| VMs | only `kitfix-1` and `kitfix-2`, never more than two at once |
| State | `XENLAB_RUN=/srv/qubes-lab/xenlab-fix/run`. Starts and stops took the kit's own `run/.lock`, so no start raced a lane's start for a port. |
| Original | `test/xenlab-orig`: `ORIG/bin/xenlab` with two lines changed, its run directory and the lock path (it opens the kit's lock with `>>`, so it doesn't truncate it) |

```
$ diff ORIG/bin/xenlab test/xenlab-orig
6c6
< RUN=$K/run
---
> RUN=/srv/qubes-lab/xenlab-fix/run
119c119
< 	exec 9> "$RUN/.lock"
---
> 	exec 9>> "$K/run/.lock"
```

Three builds of `bin/xenlab` ran. Phase B ran `aebc89e6`. Its crash check looked only at the boot after the last GRUB line, and phase B showed why that misses a crash followed by a reset. Phases C, D and E ran `c3814bf1`, which looks from the recorded boot on. Phase F and the last phase A ran the final `e9991b57`, which adds the reason line to a Xen panic message and the chipset watchdog setting (B4). The checks that depend on what changed between builds ran again on the final one: the helper functions (phase A), the boot-time panic and the crash without a reset (phase F). The other phase B results come from code that is the same in the final build.

## Results

| Point | Original script | Fixed script | Phase |
|---|---|---|---|
| B1 | `ssh` to the dead kitfix-1 answered with kitfix-2's boot_id and Xen 4.19.6 (kitfix-1 was xen44) | `ssh`, `xtf`, `copy`, `reboot`, `console` refused; `dmesg` printed the serial log and exited 1 | D |
| B2 | `stop` returned after 0 s while the lock was held | `stop` waited 4 s for the lock; a stop during a start left no QEMU and no disk | D, E |
| B3 | root's `XEN_ARGS=dom0_max_vcpus=2`: `xen_args=''`, dom0 had 4 vCPUs | `xen_args=dom0_max_vcpus=2`, on the Xen command line, 2 dom0 vCPUs | B |
| B4 | panic while booting: waited the whole `BOOT_TIMEOUT` (exit after 82 s at 60 s) | gave up after 12 s and printed the panic line | D, E, F |
| B4 | hung `xl dmesg`: still running at 40 s, no output | gave up after 15 s, printed the serial log, exit 1 | B, E |
| B4 | after a dom0 crash and a reset: `dmesg` showed only the new boot, no crash line | `xtf` 255 with the crash line and "booted again"; `dmesg` showed the crash from the earlier boot | B, D, E |
| B4 | 3 of 3 VMs reset 45 to 75 s after a dom0 crash (the chipset watchdog) | with `ICH9-LPC.noreboot=true` the VM was still halted 165 s after the crash; `xenlab reboot` still worked | B, D, E, F |
| B5 | nothing recorded | `info` has `image_sha512`, `host_boot_id`, `ksm_run=0`, `mem_merge=off`; `list` and `dmesg` show `ksm/run` | A, B |
| B6 | `provision` returned after 0 s while `provision.sh` ran | waited 21 s for it without a second run; a failing step failed it; `reboot` waited for a new boot_id; `finalize` refused with a missing marker | C |
| N1 | a second copy went to `mytest/mytest`; `-dashfile` was taken as an scp option | the README's form updated in place; `-dashfile` copied | B |
| N2 | two timers enabled | the system step disables all seven; the wave's config differs in one line | B, C |
| N3 | | a start refused under the disk floor | A |
| N4 | `BOOT_TIMEOUT=30s` made the timeout check err, so the wait had no limit | `30s` and `0` refused before anything started; `list` shows the one-shot build | A, B |
| N5 | | a kit VM read the lab host's sshd banner at `10.0.2.2:22` | B |
| N6 | | `console` logged in on the serial console and left on Ctrl-] | B |

## Phase A: no VM (`tA-static-20261221T110805Z.log`, final build)

`image_sum` (B5), run verbatim from `bin/xenlab` against a scratch `images/` with a link to the kit's `xen44.qcow2`:

| `XENLAB.SHA512SUMS` | Result |
|---|---|
| missing | `unknown` |
| written now, with the real sum | `309abd80d4f67c8e...8d7da` |
| dated 08:00, older than the image (08:39) | `unknown` |

The crash helpers (B4), run verbatim from `bin/xenlab` on real serial logs:

| Log | `crash_after LOG 0` | `serial_tail LOG 0` |
|---|---|---|
| the kit's own dom0 crash check (the VM halted) | `Hardware Dom0 crashed: 'noreboot' set - not rebooting.` | 101 lines, ending with that line |
| a clean boot | empty | the last 120 lines |
| kitfix-2 in phase B: crash at line 1068, a second boot from line 1075 | the crash line | 999 lines, from 100 before the crash through the second boot |
| kitfix-2's panic while booting (phase E) | `Panic on CPU 0: (XEN) [    1.459817] Domain 0 allocation is too small for kernel image` | ends with `Manual reset required ('noreboot' specified)` |

With a boot record at line 1000 of the phase B log, before the crash, `booted_again` succeeds and the crash is found. With a record at the end of the log, neither. Without a record, as for a VM the original started, `booted_again` fails and the crash is still found.

B3 and N4:

```
$ sudo env XEN_ARGS=dom0_max_vcpus=2 BOOT_TIMEOUT=42 sudo -u ubuntu -H env | grep -c -E '^(XEN_ARGS|BOOT_TIMEOUT)='
0
$ sudo env BOOT_TIMEOUT=30s XENLAB_RUN=/srv/qubes-lab/xenlab-fix/run /srv/qubes-lab/xenlab-fix/bin/xenlab start kitfix-1 xen44
xenlab: BOOT_TIMEOUT must be a number of seconds, not '30s'
[exit 1]
$ bash -c 'BOOT_TIMEOUT=30s; if [ 5 -ge "$BOOT_TIMEOUT" ]; then echo timeout; else echo "not yet, keep waiting"; fi'
bash: line 1: [: 30s: integer expression expected
not yet, keep waiting
```

The second command proves that root's variable reaches the owner's process: with the original, sudo drops it, and the default of 600 seconds would apply. The last command is the original's timeout test with the same value. N3, on a copy with the floor raised to 100000 GB: `xenlab: /srv/qubes-lab/xenlab-fix/run has 42 GB free; a start needs at least 100000 GB`, exit 1, no VM.

## Phase B: two VMs (`tB-vms-20261221T103759Z.log`, build `aebc89e6`)

B3, both starts as root with `XEN_ARGS=dom0_max_vcpus=2`:

| | kitfix-1, new script | kitfix-2, original |
|---|---|---|
| `info` | `xen_args=dom0_max_vcpus=2`, `image_sha512=unknown`, `host_boot_id=01ef7bf1-...`, `ksm_run=0`, `mem_merge=off` | `xen_args=''` |
| `xl info xen_commandline` ends with | `... gnttab_max_maptrack_frames=4096 dom0_max_vcpus=2` | `... gnttab_max_maptrack_frames=4096` |
| dom0 vCPUs | 2 | 4 |

Compatibility: the new `list`, `ssh`, `dmesg` and `stop` worked on kitfix-2, which the original started. `dmesg` printed `--- .../kitfix-2/info`, `--- xl dmesg` and `--- end of .../serial.log` (300 lines, exit 0). `stop` left `info`, `serial.log` and `xenlab.cfg`. The kit's own `xenlab list` showed no kitfix VM.

N1, the original and then the README's form, each copy run twice with `main.c` changed from v1 to v2:

```
original, REMOTE=/root/n1old/mytest:  ./mytest/main.c:v1  ./mytest/mytest/main.c:v2
new, REMOTE=/root/n1new/:            ./mytest/main.c:v2
original, LOCAL=-dashfile:           scp: unknown option -- a   [exit 1]
new, LOCAL=-dashfile:                [exit 0], cat /root/-dashfile gives: dashfile
```

N6: `xenlab console kitfix-1`, fed through `script` with Return, `root`, a command and Ctrl-], exited 0 and showed `xen44 login: root` and `CONSOLE-OK xen44`.

N4: after `xenlab reboot kitfix-1 release` (started as debug), `list --running` showed `kitfix-1  xen44  release  running  22402  ...  XEN_ARGS=dom0_max_vcpus=2  (plain reboot: debug)`, and `xl dmesg` said `debug=n`. A plain `xenlab reboot kitfix-1` went back to `debug` in both.

N5: `exec 3<>/dev/tcp/10.0.2.2/22; head -c 21 <&3` in kitfix-1 printed `SSH-2.0-OpenSSH_9.6p1`.

N2: in the current image, `systemctl is-enabled` gave `enabled` for `apt-listchanges.timer` and `dpkg-db-backup.timer`. `/usr/src/xen-build/debug/xen-syms.map` exists. The wave's Fedora 41 config and the image's `/boot/xen-4.22.0.config` differ in one line:

```
$ diff .../XEN-WAVE-SETUP-20261219/work/build-r44/xen/.config tests/xen44-release.config
6c6
< CONFIG_GCC_VERSION=140301
---
> CONFIG_GCC_VERSION=140200
```

B4, `xl` replaced by `exec sleep 3600` in dom0: the new `dmesg` ended after 15 s with exit 1 and `xenlab: xl dmesg over ssh failed or took over 15 s`, and still printed the serial log. The original's `dmesg` under `timeout 40` ended with exit 124 after 40 s, with no output at all.

B4, a QMP `system_reset` of kitfix-1 during `xenlab xtf kitfix-1 functional` (it stands in for a triple fault): `xtf` exited 255 after 26 s with `xenlab: kitfix-1: the VM booted again (a reset?), so the boot under test is gone`. `dmesg` afterwards warned that kitfix-1 had booted again.

B4, a dom0 crash (`echo c > /proc/sysrq-trigger`) during `xtf` on kitfix-2, which the original started: the VM reset by itself about a minute later and booted cleanly. The original's `dmesg` then showed only the new boot: 212 lines, exit 0, no `Kernel panic` and no `Hardware Dom0 crashed`. The `aebc89e6` build looked only after the last GRUB line too, and said `ssh failed, and serial.log shows no crash`. That result changed the crash helpers to look from the recorded boot on (phases C to F).

## Phase C: `mkimage.sh` with kitfix-1 as the builder VM (`tC-mkimage-20261221T105209Z.log`)

Both scripts ran as copies with `K` set to a scratch kit and `PORT` set to kitfix-1's port. The VM got the new `provision.sh` and `08_xenlab`, as the `push` step copies them.

| Step | Result |
|---|---|
| original `provision xtf` after `make clean` | `started`, exit 0 after 0 s; `provision.sh` still ran (pid 780) |
| new `provision xtf`, right after | waited 21 s for that run, printed `provision xen44 finished: xtf`; the log has one `xtf: start` |
| new `provision xtf`, from the start | 21 s, exit 0 |
| new `provision xtf` with a broken Makefile | `provision.sh did not finish; see /root/provision.log in the VM ...`, exit 1; the log ends with `Makefile:109: *** missing separator.  Stop.` |
| new `provision system` | 6 s; all seven timers `disabled`, `apt-listchanges` and `dpkg-db-backup` included |
| new `reboot` | 33 s; boot_id `3cbccfb0...` became `58bc9592...` |
| new `dmesg kitfix-1` after that reboot | `kitfix-1 booted again after xenlab started or rebooted it (a reset?) ...` (before it: no warning) |
| new `finalize` with the `system` marker moved away | `ls: cannot access 'system'`, `xen44 is not fully provisioned; run the provision step first`, exit 1; `/root/provision.log` was still there |
| new `finalize` with a 64 MB stand-in for `work.qcow2` | powered kitfix-1 off, wrote `images/xen44.qcow2`, replaced the stand-in `xen44.qcow2` line in `XENLAB.SHA512SUMS` and kept the `xen43.qcow2` line; `sha512sum -c --ignore-missing` said `xen44.qcow2: OK` |

## Phase D: the stale port, the lock, a crash on xen43 (`tD-stale-lock-20261221T105516Z.log`)

After `finalize` powered kitfix-1 off, its `run/kitfix-1/port` still said 22402. The new script then started kitfix-2 (xen43), and `free_port` gave it 22402, the lowest free port. `ss` showed kitfix-2's QEMU (pid 33562) on that port.

```
$ test/xenlab-orig ssh kitfix-1 'cat /proc/sys/kernel/random/boot_id; xl info xen_version'
c64c5110-b9a7-47d3-b0ef-ae2129fd3782
4.19.6
[exit 0]
$ bin/xenlab ssh kitfix-1 'cat /proc/sys/kernel/random/boot_id'
xenlab: kitfix-1 is not running; xenlab dmesg kitfix-1 shows its serial log
[exit 1]
```

`c64c5110...` is kitfix-2's boot_id, and 4.19.6 is xen43, while kitfix-1 was xen44. The new `xtf`, `copy`, `reboot` and `console` on kitfix-1 gave the same refusal with exit 1. The new `dmesg kitfix-1` exited 1 with `kitfix-1 is not running; only its serial log is left` and printed it. The original's `list` and `ssh` worked on kitfix-2, which the new script started.

B2: with the kit's lock held for 5 s by `flock`, the original's `stop` returned after 0 s. The new one returned after 4 s. With a fake running VM that has no port file, the original's `start` printed `cat: .../kitfix-fake/port: No such file or directory` and started the VM anyway, because bash doesn't apply `set -e` inside `$(...)`. So the review's abort doesn't happen, only the stray error does. A new `stop` while a new `start` ran left the start with `kitfix-1: QEMU exited`, exit 1, and no QEMU and no disk behind.

B4, before: the original with `XEN_ARGS='dom0_mem=8M,max:8M'` and `BOOT_TIMEOUT=60`. Xen panicked 2 s into its boot (`Panic on CPU 0:`, `Domain 0 allocation is too small for kernel image`, `Manual reset required ('noreboot' specified)`), and the start still waited: `xenlab: kitfix-1: no ssh after 60 s; the VM still runs`, exit 1 after 82 s.

B4, a dom0 crash on kitfix-2 (xen43, new script): 30 s later serial.log still had one boot, 30 s after that two. The new `dmesg` 90 s after the crash exited 0, warned that kitfix-2 had booted again, and printed `Kernel panic - not syncing: sysrq triggered crash` and `Hardware Dom0 crashed` from the first boot, then the second boot's `Loading Xen 4.19.6 release ...`. The `xtf` run in this phase ended after 4 s, before the crash, so it didn't test `xtf`. Phase E did.

## Phase E: the build `c3814bf1` (`tE-compat-20261221T110103Z.log`)

B4, the new start with `XEN_ARGS='dom0_mem=8M,max:8M'`:

```
xenlab: kitfix-2: crashed while booting: (XEN) [    1.457071] Panic on CPU 0:; the VM still runs (xenlab dmesg kitfix-2, xenlab stop kitfix-2)
[exit 1 after 12 s]
```

Its `dmesg` printed the panic from `Panic on CPU 0:` to `Manual reset required` (exit 1, ssh gone).

Compatibility: on kitfix-1, which the original started, the new `list`, `ssh`, `xtf kitfix-1 test-hvm64-example` (SUCCESS), `dmesg` (exit 0) and `stop` worked, and the `xl` hang ended after 15 s with exit 1.

B4, a dom0 crash at 11:02:27 during `xenlab xtf kitfix-2 functional` (xen44, new script):

```
[new xtf: exit 255 after 82 s]
xenlab: kitfix-2: Xen or dom0 crashed: (XEN) [   22.146639] Hardware Dom0 crashed: 'noreboot' set - not rebooting. (xenlab dmesg kitfix-2 shows it)
xenlab: kitfix-2: the VM booted again since (a reset?), so the boot under test is gone
```

The next `xtf` gave the same two lines after 5 s (exit 255). `dmesg` warned and printed the panic from the first boot, then the second boot's `Loading Xen 4.22.0 release ...`. Two minutes later a plain `xtf kitfix-2 test-pv64-example` passed on the new boot, with no warning.

B2, a stop one second after a start: the start ended at 11:05:49.38 with `QEMU exited` (exit 1), the stop at 11:05:49.88, and `pgrep` found no QEMU for kitfix-1.

## Phase F: the final build `e9991b57` (`tF-final-20261221T110820Z.log`)

B2: a fake running VM without a port file was in `run/` while the new script started kitfix-1. The fake is a process whose command line carries `xenlab-kitfix-fake,process=xenlab-kitfix-fake`. `list` counted it (`running 1/8`), and the start printed no `cat` error.

B4, the new start with `XEN_ARGS='dom0_mem=8M,max:8M'`:

```
xenlab: kitfix-1: crashed while booting: (XEN) [    1.529680] Panic on CPU 0: (XEN) [    1.532419] Domain 0 allocation is too small for kernel image; the VM still runs (xenlab dmesg kitfix-1, xenlab stop kitfix-1)
[exit 1 after 12 s]
```

B4, the chipset watchdog. kitfix-2's QEMU command line had `ICH9-LPC.noreboot=true`. In its dom0, `/sys/class/watchdog/watchdog0` said `identity=iTCO_wdt state=inactive timeout=30 timeleft=21`, and `timeleft` was 18 three seconds later: the timer runs while no program has it open. `xenlab reboot kitfix-2` worked (31 s). After a dom0 crash at 11:09:32, `xtf` exited 255 after 5 s with the crash line and no word of another boot:

```
xenlab: kitfix-2: Xen or dom0 crashed: (XEN) [   24.520361] Hardware Dom0 crashed: 'noreboot' set - not rebooting. (xenlab dmesg kitfix-2 shows it)
```

The serial log still had its two boots, from the start and the reboot, at 11:10:17, 11:10:47, 11:11:17, 11:11:47 and 11:12:17, the last 165 s after the crash. `dmesg` then exited 1 (ssh gone), and its output ended with the crash line. Without the setting, the VMs of phases B, D and E had reset 45 to 75 s after their crash.

## The live kit

`tests/kit-before.txt` (10:13:17) and `tests/kit-after.txt` (11:13:07) are read-only records of the live kit, taken with `scripts/kit-snapshot.sh`.

| | Before | After |
|---|---|---|
| sha256 of `bin/xenlab`, `README.md` and the 11 files in `build/` | `bin/xenlab` `996e562e...` | all 13 the same |
| `run/.lock` | size 0, mtime 09:58:50.827 | the same |
| the kit's `xenlab list` | 23 VMs; XL-010-r43 and XL-010-r44 running on 22400 and 22401 | the same lines |
| XL-010-r43 | pid 3672905, started 09:58:49, `info` sha256 `4b23973d262d420f` | the same |
| XL-010-r44 | pid 3599382, started 09:51:32, `info` sha256 `3d50c81d3d39e80c` | the same |

`find -newer tests/kit-before.txt` under the kit listed only the two running VMs' `serial.log` and `disk.qcow2`, which their own QEMU writes, and nothing outside `run/`. No `kitfix` name is in the kit's `run/`, and the kit's `xenlab list` never showed one. The lock's unchanged time also shows that no lane started a VM with the original script during the tests, since its `exec 9>` would have truncated the file.
