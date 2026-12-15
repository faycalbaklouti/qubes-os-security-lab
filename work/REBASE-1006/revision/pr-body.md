qmemman, dom0's memory balancer, rebalances every running qube on almost every memory report, even when memory is to spare and no target changes. With four test qubes (three of them busy) and free memory, main did 762 rebalances in 4 minutes and wrote 3,812 targets, none with a new value.

Commit 2 limits these surplus-only rebalances to one every 5 seconds, from a timer. Balances a qube needs (below its preferred memory, low free memory, a new or fast-growing qube, a raised maxmem) are not postponed. The timer waits for a qube restarted after a reboot and fires when a reboot reservation expires, so the reservation from #810 keeps working.

Built as qubes-core-dom0 RPMs from main `e4f81ba1` and this branch, on bare-metal Qubes OS 4.3.2 ([record](<PROOF_URL>)):

| Per 4 minutes, 4 test qubes, 22-26 GiB free | main | this PR |
|---|---|---|
| Rebalances | 762, 770 | 0 |
| `memory/target` writes | 3,812, 3,860 | 0 |

Starting a qube with 85% of the available memory, memory pressure and a qube rebooting itself work as on main. The reboot test needed the same 3-line test-only fix in both builds: main's reboot handler calls `_check_reboot_counter()`, which doesn't exist.

Related to QubesOS/qubes-issues#11121. R4.3 is affected too, but commit 2 now depends on the reboot reservation and doesn't cherry-pick onto release4.3.

<details><summary>Rebalance count on main: four 240 s windows, alternating with an earlier build of this branch (run log)</summary>

`m1`-`m3` allocate and free 85 MiB every second. The `pr-first` windows ran an earlier build of this branch with the same rate limit but without the reservation-expiry timer; this branch's own window is in the next fold (C5). After each window dom0 raises `m4`'s maxmem from 2000 to 4000 MiB.

