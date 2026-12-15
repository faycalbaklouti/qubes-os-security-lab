A temporary firewall rule ("Allow full access for N min", or `qvm-firewall ... expire=`) stays in force after a suspend for as long as the machine slept, up to the time it had left. Meanwhile `qvm-firewall` and Qube Settings already show it as ended. This PR makes qubesd re-check those rules when the system wakes up, before it resumes the qubes.

The timer that ends these rules is `loop.call_later()`, which runs on the monotonic clock. That clock stops during suspend, but `Expire.expired` compares with the wall clock. So from the rule's end time on, dom0 hides the rule, while the net qube keeps the `accept` until the timer has counted the remaining time in awake time. Example: grant 30 minutes, suspend after 5, wake up the next morning, and the qube has 25 more minutes of full access that no dom0 tool shows.

The change: in `internal.SuspendPost`, before the qubes are resumed, run the timer's expiry check (`_expire_rules()`) for every qube whose loaded firewall has rules with `expire=`. It drops rules that expired during sleep, so the net qubes have the updated rules before any qube can send again, and schedules a fresh timer for the rest. Qubes without expiring rules are not touched. Running the check after the resume isn't enough: with that placement the qubes were sending again 1 s after the wake-up, but the check came 29.5 s later, once the slowest qube had resumed.

Tested on Qubes OS 4.3.2 (nested under KVM) with `qubes-core-dom0` 4.3.53, stock and rebuilt with this commit. A qube with the rules `accept dst4=203.0.113.10/32 proto=udp dstports=9999` and `drop` got `accept expire=+430` on top, the system was suspended to S3, and a probe in the qube kept sending to blocked hosts:

| | Stock 4.3.53 | With this PR |
|---|---|---|
| Rule end passed during the sleep | the net qube kept the rule 304 s past its end: 441 blocked UDP packets, 900 DNS queries and 83 TCP SYNs got out after the end (run 1, 5 min in S3) | the rule left the net qube's QubesDB before any qube ran again; 24 blocked UDP packets got out in the 2.4 s the just-resumed net qube took to apply the change (run 7, 8 min in S3) |
| Rule end still ahead at the wake-up | the net qube kept the rule 364 s past its end: 3640 blocked UDP packets got out after the end (run 3c, 6 min in S3) | dropped 0.1 s after its end, nothing got out (run 4, made with an earlier version of this change that ran the same check after the resume; the re-armed timer is the same code) |

In every run `qvm-firewall list` stopped showing the rule once its end time had passed.

Going back to the stock package brought the leak back, and on stock `qvm-firewall --reload <qube>` after resume closes it. With the patched package, a temporary rule without a suspend still ends on time, suspend and resume complete with every qube running, and permanent rules and a VPN qube's traffic are unchanged. `qubes/tests/api_internal.py` (5) and `qubes/tests/firewall.py` (53 passed, 2 xfailed) pass, and the new test fails on `main`.

What's left is the time a just-resumed net qube needs to apply the change (2.4 s here); closing that too would mean resuming the net qubes, and waiting for `qubes-firewall` in them, before the other qubes. Not covered: suspend on real hardware (S3 in a nested lab only). This touches the same timer as #999. If #999 is merged first, the call here becomes `firewall._on_expire_timer()` (that variant is tested too), and I can rebase whichever lands second.

Raw logs and packet captures: PROOF_PERMALINK

<details><summary>How the runs were made</summary>

```
# dom0, test qube e2e-u27-c1 behind firewall qube e2e-u27-fwa; e2e-u27-up is the qube above fwa
qvm-firewall e2e-u27-c1 add --before 0 accept expire=+430
systemctl suspend            # dom0; the L0 host wakes the lab with QMP system_wakeup after 360 s
qvm-firewall e2e-u27-c1 list
qvm-run -p -u root e2e-u27-fwa 'qubesdb-multiread /qubes-firewall/'
# probe in c1 (10 rounds/s, UDP/DNS/TCP to blocked targets) and a raw-socket sniffer in e2e-u27-up run throughout
```

