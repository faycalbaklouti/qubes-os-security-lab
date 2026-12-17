# Reproducing the Xen deferred-grant race without kernel changes

A synthetic load triggered the race's kernel warning in all 15 one-minute runs on unfixed kernels, and in none of the 5 runs with the fix from [QubesOS/qubes-linux-kernel#1438](https://github.com/QubesOS/qubes-linux-kernel/pull/1438). All runs used one bare-metal Qubes OS 4.3.2 machine, and the reproducer needs no kernel changes. The maintainer asked on that PR whether the race reproduces reliably enough for a test.

| Kernel in the qube | Grants per cycle | Result |
|---|---|---|
| stock 6.18.66-2 | 8192 | 5 of 5 runs warned, 9 warnings in 280 cycles |
| stock 6.18.66-2 | 16384 | 5 of 5 runs warned, 14 warnings in 271 cycles |
| official 7.3.9-1 | 16384 | 5 of 5 runs warned, 36 warnings in 270 cycles |
| 7.3.9-104 (PR head) | 16384 | 0 of 5 runs warned, 0 warnings in 271 cycles |

The network-style load repeats what two tests in `qubes.tests.integ.network` do. Its two runs, 6 rounds each on 6.18.66-2 and 7.3.9-1, recorded no deferred grant and no grant-table warning in the client.

Each of the 20 one-minute runs ran the load for 60 s, one cycle per expiry of the grant reclaim timer. In each cycle the victim aims to free a pool of grants just before the expiry, while the peer qube still maps them. 6.18.66-2 is the default kernel for qubes. The 7.3.9-104 packages were built from the PR head. Their kernel configuration differs from the official 7.3.9-1 only in the release string, and both were built with gcc 14.3.1 (`logs/build/config-diff.txt`).

The machine has Xen 4.19.6, dom0 kernel 6.18.66-2, SMT off and 6 CPUs. The runs used temporary app qubes based on `fedora-44-xfce`. KSM is off, so page merging doesn't change the timing of the race. The dom0 boot ID was 7824a2b8-eb42-41a8-83e8-a7c58072aefd in every run. Nothing was run on other hardware. The diagnostic-delay runs, and 85 minutes of qrexec load on the official 7.3.9-1 without a warning, are on the [PR's own proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/bcc7b4564f018ac9d596589d78fcb86ad3fe9743/proofs/QubesOS__qubes-linux-kernel__gnttab-deferred-count/README.md).

## Every run did its work

The trial scripts don't stop on errors, so `scripts/validate_runs.py` checks each run from its records, and fails a run whose records are incomplete or missing. It checks the kernel the qube ran, the CPU cap Xen applied, both programs' exit codes, and that the peer mapped and unmapped every grant. The cycles must be numbered from 1 to the count on the end line. It also checks that the victim's own warning counter (`/sys/kernel/warn_count`) went up by exactly the number of grant-table warnings in its kernel log. The counter values the victim read at the start and at the end must differ by that amount. That counter check also covers runs whose kernel log is empty, as in four of the five 7.3.9-104 runs. The warnings counted per cycle must add up to the totals on the end line of the run. Each comparison run must have the settings of its group in the trial script's header, and the victim program must report the same pool size, lead and unmap delay. It must also have at least one cycle with a timer run during its free. `ok` means that a run's records are complete and consistent, not that they confirm a result. The validator marks the three preliminary runs, which are outside the comparison.

A cycle is timed when the trace shows a reclaim timer run within 50 ms after the expiry the victim aimed at. It has a handler during free when a timer run's trace timestamp lies inside the interval the victim measured around its free call, which also covers posting the unmap command to the peer. The race can only happen in those cycles, and every cycle that warned is one of them. In the 7.3.9-1 runs the handler ran during the free in 263 of 270 cycles, and 36 of them warned. In the 7.3.9-104 runs it did in 264 of 271 cycles, and none warned.