```
[06:30:58] === run; lock held by pid 27833
[06:30:59] host boot_id 3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d; KSM run=0; dom0 kernel 6.18.66-2.qubes.fc41.x86_64; xen 4.19.6; Qubes release 4.3.2 (R4.3)
[06:30:59] qubes-core-dom0-4.3.53-1.fc41.noarch libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64 python3-libvirt-10.5.0-3.fc41.x86_64 
[06:30:59] python3-libvirt VIR_DOMAIN_EVENT_STOPPED_REBOOT: missing
[06:30:59] rpm -V before the swap: 2 lines: .M.......    /var/run/qubes;.M.......  g /run/libvirt/common;
libvirt-libs-1000:10.5.0-3.fc41       ########################################
[06:31:05] virtxend active
[06:31:05] host boot_id 3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d; KSM run=0; dom0 kernel 6.18.66-2.qubes.fc41.x86_64; xen 4.19.6; Qubes release 4.3.2 (R4.3)
[06:31:05] qubes-core-dom0-4.3.53-1.fc41.noarch libvirt-daemon-driver-libxl-10.5.0-3.p0020.fc41.x86_64 python3-libvirt-10.5.0-3.p0020.fc41.x86_64 
[06:31:05] python3-libvirt VIR_DOMAIN_EVENT_STOPPED_REBOOT: 8
[06:31:05] ##### count round C1: main
qubes-core-dom0-4.3.53-1.fc41         ########################################
[06:31:09] now: qubes-core-dom0-4.4.1-1.main.fc41.noarch; qubesd=active; systemstate.py=a541854a8dd2 qmemmand.py=5c0d580d3414 qubesvm.py=610d8cf35822 
[06:31:11] qmemman active pid 28635, log-level = 30
[06:31:38] running qubes: 5; xen free 26531 MiB
[06:31:39] churn processes: m1=1 m2=1 m3=1 
[06:31:39] warm-up 30 s
[06:36:09] [C1 main] core window: window 240 s: memory/target writes=3812 balances(bursts of writes)=762 domains written=5
[06:36:09] [C1 main] meminfo updates in window: 763
[06:36:09] [C1 main] qmemman journal lines: 1; tracebacks: 0; 'too small': 0
[06:36:09] [C1 main] raised maximum: m4 (maxmem 2000) holds 1900 MiB, then dom0 raises maxmem to 4000 while the churn runs
      m4 xid=30 maxmem 2000 -> 4000; before: target=1984 MiB hotplug-max=2000 MiB
      qvm-prefs returned after 0.11 s; hotplug-max raised at 0.11 s; target above old maxmem at 0.27 s; target now 3984 MiB
[06:36:27] ##### count round C2: pr-first
qubes-core-dom0-4.4.1-1.main.fc41   ########################################
[06:36:31] now: qubes-core-dom0-4.4.1-1.pr-first.fc41.noarch; qubesd=active; systemstate.py=79e84aeb8922 qmemmand.py=f3f81c7db0e2 qubesvm.py=610d8cf35822 
[06:36:34] qmemman active pid 35819, log-level = 30
[06:37:00] running qubes: 5; xen free 26531 MiB
[06:37:02] churn processes: m1=1 m2=1 m3=1 
[06:37:02] warm-up 30 s
[06:41:32] [C2 pr-first] core window: window 240 s: memory/target writes=5 balances(bursts of writes)=1 domains written=5
[06:41:32] [C2 pr-first] meminfo updates in window: 767
[06:41:32] [C2 pr-first] qmemman journal lines: 1; tracebacks: 0; 'too small': 0
[06:41:32] [C2 pr-first] raised maximum: m4 (maxmem 2000) holds 1900 MiB, then dom0 raises maxmem to 4000 while the churn runs
      m4 xid=34 maxmem 2000 -> 4000; before: target=1984 MiB hotplug-max=2000 MiB
      qvm-prefs returned after 0.12 s; hotplug-max raised at 0.12 s; target above old maxmem at 0.35 s; target now 3984 MiB
[06:41:50] ##### count round C3: main
qubes-core-dom0-4.4.1-1.pr-first.fc41     ########################################
[06:41:54] now: qubes-core-dom0-4.4.1-1.main.fc41.noarch; qubesd=active; systemstate.py=a541854a8dd2 qmemmand.py=5c0d580d3414 qubesvm.py=610d8cf35822 
[06:41:57] qmemman active pid 42850, log-level = 30
[06:42:23] running qubes: 5; xen free 22947 MiB
[06:42:25] churn processes: m1=1 m2=1 m3=1 
[06:42:25] warm-up 30 s
[06:46:55] [C3 main] core window: window 240 s: memory/target writes=3860 balances(bursts of writes)=770 domains written=5
[06:46:55] [C3 main] meminfo updates in window: 772
[06:46:55] [C3 main] qmemman journal lines: 1; tracebacks: 0; 'too small': 0
[06:46:55] [C3 main] raised maximum: m4 (maxmem 2000) holds 1900 MiB, then dom0 raises maxmem to 4000 while the churn runs
      m4 xid=38 maxmem 2000 -> 4000; before: target=1984 MiB hotplug-max=2000 MiB
      qvm-prefs returned after 0.11 s; hotplug-max raised at 0.11 s; target above old maxmem at 0.44 s; target now 3984 MiB
[06:47:13] ##### count round C4: pr-first
qubes-core-dom0-4.4.1-1.main.fc41   ########################################
[06:47:17] now: qubes-core-dom0-4.4.1-1.pr-first.fc41.noarch; qubesd=active; systemstate.py=79e84aeb8922 qmemmand.py=f3f81c7db0e2 qubesvm.py=610d8cf35822 
[06:47:19] qmemman active pid 54257, log-level = 30
[06:47:45] running qubes: 5; xen free 26531 MiB
[06:47:47] churn processes: m1=1 m2=1 m3=1 
[06:47:47] warm-up 30 s
[06:52:17] [C4 pr-first] core window: window 240 s: memory/target writes=5 balances(bursts of writes)=1 domains written=5
[06:52:17] [C4 pr-first] meminfo updates in window: 768
[06:52:17] [C4 pr-first] qmemman journal lines: 1; tracebacks: 0; 'too small': 0
[06:52:17] [C4 pr-first] raised maximum: m4 (maxmem 2000) holds 1900 MiB, then dom0 raises maxmem to 4000 while the churn runs
      m4 xid=42 maxmem 2000 -> 4000; before: target=1984 MiB hotplug-max=2000 MiB
      qvm-prefs returned after 0.11 s; hotplug-max raised at 0.11 s; target above old maxmem at 0.25 s; target now 3984 MiB
```

</details>

<details><summary>This branch on the same host: 240 s window, starts near the memory limit, memory pressure, reboot and an unclaimed reservation (run log)</summary>

`prfix` is this branch plus the 3-line test-only fix shown in the next fold, needed for the reboot checks. `X` sends qmemman the same `save` request qubesd sends on a reboot, then kills the qube so the memory is never claimed.