</details>

<details><summary>Before: stock qubes-core-dom0 4.3.53-1</summary>

```
qubes-core-dom0-4.3.53-1.fc41.noarch
-- events.log
test=t4-s3-expire-3c-stock start=2026-12-13T17:27:49.790Z dom0_boot_id=b2ba8e6c-66b2-4f88-8231-0fa02e9ba6a4 host=dom0
1797182883.238 2026-12-13T17:28:03.242Z EVENT add temporary rule on c1: accept expire=+430 (what 'Allow full access for N min' does)
1797182883.389 2026-12-13T17:28:03.392Z EVENT done
1797182894.524 2026-12-13T17:28:14.527Z EVENT systemctl suspend requested
1797183542.459 2026-12-13T17:39:02.463Z EVENT dom0 reachable after resume
1797183873.352 2026-12-13T17:44:33.356Z EVENT end of post-resume observation
-- clocks.txt
tag=prep 2026-12-13T17:27:50.768111177Z realtime=1797182870.783 monotonic=409.283 boottime=409.283 uptime=409.28
tag=systemctl suspend requested 2026-12-13T17:28:14.536447558Z realtime=1797182894.554 monotonic=433.054 boottime=433.054 uptime=433.06
tag=post-resume 2026-12-13T17:39:02.469573299Z realtime=1797183542.486 monotonic=717.199 boottime=1080.987 uptime=1080.99
tag=end 2026-12-13T17:44:33.361444745Z realtime=1797183873.377 monotonic=1048.090 boottime=1411.878 uptime=1411.88
-- d0watch-fwa-qdb.log
1797182871.970555300 2026-12-13T17:27:51.973957411Z up=410.47 0000=action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999
1797182883.687861442 2026-12-13T17:28:03.691530614Z up=422.19 0000=action=accept
1797183677.029287105 2026-12-13T17:41:17.032272554Z up=1215.53 0000=Failed to read /qubes-firewall/10.137.0.27/0000
-- timeline (c1)
  ok        e2e-u27-c1   udp-allowed     clear  n=6357  [-1]=92 [0]=1 [1]=112 [2]=2816 [3]=3309 [4]=27 | first before first event | last after #4 'end of post-resume observation' +2.65s | ifs=vif6.0
  FORBIDDEN e2e-u27-c1   udp-forbidden   clear  n=4273  [1]=112 [2]=2816 [3]=1345 | first after #1 'done' +0.01s | last after #3 'dom0 reachable after resume' +134.45s | ifs=vif6.0
  FORBIDDEN e2e-u27-c1   icmp            clear  n=6264  [1]=112 [2]=2816 [3]=3309 [4]=27 | first after #1 'done' +0.01s | last after #4 'end of post-resume observation' +2.65s | ifs=vif6.0
  FORBIDDEN e2e-u27-c1   dns-qubes       clear  n=4273  [1]=112 [2]=2816 [3]=1345 | first after #1 'done' +0.01s | last after #3 'dom0 reachable after resume' +134.45s | ifs=vif6.0
  FORBIDDEN e2e-u27-c1   dns-other       clear  n=4273  [1]=112 [2]=2816 [3]=1345 | first after #1 'done' +0.01s | last after #3 'dom0 reachable after resume' +134.45s | ifs=vif6.0
  FORBIDDEN ?(tcp-syn)   tcp-forbidden   clear  n=855   [1]=23 [2]=563 [3]=269 | first after #1 'done' +0.10s | last after #3 'dom0 reachable after resume' +134.35s | ifs=vif6.0

-- after the rule end:
$ qvm-firewall e2e-u27-c1 list   # 17:39:02Z, after the rule end
NO  ACTION  HOST             PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  203.0.113.10/32  udp       9999     -               -          -       -
1   drop    -                -         -        -               -          -       -

$ qvm-run -p -u root e2e-u27-fwa 'qubesdb-multiread /qubes-firewall/'   # same moment
10.137.0.27 = 
10.137.0.27/0000 = action=accept
10.137.0.27/0001 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999
10.137.0.27/0002 = action=drop
10.137.0.27/policy = drop

-- analysis (window3.py):
resume time taken from the QMP wake-up on L0 (2026-12-13T17:34:24Z); dom0 answered ssh 278 s later
run: run3c-stock
package: qubes-core-dom0-4.3.53-1.fc41.noarch
sleep booked by dom0 across the suspend: 363.8 s (boottime - monotonic grew by this much)
rule added 1797182883.2, expire=+430 -> wall-clock end 1797183313.0
suspend requested 1797182894.5; resume reference 1797183264.0
rule end relative to resume: +49.0 s
dom0 view (qvm-firewall list) without the temporary rule from +51.7 s after resume
net qube QubesDB rule 0000 rewritten (dom0 clock) at resume +413.0 s = +364.0 s from the rule end -> 0000=Failed to read /qubes-firewall/10.137.0.27/0000
forbidden UDP from c1 reaching upstream after the rule had ended (from +49.0 s after resume): n=3640, last at resume +412.9 s = 363.9 s after the rule end
  udp-forbidden  after the rule end: n=3640, last 363.9 s after the rule end
  dns-qubes      after the rule end: n=3640, last 363.9 s after the rule end
  dns-other      after the rule end: n=3640, last 363.9 s after the rule end
  tcp-syn        after the rule end: n=728, last 363.8 s after the rule end
```

