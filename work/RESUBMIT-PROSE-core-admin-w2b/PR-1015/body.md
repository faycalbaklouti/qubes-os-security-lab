A disposable can still use the old firewall rules of its disposable template after the user tightens them. qubesd hands out a preloaded disposable that copied the rules before the change.

Security grounds: a disposable runs the untrusted files and links that the user opens there, and code from them controls what the disposable sends. If the disposable was preloaded before the user tightened the firewall rules of its disposable template, that code can still reach destinations the new rules block. The net qube enforces the rules that the disposable copied. Only disposables already waiting when the rules change are affected. They exist when preloading is on for that disposable template, which the initial setup of Qubes OS 4.3 [preselects](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/gui/spokes/qubes_os.py#L623) on machines with at least [15 GB of memory](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/utils.py#L185-L194). I showed this on Qubes OS 4.3.2 with stock `qubes-core-dom0` 4.3.53. After a `drop` rule was put first in the firewall of a disposable template, the next `qvm-run --dispvm` ran in the waiting preloaded disposable. All 3 pings from it to an address beyond the net qube were answered. With the commit applied to 4.3.53, none was.

`DispVM.is_preload_outdated()` compares a preloaded disposable with its disposable template, but not the firewall. When a request arrives, qubesd now also discards a preloaded disposable whose firewall rules differ, and the request takes another preloaded disposable, or a new one if none is current. A firewall change doesn't replace the waiting disposables at once, as a property change does, because that path also discards disposables that are still starting or already requested.

Waiting disposables still don't follow changes to the tags of their disposable template, so the tag half of QubesOS/qubes-issues#11372 stays open. A disposable can carry tags that its disposable template doesn't have, and a plain comparison would mark every new preloaded disposable as outdated. After a qubesd restart, the next request for a disposable template with its own firewall rules discards the disposable that was waiting and starts a new one. The copied rules weren't saved, which #1000 addresses.

I tested it on Qubes OS 4.3.2 in three runs: stock `qubes-core-dom0` 4.3.53, the same version with the commit, and stock again ([test record](PROOF_URL)). A request with unchanged rules still got the waiting preloaded disposable, and a property change still replaced it. The new integration test fails on the stock code in dom0 and passes with the commit. The unit test does the same on `main` and on a cherry-pick to `release4.3`, which applies without a conflict. `main` itself ran only in unit tests, and the three changed lines are the same on both branches.

<details><summary>Run 1: stock qubes-core-dom0 4.3.53</summary>

The two "Start failed" lines in the journals of runs 1 and 2 come from the script, which set `preload-dispvm-max` to 0 while a preloaded disposable was still starting. The stock package logs them at the same points.

```text
##### live-01-stock.log
== 2026-12-14T19:54:36Z arm: 1 of 3, stock qubes-core-dom0 4.3.53; installed qubes-core-dom0-4.3.53-1.fc41.noarch; dom0 boot_id ab8a79d7-5106-4087-a919-95f8741d249d
1d04c19e0394866e4eb64d0c540cb64b1303a87ae1c486c674f784eca4d3857a  vm/dispvm.py
e4ff148f315f4ed8257c2a2964264ecefec6ab80b7a6b1e2df368856b17ff811  vm/mix/dvmtemplate.py
--- start: no preloaded disposables, default firewall, then preload-dispvm-max=1 on test-dvm
    test-dvm rules: action=accept  vcpus (set explicitly, so that disposables copy it): 2
    (a preloaded disposable is ready after 48 s)
    preloaded: disp5769 state=Paused ready=1 rules: action=accept 
--- 1. nothing changed: the request gets the preloaded disposable (must keep working)
    $ qvm-run --dispvm=test-dvm 'ping -c 3 -W 2 10.0.2.2' -> ran-in-disp5769 3 packets transmitted, 3 received, 0% packet loss, time 2006ms 
--- 2. the list refills after use (must keep working)
    (a preloaded disposable is ready after 44 s)
    preloaded: disp3490 state=Paused ready=1 rules: action=accept 
--- 3. a drop rule is put first in the firewall of test-dvm; 5 s later a disposable is requested
    $ qvm-firewall test-dvm add --before 0 drop    (test-dvm rules now: action=drop action=accept )
    preloaded: disp3490 state=Paused ready=1 rules: action=accept 
    disp3490 (10.138.13.188) in the QubesDB of sys-firewall: 0000 = action=accept policy = drop 
    $ qvm-run --dispvm=test-dvm 'ping -c 3 -W 2 10.0.2.2' -> ran-in-disp3490 3 packets transmitted, 3 received, 0% packet loss, time 2007ms 
--- 4. the next preloaded disposable was created after the change
    (a preloaded disposable is ready after 52 s)
    preloaded: disp8934 state=Paused ready=1 rules: action=drop action=accept 
    $ qvm-run --dispvm=test-dvm 'ping -c 3 -W 2 10.0.2.2' -> ran-in-disp8934 3 packets transmitted, 0 received, +3 errors, 100% packet loss, time 2006ms 
--- 5. a property of test-dvm changes (vcpus): the preloaded disposable is replaced (existing behaviour, must keep working)
    (a preloaded disposable is ready after 52 s)
    preloaded: disp5329 state=Paused ready=1 rules: action=drop action=accept 
    $ qvm-prefs test-dvm vcpus 1
    preloaded disposables of test-dvm: none
    (a preloaded disposable is ready after 48 s)
    preloaded: disp4641 state=Paused ready=1 rules: action=drop action=accept 
--- L1. the firewall of test-dvm changes while a preloaded disposable is still starting; a disposable is requested once it is ready
    preloaded: disp1504 state=Transient ready= rules: action=drop action=accept 
    $ qvm-firewall test-dvm del --rule-no 0    (test-dvm rules now: action=accept )
    8 s later, disposables: disp1504|Transient 
    preloaded: disp1504 state=Transient ready= rules: action=drop action=accept 
    qubesd journal since 2026-12-14 20:00:19: 0 lines with ERROR, Traceback or 'never retrieved'
    (a preloaded disposable is ready after 40 s)
    preloaded: disp1504 state=Paused ready=1 rules: action=drop action=accept 
    $ qvm-run --dispvm=test-dvm 'ping -c 3 -W 2 10.0.2.2' -> ran-in-disp1504 3 packets transmitted, 0 received, +3 errors, 100% packet loss, time 2006ms 
--- L2. the firewall of test-dvm changes while a request waits for a preloaded disposable that is still starting; then one more request
    preloaded: disp6186 state=Transient ready= rules: action=accept 
    a request is waiting; disposables now: disp6186|Transient 
    preloaded disposables of test-dvm: none
    $ qvm-firewall test-dvm add --before 0 drop    (test-dvm rules now: action=drop action=accept )
    8 s later, disposables: disp6186|Transient 
    preloaded disposables of test-dvm: none
    $ qvm-run --dispvm=test-dvm 'ping -c 3 -W 2 10.0.2.2' -> ran-in-disp6186 3 packets transmitted, 3 received, 0% packet loss, time 2008ms 
    (the request returned after 37 s)
    qubesd journal since 2026-12-14 20:01:30: 0 lines with ERROR, Traceback or 'never retrieved'
    (a preloaded disposable is ready after 52 s)
    preloaded: disp7371 state=Paused ready=1 rules: action=drop action=accept 
    $ qvm-run --dispvm=test-dvm 'ping -c 3 -W 2 10.0.2.2' -> ran-in-disp7371 3 packets transmitted, 0 received, +3 errors, 100% packet loss, time 2008ms 
--- 6. no preloaded disposables: a firewall change on test-dvm, then a normal disposable (must keep working)
    $ qvm-firewall test-dvm add --before 0 drop    (test-dvm rules now: action=drop action=accept )
    qubesd journal since 2026-12-14 20:03:16: 0 lines with ERROR, Traceback or 'never retrieved'
    $ qvm-run --dispvm=test-dvm 'ping -c 3 -W 2 10.0.2.2' -> ran-in-disp8273 3 packets transmitted, 0 received, +3 errors, 100% packet loss, time 2002ms 
    $ qvm-firewall test-dvm del --rule-no 0    (test-dvm rules now: action=accept )
    $ qvm-run --dispvm=test-dvm 'ping -c 3 -W 2 10.0.2.2' -> ran-in-disp8472 3 packets transmitted, 3 received, 0% packet loss, time 2003ms 
--- 7. the firewall of an ordinary qube (must keep working)
    qvm-start test-app rc=0
    test-app rules: action=accept -> 3 packets transmitted, 3 received, 0% packet loss, time 2009ms
    test-app rules: action=drop action=accept -> 3 packets transmitted, 0 received, +2 errors, 100% packet loss, time 2045ms
    test-app rules: action=accept -> 3 packets transmitted, 3 received, 0% packet loss, time 2007ms
    qvm-shutdown test-app rc=0
--- end
    disposables left: [] preloaded: []
qubesd journal since 2026-12-14 19:54:36: 2 'never retrieved' lines, 0 'unhandled exception' lines
[rc=0]
##### live-01-stock-journal.txt
== qubesd journal from 2026-12-14 19:54:36 to 2026-12-14 20:07:30: lines about failed starts, unretrieved exceptions and discarded preloaded disposables
2026-12-14T20:01:20+00:00 ERROR: vm.disp7569: Start failed: Cannot connect to qrexec agent for 240 seconds, see /var/log/xen/console/guest-disp7569.log for details
2026-12-14T20:01:20+00:00 ERROR: Task exception was never retrieved
2026-12-14T20:03:13+00:00 ERROR: vm.disp1444: Start failed: Cannot connect to qrexec agent for 240 seconds, see /var/log/xen/console/guest-disp1444.log for details
2026-12-14T20:03:13+00:00 ERROR: Task exception was never retrieved
(end)
[rc=0]
```

</details>

<details><summary>Run 2: 4.3.53 with the commit</summary>

```text
##### live-02-with-commit.log
== 2026-12-14T20:19:07Z arm: 2 of 3, 4.3.53 with the commit (qubes-core-dom0-4.3.53-1.pr1015); installed qubes-core-dom0-4.3.53-1.pr1015.fc41.noarch; dom0 boot_id ab8a79d7-5106-4087-a919-95f8741d249d
47ef6d62a2f1cb106e2d0d262ec97e4ba6bab7e8324e7d91555bb27eea54e3f2  vm/dispvm.py
e4ff148f315f4ed8257c2a2964264ecefec6ab80b7a6b1e2df368856b17ff811  vm/mix/dvmtemplate.py
--- start: no preloaded disposables, default firewall, then preload-dispvm-max=1 on test-dvm
    test-dvm rules: action=accept  vcpus (set explicitly, so that disposables copy it): 2
    (a preloaded disposable is ready after 48 s)
    preloaded: disp4857 state=Paused ready=1 rules: action=accept 
--- 1. nothing changed: the request gets the preloaded disposable (must keep working)
    $ qvm-run --dispvm=test-dvm 'ping -c 3 -W 2 10.0.2.2' -> ran-in-disp4857 3 packets transmitted, 3 received, 0% packet loss, time 2012ms 
--- 2. the list refills after use (must keep working)
    (a preloaded disposable is ready after 60 s)
    preloaded: disp3103 state=Paused ready=1 rules: action=accept 
--- 3. a drop rule is put first in the firewall of test-dvm; 5 s later a disposable is requested
    $ qvm-firewall test-dvm add --before 0 drop    (test-dvm rules now: action=drop action=accept )
    preloaded: disp3103 state=Paused ready=1 rules: action=accept 
    disp3103 (10.138.12.55) in the QubesDB of sys-firewall: 0000 = action=accept policy = drop 
    $ qvm-run --dispvm=test-dvm 'ping -c 3 -W 2 10.0.2.2' -> ran-in-disp9475 3 packets transmitted, 0 received, +3 errors, 100% packet loss, time 2022ms 
      qubesd: WARNING: vm.disp3103: Discarding preloaded disposable as it has firewall: rules
      qubesd: WARNING: vm.test-dvm: Found only outdated preloaded qube(s), falling back to normal disposable
--- 4. the next preloaded disposable was created after the change
    (a preloaded disposable is ready after 4 s)
    preloaded: disp8218 state=Paused ready=1 rules: action=drop action=accept 
    $ qvm-run --dispvm=test-dvm 'ping -c 3 -W 2 10.0.2.2' -> ran-in-disp8218 3 packets transmitted, 0 received, +3 errors, 100% packet loss, time 2015ms 
--- 5. a property of test-dvm changes (vcpus): the preloaded disposable is replaced (existing behaviour, must keep working)
    (a preloaded disposable is ready after 56 s)
    preloaded: disp3583 state=Paused ready=1 rules: action=drop action=accept 
    $ qvm-prefs test-dvm vcpus 1
    preloaded disposables of test-dvm: none
    (a preloaded disposable is ready after 48 s)
    preloaded: disp6298 state=Paused ready=1 rules: action=drop action=accept 
--- L1. the firewall of test-dvm changes while a preloaded disposable is still starting; a disposable is requested once it is ready
    preloaded: disp9854 state=Transient ready= rules: action=drop action=accept 
    $ qvm-firewall test-dvm del --rule-no 0    (test-dvm rules now: action=accept )
    8 s later, disposables: disp9854|Transient 
    preloaded: disp9854 state=Transient ready= rules: action=drop action=accept 
    qubesd journal since 2026-12-14 20:25:55: 0 lines with ERROR, Traceback or 'never retrieved'
    (a preloaded disposable is ready after 36 s)
    preloaded: disp9854 state=Paused ready=1 rules: action=drop action=accept 
    $ qvm-run --dispvm=test-dvm 'ping -c 3 -W 2 10.0.2.2' -> ran-in-disp7252 3 packets transmitted, 3 received, 0% packet loss, time 2004ms 
      qubesd: WARNING: vm.disp9854: Discarding preloaded disposable as it has firewall: rules
      qubesd: WARNING: vm.test-dvm: Found only outdated preloaded qube(s), falling back to normal disposable
--- L2. the firewall of test-dvm changes while a request waits for a preloaded disposable that is still starting; then one more request
    preloaded: disp3469 state=Transient ready= rules: action=accept 
    a request is waiting; disposables now: disp3469|Transient 
    preloaded disposables of test-dvm: none
    $ qvm-firewall test-dvm add --before 0 drop    (test-dvm rules now: action=drop action=accept )
    8 s later, disposables: disp3469|Transient 
    preloaded disposables of test-dvm: none
    $ qvm-run --dispvm=test-dvm 'ping -c 3 -W 2 10.0.2.2' -> ran-in-disp3469 3 packets transmitted, 3 received, 0% packet loss, time 2005ms 
    (the request returned after 38 s)
    qubesd journal since 2026-12-14 20:27:45: 0 lines with ERROR, Traceback or 'never retrieved'
    (a preloaded disposable is ready after 52 s)
    preloaded: disp6026 state=Paused ready=1 rules: action=drop action=accept 
    $ qvm-run --dispvm=test-dvm 'ping -c 3 -W 2 10.0.2.2' -> ran-in-disp6026 3 packets transmitted, 0 received, +3 errors, 100% packet loss, time 2002ms 
--- 6. no preloaded disposables: a firewall change on test-dvm, then a normal disposable (must keep working)
    $ qvm-firewall test-dvm add --before 0 drop    (test-dvm rules now: action=drop action=accept )
    qubesd journal since 2026-12-14 20:29:40: 0 lines with ERROR, Traceback or 'never retrieved'
    $ qvm-run --dispvm=test-dvm 'ping -c 3 -W 2 10.0.2.2' -> ran-in-disp3378 3 packets transmitted, 0 received, +3 errors, 100% packet loss, time 2003ms 
    $ qvm-firewall test-dvm del --rule-no 0    (test-dvm rules now: action=accept )
    $ qvm-run --dispvm=test-dvm 'ping -c 3 -W 2 10.0.2.2' -> ran-in-disp7757 3 packets transmitted, 3 received, 0% packet loss, time 2007ms 
--- 7. the firewall of an ordinary qube (must keep working)
    qvm-start test-app rc=0
    test-app rules: action=accept -> 3 packets transmitted, 3 received, 0% packet loss, time 2005ms
    test-app rules: action=drop action=accept -> 3 packets transmitted, 0 received, +2 errors, 100% packet loss, time 2005ms
    test-app rules: action=accept -> 3 packets transmitted, 3 received, 0% packet loss, time 2004ms
    qvm-shutdown test-app rc=0
--- end
    disposables left: [] preloaded: []
qubesd journal since 2026-12-14 20:19:07: 2 'never retrieved' lines, 0 'unhandled exception' lines
[rc=0]
##### live-02-with-commit-journal.txt
== qubesd journal from 2026-12-14 20:19:03 to 2026-12-14 20:32:39: lines about failed starts, unretrieved exceptions and discarded preloaded disposables
2026-12-14T20:21:33+00:00 WARNING: vm.disp3103: Discarding preloaded disposable as it has firewall: rules
2026-12-14T20:21:33+00:00 WARNING: vm.test-dvm: Found only outdated preloaded qube(s), falling back to normal disposable
2026-12-14T20:26:44+00:00 WARNING: vm.disp9854: Discarding preloaded disposable as it has firewall: rules
2026-12-14T20:26:44+00:00 WARNING: vm.test-dvm: Found only outdated preloaded qube(s), falling back to normal disposable
2026-12-14T20:27:39+00:00 ERROR: vm.disp409: Start failed: Error on call to 'qubes.WaitForRunningSystem' during preload startup. To debug, disable preloading from 'test-dvm' and run the following on a new disposable: systemctl --failed
2026-12-14T20:27:39+00:00 ERROR: Task exception was never retrieved
2026-12-14T20:29:36+00:00 ERROR: vm.disp4042: Start failed: Cannot connect to qrexec agent for 240 seconds, see /var/log/xen/console/guest-disp4042.log for details
2026-12-14T20:29:36+00:00 ERROR: Task exception was never retrieved
(end)
[rc=0]
```

</details>

<details><summary>Run 3: stock qubes-core-dom0 4.3.53 again</summary>

```text
##### live-03-stock-again.log
== 2026-12-14T20:33:27Z arm: 3 of 3, stock qubes-core-dom0 4.3.53 again; installed qubes-core-dom0-4.3.53-1.fc41.noarch; dom0 boot_id ab8a79d7-5106-4087-a919-95f8741d249d
1d04c19e0394866e4eb64d0c540cb64b1303a87ae1c486c674f784eca4d3857a  vm/dispvm.py
e4ff148f315f4ed8257c2a2964264ecefec6ab80b7a6b1e2df368856b17ff811  vm/mix/dvmtemplate.py
--- start: no preloaded disposables, default firewall, then preload-dispvm-max=1 on test-dvm
    test-dvm rules: action=accept  vcpus (set explicitly, so that disposables copy it): 2
    (a preloaded disposable is ready after 68 s)
    preloaded: disp1130 state=Paused ready=1 rules: action=accept 
--- 1. nothing changed: the request gets the preloaded disposable (must keep working)
    $ qvm-run --dispvm=test-dvm 'ping -c 3 -W 2 10.0.2.2' -> ran-in-disp1130 3 packets transmitted, 3 received, 0% packet loss, time 2222ms 
--- 2. the list refills after use (must keep working)
    (a preloaded disposable is ready after 48 s)
    preloaded: disp2094 state=Paused ready=1 rules: action=accept 
--- 3. a drop rule is put first in the firewall of test-dvm; 5 s later a disposable is requested
    $ qvm-firewall test-dvm add --before 0 drop    (test-dvm rules now: action=drop action=accept )
    preloaded: disp2094 state=Paused ready=1 rules: action=accept 
    disp2094 (10.138.8.62) in the QubesDB of sys-firewall: 0000 = action=accept policy = drop 
    $ qvm-run --dispvm=test-dvm 'ping -c 3 -W 2 10.0.2.2' -> ran-in-disp2094 3 packets transmitted, 3 received, 0% packet loss, time 2096ms 
--- 4. the next preloaded disposable was created after the change
    (a preloaded disposable is ready after 52 s)
    preloaded: disp590 state=Paused ready=1 rules: action=drop action=accept 
    $ qvm-run --dispvm=test-dvm 'ping -c 3 -W 2 10.0.2.2' -> ran-in-disp590 3 packets transmitted, 0 received, +3 errors, 100% packet loss, time 2055ms 
--- 5. a property of test-dvm changes (vcpus): the preloaded disposable is replaced (existing behaviour, must keep working)
    (a preloaded disposable is ready after 52 s)
    preloaded: disp9365 state=Paused ready=1 rules: action=drop action=accept 
    $ qvm-prefs test-dvm vcpus 1
    preloaded disposables of test-dvm: none
    (a preloaded disposable is ready after 60 s)
    preloaded: disp7354 state=Paused ready=1 rules: action=drop action=accept 
--- 6. no preloaded disposables: a firewall change on test-dvm, then a normal disposable (must keep working)
    $ qvm-firewall test-dvm add --before 0 drop    (test-dvm rules now: action=drop action=accept )
    qubesd journal since 2026-12-14 20:39:58: 0 lines with ERROR, Traceback or 'never retrieved'
    $ qvm-run --dispvm=test-dvm 'ping -c 3 -W 2 10.0.2.2' -> ran-in-disp2486 3 packets transmitted, 0 received, +3 errors, 100% packet loss, time 2004ms 
    $ qvm-firewall test-dvm del --rule-no 0    (test-dvm rules now: action=accept )
    $ qvm-run --dispvm=test-dvm 'ping -c 3 -W 2 10.0.2.2' -> ran-in-disp2319 3 packets transmitted, 3 received, 0% packet loss, time 2002ms 
--- 7. the firewall of an ordinary qube (must keep working)
    qvm-start test-app rc=0
    test-app rules: action=accept -> 3 packets transmitted, 3 received, 0% packet loss, time 2077ms
    test-app rules: action=drop action=accept -> 3 packets transmitted, 0 received, +2 errors, 100% packet loss, time 2005ms
    test-app rules: action=accept -> 3 packets transmitted, 3 received, 0% packet loss, time 2005ms
    qvm-shutdown test-app rc=0
--- end
    disposables left: [] preloaded: []
qubesd journal since 2026-12-14 20:33:28: 0 'never retrieved' lines, 0 'unhandled exception' lines
[rc=0]
##### live-03-stock-again-journal.txt
== qubesd journal from 2026-12-14 20:33:23 to 2026-12-14 20:42:53: lines about failed starts, unretrieved exceptions and discarded preloaded disposables
(end)
[rc=0]
```

</details>

<details><summary>Integration test in dom0: without the fix, with it, without it again</summary>

```text
##### integ-01-tests-only.log
== 2026-12-14T20:46:37Z integration tests, 1 of 3, stock runtime with the new test (package tests1015); installed qubes-core-dom0-4.3.53-1.tests1015.fc41.noarch; dom0 boot_id ab8a79d7-5106-4087-a919-95f8741d249d
1d04c19e0394866e4eb64d0c540cb64b1303a87ae1c486c674f784eca4d3857a  vm/dispvm.py
f2d56812bfdf45ab18b6f6ded3be732336bb8f8798c0e5b69bbd692a2327c01b  tests/integ/dispvm.py
disposables before: []
qubesd: inactive
$ QUBES_TEST_TEMPLATES=fedora-44-xfce python3 -m qubes.tests.run -v qubes.tests.integ.dispvm/TC_21_DispVM_Preload/test_021_preload_discard_outdated_setting
exit=0
dom0: qubes.tests.integ.dispvm/TC_21_DispVM_Preload/test_021_preload_discard_outdated_setting
2026-12-14 20:48:27,728: INFO: _test_021_preload_discard_outdated_setting: start
2026-12-14 20:50:13,525: INFO: _test_021_preload_discard_outdated_setting: end
Ran 1 test in 241.758s
OK
$ QUBES_TEST_TEMPLATES=fedora-44-xfce python3 -m qubes.tests.run -v qubes.tests.integ.dispvm/TC_21_DispVM_Preload/test_022_preload_discard_outdated_firewall
exit=1
dom0: qubes.tests.integ.dispvm/TC_21_DispVM_Preload/test_022_preload_discard_outdated_firewall
2026-12-14 20:52:35,568: INFO: _test_022_preload_discard_outdated_firewall: start
2026-12-14 20:53:24,953: ERROR: addFailure: FAIL (AssertionError: AssertionError("'disp4368' unexpectedly found in ['disp4368']"))
FAIL: qubes.tests.integ.dispvm/TC_21_DispVM_Preload/test_022_preload_discard_outdated_firewall
Traceback (most recent call last):
  File "/usr/lib/python3.13/site-packages/qubes/tests/integ/dispvm.py", line 1433, in test_022_preload_discard_outdated_firewall
        self._test_022_preload_discard_outdated_firewall()
  File "/usr/lib/python3.13/site-packages/qubes/tests/integ/dispvm.py", line 1449, in _test_022_preload_discard_outdated_firewall
AssertionError: 'disp4368' unexpectedly found in ['disp4368']
Ran 1 test in 210.668s
FAILED (failures=1)
qubesd: active (answers after 1s); leftover test qubes: []
[rc=0]
##### integ-02-with-commit.log
== 2026-12-14T20:56:11Z integration tests, 2 of 3, with the commit (package pr1015); installed qubes-core-dom0-4.3.53-1.pr1015.fc41.noarch; dom0 boot_id ab8a79d7-5106-4087-a919-95f8741d249d
47ef6d62a2f1cb106e2d0d262ec97e4ba6bab7e8324e7d91555bb27eea54e3f2  vm/dispvm.py
f2d56812bfdf45ab18b6f6ded3be732336bb8f8798c0e5b69bbd692a2327c01b  tests/integ/dispvm.py
disposables before: []
qubesd: inactive
$ QUBES_TEST_TEMPLATES=fedora-44-xfce python3 -m qubes.tests.run -v qubes.tests.integ.dispvm/TC_21_DispVM_Preload/test_021_preload_discard_outdated_setting
exit=0
dom0: qubes.tests.integ.dispvm/TC_21_DispVM_Preload/test_021_preload_discard_outdated_setting
2026-12-14 20:58:23,397: INFO: _test_021_preload_discard_outdated_setting: start
2026-12-14 21:00:09,070: INFO: _test_021_preload_discard_outdated_setting: end
Ran 1 test in 259.078s
OK
$ QUBES_TEST_TEMPLATES=fedora-44-xfce python3 -m qubes.tests.run -v qubes.tests.integ.dispvm/TC_21_DispVM_Preload/test_022_preload_discard_outdated_firewall
exit=0
dom0: qubes.tests.integ.dispvm/TC_21_DispVM_Preload/test_022_preload_discard_outdated_firewall
2026-12-14 21:02:30,306: INFO: _test_022_preload_discard_outdated_firewall: start
2026-12-14 21:04:16,528: INFO: _test_022_preload_discard_outdated_firewall: end
Ran 1 test in 247.610s
OK
qubesd: active (answers after 1s); leftover test qubes: []
[rc=0]
##### integ-03-tests-only-again.log
== 2026-12-14T21:05:13Z integration tests, 3 of 3, stock runtime with the new test again (package tests1015); installed qubes-core-dom0-4.3.53-1.tests1015.fc41.noarch; dom0 boot_id ab8a79d7-5106-4087-a919-95f8741d249d
1d04c19e0394866e4eb64d0c540cb64b1303a87ae1c486c674f784eca4d3857a  vm/dispvm.py
f2d56812bfdf45ab18b6f6ded3be732336bb8f8798c0e5b69bbd692a2327c01b  tests/integ/dispvm.py
disposables before: []
qubesd: inactive
$ QUBES_TEST_TEMPLATES=fedora-44-xfce python3 -m qubes.tests.run -v qubes.tests.integ.dispvm/TC_21_DispVM_Preload/test_022_preload_discard_outdated_firewall
exit=1
dom0: qubes.tests.integ.dispvm/TC_21_DispVM_Preload/test_022_preload_discard_outdated_firewall
2026-12-14 21:07:10,850: INFO: _test_022_preload_discard_outdated_firewall: start
2026-12-14 21:07:57,885: ERROR: addFailure: FAIL (AssertionError: AssertionError("'disp8593' unexpectedly found in ['disp8593']"))
FAIL: qubes.tests.integ.dispvm/TC_21_DispVM_Preload/test_022_preload_discard_outdated_firewall
Traceback (most recent call last):
  File "/usr/lib/python3.13/site-packages/qubes/tests/integ/dispvm.py", line 1433, in test_022_preload_discard_outdated_firewall
        self._test_022_preload_discard_outdated_firewall()
  File "/usr/lib/python3.13/site-packages/qubes/tests/integ/dispvm.py", line 1449, in _test_022_preload_discard_outdated_firewall
AssertionError: 'disp8593' unexpectedly found in ['disp8593']
Ran 1 test in 212.992s
FAILED (failures=1)
qubesd: active (answers after 1s); leftover test qubes: []
[rc=0]
```

</details>

<details><summary>qubesd restart with a waiting preloaded disposable: stock, then with the commit</summary>

```text
##### restart-01-stock.log
== 2026-12-14T22:37:14Z qubesd restart with a waiting preloaded disposable, 1 of 2, stock qubes-core-dom0 4.3.53; installed qubes-core-dom0-4.3.53-1.fc41.noarch; dom0 boot_id ab8a79d7-5106-4087-a919-95f8741d249d
1d04c19e0394866e4eb64d0c540cb64b1303a87ae1c486c674f784eca4d3857a  vm/dispvm.py
--- start: no preloaded disposables; a drop rule first in the firewall of test-dvm; then preload-dispvm-max=1
    test-dvm rules: action=drop action=accept 
    (a preloaded disposable is ready after 56 s)
    preloaded: disp9741 state=Paused ready=1 rules as qubesd has them: action=drop action=accept 
    disp9741 (10.138.38.89) in the QubesDB of sys-firewall: 0000 = action=drop 0001 = action=accept policy = drop 
--- R1. qubesd restarts while the preloaded disposable waits; then a disposable is requested
    $ systemctl restart qubesd    (answers again after 1 s); test-dvm rules: action=drop action=accept 
    preloaded: disp9741 state=Paused ready=1 rules as qubesd has them: action=accept 
    disp9741 (10.138.38.89) in the QubesDB of sys-firewall: 0000 = action=drop 0001 = action=accept policy = drop 
    $ qvm-run --dispvm=test-dvm 'ping -c 3 -W 2 10.0.2.2' -> ran-in-disp9741 3 packets transmitted, 0 received, +3 errors, 100% packet loss, time 2010ms 
--- R2. the next preloaded disposable
    (a preloaded disposable is ready after 56 s)
    preloaded: disp9476 state=Paused ready=1 rules as qubesd has them: action=drop action=accept 
    $ qvm-run --dispvm=test-dvm 'ping -c 3 -W 2 10.0.2.2' -> ran-in-disp9476 3 packets transmitted, 0 received, +3 errors, 100% packet loss, time 2008ms 
--- end
    disposables left: [] preloaded: []; test-dvm rules: action=accept 
qubesd journal since 2026-12-14 22:38:17: 0 'unhandled exception' lines
[rc=0]
##### restart-02-with-commit.log
== 2026-12-14T22:40:45Z qubesd restart with a waiting preloaded disposable, 2 of 2, 4.3.53 with the commit (qubes-core-dom0-4.3.53-1.pr1015); installed qubes-core-dom0-4.3.53-1.pr1015.fc41.noarch; dom0 boot_id ab8a79d7-5106-4087-a919-95f8741d249d
47ef6d62a2f1cb106e2d0d262ec97e4ba6bab7e8324e7d91555bb27eea54e3f2  vm/dispvm.py
--- start: no preloaded disposables; a drop rule first in the firewall of test-dvm; then preload-dispvm-max=1
    test-dvm rules: action=drop action=accept 
    (a preloaded disposable is ready after 56 s)
    preloaded: disp8067 state=Paused ready=1 rules as qubesd has them: action=drop action=accept 
    disp8067 (10.138.31.193) in the QubesDB of sys-firewall: 0000 = action=drop 0001 = action=accept policy = drop 
--- R1. qubesd restarts while the preloaded disposable waits; then a disposable is requested
    $ systemctl restart qubesd    (answers again after 1 s); test-dvm rules: action=drop action=accept 
    preloaded: disp8067 state=Paused ready=1 rules as qubesd has them: action=accept 
    disp8067 (10.138.31.193) in the QubesDB of sys-firewall: 0000 = action=drop 0001 = action=accept policy = drop 
    $ qvm-run --dispvm=test-dvm 'ping -c 3 -W 2 10.0.2.2' -> ran-in-disp4454 3 packets transmitted, 0 received, +3 errors, 100% packet loss, time 2003ms 
      qubesd: WARNING: vm.disp8067: Discarding preloaded disposable as it has firewall: rules
      qubesd: WARNING: vm.test-dvm: Found only outdated preloaded qube(s), falling back to normal disposable
--- R2. the next preloaded disposable
    (a preloaded disposable is ready after 12 s)
    preloaded: disp4107 state=Paused ready=1 rules as qubesd has them: action=drop action=accept 
    $ qvm-run --dispvm=test-dvm 'ping -c 3 -W 2 10.0.2.2' -> ran-in-disp4107 3 packets transmitted, 0 received, +3 errors, 100% packet loss, time 2010ms 
--- end
    disposables left: [] preloaded: []; test-dvm rules: action=accept 
qubesd journal since 2026-12-14 22:41:47: 0 'unhandled exception' lines
[rc=0]
```

</details>

<details><summary>Unit test and CI's commands</summary>

`0c590889` in these logs has the tree of this branch, `e5f5982c`; only the commit message changed after it.

```text
# PR 1015 revision, unit arms. 2026-12-14T21:37:49Z; container f41-test (Fedora 41, Python 3.13.9, pytest 8.3.4)
# commit 0c5908899b0ebbc1d7e3220f0e3bc509da4b13a9 (tree e5f5982c9f76e4bcc771abc1b3c15f988cb38728) on main 54618967; worktree changes: 0
# $ PYTHONPATH=test-packages:<qubes-core-qrexec> ./run-tests -q -p no:cacheprovider qubes/tests/vm/dispvm.py -k test_024_is_preload_outdated
--- arm 1: the commit (fix + tests)
losetup: /tmp/tmp.kHK8XlNTuS: failed to set up loop device: No such file or directory
1 passed, 35 deselected, 2 warnings in 0.12s
--- arm 2: qubes/vm/dispvm.py from main 54618967 (fix reverted), tests kept
losetup: /tmp/tmp.fG6TidOnyk: failed to set up loop device: No such file or directory
E           AssertionError: {} != {'firewall': ['rules']}
qubes/tests/vm/dispvm.py:1197: AssertionError
FAILED qubes/tests/vm/dispvm.py::TC_00_DispVM::test_024_is_preload_outdated
1 failed, 35 deselected, 2 warnings in 0.16s
--- arm 3: the commit again
losetup: /tmp/tmp.SEVwD6Oq9H: failed to set up loop device: No such file or directory
1 passed, 35 deselected, 2 warnings in 0.14s
--- black -l80 --check on the three files
All done! ✨ 🍰 ✨
3 files would be left unchanged.
--- git diff --numstat and --shortstat against main
0
23	0	qubes/tests/integ/dispvm.py
6	0	qubes/tests/vm/dispvm.py
3	0	qubes/vm/dispvm.py
 3 files changed, 32 insertions(+)

# The same commit cherry-picked onto release4.3 d092db8b (git cherry-pick -x --no-commit), same test.
# $ PYTHONPATH=test-packages:<qubes-core-qrexec> ./run-tests -v qubes.tests.vm.dispvm/TC_00_DispVM/test_024_is_preload_outdated   (release4.3's run-tests uses qubes.tests.run)
Auto-merging qubes/tests/vm/dispvm.py
Auto-merging qubes/vm/dispvm.py
cherry-pick rc=0; conflicts: 0
--- release4.3 with the cherry-pick
qubes.tests.vm.dispvm/TC_00_DispVM/test_024_is_preload_outdated ... ok
Ran 1 test in 0.112s
OK
--- release4.3 runtime file (fix reverted), tests kept
qubes.tests.vm.dispvm/TC_00_DispVM/test_024_is_preload_outdated ... FAIL (AssertionError: AssertionError("{} != {'firewall': ['rules']}\n- {}\n+ {'firewall': ['rules']}"))
FAIL: qubes.tests.vm.dispvm/TC_00_DispVM/test_024_is_preload_outdated
  File "/w/r43/qubes/tests/vm/dispvm.py", line 713, in test_024_is_preload_outdated
AssertionError: {} != {'firewall': ['rules']}
Ran 1 test in 0.102s
FAILED (failures=1)
worktree changes after reset: 0

# Cherry-pick onto v4.3.53 (the version the live run uses): e21237c6 Discard preloaded disposables with outdated firewall rules, no conflict; the hunk in qubes/vm/dispvm.py is identical to the main commit's.
```

```text
# CI's lint commands on the commit 0c590889 and on main
===== arm new1015: 0c5908899b0ebbc1d7e3220f0e3bc509da4b13a9 dirty=0
--- black, 26.12.0 (compiled: yes): black -l80 -v --diff --color --check --extend-exclude artifacts/ qubes
black exit=0
All done! ✨ 🍰 ✨
134 files would be left unchanged.
--- pylint 4.2.0: PYTHONPATH=test-packages:~/qubes-core-qrexec python3 -m pylint qubes
pylint exit=0
pylint messages: 0
Your code has been rated at 10.00/10
--- mypy 1.16.0 (compiled: no): mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes
mypy exit=0
qubes/api/admin.py:1846: note: By default the bodies of untyped functions are not checked, consider using --check-untyped-defs  [annotation-unchecked]
LINT-DONE new1015
===== arm main: 54618967645f712a6cab3f412b29584d8a2a75d1 dirty=0
--- black, 26.12.0 (compiled: yes): black -l80 -v --diff --color --check --extend-exclude artifacts/ qubes
black exit=0
All done! ✨ 🍰 ✨
134 files would be left unchanged.
--- pylint 4.2.0: PYTHONPATH=test-packages:~/qubes-core-qrexec python3 -m pylint qubes
pylint exit=0
pylint messages: 0
Your code has been rated at 10.00/10
--- mypy 1.16.0 (compiled: no): mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes
mypy exit=0
qubes/api/admin.py:1846: note: By default the bodies of untyped functions are not checked, consider using --check-untyped-defs  [annotation-unchecked]
LINT-DONE main

# Full unit suite, CI's command
# arm new1015: 0c5908899b0ebbc1d7e3220f0e3bc509da4b13a9 dirty=0
# Fedora release 41 (Forty One); Python 3.13.9; pytest 8.3.4
# $ PYTHONPATH=test-packages:~/qubes-core-qrexec ./run-tests -q -rfE -p no:cacheprovider
14 failed, 1072 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 262.89s (0:04:22)
exit=1
# arm main: 54618967645f712a6cab3f412b29584d8a2a75d1 dirty=0
# Fedora release 41 (Forty One); Python 3.13.9; pytest 8.3.4
# $ PYTHONPATH=test-packages:~/qubes-core-qrexec ./run-tests -q -rfE -p no:cacheprovider
14 failed, 1072 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 260.42s (0:04:20)
exit=1

# Test ids that fail in one run and not in the other (< main only, > commit only)
(end of diff)
```

</details>

Related to QubesOS/qubes-issues#11372

Models used: finding by unknown, verification by Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Carbon, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.