```
[10:49:35] === run 4; lock held by pid 94312
[10:49:36] host boot_id 3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d; KSM run=0; dom0 kernel 6.18.66-2.qubes.fc41.x86_64; xen 4.19.6; Qubes release 4.3.2 (R4.3)
[10:49:36] qubes-core-dom0-4.3.53-1.fc41.noarch libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64 python3-libvirt-10.5.0-3.fc41.x86_64 
[10:49:36] python3-libvirt VIR_DOMAIN_EVENT_STOPPED_REBOOT: missing
[10:49:40] storage settled after 1 s
libvirt-libs-1000:10.5.0-3.fc41       ########################################
[10:49:45] virtxend active
[10:49:45] host boot_id 3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d; KSM run=0; dom0 kernel 6.18.66-2.qubes.fc41.x86_64; xen 4.19.6; Qubes release 4.3.2 (R4.3)
[10:49:45] qubes-core-dom0-4.3.53-1.fc41.noarch libvirt-daemon-driver-libxl-10.5.0-3.p0020.fc41.x86_64 python3-libvirt-10.5.0-3.p0020.fc41.x86_64 
[10:49:45] python3-libvirt VIR_DOMAIN_EVENT_STOPPED_REBOOT: 8
[10:49:45] ##### regression checks: pr
[10:49:49] storage settled after 1 s
qubes-core-dom0-4.3.53-1.fc41         ########################################
[10:49:53] now: qubes-core-dom0-4.4.1-1.pr.fc41.noarch; qubesd=active; systemstate.py=8af07b933d25 qmemmand.py=f3f81c7db0e2 qubesvm.py=610d8cf35822 
[10:49:55] qmemman active pid 95105, log-level = 30
[10:50:20] [R1 pr] m1 alone allocates 3000 MiB at once: allocated 2944 MiB in 1.39 s, pswpout +309327 pages
[10:51:23] [R2 pr] holders: p1: allocated 3456 MiB in 1.78 s, pswpout +256701 pages | p2: allocated 3456 MiB in 1.93 s, pswpout +234997 pages | p3: allocated 3456 MiB in 1.66 s, pswpout +155189 pages | p4: allocated 3456 MiB in 1.08 s, pswpout +19301 pages | 
[10:51:23] [R2 pr] qmemman-avail-mem 10411 MiB; xen free 163 MiB
[10:51:32] [R2 pr] start s1 with memory 8849 MiB (85% of qmemman-avail-mem), try 1: rc=0 after 9.1 s 
[10:51:43] [R2 pr] after s1 shutdown: qmemman-avail-mem 10333 MiB
[10:51:52] [R2 pr] start s1 with memory 8849 MiB (85% of qmemman-avail-mem), try 2: rc=0 after 9.2 s 
[10:52:03] [R2 pr] after s1 shutdown: qmemman-avail-mem 10308 MiB
[10:52:12] [R2 pr] start s1 with memory 8849 MiB (85% of qmemman-avail-mem), try 3: rc=0 after 9.0 s 
[10:52:22] [R2 pr] after s1 shutdown: qmemman-avail-mem 10317 MiB
[10:52:23] [R2 pr] start s1 with memory 13534 MiB (130% of qmemman-avail-mem): rc=1 after 0.1 s: Error: Not enough memory to start domain 's1'
[10:54:02] [R3 pr] memory pressure (4 qubes x 6500 MiB at once): window 91 s: memory/target writes=76 balances(bursts of writes)=21 domains written=5
[10:54:03] [R3 pr] p1: allocated 6464 MiB in 1.96 s, pswpout +0 pages  oom-kills=0 pswpout 260990
[10:54:04] [R3 pr] p2: allocated 6464 MiB in 2.17 s, pswpout +0 pages  oom-kills=0 pswpout 238085
[10:54:04] [R3 pr] p3: allocated 6464 MiB in 2.51 s, pswpout +27153 pages  oom-kills=0 pswpout 185802
[10:54:05] [R3 pr] p4: allocated 6464 MiB in 3.18 s, pswpout +193590 pages  oom-kills=0 pswpout 221076
[10:54:05] [R3 pr] xl list MiB: Domain-0=4080 p1=7006 p2=6944 p3=6932 p4=6931 
[10:54:05] [R pr] qmemman journal: 10 lines, tracebacks 0; qubesd tracebacks 8
[10:54:12] ##### count round C5: pr
[10:54:17] storage settled after 1 s
qubes-core-dom0-4.4.1-1.pr.fc41    ########################################
[10:54:20] now: qubes-core-dom0-4.4.1-1.pr.fc41.noarch; qubesd=active; systemstate.py=8af07b933d25 qmemmand.py=f3f81c7db0e2 qubesvm.py=610d8cf35822 
[10:54:22] qmemman active pid 101000, log-level = 30
[10:54:49] running qubes: 5; xen free 22947 MiB
[10:54:51] churn processes: m1=1 m2=1 m3=1 
[10:54:51] warm-up 30 s
[10:59:21] [C5 pr] core window: window 240 s: memory/target writes=0 balances(bursts of writes)=0 domains written=0
[10:59:21] [C5 pr] meminfo updates in window: 779
[10:59:21] [C5 pr] qmemman journal lines: 1; tracebacks: 0; 'too small': 0
[10:59:21] [C5 pr] raised maximum: m4 (maxmem 2000) holds 1900 MiB, then dom0 raises maxmem to 4000 while the churn runs
      m4 xid=102 maxmem 2000 -> 4000; before: target=1984 MiB hotplug-max=2000 MiB
      qvm-prefs returned after 0.12 s; hotplug-max raised at 0.12 s; target above old maxmem at 0.38 s; target now 3984 MiB
[10:59:36] ##### reboot path: prfix
[10:59:43] storage settled after 3 s
qubes-core-dom0-4.4.1-1.pr.fc41    ########################################
[10:59:46] now: qubes-core-dom0-4.4.1-1.prfix.fc41.noarch; qubesd=active; systemstate.py=0ddf8226b037 qmemmand.py=f3f81c7db0e2 qubesvm.py=d54921ea0c16 
[10:59:49] qmemman active pid 108238, log-level = 10
[11:00:17] churn processes: m1=1 m2=1 m3=1 
[11:00:39] [B prfix] m4 (xid 106, allowed_reboots 1) runs 'reboot now' as root
[11:00:39] [B prfix] qvm-run returned 129
[11:00:43] [B prfix] after 4.1 s: m4 Transient xid=107 restarted as xid 107107
[11:00:43] [B prfix] old domain 106 in Xen: Error: Domain '106' does not exist.
[11:00:51] [B prfix] qubesd: 'Reboot requested'=1 AttributeError=0 '_check_reboot_counter'=0 'Starting domain after domain stop'=1 'Couldn't send'=0 tracebacks=1
[11:00:51] [B prfix] qmemman: save requests=1 claim requests=1 'holds'=1 'deletion as it will reboot'=1 'removed before saving memory'=0 OK responses=2 FAIL responses=0 tracebacks=0
[11:00:54] ##### unclaimed reservation and idle reboot: prfix
[11:01:00] storage settled after 3 s
qubes-core-dom0-4.4.1-1.prfix.fc41 ########################################
[11:01:04] now: qubes-core-dom0-4.4.1-1.prfix.fc41.noarch; qubesd=active; systemstate.py=0ddf8226b037 qmemmand.py=f3f81c7db0e2 qubesvm.py=d54921ea0c16 
[11:01:06] qmemman active pid 109665, log-level = 10
[11:01:32] [prfix] all four test qubes running and idle; settling 60 s
[11:02:56] [X prfix-idle-1] m4 xid 111; xen free 14195 MiB; sending 'save 111' as qubesd does on a reboot: 19549.303 save 111 -> OK
[11:02:57] [X prfix-idle-1] m4 killed (no restart, so no claim)
[X prfix-idle-1] save_mem at 19549.303 (INFO qmemman.systemstate[109665 systemstate.save_mem:130]: domain '111' holds 2,098,200,576)); deletion skipped while reserved: True
[X prfix-idle-1] released (del_domain) 15.0 s after save_mem
[X prfix-idle-1] from 15 s after save_mem until then: 2 release_unclaimed_mem() calls, 2 do_balance() calls, 0 meminfo updates
[11:04:12] [X prfix-idle-1] tracebacks in the qmemman journal: 1; logging errors: 1
[11:04:41] [X prfix-idle-2] m4 xid 112; xen free 15779 MiB; sending 'save 112' as qubesd does on a reboot: 19655.155 save 112 -> OK
[11:04:43] [X prfix-idle-2] m4 killed (no restart, so no claim)
[X prfix-idle-2] save_mem at 19655.155 (INFO qmemman.systemstate[109665 systemstate.save_mem:130]: domain '112' holds 420,478,976)); deletion skipped while reserved: True
[X prfix-idle-2] released (del_domain) 15.0 s after save_mem
[X prfix-idle-2] from 15 s after save_mem until then: 2 release_unclaimed_mem() calls, 2 do_balance() calls, 0 meminfo updates
[11:05:58] [X prfix-idle-2] tracebacks in the qmemman journal: 1; logging errors: 1
[11:06:31] [B prfix idle] after 4.4 s: m4 Transient xid=114 restarted as xid 114114; old domain 113 in Xen: Error: Domain '113' does not exist.
[11:06:39] [B prfix idle] qubesd: 'Reboot requested'=1 restarted=1 tracebacks=1; qmemman: save=1 claim=1 'holds'=1 OK=2 FAIL=0 tracebacks=0
[11:06:41] churn processes: m1=1 m2=1 m3=1 
[11:07:14] [X prfix-churn-1] m4 xid 114; xen free 15779 MiB; sending 'save 114' as qubesd does on a reboot: 19807.890 save 114 -> OK
[11:07:15] [X prfix-churn-1] m4 killed (no restart, so no claim)
[X prfix-churn-1] save_mem at 19807.890 (INFO qmemman.systemstate[109665 systemstate.save_mem:130]: domain '114' holds 420,478,976)); deletion skipped while reserved: True
[X prfix-churn-1] released (del_domain) 15.0 s after save_mem
[X prfix-churn-1] from 15 s after save_mem until then: 2 release_unclaimed_mem() calls, 2 do_balance() calls, 0 meminfo updates
[11:08:30] [X prfix-churn-1] tracebacks in the qmemman journal: 1; logging errors: 1
[11:08:35] --- restore
[11:08:38] allowed_reboots in qubes.xml: 0
[11:08:38] property names that the stock qubes.xml did not have: []
[11:08:41] storage settled after 1 s
qubes-core-dom0-4.4.1-1.prfix.fc41 ########################################
libvirt-libs-1000:10.5.0-3.p0020.fc41########################################
[11:08:50] rpm -V after restore: same as before run 1's swap (2 pre-existing lines: .M.......    /var/run/qubes;.M.......  g /run/libvirt/common;)
[11:08:50] restored: qubes-core-dom0-4.3.53-1.fc41.noarch libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64 python3-libvirt-10.5.0-3.fc41.x86_64  qubesd=active qmemman=active virtxend=active conf=same
[11:08:50] host boot_id 3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d; KSM run=0; dom0 kernel 6.18.66-2.qubes.fc41.x86_64; xen 4.19.6; Qubes release 4.3.2 (R4.3)
[11:08:50] qubes-core-dom0-4.3.53-1.fc41.noarch libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64 python3-libvirt-10.5.0-3.fc41.x86_64 
[11:08:50] python3-libvirt VIR_DOMAIN_EVENT_STOPPED_REBOOT: missing
[11:08:50] RUN4-FINISHED
```