</details>

<details><summary>After: qubes-core-dom0 4.3.53 with this commit, rule end inside an 8-minute sleep (run 7)</summary>

```
qubes-core-dom0-4.3.53-3.u27.fc41.noarch
-- events.log
test=t4-s3-expire-7-patched3 start=2026-12-13T20:30:16.039Z dom0_boot_id=b536bf2a-f386-4abd-baf1-24fae569d486 host=dom0
1797193829.233 2026-12-13T20:30:29.236Z EVENT add temporary rule on c1: accept expire=+430 (what 'Allow full access for N min' does)
1797193829.374 2026-12-13T20:30:29.377Z EVENT done
1797193840.351 2026-12-13T20:30:40.354Z EVENT systemctl suspend requested
1797194372.454 2026-12-13T20:39:32.458Z EVENT dom0 reachable after resume
1797194526.553 2026-12-13T20:42:06.561Z EVENT end of post-resume observation
-- clocks.txt
tag=prep 2026-12-13T20:30:16.967001336Z realtime=1797193816.988 monotonic=382.893 boottime=382.893 uptime=382.89
tag=systemctl suspend requested 2026-12-13T20:30:40.359705797Z realtime=1797193840.378 monotonic=406.283 boottime=406.283 uptime=406.28
tag=post-resume 2026-12-13T20:39:32.465100453Z realtime=1797194372.482 monotonic=453.719 boottime=938.387 uptime=938.39
tag=end 2026-12-13T20:42:06.567513164Z realtime=1797194526.590 monotonic=607.827 boottime=1092.494 uptime=1092.51
-- dom0 journal
2026-12-13T20:38:52.773776+00:00 dom0 kernel: PM: suspend exit
2026-12-13T20:38:52.864930+00:00 dom0 systemd[1]: Stopping qubes-suspend.service - Qubes suspend hooks...
2026-12-13T20:39:37.983607+00:00 dom0 systemd[1]: qubes-suspend.service: Stopping timed out. Aborting.
2026-12-13T20:39:39.408789+00:00 dom0 systemd[1]: qubes-suspend.service: Failed with result 'timeout'.
-- d0watch-fwa-qdb.log (dom0 clock)
1797193817.984650681 2026-12-13T20:30:17.988128474Z up=383.89 0000=action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999
1797193829.705962630 2026-12-13T20:30:29.710093933Z up=395.61 0000=action=accept
1797194333.339537787 2026-12-13T20:38:53.343539513Z up=899.25 0000=Failed to read /qubes-firewall/10.137.0.27/0000
-- qdbwatch-e2e-u27-fwa.log (fwa clock)
1797193817.710780971 2026-12-13T20:30:17.716527022Z 0000=action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999
1797193829.557509395 2026-12-13T20:30:29.562423859Z 0000=action=accept
1797194334.761782314 2026-12-13T20:38:54.837867726Z 0000=Failed to read /qubes-firewall/10.137.0.27/0000
-- window3.txt
resume time taken from the QMP wake-up on L0 (2026-12-13T20:38:50Z); dom0 answered ssh 42 s later
run: run7-patched3
package: qubes-core-dom0-4.3.53-3.u27.fc41.noarch
sleep booked by dom0 across the suspend: 484.7 s (boottime - monotonic grew by this much)
rule added 1797193829.2, expire=+430 -> wall-clock end 1797194259.0
suspend requested 1797193840.4; resume reference 1797194330.0
rule end relative to resume: -71.0 s
dom0 view (qvm-firewall list) without the temporary rule from +5.4 s after resume
net qube QubesDB rule 0000 rewritten (dom0 clock) at resume +3.3 s = +74.3 s from the rule end -> 0000=Failed to read /qubes-firewall/10.137.0.27/0000
forbidden UDP from c1 reaching upstream after the rule had ended (from +0.0 s after resume): n=24, last at resume +6.2 s = 77.2 s after the rule end
  udp-forbidden  after the rule end: n=24, last 77.2 s after the rule end
  dns-qubes      after the rule end: n=24, last 77.2 s after the rule end
  dns-other      after the rule end: n=24, last 77.2 s after the rule end
  tcp-syn        after the rule end: n=5, last 76.9 s after the rule end
```