```text
$ scripts/validate_runs.py logs | tail -n 5
b618: 5 runs, 280 cycles, handler during free in 161, warned in 9 cycles, 9 warnings
c618: 5 runs, 271 cycles, handler during free in 269, warned in 14 cycles, 14 warnings
c739: 5 runs, 270 cycles, handler during free in 263, warned in 36 cycles, 36 warnings
cfix: 5 runs, 271 cycles, handler during free in 264, warned in 0 cycles, 0 warnings
24 required runs checked, 0 failed, 0 missing
```

<details><summary>Full output of validate_runs.py, one line per run</summary>

```text
$ scripts/validate_runs.py logs
ok   b618-1         6.18.66-2.fc41  cap 5  cycles 56 timed 56 handler during free 24 warned cycles  1 warnings  1
ok   b618-2         6.18.66-2.fc41  cap 5  cycles 56 timed 56 handler during free 40 warned cycles  2 warnings  2
ok   b618-3         6.18.66-2.fc41  cap 5  cycles 56 timed 56 handler during free 43 warned cycles  2 warnings  2
ok   b618-4         6.18.66-2.fc41  cap 5  cycles 56 timed 56 handler during free 37 warned cycles  3 warnings  3
ok   b618-5         6.18.66-2.fc41  cap 5  cycles 56 timed 56 handler during free 17 warned cycles  1 warnings  1
ok   c618-1         6.18.66-2.fc41  cap 5  cycles 54 timed 54 handler during free 54 warned cycles  5 warnings  5
ok   c618-2         6.18.66-2.fc41  cap 5  cycles 55 timed 55 handler during free 54 warned cycles  2 warnings  2
ok   c618-3         6.18.66-2.fc41  cap 5  cycles 54 timed 54 handler during free 54 warned cycles  3 warnings  3
ok   c618-4         6.18.66-2.fc41  cap 5  cycles 54 timed 54 handler during free 54 warned cycles  1 warnings  1
ok   c618-5         6.18.66-2.fc41  cap 5  cycles 54 timed 54 handler during free 53 warned cycles  3 warnings  3
ok   c739-1         7.3.9-1.fc41    cap 5  cycles 54 timed 54 handler during free 50 warned cycles  5 warnings  5
ok   c739-2         7.3.9-1.fc41    cap 5  cycles 55 timed 55 handler during free 55 warned cycles  6 warnings  6
ok   c739-3         7.3.9-1.fc41    cap 5  cycles 54 timed 54 handler during free 53 warned cycles  9 warnings  9
ok   c739-4         7.3.9-1.fc41    cap 5  cycles 54 timed 54 handler during free 54 warned cycles  6 warnings  6
ok   c739-5         7.3.9-1.fc41    cap 5  cycles 53 timed 53 handler during free 51 warned cycles 10 warnings 10
ok   cfix-1         7.3.9-104.fc41  cap 5  cycles 55 timed 55 handler during free 55 warned cycles  0 warnings  0
ok   cfix-2         7.3.9-104.fc41  cap 5  cycles 54 timed 54 handler during free 54 warned cycles  0 warnings  0
ok   cfix-3         7.3.9-104.fc41  cap 5  cycles 54 timed 54 handler during free 54 warned cycles  0 warnings  0
ok   cfix-4         7.3.9-104.fc41  cap 5  cycles 54 timed 54 handler during free 49 warned cycles  0 warnings  0
ok   cfix-5         7.3.9-104.fc41  cap 5  cycles 54 timed 54 handler during free 52 warned cycles  0 warnings  0
ok   net618         6.18.66-2.fc41  cap 20 rounds 6 ping replies 13 vif removed 12 attached 12 add_deferred 0 handler runs 0 grant-table warnings 0 other 1
ok   net618-control 6.18.66-2.fc41  cap 0  cycles 15 timed 15 handler during free  0 warned cycles  0 warnings  0 probes add_deferred 15361 handle_deferred 15
ok   net739         7.3.9-1.fc41    cap 20 rounds 6 ping replies 13 vif removed 12 attached 12 add_deferred 0 handler runs 0 grant-table warnings 0 other 1
ok   net739-control 7.3.9-1.fc41    cap 0  cycles 15 timed 14 handler during free  0 warned cycles  0 warnings  0 probes add_deferred 15361 handle_deferred 15
ok   smoke1         6.18.66-2.fc41  cap 5  cycles 29 timed 29 handler during free 29 warned cycles  0 warnings  0 (preliminary)
ok   smoke2         6.18.66-2.fc41  cap 5  cycles 56 timed 56 handler during free 16 warned cycles  2 warnings  2 (preliminary)
ok   tune16k        6.18.66-2.fc41  cap 5  cycles 54 timed 54 handler during free 54 warned cycles  4 warnings  4 (preliminary)
b618: 5 runs, 280 cycles, handler during free in 161, warned in 9 cycles, 9 warnings
c618: 5 runs, 271 cycles, handler during free in 269, warned in 14 cycles, 14 warnings
c739: 5 runs, 270 cycles, handler during free in 263, warned in 36 cycles, 36 warnings
cfix: 5 runs, 271 cycles, handler during free in 264, warned in 0 cycles, 0 warnings
24 required runs checked, 0 failed, 0 missing
```