</details>

<details><summary>main on the same host: the same checks, and its reboot handler without and with the test-only fix (run log excerpt)</summary>

Without the fix, main's reboot handler raises `AttributeError` and the qube is not started again. The fix, applied the same way to main (`mainfix`) and to this branch (`prfix`), is the diff below the log.

```
[10:03:29] === run 3; lock held by pid 66298
[10:03:29] host boot_id 3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d; KSM run=0; dom0 kernel 6.18.66-2.qubes.fc41.x86_64; xen 4.19.6; Qubes release 4.3.2 (R4.3)
[10:03:29] qubes-core-dom0-4.4.1-1.main.fc41.noarch libvirt-daemon-driver-libxl-10.5.0-3.p0020.fc41.x86_64 python3-libvirt-10.5.0-3.p0020.fc41.x86_64 
[10:03:29] python3-libvirt VIR_DOMAIN_EVENT_STOPPED_REBOOT: 8
[...]
[10:03:29] ##### regression checks: main
[10:03:34] storage settled after 1 s
qubes-core-dom0-4.4.1-1.main.fc41   ########################################
[10:03:37] now: qubes-core-dom0-4.4.1-1.main.fc41.noarch; qubesd=active; systemstate.py=a541854a8dd2 qmemmand.py=5c0d580d3414 qubesvm.py=610d8cf35822 
[10:03:39] qmemman active pid 66700, log-level = 30
[10:04:04] [R1 main] m1 alone allocates 3000 MiB at once: allocated 2944 MiB in 1.40 s, pswpout +300180 pages
[10:05:07] [R2 main] holders: p1: allocated 3456 MiB in 1.48 s, pswpout +171088 pages | p2: allocated 3456 MiB in 1.87 s, pswpout +255562 pages | p3: allocated 3456 MiB in 1.63 s, pswpout +165635 pages | p4: allocated 3456 MiB in 1.00 s, pswpout +0 pages | 
[10:05:07] [R2 main] qmemman-avail-mem 10309 MiB; xen free 163 MiB
[10:05:16] [R2 main] start s1 with memory 8762 MiB (85% of qmemman-avail-mem), try 1: rc=0 after 9.0 s 
[10:05:26] [R2 main] after s1 shutdown: qmemman-avail-mem 10111 MiB
[10:05:35] [R2 main] start s1 with memory 8762 MiB (85% of qmemman-avail-mem), try 2: rc=0 after 9.1 s 
[10:05:46] [R2 main] after s1 shutdown: qmemman-avail-mem 10298 MiB
[10:05:55] [R2 main] start s1 with memory 8762 MiB (85% of qmemman-avail-mem), try 3: rc=0 after 9.1 s 
[10:06:06] [R2 main] after s1 shutdown: qmemman-avail-mem 10248 MiB
[10:06:07] [R2 main] start s1 with memory 13401 MiB (130% of qmemman-avail-mem): rc=1 after 0.1 s: Error: Not enough memory to start domain 's1'
[10:07:47] [R3 main] memory pressure (4 qubes x 6500 MiB at once): window 91 s: memory/target writes=135 balances(bursts of writes)=25 domains written=5
[10:07:47] [R3 main] p1: allocated 6464 MiB in 1.83 s, pswpout +0 pages  oom-kills=0 pswpout 174689
[10:07:48] [R3 main] p2: allocated 6464 MiB in 1.97 s, pswpout +0 pages  oom-kills=0 pswpout 259644
[10:07:49] [R3 main] p3: allocated 6464 MiB in 2.30 s, pswpout +0 pages  oom-kills=0 pswpout 169010
[10:07:50] [R3 main] p4:  oom-kills=1 pswpout 349392
[10:07:50] [R3 main] xl list MiB: Domain-0=4080 p1=6953 p2=6948 p3=6963 p4=6942 
[10:07:50] [R main] qmemman journal: 13 lines, tracebacks 0; qubesd tracebacks 8
[...]
[10:12:19] ##### reboot path: main
[10:12:25] storage settled after 3 s
qubes-core-dom0-4.4.1-1.pr-first.fc41     ########################################
[10:12:29] now: qubes-core-dom0-4.4.1-1.main.fc41.noarch; qubesd=active; systemstate.py=a541854a8dd2 qmemmand.py=5c0d580d3414 qubesvm.py=610d8cf35822 
[10:12:31] qmemman active pid 78563, log-level = 10
[10:12:59] churn processes: m1=1 m2=1 m3=1 
[10:13:21] [B main] m4 (xid 62, allowed_reboots 1) runs 'reboot now' as root
[10:13:21] [B main] qvm-run returned 129
[10:14:42] [B main] after 80.4 s: m4 Halted xid=62 not restarted
[10:14:42] [B main] old domain 62 in Xen: m4                          62   730     1     ---sr-       5.0
[10:14:50] [B main] qubesd: 'Reboot requested'=0 AttributeError=2 '_check_reboot_counter'=3 'Starting domain after domain stop'=0 'Couldn't send'=0 tracebacks=1
[10:14:50] [B main] qmemman: save requests=0 claim requests=0 'holds'=0 'deletion as it will reboot'=0 'removed before saving memory'=0 OK responses=0 FAIL responses=0 tracebacks=0
[10:14:50] [B main] destroying domain 62 left behind by the reboot handler
[...]
[10:19:37] ##### reboot path: mainfix
[10:21:48] WARNING storage of the halted test qubes did not settle in 120 s
qubes-core-dom0-4.4.1-1.pr-first.fc41     ########################################
[10:21:52] now: qubes-core-dom0-4.4.1-1.mainfix.fc41.noarch; qubesd=active; systemstate.py=e650fef14ed6 qmemmand.py=5c0d580d3414 qubesvm.py=d54921ea0c16 
[10:21:54] qmemman active pid 85247, log-level = 10
[10:22:22] churn processes: m1=1 m2=1 m3=1 
[10:22:44] [B mainfix] m4 (xid 70, allowed_reboots 1) runs 'reboot now' as root
[10:22:45] [B mainfix] qvm-run returned 0
[10:22:49] [B mainfix] after 4.6 s: m4 Transient xid=71 restarted as xid 7171
[10:22:49] [B mainfix] old domain 70 in Xen: Error: Domain '70' does not exist.
[10:22:57] [B mainfix] qubesd: 'Reboot requested'=1 AttributeError=0 '_check_reboot_counter'=0 'Starting domain after domain stop'=1 'Couldn't send'=0 tracebacks=1
[10:22:57] [B mainfix] qmemman: save requests=1 claim requests=1 'holds'=1 'deletion as it will reboot'=1 'removed before saving memory'=0 OK responses=2 FAIL responses=0 tracebacks=0
[...]
[10:24:19] ##### unclaimed reservation and idle reboot: mainfix
[10:24:25] storage settled after 3 s
qubes-core-dom0-4.4.1-1.pr-first-fix.fc41  ########################################
[10:24:29] now: qubes-core-dom0-4.4.1-1.mainfix.fc41.noarch; qubesd=active; systemstate.py=e650fef14ed6 qmemmand.py=5c0d580d3414 qubesvm.py=d54921ea0c16 
[10:24:31] qmemman active pid 87979, log-level = 10
[10:24:58] [mainfix] all four test qubes running and idle; settling 60 s
[10:26:21] [X mainfix-idle-1] m4 xid 80; xen free 14195 MiB; sending 'save 80' as qubesd does on a reboot: 17354.500 save 80 -> OK
[10:26:22] [X mainfix-idle-1] m4 killed (no restart, so no claim)
[X mainfix-idle-1] save_mem at 17354.501 (INFO qmemman.systemstate[87979 systemstate.save_mem:103]: domain '80' holds 2,098,200,576)); deletion skipped while reserved: True
[X mainfix-idle-1] released (del_domain) 26.4 s after save_mem
[X mainfix-idle-1] from 15 s after save_mem until then: 2 release_unclaimed_mem() calls, 2 do_balance() calls, 1 meminfo updates
[10:27:37] [X mainfix-idle-1] tracebacks in the qmemman journal: 1; logging errors: 1
[10:28:07] [X mainfix-idle-2] m4 xid 81; xen free 15779 MiB; sending 'save 81' as qubesd does on a reboot: 17461.127 save 81 -> OK
[10:28:08] [X mainfix-idle-2] m4 killed (no restart, so no claim)
[X mainfix-idle-2] save_mem at 17461.127 (INFO qmemman.systemstate[87979 systemstate.save_mem:103]: domain '81' holds 420,478,976)); deletion skipped while reserved: True
[X mainfix-idle-2] released (del_domain) 20.7 s after save_mem
[X mainfix-idle-2] from 15 s after save_mem until then: 2 release_unclaimed_mem() calls, 2 do_balance() calls, 1 meminfo updates
[10:29:24] [X mainfix-idle-2] tracebacks in the qmemman journal: 1; logging errors: 1
[10:29:57] [B mainfix idle] after 4.0 s: m4 Transient xid=83 restarted as xid 8383; old domain 82 in Xen: Error: Domain '82' does not exist.
[10:30:05] [B mainfix idle] qubesd: 'Reboot requested'=1 restarted=1 tracebacks=1; qmemman: save=1 claim=1 'holds'=1 OK=2 FAIL=0 tracebacks=0
[10:30:07] churn processes: m1=1 m2=1 m3=1 
[10:30:40] [X mainfix-churn-1] m4 xid 83; xen free 14195 MiB; sending 'save 83' as qubesd does on a reboot: 17613.847 save 83 -> OK
[10:30:42] [X mainfix-churn-1] m4 killed (no restart, so no claim)
[X mainfix-churn-1] save_mem at 17613.847 (INFO qmemman.systemstate[87979 systemstate.save_mem:103]: domain '83' holds 2,098,200,576)); deletion skipped while reserved: True
[X mainfix-churn-1] released (del_domain) 15.4 s after save_mem
[X mainfix-churn-1] from 15 s after save_mem until then: 2 release_unclaimed_mem() calls, 2 do_balance() calls, 1 meminfo updates
[10:31:57] [X mainfix-churn-1] tracebacks in the qmemman journal: 1; logging errors: 1
```

