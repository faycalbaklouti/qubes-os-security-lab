# Tests of the round-2 kit fix (XEN-LABKIT-FIX2-20261221)

Every check ran round 1's script (`/srv/qubes-lab/xenlab-fix2/ORIG/bin/xenlab`, sha256 `e9991b57...`, "round 1") and this round's (`/srv/qubes-lab/xenlab-fix2/bin/xenlab`, `dc4dd0ae...`, "this round") on the same case. The VM checks also used a copy of the original script that the lanes run now (`scripts/xenlab-orig`, "original"). It differs in two lines only. Its `RUN` points at this lane's run folder, and it opens the kit's lock with `>>` instead of `>`. Everything ran on the lab host (`<cloud-host>`, boot_id `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`) with KSM off (`ksm/run 0`), between 12:41 and 13:38 UTC on 21 Dec 2026. The VMs were `kitfix-1` and `kitfix-2`, at most two at once, with `XENLAB_RUN=<lane>/tests/run-kitfix`. `lab-capacity.sh 16` said `CAPACITY OK` before each VM phase. The full logs are in `tests/`, the scripts in `scripts/`.

| Point | Round 1 | This round | Log |
|---|---|---|---|
| R2-B1, `reboot` into a panicking build | record keeps `boot_id` and `build=debug`; `list` shows debug; `dmesg` and `xtf` warn "booted again (a reset?)" | `boot_id=`, `build=release`; `list` shows release; no false warning; panic still shown | `tV1-reboot.log`, `tV4-lock.log`, `tS-static.log` |
| R2-B2, start #1's cleanup while start #2 holds the lock | deletes start #2's `disk.qcow2` and `port` while the lock is held | waits for the lock, deletes nothing while it is held | `tV4-lock.log` |
| R2-B2, start #1 after a stop and start #2 | exit 0, "answers ssh" with build release, record `build=release`, VM runs `debug=y` (3 of 3 runs) | exit 1, "QEMU exited"; start #2's VM keeps its files and runs debug (3 of 3 runs) | `tV2-race.log`, `tV2b-delete.log` |
| Reset while `reboot` boots | exit 0, "rebooted into debug", `debug=n` runs | exit 1, "GRUB loaded Xen again while booting (a reset?)" | `tV1-reboot.log` |
| R2-N1, VM of the original script crashes, watchdog resets it | `dmesg` exit 0, empty stderr | `dmesg` exit 0, warning with the crash line | `tV3-crash.log` |
| R2-N2, `dmesg` without `serial.log` | awk fatal error, exit 2 | one line, exit 1 | `tS-static.log` |
| R2-N3, `list` before the first start | `df` error, blank free-disk number | number, no error | `tS-static.log` |
| R2-N4, reboot into a panic | failed after 14 s | failed after 12 s | `tV1-reboot.log` |
| R2-N5, crash lines | matches guest `(dN)` lines, misses `Kernel panic` | the reverse | `tS-static.log` |
| R2-N6, two `finalize` at once | 24 of 40 runs failed and lost (15) or kept a stale (9) checksum line | 40 of 40 correct | `tM-mkimage.log` |
| R2-N6, `provision` while pgrep can't see `provision.sh` | returns in 0 s on an earlier run's `finished` line | waits 6 s for the new one | `tM-mkimage.log` |
| R2-N6, QEMU exits between `stop`'s kills | exit 1, leaves `disk.qcow2`, `port`, `qemu.pid` | exit 0, removes them | `tS-static.log` |

## Static checks (no VM): `tS-static.log`

`bash -n` passes on `bin/xenlab`, `build/mkimage.sh` and `build/provision.sh`. On aws2, `shellcheck -S warning` (0.9.0) is clean on them and on the test scripts. At info level, `bin/xenlab` has one SC2015 note more than round 1, on `kill -0 "$pid" ... && kill -9 "$pid" ... || true` in `stop`, where the `|| true` is meant to run in both cases.