</details>

## Why ordinary load may miss the race

`gnttab_add_deferred()` adds a still-mapped grant to the deferred list under the list lock with interrupts off. It increments the counter of deferred entries only after `spin_unlock_irqrestore()`. The reclaim timer runs `gnttab_handle_deferred()` at most once a second (`jiffies + HZ`). When the handler empties the list, it warns if the counter isn't zero. That happens when it runs after an entry is on the list and before the counter goes up. The other domain must have unmapped that page already, and every other entry must be free too. The counter is then -1.

I suspect that ordinary qrexec traffic rarely reaches this timing. The 85 minutes of qrexec load on the PR's proof page gave no warning. The synthetic load is built on a hypothesis. When Xen deschedules a capped vCPU inside the interrupts-off section, the stretch stays open for milliseconds, long enough for the timer to expire and the peer to unmap. The records don't show Xen's scheduling. They show where the handler interrupted the vCPU, and that every cycle that warned had a timer run during its free.

## The synthetic load

`scripts/gnt_victim.py` runs as root in the victim qube (one vCPU), and `scripts/gnt_peer.py` runs as root in the peer qube. Each cycle:

1. The victim allocates the pool of grants to the peer through `/dev/xen/gntalloc`, and the peer maps them through `/dev/xen/gntdev`.
2. The victim estimates the next expiry of the reclaim timer from the timer trace events for `gnttab_handle_deferred`. When no timer is pending, it frees one grant the peer still maps, which arms the timer.
3. The victim aims to start freeing the whole pool 20 ms before that expiry, with one `IOCTL_GNTALLOC_DEALLOC_GREF` call. Each page the peer still maps when it is freed goes through `gnttab_add_deferred()`.
4. The peer is told to start unmapping 0.2 ms after the expiry, counted from when it reads the command, and busy-waits for that moment. If the victim starts its free after that moment, the peer starts unmapping at once.

dom0 caps the victim at 5% of a CPU with `xl sched-credit2 -d <victim> -c 5`. With the cap, the free call often runs past the expiry, and in most cycles the trace shows the handler running during it. If Xen stops the vCPU inside the interrupts-off section, the timer interrupt stays pending until the vCPU runs again, and the handler then runs at the unlock. The victim also raises `/sys/module/xen_gntalloc/parameters/limit` so it can hold the grants. The two qubes talk through a shared control page that the peer polls, so the peer keeps one vCPU busy during a run.

## The network-style load

`scripts/net-trial.sh` repeats what test_111 and test_113 of `qubes.tests.integ.network` do, six times each: it kills and restarts the net qube, then detaches and re-attaches the client. The script starts a flood ping from the client to an address on a dummy interface in the net qube 3 s before each step. Its output wasn't kept, so the logs don't show how much traffic flowed. The client has two vCPUs and is capped at 20%. Kprobes in the client count every call of `gnttab_add_deferred()` and `gnttab_handle_deferred()`.