```
diff --git a/qubes/qmemman/systemstate.py b/qubes/qmemman/systemstate.py
index 769f55e8..d4008d34 100644
--- a/qubes/qmemman/systemstate.py
+++ b/qubes/qmemman/systemstate.py
@@ -96,10 +96,10 @@ class SystemState:
     def save_mem(self, domid) -> bool:
         self.log.debug("save_mem(domid={!r})".format(domid))
         info = self.xc.domain_getinfo(int(domid), 1)
-        if not info or info[0]["domid"] != domid:
+        if not info or str(info[0]["domid"]) != domid:
             self.log.warning("domain was removed before saving memory")
             return False
-        mem_size = info["maxmem_kb"] * 1024
+        mem_size = info[0]["maxmem_kb"] * 1024
         self.log.info("domain {!r} holds {:,})".format(domid, mem_size))
         dom = self.dom_dict[domid]
         dom.reserved = time.monotonic()
diff --git a/qubes/vm/qubesvm.py b/qubes/vm/qubesvm.py
index da189745..9260c7e5 100644
--- a/qubes/vm/qubesvm.py
+++ b/qubes/vm/qubesvm.py
@@ -1949,7 +1949,7 @@ class QubesVM(qubes.vm.mix.net.NetVMMixin, qubes.vm.LocalVM):
 
             try:
                 if detail == libvirt.VIR_DOMAIN_EVENT_STOPPED_REBOOT:
-                    self._check_reboot_counter()
+                    self._check_and_increment_reboot_counter()
                     self.log.info(
                         "Reboot requested, allowed to start: %s",
                         self._start_requested,
```