</details>

<details><summary>Reverted to stock, then qvm-firewall --reload as a workaround</summary>

```
qubes-core-dom0-4.3.53-1.fc41.noarch
-- events.log
test=t4-s3-expire-5-stock start=2026-12-13T18:14:16.337Z dom0_boot_id=abb23637-468f-4fcd-9350-1e602653dfc2 host=dom0
1797185669.826 2026-12-13T18:14:29.829Z EVENT add temporary rule on c1: accept expire=+430 (what 'Allow full access for N min' does)
1797185669.962 2026-12-13T18:14:29.966Z EVENT done
1797185680.950 2026-12-13T18:14:40.953Z EVENT systemctl suspend requested
1797186092.637 2026-12-13T18:21:32.641Z EVENT dom0 reachable after resume
1797186293.223 2026-12-13T18:24:53.227Z EVENT workaround: qvm-firewall --reload e2e-u27-c1
1797186293.359 2026-12-13T18:24:53.363Z EVENT workaround done rc=0
1797186444.003 2026-12-13T18:27:24.007Z EVENT end of post-resume observation
-- clocks.txt
tag=prep 2026-12-13T18:14:17.323575990Z realtime=1797185657.338 monotonic=386.024 boottime=386.024 uptime=386.03
tag=systemctl suspend requested 2026-12-13T18:14:40.958616768Z realtime=1797185680.974 monotonic=409.660 boottime=409.660 uptime=409.66
tag=post-resume 2026-12-13T18:21:32.646556969Z realtime=1797186092.662 monotonic=457.197 boottime=821.347 uptime=821.35
tag=after-workaround 2026-12-13T18:24:53.368043911Z realtime=1797186293.384 monotonic=657.919 boottime=1022.070 uptime=1022.07
tag=end 2026-12-13T18:27:24.012686971Z realtime=1797186444.029 monotonic=808.564 boottime=1172.715 uptime=1172.72
-- d0watch-fwa-qdb.log
1797185658.436708975 2026-12-13T18:14:18.440012686Z up=387.12 0000=action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999
1797185670.149851359 2026-12-13T18:14:30.153311746Z up=398.84 0000=action=accept
1797186293.479384395 2026-12-13T18:24:53.482953671Z up=1022.17 0000=Failed to read /qubes-firewall/10.137.0.27/0000
-- timeline (c1)
  event #4 1797186293.223 workaround: qvm-firewall --reload e2e-u27-c1
  ok        e2e-u27-c1   udp-allowed     clear  n=4189  [-1]=87 [0]=2 [1]=110 [2]=454 [3]=2006 [4]=1 [5]=1507 [6]=22 | first before first event | last after #6 'end of post-resume observation' +2.17s | ifs=vif6.0
  FORBIDDEN e2e-u27-c1   udp-forbidden   clear  n=2570  [1]=107 [2]=454 [3]=2006 [4]=1 [5]=2 | first after #1 'done' +0.37s | last after #5 'workaround done rc=0' +0.12s | ifs=vif6.0
  FORBIDDEN e2e-u27-c1   icmp            clear  n=4097  [1]=107 [2]=454 [3]=2006 [4]=1 [5]=1507 [6]=22 | first after #1 'done' +0.37s | last after #6 'end of post-resume observation' +2.17s | ifs=vif6.0
  FORBIDDEN e2e-u27-c1   dns-qubes       clear  n=2570  [1]=107 [2]=454 [3]=2006 [4]=1 [5]=2 | first after #1 'done' +0.38s | last after #5 'workaround done rc=0' +0.12s | ifs=vif6.0
  FORBIDDEN e2e-u27-c1   dns-other       clear  n=2570  [1]=107 [2]=454 [3]=2006 [4]=1 [5]=2 | first after #1 'done' +0.38s | last after #5 'workaround done rc=0' +0.12s | ifs=vif6.0
  FORBIDDEN ?(tcp-syn)   tcp-forbidden   clear  n=514   [1]=21 [2]=91 [3]=401 [4]=1 | first after #1 'done' +0.57s | last after #4 'workaround: qvm-firewall --reload e2e-u27-c1' +0.06s | ifs=vif6.0

-- analysis (window3.py):
resume time taken from the QMP wake-up on L0 (2026-12-13T18:20:51Z); dom0 answered ssh 42 s later
run: run5-stock
package: qubes-core-dom0-4.3.53-1.fc41.noarch
sleep booked by dom0 across the suspend: 364.1 s (boottime - monotonic grew by this much)
rule added 1797185669.8, expire=+430 -> wall-clock end 1797186099.0
suspend requested 1797185681.0; resume reference 1797186051.0
rule end relative to resume: +48.0 s
dom0 view (qvm-firewall list) without the temporary rule from +51.1 s after resume
workaround (qvm-firewall --reload) at resume +242.2 s
net qube QubesDB rule 0000 rewritten (dom0 clock) at resume +242.5 s = +194.5 s from the rule end -> 0000=Failed to read /qubes-firewall/10.137.0.27/0000
forbidden UDP from c1 reaching upstream after the rule had ended (from +48.0 s after resume): n=1945, last at resume +242.5 s = 194.5 s after the rule end
  udp-forbidden  after the rule end: n=1945, last 194.5 s after the rule end
  dns-qubes      after the rule end: n=1945, last 194.5 s after the rule end
  dns-other      after the rule end: n=1945, last 194.5 s after the rule end
  tcp-syn        after the rule end: n=389, last 194.3 s after the rule end
```