Neither network run recorded a call of either function in the client. The client's kernel log has 12 interface removals and 12 attachments per run. The initial ping and all 12 checks after the network changes succeeded. The only warning in those runs is the separate netfront one from [qubes-issues#10969](https://github.com/QubesOS/qubes-issues/issues/10969), in `xennet_disconnect_backend()` at the first net qube kill.

```text
$ grep -E '^(7\.3\.9|iteration 6|add_deferred|handle_deferred|warn_count|gnttab WARN)' logs/net739/run.log
7.3.9-1.qubes.fc41.x86_64
iteration 6 done 16:47:10
add_deferred by task:
handle_deferred runs: 0
warn_count=1
gnttab WARN lines: 0
$ grep -c 'device forcefully removed from xenstore' logs/net739/dmesg.txt
12
$ grep -c 'backend supports XDP headroom' logs/net739/dmesg.txt
12
```

The 6.18.66-2 run (`logs/net618`) has the same result.

The probes worked. Right after each network run, a 15 s synthetic load ran in the same client boot, with no CPU cap and 1024 grants per cycle, and it wasn't expected to warn. All 15 of its measured pool frees ended at least 19 ms before their target expiry, so before the peer unmapped. It also freed one grant, unmeasured, to arm the timer, after the peer had mapped it. The probe counters count every hit since the network run registered the probes. Afterwards they held 15,361 calls of `gnttab_add_deferred()`, one for each grant that load freed, and its 15 handler runs, so the network run added none. That agrees with the network run's own trace, which has no event of either probe.

```text
$ grep '^peer mapped' logs/net739-control/run.log
peer mapped=15361 unmapped=15361
$ grep deferred logs/net739-control/kprobe_profile.txt
  add_deferred                                           15361               0
  handle_deferred                                           15               0
```

`logs/net618-control` has the same counts for 6.18.66-2.

The zero fits my reading of netfront's code, which these runs didn't trace. Its TX completion and RX paths end grants with `gnttab_end_foreign_access_ref()`, which never defers. Only device teardown calls the deferring `gnttab_end_foreign_access()`. It does so in `xennet_disconnect_backend()` for the TX and RX buffers and the two ring pages, and in `xenbus_teardown_ring()` when ring setup fails. That call defers exactly the grants that are still mapped. So if this reading is right, every grant netfront ended at teardown in these runs was already unmapped. For a killed net qube that is expected, since Xen drops a domain's grant mappings when it destroys the domain. I didn't trace the order of a detach.

The 7.3.9-1 network run and its control ran while another test on the same host had qubesd stopped (`qubesd=inactive` in their `run.log`). The client still recorded 12 interface removals and 12 attachments, and the connectivity checks passed.

## The warnings

```text
$ scripts/check_warns.py logs
one-minute trials: 59 warnings, 59 complete records, RAX = -1 in 59
  offset gnttab_handle_deferred+0x2db/0x310: 36
  offset gnttab_handle_deferred+0x2f0/0x320: 23
  <IRQ> on gnttab_add_deferred, in _raw_spin_unlock_irqrestore: 55
  <IRQ> on gnttab_add_deferred, in it at gnttab_add_deferred+0xfc/0x250: 1
  <IRQ> on gnttab_add_deferred, in the return thunk after the unlock: 3
preliminary runs: 6 warnings, 6 complete records, RAX = -1 in 6
  offset gnttab_handle_deferred+0x2f0/0x320: 6
  <IRQ> on gnttab_add_deferred, in _raw_spin_unlock_irqrestore: 4
  <IRQ> on gnttab_add_deferred, in the return thunk after the unlock: 1
  interrupt taken from user mode: 1
```

The 20 one-minute runs gave 59 warnings, and the preliminary runs `smoke2` and `tune16k` gave 6 more. All 65 records are complete. They all come from the empty-list check in `gnttab_handle_deferred()`, with RAX = -1 in the handler's registers, which is the counter value. On 7.3.9-1 the offset is `gnttab_handle_deferred+0x2db/0x310`, as in the crash reported on 17 December, and on 6.18.66-2 it is `+0x2f0/0x320`.