</details>

<details><summary>Unit tests and CI checks</summary>

```
Fedora 41 container, repository root, QUBES_TEST=1 PYTHONPATH=test-packages:<qubes-core-qrexec checkout>

$ git checkout d5ecd3e8   # commit 1 on main
$ python3 -m pytest -q -p no:cacheprovider -rf qubes/tests/qmemman.py
15 passed, 1 warning in 0.55s
$ git checkout <this branch>
$ python3 -m pytest -q -p no:cacheprovider -rf qubes/tests/qmemman.py
48 passed, 1 warning in 2.05s
$ git checkout e4f81ba1 -- qubes/qmemman qubes/tools/qmemmand.py   # main's code, this branch's tests
$ python3 -m pytest -q -p no:cacheprovider -rf qubes/tests/qmemman.py
33 failed, 15 passed, 1 warning in 3.47s
$ git checkout 2b7c0adc -- qubes/qmemman qubes/tools/qmemmand.py   # earlier build without the reservation-expiry timer
$ python3 -m pytest -q -p no:cacheprovider -rf qubes/tests/qmemman.py
FAILED qubes/tests/qmemman.py::TC_20_Qmemman_do_balance::test_024_reservation_expiry_does_not_delay_postponed_balance
FAILED qubes/tests/qmemman.py::TC_40_Qmemmand_balance::test_003_unclaimed_reserved_memory_released_on_time
2 failed, 46 passed, 1 warning in 2.20s
$ # this branch without "got_memory = True" after a successful claim in qmemmand.py
$ python3 -m pytest -q -p no:cacheprovider -rf qubes/tests/qmemman.py
FAILED qubes/tests/qmemman.py::TC_30_Qmemmand_deferred_balance::test_020_domain_list_refresh_only_after_memory_for_new_domain
1 failed, 47 passed, 1 warning in 2.30s

$ python3 -m pytest -q -p no:cacheprovider -rfE --continue-on-collection-errors --ignore=qubes/tests/integ qubes/tests
main:        671 failed, 415 passed, 126 skipped, 3 xfailed, 49 warnings, 112 errors in 304.52s (0:05:04)
this branch: 671 failed, 456 passed, 126 skipped, 3 xfailed, 49 warnings, 112 errors in 406.14s (0:06:46)
(the same 790 failures and errors on both; the container has no dom0 and no LVM pool)

$ python3 -m pylint qubes   # pylint 4.0.5, CI command, on main and on this branch
Your code has been rated at 10.00/10
$ black -l80 --check --extend-exclude artifacts/ qubes   # black 26.5.1
134 files would be left unchanged.
$ mypy --ignore-missing-imports --exclude tests/ qubes   # mypy 1.18.2
Success: no issues found in 63 source files
```

</details>

Written with AI assistance.
