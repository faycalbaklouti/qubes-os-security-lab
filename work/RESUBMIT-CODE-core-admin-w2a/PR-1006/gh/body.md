Rate-limits surplus-only memory rebalances in `qmemman` to at most once every 5 seconds, cutting constant re-targeting of every running qube.

`do_balance()` runs on every `memory/meminfo` update while holding `GLOBAL_LOCK`. When the host has free memory to spare, targets are proportional to `pref_mem()`, so small usage changes in one qube shift targets for every qube (4.3 balances/s in the QubesOS/qubes-issues#11121 log).

### Changes

- Commit 1 adds unit tests for existing behavior (significant transfers, domain below `pref_mem()`, low total memory, low Xen free memory, and applying a raised maximum memory in the next balance).
- Commit 2 limits surplus-only rebalances to one every 5 seconds with a deferred timer in `qmemmand`. Urgent rebalances, `do_balloon()` and rebalances that give a qube more than its maximum at the previous balance are not postponed. It also fixes `is_balance_req_significant()` to count net memory moved rather than `abs(xenfree - XEN_FREE_MEM_LEFT)`, waits for `XSWatcher` to register newly created domains before deferred balances (QubesOS/qubes-issues#1389), and keeps `qmemman-avail-mem` up to date.

### Verification

All 46 tests in `qubes.tests.qmemman` pass (15 on Commit 1, 46 on Commit 2).

End to end on a bare-metal Qubes 4.3.2 host (Xen 4.19.6, 32 GiB, KSM off, 13 qubes running), I built `main` qubes-core-dom0 as RPMs and installed merge base `e27c86b6` and this head `8b194aea` alternately, with three qubes allocating and freeing 85 MiB every second ([record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8cedad9f84e5bbecbb16cab4f4fdcec4d35ba48e/proofs/QubesOS__qubes-core-admin__1006/README.md)):

| Per 240 s window | main (2 windows) | this PR (2 windows) |
|---|---|---|
| Rebalances | 1902, 1803 | 85, 22 |
| `memory/target` writes | 21119, 20243 | 581, 168 |
| Tracebacks | 0, 0 | 0, 0 |

An earlier bare-metal run (10 qubes, 3 cycling 85 MiB every 2 s) gave 1,203-1,283 rebalances and 13,225-14,108 target writes per 240 s on stock (4 runs), and 49 and 539 with the PR (2 runs) ([raw logs](https://github.com/faycalbaklouti/qubes-os-performance-review/blob/c233182a59e0bd79dc2979fceb0cf6233b946b89/bare-metal/qmemman/RESULTS.md)).

### Trade-offs

Memory freed by a shutdown waits up to 5 s for the next surplus rebalance instead of being redistributed immediately.

A raised `maxmem` can take longer to reach a running qube. The balance that applies the raise is never postponed, but it only runs on the next `memory/meminfo` update, because qmemman doesn't watch `memory/hotplug-max` (same on `main`). On `main` the re-targeting itself makes qubes post about 16 updates/s even when idle, so one comes within 0.1 s. With this PR only real usage changes post updates, so the raise waits for the next one:

| `maxmem` 2000 -> 4000 MiB, time to new target | main | this PR |
|---|---|---|
| 3 qubes cycling 85 MiB/s (4 raises each) | 0.38-0.84 s | 0.64-0.84 s, once 1.99 s* |
| other qubes idle (4 raises each) | 0.38-0.43 s | 0.57-1.06 s, twice 1.31 and 2.40 s* |
| the run above, timed from the `qvm-prefs` call (2 raises each) | 0.32-0.39 s | 2.28-2.49 s (0.1-1.1 updates/s) |

\* Another qube was starting and held qmemman's lock, which blocks balances on both versions.

In all 8 traced raises with this PR, the first balance after the raise applied the new maximum ([trace](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/88443f992c00b8c7893198cedc721d467d31629e/proofs/QubesOS__qubes-core-admin__1006-maxmem-latency/README.md)). A watch on `memory/hotplug-max` would remove the wait on `main` as well; I left it out to keep this PR to one change.

Not tested on laptops, suspend or PCI qubes.

<details><summary>Rebalance count: main vs this PR, four 240 s windows and one maxmem raise each (verbatim run log)</summary>

```
[13:56:01] ##### ARM base: pkgs/rpms/l1e27c86b6/qubes-core-dom0-4.4.1-1.l1e27c86b6.fc41.noarch.rpm
[13:56:01] installing qubes-core-dom0-4.4.1-1.l1e27c86b6.fc41.noarch.rpm
qubes-core-dom0-4.4.1-1.l1e27c86b6.fc4########################################
Cleaning up / removing...
qubes-core-dom0-4.3.53-1.fc41         ########################################
[13:56:06] now: qubes-core-dom0-4.4.1-1.l1e27c86b6.fc41.noarch; qubesd=active qmemman=active
[13:56:08] qmemman: active pid 1249069; systemstate.py 0ecaffe71a3720ae qmemmand.py fc870b8567198c5b
[13:56:38] running qubes: 13; xen free 297 MiB
[13:56:39] churn processes: e2e-l1-m1=1 e2e-l1-m2=1 e2e-l1-m3=1 
[13:56:39] churn running in m1-m3 (+-85 MiB each second); warm-up 30 s
[14:01:09] [base] core window: window 240 s: memory/target writes=21119 balances(bursts of writes)=1902 domains written=12
[14:01:09] [base] qmemman journal lines in window: 235; tracebacks: 0; 'too small' errors: 233
[14:01:09] [base] raised maximum: m4 (maxmem 2000) holds 1900 MiB, then dom0 raises maxmem to 4000 while churn runs
      e2e-l1-m4 xid=1521 maxmem 2000 -> 4000; before: target=1984 MiB hotplug-max=2000 MiB
      qvm-prefs returned after 0.14 s; hotplug-max raised at 0.14 s; target above old maxmem at 0.32 s; target now 3984 MiB
[14:01:27] [base] m4 after raise: holding 1856 MiB MemTotal 3909 MiB pswpout 80117 
[14:01:38] ##### ARM base done
[14:01:38] ##### ARM new: pkgs/rpms/l1pr1006/qubes-core-dom0-4.4.1-1.l1pr1006.fc41.noarch.rpm
[14:01:38] installing qubes-core-dom0-4.4.1-1.l1pr1006.fc41.noarch.rpm
qubes-core-dom0-4.4.1-1.l1pr1006.fc41 ########################################
Cleaning up / removing...
qubes-core-dom0-4.4.1-1.l1e27c86b6.fc4########################################
[14:01:43] now: qubes-core-dom0-4.4.1-1.l1pr1006.fc41.noarch; qubesd=active qmemman=active
[14:01:45] qmemman: active pid 1251800; systemstate.py 96b85d0166a05b0b qmemmand.py 887b9c8f59649f08
[14:02:15] running qubes: 13; xen free 929 MiB
[14:02:16] churn processes: e2e-l1-m1=1 e2e-l1-m2=1 e2e-l1-m3=1 
[14:02:16] churn running in m1-m3 (+-85 MiB each second); warm-up 30 s
[14:06:46] [new] core window: window 240 s: memory/target writes=581 balances(bursts of writes)=85 domains written=17
[14:06:46] [new] qmemman journal lines in window: 10; tracebacks: 0; 'too small' errors: 10
[14:06:46] [new] raised maximum: m4 (maxmem 2000) holds 1900 MiB, then dom0 raises maxmem to 4000 while churn runs
      e2e-l1-m4 xid=1527 maxmem 2000 -> 4000; before: target=1984 MiB hotplug-max=2000 MiB
      qvm-prefs returned after 0.13 s; hotplug-max raised at 0.13 s; target above old maxmem at 2.49 s; target now 3984 MiB
[14:07:06] [new] m4 after raise: holding 1856 MiB MemTotal 3924 MiB pswpout 88715 
[14:07:13] ##### ARM new done
[14:07:13] ##### ARM base: pkgs/rpms/l1e27c86b6/qubes-core-dom0-4.4.1-1.l1e27c86b6.fc41.noarch.rpm
[14:07:13] installing qubes-core-dom0-4.4.1-1.l1e27c86b6.fc41.noarch.rpm
qubes-core-dom0-4.4.1-1.l1e27c86b6.fc4########################################
Cleaning up / removing...
qubes-core-dom0-4.4.1-1.l1pr1006.fc41 ########################################
[14:07:18] now: qubes-core-dom0-4.4.1-1.l1e27c86b6.fc41.noarch; qubesd=active qmemman=active
[14:07:21] qmemman: active pid 1259667; systemstate.py 0ecaffe71a3720ae qmemmand.py fc870b8567198c5b
[14:07:51] running qubes: 13; xen free 961 MiB
[14:07:52] churn processes: e2e-l1-m1=1 e2e-l1-m2=1 e2e-l1-m3=1 
[14:07:52] churn running in m1-m3 (+-85 MiB each second); warm-up 30 s
[14:12:22] [base] core window: window 240 s: memory/target writes=20243 balances(bursts of writes)=1803 domains written=12
[14:12:22] [base] qmemman journal lines in window: 269; tracebacks: 0; 'too small' errors: 269
[14:12:22] [base] raised maximum: m4 (maxmem 2000) holds 1900 MiB, then dom0 raises maxmem to 4000 while churn runs
      e2e-l1-m4 xid=1536 maxmem 2000 -> 4000; before: target=1984 MiB hotplug-max=2000 MiB
      qvm-prefs returned after 0.14 s; hotplug-max raised at 0.14 s; target above old maxmem at 0.39 s; target now 3984 MiB
[14:12:40] [base] m4 after raise: holding 1856 MiB MemTotal 3924 MiB pswpout 83574 
[14:12:50] ##### ARM base done
[14:12:50] ##### ARM new: pkgs/rpms/l1pr1006/qubes-core-dom0-4.4.1-1.l1pr1006.fc41.noarch.rpm
[14:12:50] installing qubes-core-dom0-4.4.1-1.l1pr1006.fc41.noarch.rpm
qubes-core-dom0-4.4.1-1.l1pr1006.fc41 ########################################
Cleaning up / removing...
qubes-core-dom0-4.4.1-1.l1e27c86b6.fc4########################################
[14:12:55] now: qubes-core-dom0-4.4.1-1.l1pr1006.fc41.noarch; qubesd=active qmemman=active
[14:12:57] qmemman: active pid 1262152; systemstate.py 96b85d0166a05b0b qmemmand.py 887b9c8f59649f08
[14:13:28] running qubes: 13; xen free 949 MiB
[14:13:29] churn processes: e2e-l1-m1=1 e2e-l1-m2=1 e2e-l1-m3=1 
[14:13:29] churn running in m1-m3 (+-85 MiB each second); warm-up 30 s
[14:17:59] [new] core window: window 240 s: memory/target writes=168 balances(bursts of writes)=22 domains written=12
[14:17:59] [new] qmemman journal lines in window: 1; tracebacks: 0; 'too small' errors: 1
[14:17:59] [new] raised maximum: m4 (maxmem 2000) holds 1900 MiB, then dom0 raises maxmem to 4000 while churn runs
      e2e-l1-m4 xid=1540 maxmem 2000 -> 4000; before: target=1984 MiB hotplug-max=2000 MiB
      qvm-prefs returned after 0.14 s; hotplug-max raised at 0.14 s; target above old maxmem at 2.28 s; target now 3984 MiB
[14:18:19] [new] m4 after raise: holding 1856 MiB MemTotal 3924 MiB pswpout 101448 
[14:18:28] ##### ARM new done
```

</details>

<details><summary>Raised maxmem: per-raise timing from xenstore records and qmemman debug journals</summary>

Times in seconds from dom0's `memory/hotplug-max` write. `base` = main `e27c86b6`, `new` = this PR. Run logs, xenstore records and journals: [raw](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/88443f992c00b8c7893198cedc721d467d31629e/proofs/QubesOS__qubes-core-admin__1006-maxmem-latency/raw).

3 qubes cycling 85 MiB/s:

```
tag       hp_write   next_mi   1st_bal lock_wait   target>     mi/s  first balance decision
base1-a      0.000    +0.002    +0.416         -    +0.416     14.7  not significant
base1-b      0.000    +0.042    +0.511         -    +0.841     12.8  urgent (below pref)
new2-a       0.000    +0.509    +0.509         -    +0.840      0.8  urgent (below pref)
new2-b       0.000    +0.838    +1.661      1.66    +1.989      3.2  urgent (below pref)
base3-a      0.000    +0.159    +0.266         -    +0.597     16.3  urgent (below pref)
base3-b      0.000    +0.010    +0.058         -    +0.379      6.1  urgent (below pref)
new4-a       0.000    +0.431    +0.431         -    +0.752      0.8  urgent (below pref)
new4-b       0.000    +0.187    +0.187         -    +0.641      3.0  urgent (below pref)
```

Other qubes idle:

```
tag       hp_write   next_mi   1st_bal lock_wait   target>     mi/s  first balance decision
base1-a      0.000    +0.152    +0.064         -    +0.402     16.5  urgent (below pref)
base1-b      0.000    +0.002    +0.013         -    +0.434     15.9  urgent (below pref)
new2-a       0.000    +0.235    +0.235         -    +0.572      0.8  urgent (below pref)
new2-b       0.000    +0.541    +0.979         -    +1.306      1.6  urgent (below pref)
base3-a      0.000    +0.047    +0.066         -    +0.386     15.9  urgent (below pref)
base3-b      0.000    +0.017    +0.054         -    +0.377     15.7  urgent (below pref)
new4-a       0.000    +1.779    +2.080      2.08    +2.403      0.8  urgent (below pref)
new4-b       0.000    +0.723    +0.724         -    +1.059      0.8  urgent (below pref)
```

Key qmemman journal lines for PR raise `new2-b` (cycling), times from the raise:

```
+0.054 qmemman.systemstate do_balloon(mem_size=430047232)          <- another qube starting
+1.926 qmemman.daemon.reqhandler client disconnected, resuming membalance
+1.930 qmemman.systemstate do_balance()                             <- triggered by a meminfo update
+1.932 qmemman.systemstate dom 1683 is below pref, allowing balance <- m4, not postponed
+2.257 qmemman.systemstate mem-set domain 1683 to 4194304000
```

</details>

<details><summary>Setup, package build and restore of the stock package</summary>

```
[13:56:01] === core-admin#1006 run; lock held by pid 1248717
[13:56:01] boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da; KSM in dom0: run=0 (Xen guests: no page sharing); uname -r: 6.18.64-1.qubes.fc41.x86_64; xen: 4.19.6; Qubes release 4.3.2 (R4.3)
qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch qubes-desktop-linux-common-4.3.1-1.fc41.noarch xen-4.19.6-7.fc41.x86_64 libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64

# Packages built the way they ship: rpmbuild of rpm_spec/core-dom0.spec.in in a Fedora 41
# container (the dom0 release) that has the qubes-core-dom0 build dependencies.
# Check of the method: rebuilding tag v4.3.53 this way gives the same file digests as the signed
# qubes-core-dom0-4.3.53-1.fc41.noarch.rpm from yum.qubes-os.org (all files except .pyc and docs).
# main-branch package on a 4.3.2 dom0: qubes.xml round trip main -> 4.3.53 checked offline first (identical saves).
before: main e27c86b604addabc59b89ebac42cfe50f3fe2908 (PR merge base)
  qubes-core-dom0-4.4.1-1.l1e27c86b6.fc41.noarch.rpm  sha256 8623ed01b110203539b56da20956fabe7846731a2933a2593d9c71294c7c23b3
after:  PR head 8b194aea68299f6d2bf55f207056e5f8ec62d998 (old head 221dc04d: qubes-core-dom0-4.4.1-1.l1old1006, sha256 60ce7665c583c1a80a74a6de0e4fbc8eab33e67a2fa7ef58e8201684db14a63d)
  qubes-core-dom0-4.4.1-1.l1pr1006.fc41.noarch.rpm  sha256 fd56fb06000dbe8a8fc9aaaa9f5f5bf896a23eccc332d2cc662f7dab73652c10
restore: qubes-core-dom0-4.3.53-1.fc41.noarch.rpm (signed, yum.qubes-os.org r4.3 current)  sha256 a76c08f55a98059aa13224a491a986562439e34df736c0f7a021eb7d692b3db6

# install step used in dom0 for each arm (inside the test host's lock):
rpm -Uvh --oldpackage --replacepkgs <rpm>; systemctl restart qubesd
# restore step: the same with the signed stock RPM, then rpm -V qubes-core-dom0


[14:20:05] --- restore (trap)
[14:20:06] installing qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
qubes-core-dom0-4.3.53-1.fc41         ########################################
Cleaning up / removing...
qubes-core-dom0-4.4.1-1.l1old1006.fc41########################################
[14:20:12] now: qubes-core-dom0-4.3.53-1.fc41.noarch; qubesd=active qmemman=active
[14:20:12] rpm -V qubes-core-dom0: clean (only the pre-existing /var/run/qubes mode note)
[14:20:12] restored: qubes-core-dom0-4.3.53-1.fc41.noarch qubesd=active qmemman=active
[14:20:13] qmemman restarted: active, systemstate.py 2694ab8b837045a0
[14:20:13] boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da; KSM in dom0: run=0 (Xen guests: no page sharing); uname -r: 6.18.64-1.qubes.fc41.x86_64; xen: 4.19.6; Qubes release 4.3.2 (R4.3)
qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch qubes-desktop-linux-common-4.3.1-1.fc41.noarch xen-4.19.6-7.fc41.x86_64 libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
```

Per-step traces of the whole run: [traces](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/8cedad9f84e5bbecbb16cab4f4fdcec4d35ba48e/proofs/QubesOS__qubes-core-admin__1006/traces).

</details>

<details><summary>Additional test scenarios and R4.3 notes</summary>

- Growing a qube by 3 GiB at 1 GiB/s raised its target to `maxmem` in 0.2-0.5 s without swapping (6/6 runs; stock swapped in 5/6).
- Replaying the #11121 log dropped rebalances from 337 to 17 and `GLOBAL_LOCK` hold time from 82% to 13% (max wait 602 -> 799 ms).
- With memory made short on the same host (holding qubes left about 3, 2 or 0.2 GiB, then one qube grew), both versions ran the low-memory path in every growth and left the qube equally short.
- Raising a running qube's maximum just as it starts to grow fast (16 repeats per version): without the raised-maximum rule the rate limit delays the new target to 0.8-0.9 s after the raise, and the qube fell below its reported use in 16 of 16 repeats, by 106-307 MiB. With the rule the target came after 0.5-0.7 s and the qube fell below its use once, by 58 MiB. Stock took 0.3-0.8 s and did so twice, by 29 and 56 MiB. The host ran an earlier form of the rule that makes the same decision in every recorded state; this PR's exact code was not run there ([results](https://github.com/faycalbaklouti/qubes-os-performance-review/blob/c233182a59e0bd79dc2979fceb0cf6233b946b89/bare-metal/qmemman/s3b-rerun/RESULTS.md)).
- Overcommitted 8 GiB / 5-qube simulation showed the PR up to 15 MiB short for up to 0.6 s longer than stock.
- R4.3 is affected and both commits cherry-pick cleanly. Conflicts with #810 and draft #901; I can rebase if needed.

</details>

Related to QubesOS/qubes-issues#11121

Written with AI assistance.