In 64 of them the trace shows the handler in `<IRQ>` on top of the freeing task inside `gnttab_add_deferred()`. The task was in `_raw_spin_unlock_irqrestore()`, in the return thunk right after it, or once at `gnttab_add_deferred+0xfc`, the instruction after the unlock call. These are the decisive lines of the first 7.3.9-1 warning (`logs/c739-1/dmesg.txt`), with omitted lines marked `[...]`:

```text
[   17.951874] WARNING: drivers/xen/grant-table.c:546 at gnttab_handle_deferred+0x2db/0x310, CPU#0: python3/758
[...]
[   17.951975] CPU: 0 UID: 0 PID: 758 Comm: python3 Not tainted 7.3.9-1.qubes.fc41.x86_64 #1 PREEMPT(full)
[...]
[   17.952034] RAX: ffffffffffffffff RBX: 0000000000000292 RCX: ffff888005d92c00
[...]
[   17.971871] Call Trace:
[   17.971876]  <IRQ>
[...]
[   17.971894]  call_timer_fn+0x28/0x120
[...]
[   17.971910]  __run_timers+0x1ef/0x270
[   17.971917]  run_timer_softirq+0xc3/0x1c0
[   17.971924]  handle_softirqs+0xed/0x350
[...]
[   17.971942]  __irq_exit_rcu+0xab/0x100
[   17.971949]  sysvec_xen_hvm_callback+0x71/0x90
[   17.971959]  </IRQ>
[...]
[   17.971967]  asm_sysvec_xen_hvm_callback+0x1a/0x20
[   17.971977] RIP: 0010:_raw_spin_unlock_irqrestore+0x1c/0x40
[...]
[   17.972079]  gnttab_add_deferred+0x100/0x2b0
[   17.972089]  __del_gref+0x9c/0x100 [xen_gntalloc]
[   17.972099]  gntalloc_ioctl+0x2a2/0x362 [xen_gntalloc]
```

The other one is the third warning in `logs/tune16k`. Its trace has no `<IRQ>` section: the timer interrupt arrived while another process, `abrt-action-sav`, ran in user mode.

```text
[ 1159.611295] WARNING: CPU: 0 PID: 2606 at drivers/xen/grant-table.c:545 gnttab_handle_deferred+0x2f0/0x320
[...]
[ 1159.611407] CPU: 0 UID: 0 PID: 2606 Comm: abrt-action-sav Tainted: G        W           6.18.66-2.qubes.fc41.x86_64 #1 PREEMPT(full)
[...]
[ 1159.611479] RAX: ffffffffffffffff RBX: 0000000000000246 RCX: 000000053c0d8000
[...]
[ 1159.611592] Call Trace:
[ 1159.611598]  <TASK>
[...]
[ 1159.611625]  call_timer_fn+0x2a/0x120
[...]
[ 1159.611657]  handle_softirqs+0xf4/0x340
[...]
[ 1159.611673]  __irq_exit_rcu+0xc2/0xe0
[ 1159.611680]  sysvec_xen_hvm_callback+0x3d/0x90
[ 1159.611691]  asm_sysvec_xen_hvm_callback+0x1a/0x20
[ 1159.611701] RIP: 0033:0x7a7a7a21cab7
[...]
[ 1159.611810]  </TASK>
```

The victim has one vCPU, so the freeing task wasn't running at that moment. For the counter to read -1, an entry must have been on the list and not yet counted, so the freeing task must have been preempted between the unlock and the increment. That is a deduction from the record, not something the record shows.

## Before you run it