</details>

<details><summary>Regression: temporary rule without a suspend, patched package</summary>

```
-- events.log
1797194550.035 2026-12-13T20:42:30.040Z EVENT add temporary rule on c1: accept expire=+45 (no suspend)
1797194550.244 2026-12-13T20:42:30.247Z EVENT done
1797194635.441 2026-12-13T20:43:55.445Z EVENT end (expiry +40 s)
-- qdbwatch-e2e-u27-fwa.log
1797194539.669042642 2026-12-13T20:42:19.679293509Z 0000=action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999
1797194550.232250734 2026-12-13T20:42:30.252584950Z 0000=action=accept
1797194595.442977212 2026-12-13T20:43:15.447979342Z 0000=Failed to read /qubes-firewall/10.137.0.27/0000
-- timeline.txt
  ok        e2e-u27-c1   udp-allowed     clear  n=955   [-1]=80 [0]=2 [1]=852 [2]=21 | first before first event | last after #2 'end (expiry +40 s)' +2.01s | ifs=vif6.0
  FORBIDDEN e2e-u27-c1   udp-forbidden   clear  n=448   [1]=448 | first after #1 'done' +0.12s | last after #1 'done' +44.81s | ifs=vif6.0
  FORBIDDEN e2e-u27-c1   dns-qubes       clear  n=448   [1]=448 | first after #1 'done' +0.12s | last after #1 'done' +44.81s | ifs=vif6.0
  FORBIDDEN e2e-u27-c1   dns-other       clear  n=448   [1]=448 | first after #1 'done' +0.12s | last after #1 'done' +44.81s | ifs=vif6.0
  FORBIDDEN ?(tcp-syn)   tcp-forbidden   clear  n=90    [1]=90 | first after #1 'done' +0.21s | last after #1 'done' +44.72s | ifs=vif6.0
```