**R2-N5.** Each pattern was tried on 11 lines with GNU Awk 5.2.1, which the lab host runs:

```
--- round 1: CRASH_RE='Panic on CPU|Hardware Dom[0-9]+ crashed'
-      [  174.856860] Kernel panic - not syncing: sysrq triggered crash
match  (d1) [   12.345678] Panic on CPU 0:
match  (d2) Hardware Dom0 crashed
match  a test printed: Panic on CPU 0
--- this round: CRASH_RE='^([(]XEN[)] )?([[][^]]*[]] )?(Panic on CPU|Hardware Dom[0-9]+ crashed|Kernel panic - not syncing:)'
match  [  174.856860] Kernel panic - not syncing: sysrq triggered crash
-      (d1) [   12.345678] Panic on CPU 0:
-      (d2) Hardware Dom0 crashed
-      a test printed: Panic on CPU 0
```

Both match the five Xen lines with `(XEN) ` and the four timestamp forms. On round 1's boot-panic log, both report the same `Panic on CPU 0` line with its reason. On round 1's sysrq log, round 1 reports Xen's `Hardware Dom0 crashed` at 178.47 s, and this round the kernel panic at 174.86 s.

**R2-B1, `booted_again`.** Round 1's phase B log has GRUB loading Xen at line 7, a dom0 crash at line 1032 and a second load at line 1075 after the watchdog reset. Four records were tried on it:

```
round 1: recorded -> booted again: yes
round 1: pending -> booted again: yes        (false: the load after the offset is the reboot's own)
round 1: pending-early -> booted again: yes
round 1: none -> booted again: no
this round: recorded -> booted again: yes
this round: pending -> booted again: no
this round: pending-early -> booted again: yes   (a reset during the pending boot stays visible)
this round: none -> booted again: no
```

**R2-N2.** On a run folder with `info` and no `serial.log`:

```
round 1:    awk: fatal: cannot open file `.../kitfix-nolog/serial.log' for reading: No such file or directory   [exit 2]
this round: xenlab: kitfix-nolog is not running, and its QEMU left no serial log                                  [exit 1]
```

**R2-N3.** `XENLAB_RUN=<missing folder> xenlab list`:

```
round 1:    df: .../does-not-exist: No such file or directory
            running 0/8; MemAvailable 77 GB;  GB free disk; ksm/run 0