- Use a test machine where none of the qubes `gnttab-test-victim`, `gnttab-test-peer`, `gnttab-test-net` and `gnttab-test-client` exists. `scripts/setup.sh` creates them, or reuses and changes them if they exist, and `scripts/cleanup.sh` removes them by name.
- The dom0 scripts expect to be in `/root/gnttab-test` together with the two Python programs. The trial scripts take the log folder, or for `synth-batch.sh` the log prefix, as their last argument. `setup.sh` and `cleanup.sh` take no arguments.
- `validate_runs.py` expects the full set of comparison runs, so a log folder with fewer runs reports the others as missing.
- The scripts don't stop on errors. Run `scripts/validate_runs.py` on the log folder and use only the runs it passes.
- The victim program raises the gntalloc limit and changes the trace settings in its qube, and `net-trial.sh` leaves its kprobes registered in the client. Both last until the qube shuts down.
- If a trial is interrupted, reset the cap with `xl sched-credit2 -d gnttab-test-victim -c 0`, and stop the peer program, which waits for the victim's quit command.

## Files

- `scripts/gnt_victim.py`, `scripts/gnt_peer.py`: the synthetic load, run as root in the victim and the peer qube. Their comments describe the conditions the load aims for. The sections above say which of them were measured.
- `scripts/synth-trial.sh`: one trial, run in dom0. Arguments: kernel, seconds, CPU cap in percent, grants per cycle, lead and unmap delay in ms, log folder. `scripts/synth-batch.sh` runs several trials and takes the number of trials after the kernel.
- `scripts/net-trial.sh`: the network-style load, run in dom0. Arguments: kernel, rounds, CPU cap in percent, log folder.
- `scripts/setup.sh`, `scripts/cleanup.sh`: create and remove the four qubes.
- `scripts/pkg.sh`, `scripts/run-739.sh`, `scripts/final-cleanup.sh`: add the two 7.3.9 kernel package sets, run the 7.3.9 trials in a row, then remove the qubes and the packages.
- `scripts/kbuild.sh`, `scripts/build-variant.sh`, `scripts/Containerfile`: the build of the 7.3.9-104 packages from the PR head, in a Fedora 41 container.
- `scripts/validate_runs.py`, `scripts/check_warns.py`: the run checks and the warning counts above. Both have a `--selftest` that feeds them incomplete, inconsistent and contradictory records.
- `logs/b618-*`, `logs/c618-*`, `logs/c739-*`, `logs/cfix-*`: one folder per one-minute trial. `run.log` has the settings, versions and result, `victim.log` one line per cycle, `peer.log` the mapped and unmapped counts, and `dmesg.txt` the kernel log of the victim.
- `logs/smoke1`, `logs/smoke2`, `logs/tune16k`: the first runs and the pool-size check that set the final settings. `smoke1` ran an earlier `gnt_victim.py` that timed the peer's unmap from when the peer got the command, not from the predicted expiry, and had no warning in 29 cycles. `smoke2` (1 ms unmap delay) and `tune16k` warned 2 and 4 times.
- `logs/net618`, `logs/net739`: the network-style runs. `logs/net618-control`, `logs/net739-control`: the probe check in the same client boot, with the probe counters in `kprobe_profile.txt`.
- `logs/build/`: an excerpt of the build log with the patch list, compiler, result and checksums, and the signature check of the official packages. It also has the checksums of all six kernel packages and the comparison of the two kernel configurations in `config-diff.txt`.
- `logs/host-package-changes.log`: every change this test made on the test host.
- `logs/run-739.out`, `logs/c618-batch.out`: the console output of the 7.3.9 runs and of the second 6.18.66-2 batch.

## Models

Models used: Claude Opus 5.5 for the analysis of the race and of netfront's grant calls, the reproducer and every other script here, all test runs, the kernel build and this page. Claude Fable 5.1 for the reply, written from a fact sheet in a clean context, with two edits by Claude Opus 5.5. GPT 6.3 Astra for the review of the reproducer, the scripts and this page, of the plan for the reply, and of the reply. Gemini 4 Neon for a separate check of the fixes made after the last review round, in a review session of its own. All 17 of its messages came from Gemini 4 Neon, and its verdict was accept.

Written with AI assistance: AI models analysed the race, wrote the reproducer and this page, and ran every test on a bare-metal Qubes OS 4.3.2 host, and nothing was checked by hand.