</details>

<details><summary>Unit tests and package build</summary>

```
== arm 1: main d6f47cb426bfe65aff8cc444d37cde7e147d5c3d + only the new test
/usr/lib64/python3.13/unittest/mock.py:990: AssertionError
FAILED qubes/tests/api_internal.py::TC_00_API_Misc::test_002_suspend_post_expire_firewall_rules
1 failed, 4 passed, 1 warning in 0.20s
== arm 2: fix eda02065c838b190841c63413b2aebab53989d21
5 passed, 1 warning in 0.18s
53 passed, 2 xfailed, 5 warnings in 7.59s
== arm 3: old placement c4edcb2387f1743712fed9989e77476252485b37 (after the resume loop) + the new test
qubes/tests/api_internal.py:257: AssertionError
FAILED qubes/tests/api_internal.py::TC_00_API_Misc::test_002_suspend_post_expire_firewall_rules
1 failed, 4 passed, 1 warning in 0.18s
        self.assertIsNone(ret)
        expiring_vm._firewall._expire_rules.assert_called_once_with()
        plain_vm._firewall._expire_rules.assert_not_called()
== arm 4: fix reverted, test kept
/usr/lib64/python3.13/unittest/mock.py:990: AssertionError
FAILED qubes/tests/api_internal.py::TC_00_API_Misc::test_002_suspend_post_expire_firewall_rules
1 failed, 4 passed, 1 warning in 0.20s
== black
== black 24.4.2 -l 80 --check (host): 2 files would be left unchanged

== variant 9dcbc9380396b940dc41aa041503ee7913f841e2 on #999 head cbb0d31331fbda6254abc3334a99444c07b8b0e8
5 passed, 1 warning in 0.18s
== #999 head + only the variant's test
1 failed, 4 passed, 1 warning in 0.20s

== build 2026-12-13T20:19:52Z rpm-build-4.20.1-1.fc41.x86_64 python3-3.13.9-1.fc41.x86_64 
cherry-pick of eda02065c838b190841c63413b2aebab53989d21 onto v4.3.53: clean
24d8fcaf api/internal: expire temporary firewall rules after resume
16d5a733 version 4.3.53
 qubes/api/internal.py       | 14 ++++++++++++++
 qubes/tests/api_internal.py | 40 ++++++++++++++++++++++++++++++++++++++++
 2 files changed, 54 insertions(+)
30:Release:	3.u27%{dist}
RPMBUILD_OK
19b5419c8b2b8a4ca57962d1317cec5c3cfef4a151c432cc520bb586c1e8af61  rpmbuild/RPMS/noarch/qubes-core-dom0-4.3.53-3.u27.fc41.noarch.rpm
qubes-core-dom0-4.3.53-3.u27.fc41.noarch
369:        # before any qube runs again, instead of after the time that was
382:        # first resume/unpause VMs
== build end 2026-12-13T20:20:01Z
```

</details>

Written with AI assistance.