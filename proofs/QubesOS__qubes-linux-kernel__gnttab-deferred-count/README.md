# Whonix qubes panic on a false warning from Xen deferred grant reclaim

Whonix qubes can shut down without warning, because a race in the Linux Xen grant-table code makes the kernel log a false warning and Whonix turns every kernel warning into a panic. The console then shows `Kernel panic - not syncing: kernel: system warned too often (kernel.warn_limit is 1)` right after a `WARNING` in `gnttab_handle_deferred()`. Debian and Fedora qubes log the same warning and keep running. Users reported the crash on the [Qubes forum](https://forum.qubes-os.org/t/disp-vm-random-shutdown/42310) since June 2026, with kernels 6.18.31 and 6.18.40. A user reported it again on 17 December 2026 with 7.3.9.

Moving one line fixes the race. This page shows the race and the fix on a bare-metal Qubes OS 4.3.2 system:

| Kernel in the test qube | Load | Result |
|---|---|---|
| 7.3.9-1, official package | killed qrexec calls, 45 min | 0 warnings, since the window is a few instructions |
| unfixed, diagnostic delay after the unlock | same load, 2 qubes, 10 min | 21 (11 + 10) warnings |
| fixed, same diagnostic delay | same load, 2 qubes, 10 min | 0 warnings |
| unfixed again, same delay | same load, 2 qubes, 10 min | 5 (3 + 2) warnings |
| unfixed, delay, `kernel.warn_limit=1` | same load | panicked after 19 s with the reported message |
| fixed, delay, `kernel.warn_limit=1` | same load, 10 min | no warning in 621 s |
| 7.3.9 with the fix, as packaged | normal use, then 45 min of the same load | normal use passes, and 45 min of the load give 0 warnings in 1,170,404 deferrals |

## The race

In `drivers/xen/grant-table.c`, `gnttab_add_deferred()` queues a grant that the other domain still maps. The entry goes on `deferred_list` with `gnttab_list_lock` held, but the counter `deferred_count` goes up only after the lock is dropped:

```c
		spin_lock_irqsave(&gnttab_list_lock, flags);
		list_add_tail(&entry->list, &deferred_list);
		if (!timer_pending(&deferred_timer)) {
			deferred_timer.expires = jiffies + HZ;
			add_timer(&deferred_timer);
		}
		spin_unlock_irqrestore(&gnttab_list_lock, flags);
		deferred = atomic64_inc_return(&deferred_count);
```

The reclaim timer can run between the unlock and the increment. It can run on another CPU. It can also run on the same CPU, when `spin_unlock_irqrestore()` lets a pending timer interrupt in and the timer softirq runs on interrupt exit. If the other domain has unmapped the grant by then, the timer handler, `gnttab_handle_deferred()`, frees the new entry and decrements the counter before it was incremented. When that empties the list, the handler finds the counter at -1 and hits its check:

```c
	if (list_empty(&deferred_list))
		WARN_ON(atomic64_read(&deferred_count));
```

The reported crashes match this. In the 6.18.40 trace from the [forum](https://forum.qubes-os.org/t/disp-vm-random-shutdown/42310/8), the timer interrupts a `munmap()` by `qrexec-client-vm` right at the unlock in `gnttab_add_deferred()`, and RAX is -1:

```
Kernel panic - not syncing: kernel: system warned too often (kernel.warn_limit is 1)
CPU: 0 UID: 0 PID: 3598744 Comm: qrexec-client-v Not tainted 6.18.40-1.qubes.fc41.x86_64 #1 PREEMPT(full)
RIP: 0010:gnttab_handle_deferred+0x2f0/0x320
Code: ... 48 8b 05 c1 b9 65 02 48 85 c0 0f 84 8c fe ff ff <0f> 0b ...
RAX: ffffffffffffffff RBX: 0000000000000246 RCX: 0000003704e8c000
 call_timer_fn+0x2a/0x120
 __run_timers+0x1ef/0x280
 sysvec_xen_hvm_callback+0x71/0x90
 </IRQ>
RIP: 0010:_raw_spin_unlock_irqrestore+0x1d/0x40
 gnttab_add_deferred+0xfc/0x250
 __del_gref+0x9c/0x100 [xen_gntalloc]
 gntalloc_vma_close+0x6b/0xa0 [xen_gntalloc]
 __x64_sys_munmap+0x1b/0x30
```

The `Code:` bytes load the counter into RAX, test it and jump over the `ud2` of the `WARN_ON()`, so RAX holds the counter at the trap. The 17 December report on 7.3.9 shows `RIP: 0010:gnttab_handle_deferred+0x2db/0x310`, the same offset as in the 7.3.9 builds tested here.

The counter came in with c04e9894846c ("xen: speed up grant-table reclaim", Linux 6.5). The file is byte-identical in 7.3.7 and 7.3.9, and 6.18.68 and mainline (17 December 2026) have the same deferred-reclaim code. So the 7.3.9 update didn't add the bug. Qubes OS sets `free_per_iteration` to 10000 in every qube, so one timer run can drain the whole list, which is when the check runs.

## The fix

Incrementing the counter in the same critical section that adds the entry means the handler can never free a grant before it is counted:

```diff
 		spin_lock_irqsave(&gnttab_list_lock, flags);
 		list_add_tail(&entry->list, &deferred_list);
+		deferred = atomic64_inc_return(&deferred_count);
 		if (!timer_pending(&deferred_timer)) {
 			deferred_timer.expires = jiffies + HZ;
 			add_timer(&deferred_timer);
 		}
 		spin_unlock_irqrestore(&gnttab_list_lock, flags);
-		deferred = atomic64_inc_return(&deferred_count);
```

The pull request adds this as a patch file with a `Patch41:` line in `kernel.spec.in` ([`patch/`](patch/)). Its branch `fix-gnttab-deferred-count` has one commit, 27cbddaa3367bb87f1c9aa1d57fa8139867243e0, with tree 0e92e566aeca01124adc18e71870204ef4c67a1f. It sits on top of main at 869282ab7274c7b4f04c313398fea806e10ec51a, which is 7.3.9-1. The same patch applies to 6.18.68 with an offset of one line.

## Where and how it was tested

The test host runs Qubes OS 4.3.2 on bare metal, an Intel Xeon E-2386G with 6 cores and SMT off. It has Xen 4.19.6-7.fc41, dom0 kernel 6.18.66-2.qubes.fc41, qubes-core-dom0 4.3.53-1 and qubes-core-qrexec-dom0 4.3.15-1. KSM is off, so page merging doesn't change the timing of the race (`/sys/kernel/mm/ksm/run` is 0). Every run has boot ID 7824a2b8-eb42-41a8-83e8-a7c58072aefd.

The test qubes are AppVMs from `fedora-44-xfce`, with qubes-core-agent 4.3.48-1, qubes-core-qrexec 4.3.15-1 and qubes-libvchan-xen 4.2.8-1. Each has 2 vCPUs and 1000 MB, and no net qube unless noted. The logs call them by role. The callers `caller`, `caller-b`, `caller-n`, `caller-d` and `caller-d2` run the kernel under test. The peers `peer` and `peer-n` answer the calls on the default 6.18.66-2 kernel, and `netqube` is the net qube of the regression run.

| Package | What it is |
|---|---|
| 7.3.9-1 | the official `kernel-latest-qubes-vm` from r4.3 current-testing, signature checked |
| 7.3.9-102 | this branch at tree c8f04bb3, which differs from the final tree only in the patch description |
| 7.3.9-104 | this branch at the final tree 0e92e566 |
| 7.3.9-101 | diagnostic: 7.3.9-1 plus [`diag-on-stock.patch`](patch/diag-on-stock.patch) |
| 7.3.9-103 | diagnostic: 7.3.9-102 plus [`diag-on-fixed.patch`](patch/diag-on-fixed.patch) |

Every package except the official one was built the way `kernel.spec.in` builds it, in a Fedora 41 container with gcc 14.3.1 ([`scripts/build-variant.sh`](scripts/build-variant.sh), [`logs/build/`](logs/build/)). The container uses the Qubes r4.3 dom0 repository for `qubes-kernel-vm-support`. The kernel.org tarball was checked against its signature with the keys in the repository. The kernel configuration of 7.3.9-102 equals the official one apart from the release string and the build salt ([`logs/build/config-diff.txt`](logs/build/config-diff.txt)). Only the release number differs between the builds, so the test packages install next to the official one.

The diagnostic patches add a module parameter, `diag_add_delay_us`, and a delay of that length right after the unlock in `gnttab_add_deferred()`. In the unfixed build the delay comes before the increment, and in the fixed build after it. The delay only widens the window, and the two diagnostic builds differ by exactly the fix.

The load ([`scripts/load.sh`](scripts/load.sh)) makes qrexec calls from a caller qube to a service in the peer qube that runs until the caller goes away. Once the service has answered, the peer maps the shared pages of the call's vchan. In `kill` mode the load then kills the calling process. Its exit unmaps the vchan's 33 shared pages while the peer still maps them, so each page goes through `gnttab_add_deferred()`. Unmapping the ring page notifies the peer, which then unmaps, and the next timer run frees the entries. In `call` mode the load makes normal short calls, like the connection check of sdwdate-gui in Whonix. Kprobes count the calls to the two functions, and [`scripts/counters.sh`](scripts/counters.sh) reads them with `/sys/kernel/warn_count` and the warning lines in `dmesg`.

## Results

### Unmodified kernel, no delay

The official 7.3.9-1 never warned. The runs used `kernel.warn_limit=0`, so a warning would only have been logged. Both runs pinned the two vCPUs of the caller to one physical CPU and ran two CPU hogs inside it, so that its tasks are preempted often, as on a busy system. The scripts are [`scripts/natural-run.sh`](scripts/natural-run.sh) and [`scripts/natural-call-run.sh`](scripts/natural-call-run.sh).

| Load on 7.3.9-1 | Time | Calls | Deferred grants | Warnings |
|---|---|---|---|---|
| `kill`, 3 workers ([`logs/natural-stock-1/`](logs/natural-stock-1/)) | 45 min | 69,114 killed calls | about 2.3 million (33 per call) | 0 |
| `call`, 3 workers ([`logs/natural-call-stock-1/`](logs/natural-call-stock-1/)) | 40 min | 31,132 normal calls | 213,457 | 0 |

The `kill` run used an older `counters.sh` whose kprobe filter matched nothing. Its deferral count is estimated from the shorter runs on the same kernel, which counted exactly 33 deferrals per killed call: 13,959 for 423 calls and 27,092 for 821. The vCPU pinning of that run took effect 49 s after it started ([`logs/natural-stock-1/pin.log`](logs/natural-stock-1/pin.log)).

### Diagnostic window, three arms

Each arm ran the `kill` load for 600 s with a 20 ms delay and 2 workers per qube. Two caller qubes ran at the same time, with `kernel.warn_limit=0` so that every warning is counted ([`scripts/arms.sh`](scripts/arms.sh), [`scripts/diag-arm.sh`](scripts/diag-arm.sh)).

| Arm | Kernel in both caller qubes | Killed calls | Deferred grants | Timer runs | Warnings |
|---|---|---|---|---|---|
| B1 | 7.3.9-101, unfixed | 842 + 842 | 27,786 + 27,786 | 583 + 582 | **11 + 10** |
| B2 | 7.3.9-103, fixed | 730 + 732 | 24,090 + 24,156 | 565 + 563 | **0 + 0** |
| B3 | 7.3.9-101, unfixed again | 689 + 689 | 22,737 + 22,704 | 556 + 555 | **3 + 2** |

Other tests used the host at the same time, so the arms differ in the number of calls. The soak and the natural runs ran throughout, and during B2 the panic demo also called the `peer` qube. The unfixed arms warned once every 2,600 deferrals in B1 and once every 9,100 in B3. At the lower rate, the 48,246 deferrals of B2 would have given about five warnings. The logs are in [`logs/B1-diag-stock-src/`](logs/B1-diag-stock-src/) and the folders next to it.

Earlier runs of the unfixed diagnostic build, while tuning the delay, gave 1 warning in 180 s at 5 ms and 3 in 300 s at 20 ms. A run at 100 ms with 4 workers gave 1 warning in 300 s. The same 100 ms run on the fixed diagnostic build gave 0 warnings for the same 3,036 deferrals.

All 31 warnings of the unfixed diagnostic build are at the same place as in the 17 December report, with RAX = -1 ([`scripts/check_warns.py`](scripts/check_warns.py) sorts them). Both paths of the race show up. In 17 of them the timer interrupts `gnttab_add_deferred()` on the same CPU. Here it interrupts the diagnostic delay instead of the unlock:

```
WARNING: drivers/xen/grant-table.c:549 at gnttab_handle_deferred+0x2db/0x310, CPU#0: qrexec-client-v/2326
RIP: 0010:gnttab_handle_deferred+0x2db/0x310
RAX: ffffffffffffffff RBX: 0000000000000282 RCX: ffff88800ce6ae00
 <IRQ>
 call_timer_fn+0x28/0x120
 __run_timers+0x1ef/0x270
 sysvec_xen_hvm_callback+0x71/0x90
 </IRQ>
RIP: 0010:delay_tsc+0x37/0xb0
 gnttab_add_deferred+0x10f/0x2c0
 __del_gref+0x9c/0x100 [xen_gntalloc]
 gntalloc_vma_close+0x6b/0xa0 [xen_gntalloc]
 exit_mmap+0x1d3/0x3b0
```

In the other 14 the timer runs on the other CPU, mostly an idle one (`Comm: swapper/0`), while `gnttab_add_deferred()` is in its window on the first. Line 549 of the diagnostic build is the `WARN_ON()` quoted above, line 546 of 7.3.9, moved by the three lines the diagnostic patch adds.

### The crash, with the Whonix setting

The same load ran on the unfixed and the fixed diagnostic builds with `kernel.warn_limit=1` set in the caller qube, as security-misc sets it in Whonix ([`scripts/panic-demo.sh`](scripts/panic-demo.sh)).

| Caller kernel | Result |
|---|---|
| 7.3.9-101, unfixed, 20 ms delay | panicked after 19 s of load |
| 7.3.9-103, fixed, 20 ms delay | still running after 621 s of load, 725 killed calls, `warn_count=0` |

The unfixed qube died the way the reported Whonix disposables do ([`logs/P1b-panic-diag-stock/`](logs/P1b-panic-diag-stock/)):

```
RESULT: caller-d2 stopped after 19 s of load
WARNING: drivers/xen/grant-table.c:549 at gnttab_handle_deferred+0x2db/0x310, CPU#0: qrexec-client-v/878
RAX: ffffffffffffffff RBX: 0000000000000282 RCX: ffff88800505ee00
Kernel panic - not syncing: kernel: system warned too often (kernel.warn_limit is 1)
```

The fixed one ran the whole load ([`logs/P2-panic-diag-fixed/`](logs/P2-panic-diag-fixed/)):

```
RESULT: caller-d still running after 621 s of load
worker 1 iterations 362 ok 362
worker 2 iterations 363 ok 363
warn_count=0 gnttab_WARN_lines=0
```

### Normal use with the fix

The fixed package and the official 7.3.9-1 went through the same list ([`scripts/regression.sh`](scripts/regression.sh)). The fixed package here is 7.3.9 with the patch and no diagnostic code. The list starts the qube, makes 100 qrexec calls between qubes and 20 from dom0, and copies a 64 MiB file with `qvm-copy-to-vm`, comparing SHA-256 on both sides. It pings through a net qube, then kills and restarts that net qube during a running ping. It runs the kill load with dynamic debug on, to check that deferred grants are still freed. Last, it opens and closes ten terminal windows, since GUI windows are the main source of deferred grants in Qubes OS.

Both kernels ran the same script, one after the other, on the same caller qube ([`logs/R1b-regression-base/`](logs/R1b-regression-base/), [`logs/R3-regression-final-tree/`](logs/R3-regression-final-tree/)):

| Check | 7.3.9-1, official | 7.3.9-104, this branch |
|---|---|---|
| Qube start | ok | ok |
| qrexec calls, qube to qube and dom0 to qube | 100/100 and 20/20 | 100/100 and 20/20 |
| 64 MiB `qvm-copy-to-vm`, SHA-256 on both sides | identical | identical |
| Ping through the net qube | 50/50 | 50/50 |
| Net qube killed and restarted during a 90 s ping | resumed (360 of 435 answered), then 20/20 | resumed (356 of 435 answered), then 20/20 |
| `kill` load with dynamic debug: `deferring` and `freeing` lines | 957 and 957, 0 still pending, last `0 remaining` | 924 and 924, 0 still pending, last `0 remaining` |
| Ten terminal windows opened and closed | 10/10, last `freeing` line `0 remaining` | 10/10, last `freeing` line `0 remaining` |
| Warnings | 1, the same netfront warning | 1, the netfront warning below; no grant-table warning |

Killing the net qube during the ping triggers a different, known warning on both kernels: `WARNING: include/linux/mm.h:2177 at xennet_disconnect_backend+0x1c7/0x550 [xen_netfront]`, from `get_page()` on a slab page in `xennet_release_tx_bufs()`. A Whonix developer reported it to xen-devel in July 2026, and it is tracked as [QubesOS/qubes-issues#10969](https://github.com/QubesOS/qubes-issues/issues/10969) ([`logs/R3-regression-final-tree/console-netfront-warning.log`](logs/R3-regression-final-tree/console-netfront-warning.log)). It is not touched by this change.

Earlier runs of the same list, R1 on 7.3.9-1 and R2 on 7.3.9-102, used a first version of the script. In it the background ping of the net qube step never started, and the window step had no GUI daemon to connect to. Every other step passed on both, and 660 and 891 deferred grants were freed down to `0 remaining` ([`logs/R1-regression-base/`](logs/R1-regression-base/), [`logs/R2-regression-fix/`](logs/R2-regression-fix/)).

### Soak

The clean fix build 7.3.9-102 ran the same 45-minute `kill` load as the official kernel above, with the same pinning and CPU hogs ([`logs/natural-fix-1/`](logs/natural-fix-1/)):

```
worker 1 iterations 11823 ok 11823
worker 3 iterations 11869 ok 11869
worker 2 iterations 11775 ok 11775
uname=7.3.9-102.qubes.fc41.x86_64 warn_count=0 warn_limit=0
gnttab_WARN_lines=0 all_WARN_lines=0
  add_deferred                                         1170404               0
  handle_deferred                                         2453               0
```

## Workaround

The security-misc service `panic-on-oops.service` sets `kernel.warn_limit=1` and `kernel.oops_limit=1` late in boot. It doesn't run when the kernel command line has `panic-on-oops=0`. For Whonix disposables, run this in dom0:

```
qvm-prefs whonix-workstation-18-dvm kernelopts "$(qvm-prefs whonix-workstation-18-dvm kernelopts) panic-on-oops=0"
```

New disposables of that disposable template then only log the warning. This gives up a Whonix hardening measure: a kernel warning or oops, which can also come from an exploit attempt, no longer stops the qube. A sysctl drop-in alone doesn't help, because the service sets the values after `systemd-sysctl` has run.

The mechanism was checked in a throwaway standalone qube, not in a Whonix template ([`logs/W1-workaround/workaround.log`](logs/W1-workaround/workaround.log)). That qube had the script and unit of security-misc installed from its commit 3e4f1daed7ed948a8f8736bf43e70fae9c16368c:

```
== boot 1: kernelopts 'swiotlb=2048'
kernel.warn_limit = 1
kernel.oops_limit = 1
active
== boot 2: kernelopts 'swiotlb=2048 panic-on-oops=0'
kernel.warn_limit = 0
kernel.oops_limit = 10000
inactive
ConditionResult=no
```

Disposables copy the properties of their disposable template when they start (`clone_properties()` in `qubes/vm/dispvm.py`), so they pick up the setting.

## Not tested

- A Whonix or Kicksecure template: the test qubes are Fedora 44 qubes with `kernel.warn_limit=1` set by hand, the only part of security-misc that matters here.
- The 6.18 package (`kernel-qubes-vm`): the patch applies to 6.18.68, but no 6.18 build was made.
- A natural reproduction: the unmodified kernel never warned in these runs. The window is a few instructions, and the reporters hit it after hours or days.
- Other hardware: everything ran on one bare-metal system.

## Files

- [`patch/`](patch/): the PR commit, the Linux patch it adds, the two diagnostic patches, and the output of the commit-message checks.
- [`scripts/`](scripts/): everything that ran, in dom0 or in the test qubes.
- [`logs/`](logs/): one folder per run with its log, `dmesg` and console output, plus the regression logs, the build logs and the workaround check. [`logs/timeline.log`](logs/timeline.log) has the order of the runs. The folder `logs/P1-panic-diag-stock/` holds a first panic demo whose load never started because of a quoting error in the script. P1b is its rerun.

## Models

No refusal fallback answered any step: the transcript of the session that did the work and the review records name only the two models below.

Models used: Claude Opus 5.5 for the duplicate search, the cause, the test scripts, the package builds, the test runs, the patch and its description, this page, and the PR description and the xen-devel report, which it wrote in a clean context from a fact sheet, and GPT 6.3 Astra for the review of the plan, the patch and the final tree and for the cut pass and reader test of both texts.

Written with AI assistance: users reported the crash, AI models found the cause, wrote the patch and this page, and ran every test on a bare-metal Qubes OS 4.3.2 host, and nothing was checked by hand.