this round: running 0/8; MemAvailable 77 GB; 68 GB free disk; ksm/run 0
```

**R2-N6, `stop`.** A stand-in QEMU (a sleeping python process with the kit's process name) ran in a scratch run folder. An exported `kill` function made `kill` (case term) or `kill -9` (case kill) report failure after the process had gone, as when QEMU exits between the checks:

```
round 1, case term: [exit 1] left in run/kitfix-race: disk.qcow2 info port qemu.pid
round 1, case kill: [exit 1] left in run/kitfix-race: disk.qcow2 info port qemu.pid
this round, case term: xenlab: kitfix-race stopped, overlay deleted; ... [exit 0] left in run/kitfix-race: info
this round, case kill: xenlab: kitfix-race stopped, overlay deleted; ... [exit 0] left in run/kitfix-race: info
```

## mkimage.sh with ssh stubbed: `tM-mkimage.log`

**Two `finalize` steps at once.** A harness copy of each `mkimage.sh`, with only `K=` changed, ran `xen44 finalize` and `xen43 finalize` at the same time, 40 times. A stub `ssh` succeeded, each image and run had a small `work.qcow2` of its own size, and `qemu.pid` held a dead pid. After each run, both lines of `XENLAB.SHA512SUMS` had to match the images and the file had to be newer than both:

```
round 1:    16 of 40 runs left both lines right; ... 24 had a failing finalize
            (stderr: "mv: cannot stat '.../XENLAB.SHA512SUMS.new'", "grep: .../XENLAB.SHA512SUMS: input file is also the output";
             15 of those 24 lost a line, 9 kept the other image's old line)
this round: 40 of 40 runs left both lines right; 0 lost a line, 0 left a stale or older line, 0 had a failing finalize
```

**`provision` while `pgrep` can't see the new `provision.sh`.** The stub `ssh` ran the remote command locally, and a stub `setsid` waited 2 seconds before it started `provision.sh`. `provision.log` began with an earlier run's `finished` line:

```
round 1, 12:41:32.126:    === 2026-12-21T12:41:32Z provision xen44 finished: an earlier run
                          [exit 0 after 0 s]        (provision.sh started 2 s later and finished at 12:41:38)
this round, 12:41:38.468: === 2026-12-21T12:41:44Z provision xen44 finished: xtf
                          [exit 0 after 6 s]
```

A second step started while `provision.sh` ran waited for it (exit 0 after 5 s), and `provision.log` had one `xtf: start`. A `provision.sh` that fails made the step fail with its message (exit 1).

## Reboots: `tV1-reboot.log` (kitfix-1, xen44)

**R2-B1 and R2-N4.** `start` (release), `reboot debug`, then `dom0_mem=8M,max:8M` appended to the release entry of the VM's own `/boot/grub/grub.cfg`, then `reboot release`, which panics while booting:

```
round 1                                                   this round
reboot release: crashed while booting: (XEN) ...          reboot release: crashed while booting: (XEN) ...
  Panic on CPU 0: ... Domain 0 allocation is too small      Panic on CPU 0: ... Domain 0 allocation is too small
  [exit 1 after 14 s]                                       [exit 1 after 12 s]
run/kitfix-1/boot:                                        run/kitfix-1/boot:
  boot_id=f1b310f8-af5b-4fb1-971b-0511949ee834              boot_id=
  build=debug                                               build=release
  serial_size=151252                                        serial_size=151807
list: kitfix-1  xen44  debug  running ... (plain reboot: release)
                                                          list: kitfix-1  xen44  release  running
dmesg stderr: xl dmesg over ssh failed ...                dmesg stderr: xl dmesg over ssh failed ...
  kitfix-1 booted again after xenlab started or
  rebooted it (a reset?) ...
```

Both `dmesg` outputs show the panic at lines 118 and 119. `serial_size` in this round's record is the size before the reboot, so the crash search starts there. Round 1's `list` on this round's record showed `release`, but round 1's `dmesg` printed its false "booted again" line on it, which is R2-B1 itself in round 1. R2-N4's case (a connection that the reboot drops without closing) didn't happen in these runs: both reboots failed in 12 to 14 seconds.

`tV4-lock.log` ran the same reboot again and then `xtf` on the crashed VM:

```
round 1:    xenlab: kitfix-1: Xen or dom0 crashed: (XEN) [    1.084981] Panic on CPU 0: ... (xenlab dmesg kitfix-1 shows it)
            xenlab: kitfix-1: the VM booted again since (a reset?), so the boot under test is gone
            [exit 255 after 5 s]
this round: xenlab: kitfix-1: Xen or dom0 crashed: (XEN) [    1.084981] Panic on CPU 0: ... (xenlab dmesg kitfix-1 shows it)
            [exit 255 after 5 s]
```

**A reset while `reboot` boots.** `start` (release), then `reboot kitfix-1 debug`, with a QMP `system_reset` as soon as `serial.log` showed `Loading Xen 4.22.0 debug`. QEMU answered `"event": "RESET", ... "reason": "host-qmp-system-reset"` both times:

```
round 1:    xenlab: kitfix-1 rebooted into debug and answers ssh after 27 s   [reboot exit 0]
            Loading Xen lines since the reboot: 133:Loading Xen 4.22.0 debug ...  140:Loading Xen 4.22.0 release ...
            xl dmesg: debug=n
            run/kitfix-1/boot: boot_id=c455e3c2-..., build=debug
            list: kitfix-1  xen44  debug  running ... (plain reboot: release)
this round: xenlab: kitfix-1: GRUB loaded Xen again while booting (a reset?); the VM still runs (xenlab dmesg kitfix-1, xenlab stop kitfix-1)   [reboot exit 1 after 8 s]
            Loading Xen lines since the reboot: 133:Loading Xen 4.22.0 debug ...  141:Loading Xen 4.22.0 release ...
            xl dmesg: debug=n
            run/kitfix-1/boot: boot_id=, build=debug
```

GRUB booted the release build after the reset, so round 1 recorded and reported a debug boot that wasn't running. This round failed the reboot. Its record still names the build asked for, with an empty `boot_id`, and `list` shows `debug` for that VM.

## The start, stop and start race (R2-B2): `tV2-race.log`, `tV2b-delete.log`, `tV4-lock.log` (kitfix-2)

**Start #1 adopts the VM of start #2.** Start #1 (release) ran until it waited for ssh, then was held with SIGSTOP. Then `xenlab stop` and start #2 (debug) ran. Start #1 got SIGCONT either before start #2 had a `qemu.pid` (early) or once the QEMU of start #2 ran (late). The commands were the real ones, and only their order was forced:

```
round 1, early: start #1: kitfix-2 (xen44 release) answers ssh on port 22402 after 21 s   [exit 0]
                start #2: kitfix-2 (xen44 debug) answers ssh on port 22402 after 18 s     [exit 0]
                run/kitfix-2/boot: build=release; list: release ... (plain reboot: debug); xl dmesg: debug=y
round 1, late:  start #1: kitfix-2 (xen44 release) answers ssh on port 22400 after 22 s   [exit 0]
                run/kitfix-2/boot: build=release; xl dmesg: debug=y
this round, early: start #1: kitfix-2: QEMU exited; see .../serial.log   [exit 1]
                   start #2: kitfix-2 (xen44 debug) answers ssh on port 22400 after 19 s   [exit 0]
                   run/kitfix-2/boot: build=debug; list: debug; xl dmesg: debug=y
this round, late:  start #1: kitfix-2: QEMU exited   [exit 1]; start #2 [exit 0]; build=debug; xl dmesg: debug=y
```

`tV2b-delete.log` was meant to resume start #1 while start #2's QEMU started but had no `qemu.pid`. QEMU wrote `qemu.pid` before the harness saw it, so the harness gave up after 30 seconds and the run repeated the late order. Round 1 again adopted start #2's VM (exit 0, `build=release`, `debug=y`), and this round's start #1 exited 1 with start #2's VM intact. No process was held inside the lock in this phase.

**Start #1 deletes start #2's files.** `tV4-lock.log` forced the window that the review describes. Start #1 was held with SIGSTOP while it waited for ssh, its QEMU was killed (standing in for `stop`), and a stand-in for start #2's locked part took the kit's lock, wrote `disk.qcow2` and `port` into `run/kitfix-2/`, held the lock for 4 seconds, and checked them before it let go. Start #1 was resumed right after the stand-in took the lock:

```
round 1:    13:29:03.543 stand-in holds the lock
            13:29:03.601 start #1 exit 1
            13:29:07.545 stand-in releases the lock; start #2's disk.qcow2 and port were deleted while it held the lock
this round: 13:29:08.448 stand-in holds the lock
            13:29:12.451 stand-in releases the lock; start #2's disk.qcow2 and port are still there
            13:29:12.456 start #1 exit 1
```

This round's start #1 waited for the lock, then found no QEMU of that name and removed the stand-in's files, which is right here because the stand-in starts no QEMU. A real start #2 has its QEMU running and `qemu.pid` written before it releases the lock, so start #1 then finds it and deletes nothing, as the early and late runs above show.

## Crashes and stale ports: `tV3-crash.log`

**R2-N1.** kitfix-1 was started by the original script, so it has no `ICH9-LPC.noreboot` and no `run/NAME/boot`. This round's `list`, `ssh` and `dmesg` worked on it (dmesg exit 0, empty stderr, 299 lines). Then dom0 crashed (`echo c > /proc/sysrq-trigger`), and the chipset watchdog reset the VM 54 seconds later (GRUB loaded Xen again at 13:07:35). Once ssh answered:

```
round 1 dmesg after the reset:    exit 0; stderr: ''
this round dmesg after the reset: exit 0; stderr: 'xenlab: kitfix-1: serial.log has a crash, so this xl dmesg is from a later boot (a reset?): [   12.038655] Kernel panic - not syncing: sysrq triggered crash'
```

Both printed the crash lines in the serial log part. This round's `stop` then removed the VM and kept `info`, `xenlab.cfg` and the serial logs.

**Round 1's B4 on this round's script.** dom0 of kitfix-2 (started by this round's script) crashed while `xtf functional hvm64` ran. `xtf` exited 3 after 4 seconds (the runner's code for a failed test), `dmesg` showed `Kernel panic - not syncing: sysrq triggered crash` and Xen's `Hardware Dom0 crashed` line, and GRUB's count of Xen loads stayed at 1 over the next 90 seconds, so the VM stayed halted. `xtf` after the crash (`tV4-lock.log`) exited 255 with `Xen or dom0 crashed: [   11.631793] Kernel panic - not syncing: sysrq triggered crash`, where round 1 named Xen's later line.

**Round 1's B1 on this round's script.** kitfix-1 (xen43) and kitfix-2 (xen44) ran. kitfix-1's QEMU was killed with SIGKILL, so its `port` file stayed, and kitfix-2's port went into it. The original script then reached kitfix-2 under kitfix-1's name (`hostname` printed `xen44`, and the boot_id was kitfix-2's). This round's `ssh`, `xtf`, `copy`, `reboot` and `console` all refused with `kitfix-1 is not running; xenlab dmesg kitfix-1 shows its serial log` (exit 1), and `dmesg` printed the dead VM's serial log (exit 1).

**R2-N6 with a real builder.** This round's `mkimage.sh` (only `K=` and the builder port changed) ran `xen44 provision xtf` with kitfix-2 as the builder VM, after its `xtf` marker was removed and `provision.log` was set to end with an earlier `finished` line. A second `provision xtf` started while `provision.sh` ran. Both steps printed the new `finished` line and exited 0 (after 9 and 11 seconds), `provision.log` had one `xtf: start`, and the `xtf` marker was back.

## The live kit

`scripts/kit-snapshot.sh` recorded the live kit at 12:41:15 (`tests/kit-before.txt`) and at 13:37:57 (`tests/kit-after.txt`). The sha256 of every file under `bin/`, `build/` and `README.md` is the same in both. Nothing named `kitfix` exists under `/srv/qubes-lab/xenlab/run/`, and no kitfix QEMU runs. The lane VMs changed only by the lanes' own work: `XL-001-r44-run2` (running at 12:41) was stopped by its lane, and `XL-006-a` (started 12:44:23) and `XL-017-r44` (13:25:33) were started by theirs. This lane's scripts address only `kitfix-1` and `kitfix-2` in their own run folder, and kill only pids from that folder or processes named `xenlab-kitfix-2`.

`run/.lock` changed its time from 12:40:37.8 to 13:25:33.6, the second at which `XL-017-r44`'s `info` was written (13:25:33.8). The original script opens the lock with `>`, which updates the time; this lane's scripts open it with `>>`, which doesn't. The lock was held without a running command twice, in `tV4-lock.log`, for 4 seconds each (13:29:03.5 to 13:29:07.5 and 13:29:08.4 to 13:29:12.4). No lane VM started or stopped within those windows, according to the start times above.
