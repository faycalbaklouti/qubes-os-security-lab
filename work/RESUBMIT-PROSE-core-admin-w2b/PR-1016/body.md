Qubes can stop getting the time when the clock qube accepts time requests and never answers them. Each request then keeps a `qrexec-client` process in dom0, and `qvm-sync-clock` in dom0 never finishes. Once enough requests are held, other qubes don't get the time even after the clock qube answers again. The clock qube is sys-net by default.

`qubes.GetDate` in dom0 and `qvm-sync-clock` wait for that client without a time limit. Both now kill it if it hasn't exited after 20 seconds, print one line and exit 1. The 20 seconds leave room for the 10-second connection timeout of `qrexec-client` itself, and a normal answer took about 0.5 s in every run. `qvm-sync-clock` also waits for the client to exit before it reads the date, so on a timeout it leaves the dom0 clock unchanged.

So a call fails if it hasn't ended after 20 seconds, even when the clock qube sent a date first. The calling qube still gets that date with exit 1, and `qvm-sync-clock` doesn't use it. A clock qube that sends more than a pipe buffer after its date now hits this limit too, where `qvm-sync-clock` used to take the date. Requests that wait at the same time still aren't limited in number. QubesOS/qubes-core-admin-linux#253 raises the dom0 limit that they run into.

I tested it on Qubes OS 4.3.2 with stock `qubes-core-dom0` 4.3.53 and the same version with the commit, in runs of stock, with the commit and stock again ([test record](PROOF_URL)):

| The clock qube accepts the call and never answers | Stock 4.3.53 | With the commit |
|---|---|---|
| One call from a qube | waits until the caller gives up at 90 s; its `qrexec-client` stays in dom0 | exit 1 after 20 s; nothing left in dom0 |
| `qvm-sync-clock` in dom0 | still running after 45 s | "ClockVM test-clock timed out, aborting!", exit 1 after 20 s |
| 36 calls while the clock qube is silent for 30 s, then 24 more 55 s after the first | 29 clients in dom0 at 28 and 54 s; none of the 24 later calls gets the time (two runs) | no client in dom0 at 28 and 54 s; 20 of the 24 later calls get the time |

With a working clock qube, 13 to 22 of 24 calls at once got the time on stock on this test system, so 20 of 24 is a normal result here. On bare metal, such bursts with the commit stayed within the range of the stock runs. Normal answers, the clock correction by `qvm-sync-clock`, and an unset, halted or paused clock qube work as on stock. I didn't run a real suspend and resume, after which every qube asks for the time at once. The bursts stand in for it. The two new unit tests fail with the scripts from `main` and pass with the commit. Qubes OS 4.3 has the same scripts, and the commit cherry-picks onto `release4.3` without a conflict.

<details><summary>Run 1: stock 4.3.53, cases 1 to 11, with the set-up</summary>

```text
== 2026-12-14T22:43:39Z setup for the clockvm test; installed qubes-core-dom0-4.3.53-1.fc41.noarch; dom0 boot_id ab8a79d7-5106-4087-a919-95f8741d249d
clockvm before the test: [sys-net]
dom0 limit of grant pages for vchan servers: 1024
(the test system is a small one: its service qubes are paused during this test, which needs no network)
service qubes: sys-firewall|Paused sys-net|Paused sys-usb|Paused 
qvm-create test-clock rc=0
qvm-create test-call1 rc=0
(the two qubes have no net qube and a fixed 800 MB, so that memory balancing stays out of the test)
qvm-start test-clock rc=0
qvm-start test-call1 rc=0
(dom0 of the test system has no user session, so the notification agent of a qube can't reach dom0 and restarts
 in a loop; it is masked in the two qubes, and their user manager is kept running, as in a qube with a session)
--- /usr/local/etc/qubes-rpc/qubes.GetDate in test-clock (the mode is read from /home/user/clock-mode)
#!/bin/sh
case "$(cat /home/user/clock-mode)" in
  silent) exec sleep 100000 ;;
  stall) date -u -Ins -d '+120 seconds'; exec sleep 100000 ;;
  flood) date -u -Ins -d '+120 seconds'; exec head -c 200000 /dev/zero ;;
  *) exec /etc/qubes-rpc/qubes.GetDate "$@" ;;
esac
--- /home/user/normal-in.sh in test-clock (back to normal mode after N seconds, without a new call from dom0)
#!/bin/sh
python3 -c "import time; time.sleep($1)"
echo normal > /home/user/clock-mode
--- /home/user/call.sh in test-call1 (N calls at once; a line feed in the answer is shown as $)
#!/bin/bash
n=$1; arg=${2:-}
for i in $(seq "$n"); do
  (
    s=$(date +%s%N)
    out=$(timeout 90 qrexec-client-vm @default "qubes.GetDate$arg" 2>/dev/null | head -c 64 | tr '\n' '$'; echo " rc=${PIPESTATUS[0]}")
    echo "$(( ($(date +%s%N) - s) / 1000000 )) ms: $out"
  ) &
done
wait
--- /home/user/two-batches.sh in test-call1 (N1 calls at once, and N2 more after a pause)
#!/bin/bash
n1=$1; pause=$2; n2=$3
one() {
  s=$(date +%s%N)
  out=$(timeout 90 qrexec-client-vm @default qubes.GetDate+nanoseconds 2>/dev/null | head -c 64 | tr '\n' '$'; echo " rc=${PIPESTATUS[0]}")
  echo "$1 $(( ($(date +%s%N) - s) / 1000000 )) ms: $out"
}
for i in $(seq "$n1"); do one first & done
sleep "$pause"
for i in $(seq "$n2"); do one later & done
wait
clockvm for the test: [test-clock]; policy: qubes.GetDate * @tag:anon-vm @anyvm deny;qubes.GetDate * @anyvm @anyvm allow target=dom0;
running: test-call1|Running test-clock|Running ; user manager in test-clock: State=active Linger=yes 
[rc=0]
```

```text
== 2026-12-14T22:45:11Z arm: 1 of 3, stock qubes-core-dom0 4.3.53; installed qubes-core-dom0-4.3.53-1.fc41.noarch; dom0 boot_id ab8a79d7-5106-4087-a919-95f8741d249d
f5d19dec3b2d13ca6f468cfd6ffe497ba271b9d5a49f512c4b73a4c602b40a79  /etc/qubes-rpc/qubes.GetDate
2d5d7bd783e32f061d61b4d0599fab080ba36f4789956aac32e0db2e68dcff74  /usr/bin/qvm-sync-clock
clockvm=[test-clock] state=Running
--- 1. the clockvm answers: one call without and one with +nanoseconds (must keep working)
      555 ms: 2026-12-14T22:45:15+00:00$ rc=0
      496 ms: 2026-12-14T22:45:16,464931113+00:00$ rc=0
    CPU use of test-clock over 4 s: 6.8 %
--- 2. the clockvm answers: qvm-sync-clock in dom0, after the clock of dom0 was set 90 s ahead (must keep working)
    dom0 clock minus the clock of test-call1: 91 s
    $ qvm-sync-clock -> rc=0 after 620 ms (124 = still running after 60 s and stopped by the test) 
    dom0 clock minus the clock of test-call1: 0 s
--- 3. the clockvm answers: 24 calls at once (must keep working)
    answers with a date: 21 of 24; slowest: 8149 ms: 2026-12-14T22:45:31,117991501+00:00$ rc=0
--- 4. the clockvm accepts the call and never answers: one call from a qube
      90030 ms:  rc=124
    qrexec-client processes in dom0 for test-clock afterwards: 1
    service processes left in test-clock: 1
    CPU use of test-clock over 4 s: 9.8 %
--- 5. the same, 6 calls at once; processes in dom0 after 30 s
    qrexec-client processes in dom0 for test-clock after 30 s: 6
      90039 ms:  rc=124
      90069 ms:  rc=124
      90064 ms:  rc=124
      90075 ms:  rc=124
      90074 ms:  rc=124
      90215 ms:  rc=124
    qrexec-client processes in dom0 for test-clock after the callers gave up: 6
    CPU use of test-clock over 4 s: 4.2 %
--- 6. the same, qvm-sync-clock in dom0
    $ qvm-sync-clock -> rc=124 after 45020 ms (124 = still running after 45 s and stopped by the test) 
    qrexec-client processes in dom0 for test-clock afterwards: 0
--- 7. the clockvm sends a date that is 120 s ahead and then stalls: qvm-sync-clock in dom0
    $ qvm-sync-clock -> rc=124 after 45010 ms (124 = still running after 45 s and stopped by the test) 
    qrexec-client processes in dom0 for test-clock afterwards: 0
    dom0 clock minus the clock of test-call1: 0 s
--- 7a. the same, one call from a qube
      90029 ms: 2026-12-14T22:52:31,045894426+00:00$ rc=124
    qrexec-client processes in dom0 for test-clock afterwards: 1
--- 7b. the clockvm sends a date that is 120 s ahead and then 200000 more bytes: qvm-sync-clock in dom0
    $ qvm-sync-clock -> rc=0 after 1310 ms (124 = still running after 45 s and stopped by the test) 
    qrexec-client processes in dom0 for test-clock afterwards: 0
    dom0 clock minus the clock of test-call1: 120 s
    (clock set again from the clockvm in normal mode)
    $ qvm-sync-clock -> rc=0 after 1080 ms (124 = still running after 60 s and stopped by the test) 
    dom0 clock minus the clock of test-call1: 0 s
    lines 'clockvm timed out' in the journal of dom0 since 2026-12-14 22:45:11: 0
--- 8. clockvm unset (must keep working)
      114 ms:  rc=0
    $ qvm-sync-clock -> rc=0 after 80 ms (124 = still running after 60 s and stopped by the test) 
--- 9. clockvm set and halted (must keep working)
    test-clock is Halted
      122 ms: 2026-12-14T22:52:21,985308018+00:00$ rc=0
    $ qvm-sync-clock -> rc=0 after 80 ms (124 = still running after 60 s and stopped by the test) ClockVM test-clock is not running, aborting! 
    qvm-start test-clock rc=0
--- 10. clockvm paused: qrexec-client gives up by itself after its 10 s connection timeout (must keep working)
    test-clock is Paused
      10122 ms:  rc=0
    $ qvm-sync-clock -> rc=1 after 10090 ms (124 = still running after 60 s and stopped by the test) Invalid date length (expected 26 or 36 bytes, got 0), aborting! 
    journal of dom0 since the pause: 0 lines 'qrexec connection timeout', 0 lines 'clockvm timed out'
    test-clock is Running
      515 ms: 2026-12-14T22:53:30,761074479+00:00$ rc=0
--- 11. 36 calls at once while the clockvm doesn't answer; it answers again 12 s later; 24 more calls 28 s after the first
    qrexec-client processes in dom0 for test-clock after 10 s: 29
    results (count, batch, answer; <date> stands for a date in the answer):
            2 first  rc=0
           13 first  rc=1
           21 first  rc=124
           21 later  rc=0
            3 later  rc=1
    slowest of the first batch: first 92689 ms:  rc=124; slowest of the later batch: later 2114 ms:  rc=0
    qrexec-client processes in dom0 for test-clock afterwards: 29
    CPU use of test-clock over 4 s: 4.8 %
--- end
    CPU use of test-clock over 4 s: 4.4 %
    clockvm=[test-clock]; qrexec-client processes in dom0 for test-clock: 0
qubesd journal since 2026-12-14 22:45:11: 0 'unhandled exception' lines
[rc=0]
```

</details>

<details><summary>Run 2: 4.3.53 with the commit, cases 1 to 11</summary>

The package has an earlier version of the commit: its two scripts are byte-identical to this branch, and only the test module differs. Cases 7b and 11 of this run say nothing about the commit. dom0's hourly `qvm-sync-clock` called the clock qube during 7b, and the helper that switches the clock qube back to normal answers didn't run in case 11. Case 11 ran again in the recovery runs below; the repeated 7, 7a and 7b are in the test record.

```text
== 2026-12-14T22:55:52Z arm: 2 of 3, 4.3.53 with the commit (qubes-core-dom0-4.3.53-1.pr1016); installed qubes-core-dom0-4.3.53-1.pr1016.fc41.noarch; dom0 boot_id ab8a79d7-5106-4087-a919-95f8741d249d
ab7230183c936412cf2b823d359f38440edb54bf6db007041fe47ccc47235f35  /etc/qubes-rpc/qubes.GetDate
901a552256aab5c64240b7358ee459b67e9cd8cfc1ae4a67076045e1edde818c  /usr/bin/qvm-sync-clock
clockvm=[test-clock] state=Running
--- 1. the clockvm answers: one call without and one with +nanoseconds (must keep working)
      508 ms: 2026-12-14T22:55:56+00:00$ rc=0
      531 ms: 2026-12-14T22:55:57,253978173+00:00$ rc=0
    CPU use of test-clock over 4 s: 5.1 %
--- 2. the clockvm answers: qvm-sync-clock in dom0, after the clock of dom0 was set 90 s ahead (must keep working)
    dom0 clock minus the clock of test-call1: 90 s
    $ qvm-sync-clock -> rc=0 after 850 ms (124 = still running after 60 s and stopped by the test) 
    dom0 clock minus the clock of test-call1: -1 s
--- 3. the clockvm answers: 24 calls at once (must keep working)
    answers with a date: 18 of 24; slowest: 90805 ms:  rc=124
--- 4. the clockvm accepts the call and never answers: one call from a qube
      20120 ms:  rc=1
    qrexec-client processes in dom0 for test-clock afterwards: 0
    service processes left in test-clock: 1
    CPU use of test-clock over 4 s: 6.0 %
--- 5. the same, 6 calls at once; processes in dom0 after 30 s
    qrexec-client processes in dom0 for test-clock after 30 s: 0
      20176 ms:  rc=1
      20200 ms:  rc=1
      20190 ms:  rc=1
      20282 ms:  rc=1
      20358 ms:  rc=1
      20349 ms:  rc=1
    qrexec-client processes in dom0 for test-clock after the callers gave up: 0
    CPU use of test-clock over 4 s: 6.6 %
--- 6. the same, qvm-sync-clock in dom0
    $ qvm-sync-clock -> rc=1 after 20080 ms (124 = still running after 45 s and stopped by the test) ClockVM test-clock timed out, aborting! 
    qrexec-client processes in dom0 for test-clock afterwards: 0
--- 7. the clockvm sends a date that is 120 s ahead and then stalls: qvm-sync-clock in dom0
    $ qvm-sync-clock -> rc=1 after 20140 ms (124 = still running after 45 s and stopped by the test) ClockVM test-clock timed out, aborting! 
    qrexec-client processes in dom0 for test-clock afterwards: 0
    dom0 clock minus the clock of test-call1: 0 s
--- 7a. the same, one call from a qube
      20113 ms: 2026-12-14T23:01:32,549151341+00:00$ rc=1
    qrexec-client processes in dom0 for test-clock afterwards: 0
--- 7b. the clockvm sends a date that is 120 s ahead and then 200000 more bytes: qvm-sync-clock in dom0
    $ qvm-sync-clock -> rc=1 after 20070 ms (124 = still running after 45 s and stopped by the test) ClockVM test-clock timed out, aborting! 
    qrexec-client processes in dom0 for test-clock afterwards: 1
    dom0 clock minus the clock of test-call1: -1 s
    (clock set again from the clockvm in normal mode)
    $ qvm-sync-clock -> rc=0 after 520 ms (124 = still running after 60 s and stopped by the test) 
    dom0 clock minus the clock of test-call1: -1 s
    lines 'clockvm timed out' in the journal of dom0 since 2026-12-14 22:55:52: 0
--- 8. clockvm unset (must keep working)
      122 ms:  rc=0
    $ qvm-sync-clock -> rc=0 after 70 ms (124 = still running after 60 s and stopped by the test) 
--- 9. clockvm set and halted (must keep working)
    test-clock is Halted
      113 ms: 2026-12-14T23:00:29,265465154+00:00$ rc=0
    $ qvm-sync-clock -> rc=0 after 70 ms (124 = still running after 60 s and stopped by the test) ClockVM test-clock is not running, aborting! 
    qvm-start test-clock rc=0
--- 10. clockvm paused: qrexec-client gives up by itself after its 10 s connection timeout (must keep working)
    test-clock is Paused
      10165 ms:  rc=0
    $ qvm-sync-clock -> rc=1 after 10110 ms (124 = still running after 60 s and stopped by the test) Invalid date length (expected 26 or 36 bytes, got 0), aborting! 
    journal of dom0 since the pause: 0 lines 'qrexec connection timeout', 0 lines 'clockvm timed out'
    test-clock is Running
      477 ms: 2026-12-14T23:01:35,760961922+00:00$ rc=0
--- 11. 36 calls at once while the clockvm doesn't answer; it answers again 12 s later; 24 more calls 28 s after the first
    qrexec-client processes in dom0 for test-clock after 10 s: 29
    results (count, batch, answer; <date> stands for a date in the answer):
            5 first  rc=0
           29 first  rc=1
            2 first  rc=124
           24 later  rc=1
    slowest of the first batch: first 90522 ms:  rc=124; slowest of the later batch: later 21847 ms:  rc=1
    qrexec-client processes in dom0 for test-clock afterwards: 0
    CPU use of test-clock over 4 s: 3.5 %
--- end
    CPU use of test-clock over 4 s: 4.6 %
    clockvm=[test-clock]; qrexec-client processes in dom0 for test-clock: 0
qubesd journal since 2026-12-14 22:55:52: 0 'unhandled exception' lines
[rc=0]
```

</details>

<details><summary>Run 3: stock again, cases 1 to 11</summary>

```text
== 2026-12-14T23:03:45Z arm: 3 of 3, stock qubes-core-dom0 4.3.53 again; installed qubes-core-dom0-4.3.53-1.fc41.noarch; dom0 boot_id ab8a79d7-5106-4087-a919-95f8741d249d
f5d19dec3b2d13ca6f468cfd6ffe497ba271b9d5a49f512c4b73a4c602b40a79  /etc/qubes-rpc/qubes.GetDate
2d5d7bd783e32f061d61b4d0599fab080ba36f4789956aac32e0db2e68dcff74  /usr/bin/qvm-sync-clock
clockvm=[test-clock] state=Running
--- 1. the clockvm answers: one call without and one with +nanoseconds (must keep working)
      503 ms: 2026-12-14T23:03:50+00:00$ rc=0
      496 ms: 2026-12-14T23:03:51,043558619+00:00$ rc=0
    CPU use of test-clock over 4 s: 4.8 %
--- 2. the clockvm answers: qvm-sync-clock in dom0, after the clock of dom0 was set 90 s ahead (must keep working)
    dom0 clock minus the clock of test-call1: 90 s
    $ qvm-sync-clock -> rc=0 after 1040 ms (124 = still running after 60 s and stopped by the test) 
    dom0 clock minus the clock of test-call1: -1 s
--- 3. the clockvm answers: 24 calls at once (must keep working)
    answers with a date: 15 of 24; slowest: 90237 ms:  rc=124
--- 4. the clockvm accepts the call and never answers: one call from a qube
      90024 ms:  rc=124
    qrexec-client processes in dom0 for test-clock afterwards: 1
    service processes left in test-clock: 1
    CPU use of test-clock over 4 s: 6.5 %
--- 5. the same, 6 calls at once; processes in dom0 after 30 s
    qrexec-client processes in dom0 for test-clock after 30 s: 6
      90112 ms:  rc=124
      90110 ms:  rc=124
      90099 ms:  rc=124
      90116 ms:  rc=124
      90103 ms:  rc=124
      90114 ms:  rc=124
    qrexec-client processes in dom0 for test-clock after the callers gave up: 6
    CPU use of test-clock over 4 s: 4.4 %
--- 6. the same, qvm-sync-clock in dom0
    $ qvm-sync-clock -> rc=124 after 45010 ms (124 = still running after 45 s and stopped by the test) 
    qrexec-client processes in dom0 for test-clock afterwards: 0
--- 7. the clockvm sends a date that is 120 s ahead and then stalls: qvm-sync-clock in dom0
    $ qvm-sync-clock -> rc=124 after 45020 ms (124 = still running after 45 s and stopped by the test) 
    qrexec-client processes in dom0 for test-clock afterwards: 0
    dom0 clock minus the clock of test-call1: -1 s
--- 7a. the same, one call from a qube
      90021 ms: 2026-12-14T23:12:25,930839519+00:00$ rc=124
    qrexec-client processes in dom0 for test-clock afterwards: 1
--- 7b. the clockvm sends a date that is 120 s ahead and then 200000 more bytes: qvm-sync-clock in dom0
    $ qvm-sync-clock -> rc=0 after 590 ms (124 = still running after 45 s and stopped by the test) 
    qrexec-client processes in dom0 for test-clock afterwards: 0
    dom0 clock minus the clock of test-call1: 119 s
    (clock set again from the clockvm in normal mode)
    $ qvm-sync-clock -> rc=0 after 520 ms (124 = still running after 60 s and stopped by the test) 
    dom0 clock minus the clock of test-call1: -1 s
    lines 'clockvm timed out' in the journal of dom0 since 2026-12-14 23:03:46: 0
--- 8. clockvm unset (must keep working)
      111 ms:  rc=0
    $ qvm-sync-clock -> rc=0 after 60 ms (124 = still running after 60 s and stopped by the test) 
--- 9. clockvm set and halted (must keep working)
    test-clock is Halted
      106 ms: 2026-12-14T23:12:13,382687538+00:00$ rc=0
    $ qvm-sync-clock -> rc=0 after 70 ms (124 = still running after 60 s and stopped by the test) ClockVM test-clock is not running, aborting! 
    qvm-start test-clock rc=0
--- 10. clockvm paused: qrexec-client gives up by itself after its 10 s connection timeout (must keep working)
    test-clock is Paused
      10121 ms:  rc=0
    $ qvm-sync-clock -> rc=1 after 10080 ms (124 = still running after 60 s and stopped by the test) Invalid date length (expected 26 or 36 bytes, got 0), aborting! 
    journal of dom0 since the pause: 0 lines 'qrexec connection timeout', 0 lines 'clockvm timed out'
    test-clock is Running
      455 ms: 2026-12-14T23:13:20,278786809+00:00$ rc=0
--- 11. 36 calls at once while the clockvm doesn't answer; it answers again 12 s later; 24 more calls 28 s after the first
    qrexec-client processes in dom0 for test-clock after 10 s: 29
    results (count, batch, answer; <date> stands for a date in the answer):
            6 first  rc=0
            2 first  rc=1
           28 first  rc=124
           20 later  rc=0
            4 later  rc=1
    slowest of the first batch: first 91688 ms:  rc=124; slowest of the later batch: later 2270 ms:  rc=0
    qrexec-client processes in dom0 for test-clock afterwards: 29
    CPU use of test-clock over 4 s: 4.3 %
--- end
    CPU use of test-clock over 4 s: 6.0 %
    clockvm=[test-clock]; qrexec-client processes in dom0 for test-clock: 0
qubesd journal since 2026-12-14 23:03:46: 0 'unhandled exception' lines
[rc=0]
```

</details>

<details><summary>Recovery after 36 stalled calls: stock</summary>

In the two stock logs the script cuts the per-call lists at 500 and 300 characters. The counts above them cover every call, and `raw/33-calls-complete.txt` of the test record has the complete list of the last run.

```text
== 2026-12-15T03:45:54Z case 11 again, with a 30 s silent window; arm: 1 of 3, stock qubes-core-dom0 4.3.53; installed qubes-core-dom0-4.3.53-1.fc41.noarch; dom0 boot_id ab8a79d7-5106-4087-a919-95f8741d249d
f5d19dec3b2d13ca6f468cfd6ffe497ba271b9d5a49f512c4b73a4c602b40a79  /etc/qubes-rpc/qubes.GetDate
2d5d7bd783e32f061d61b4d0599fab080ba36f4789956aac32e0db2e68dcff74  /usr/bin/qvm-sync-clock
clockvm=[test-clock] state=Running; minute of the hour: 45 (dom0's hourly qvm-sync-clock runs at minute 0)
--- 11b. 36 calls at once while the clock qube is silent for 30 s; 24 more calls 55 s after the first, when it answers again
    clock-mode in the clock qube: silent-until 1797306388
    at 10 s: qrexec-client processes in dom0 for test-clock: 29
    at 28 s: qrexec-client processes in dom0 for test-clock: 29
    at 54 s: qrexec-client processes in dom0 for test-clock: 29
    results (count, batch, answer; <date> stands for a date in the answer):
            3 first  rc=0
           11 first  rc=1
           22 first  rc=124
           22 later  rc=0
            2 later  rc=1
    first batch, calls without a date (time, exit status): 2124 ms rc=1;2475 ms rc=1;2512 ms rc=1;2537 ms rc=1;2559 ms rc=1;2572 ms rc=0;2572 ms rc=0;2597 ms rc=1;2599 ms rc=1;2622 ms rc=1;2638 ms rc=1;2678 ms rc=1;2700 ms rc=1;2933 ms rc=0;90126 ms rc=124;90126 ms rc=124;90144 ms rc=124;90154 ms rc=124;90162 ms rc=124;90181 ms rc=124;90207 ms rc=124;90216 ms rc=124;90229 ms rc=124;90325 ms rc=124;90369 ms rc=124;90399 ms rc=124;90408 ms rc=124;90435 ms rc=124;90573 ms rc=124;90606 ms rc=124;90609 ms rc=124;90796 ms rc=124;90951 ms rc=124;91080 ms rc=12
    later batch: slowest later 2577 ms:  rc=0; calls without a date: 1345 ms rc=0;1425 ms rc=0;1502 ms rc=0;2059 ms rc=0;2150 ms rc=0;2181 ms rc=0;2182 ms rc=0;2185 ms rc=0;2207 ms rc=0;2213 ms rc=1;2216 ms rc=1;2240 ms rc=0;2242 ms rc=0;2249 ms rc=0;2303 ms rc=0;2327 ms rc=0;2390 ms rc=0;2392 ms rc=0;2466 ms rc=0;2491 ms rc=0;2532 ms rc=0;2538 ms rc=0;2573 ms rc=0;2
    qrexec-client processes in dom0 for test-clock afterwards: 29
--- end
    clockvm=[test-clock]; qrexec-client processes in dom0 for test-clock: 0; minute of the hour: 47
[rc=0]
```

</details>

<details><summary>Recovery after 36 stalled calls: with the commit</summary>

```text
== 2026-12-15T03:47:58Z case 11 again, with a 30 s silent window; arm: 2 of 3, 4.3.53 with the commit (qubes-core-dom0-4.3.53-1.pr1016); installed qubes-core-dom0-4.3.53-1.pr1016.fc41.noarch; dom0 boot_id ab8a79d7-5106-4087-a919-95f8741d249d
ab7230183c936412cf2b823d359f38440edb54bf6db007041fe47ccc47235f35  /etc/qubes-rpc/qubes.GetDate
901a552256aab5c64240b7358ee459b67e9cd8cfc1ae4a67076045e1edde818c  /usr/bin/qvm-sync-clock
clockvm=[test-clock] state=Running; minute of the hour: 47 (dom0's hourly qvm-sync-clock runs at minute 0)
--- 11b. 36 calls at once while the clock qube is silent for 30 s; 24 more calls 55 s after the first, when it answers again
    clock-mode in the clock qube: silent-until 1797306512
    at 10 s: qrexec-client processes in dom0 for test-clock: 29
    at 28 s: qrexec-client processes in dom0 for test-clock: 0
    at 54 s: qrexec-client processes in dom0 for test-clock: 0
    results (count, batch, answer; <date> stands for a date in the answer):
            4 first  rc=0
           29 first  rc=1
            3 first  rc=124
           20 later <date> rc=0
            4 later  rc=1
    first batch, calls without a date (time, exit status): 2650 ms rc=0;2809 ms rc=1;2876 ms rc=1;2882 ms rc=1;2913 ms rc=1;2939 ms rc=1;3008 ms rc=1;3124 ms rc=0;3215 ms rc=1;3306 ms rc=0;3368 ms rc=0;20581 ms rc=1;20596 ms rc=1;20654 ms rc=1;20798 ms rc=1;20817 ms rc=1;20832 ms rc=1;20911 ms rc=1;20932 ms rc=1;20952 ms rc=1;21233 ms rc=1;21274 ms rc=1;21445 ms rc=1;21473 ms rc=1;21598 ms rc=1;21620 ms rc=1;21640 ms rc=1;21773 ms rc=1;21820 ms rc=1;21837 ms rc=1;22054 ms rc=1;22084 ms rc=1;22225 ms rc=1;90297 ms rc=124;90637 ms rc=124;90830 ms rc=124;
    later batch: slowest later 9036 ms: 2026-12-15T03:49:07,318001265+00:00$ rc=0; calls without a date: 1438 ms rc=1;1647 ms rc=1;1730 ms rc=1;1794 ms rc=1;
    qrexec-client processes in dom0 for test-clock afterwards: 0
--- end
    clockvm=[test-clock]; qrexec-client processes in dom0 for test-clock: 0; minute of the hour: 49
[rc=0]
```

</details>

<details><summary>Recovery after 36 stalled calls: stock again</summary>

```text
== 2026-12-15T03:50:04Z case 11 again, with a 30 s silent window; arm: 3 of 3, stock qubes-core-dom0 4.3.53 again; installed qubes-core-dom0-4.3.53-1.fc41.noarch; dom0 boot_id ab8a79d7-5106-4087-a919-95f8741d249d
f5d19dec3b2d13ca6f468cfd6ffe497ba271b9d5a49f512c4b73a4c602b40a79  /etc/qubes-rpc/qubes.GetDate
2d5d7bd783e32f061d61b4d0599fab080ba36f4789956aac32e0db2e68dcff74  /usr/bin/qvm-sync-clock
clockvm=[test-clock] state=Running; minute of the hour: 50 (dom0's hourly qvm-sync-clock runs at minute 0)
--- 11b. 36 calls at once while the clock qube is silent for 30 s; 24 more calls 55 s after the first, when it answers again
    clock-mode in the clock qube: silent-until 1797306638
    at 10 s: qrexec-client processes in dom0 for test-clock: 29
    at 28 s: qrexec-client processes in dom0 for test-clock: 29
    at 54 s: qrexec-client processes in dom0 for test-clock: 29
    results (count, batch, answer; <date> stands for a date in the answer):
            4 first  rc=0
            5 first  rc=1
           27 first  rc=124
           19 later  rc=0
            5 later  rc=1
    first batch, calls without a date (time, exit status): 1538 ms rc=1;1698 ms rc=1;1710 ms rc=1;1717 ms rc=0;1843 ms rc=0;2207 ms rc=0;2889 ms rc=1;3043 ms rc=0;3048 ms rc=1;90080 ms rc=124;90111 ms rc=124;90113 ms rc=124;90120 ms rc=124;90154 ms rc=124;90174 ms rc=124;90200 ms rc=124;90203 ms rc=124;90336 ms rc=124;90452 ms rc=124;90456 ms rc=124;90501 ms rc=124;90526 ms rc=124;90531 ms rc=124;90558 ms rc=124;90559 ms rc=124;90610 ms rc=124;90626 ms rc=124;90657 ms rc=124;90767 ms rc=124;90842 ms rc=124;90921 ms rc=124;90980 ms rc=124;90986 ms rc=124
    later batch: slowest later 2505 ms:  rc=0; calls without a date: 1648 ms rc=0;1648 ms rc=0;1663 ms rc=0;1684 ms rc=0;2002 ms rc=0;2023 ms rc=0;2079 ms rc=1;2086 ms rc=1;2111 ms rc=1;2123 ms rc=0;2158 ms rc=0;2171 ms rc=1;2189 ms rc=0;2201 ms rc=0;2222 ms rc=0;2229 ms rc=1;2242 ms rc=0;2249 ms rc=0;2272 ms rc=0;2297 ms rc=0;2342 ms rc=0;2385 ms rc=0;2487 ms rc=0;2
    qrexec-client processes in dom0 for test-clock afterwards: 29
--- end
    clockvm=[test-clock]; qrexec-client processes in dom0 for test-clock: 0; minute of the hour: 51
[rc=0]
```

</details>

<details><summary>Normal use on bare metal: 24 calls at once, stock, with the commit, stock again</summary>

In this copy, host paths are shortened, the network connection of the host is renamed, and one host setting is left out of the header line.

```text
== 2026-12-15T03:40:57Z waiting for the test lock of the host
== 2026-12-15T03:40:57Z burst check on dom0 (boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da), lock held; installed qubes-core-dom0-4.3.53-1.fc41.noarch
rpm -V qubes-core-dom0 before: 1 lines
suspended device-mapper devices before: []
clockvm before: clockvm D None
f5d19dec3b2d13ca6f468cfd6ffe497ba271b9d5a49f512c4b73a4c602b40a79  qubes.GetDate.stock
ab7230183c936412cf2b823d359f38440edb54bf6db007041fe47ccc47235f35  qubes.GetDate.pr1016
clockvm for the test: [test-clock]
--- run 1, stock qubes.GetDate: f5d19dec3b2d13ca...
    burst 1: 20 of 24 got the time; slowest: 511 ms: 2026-12-15T03:40:57,893013844+00:00$ rc=0; failures: [217 ms: rc=1;220 ms: rc=1;227 ms: rc=1;244 ms: rc=1;]
    burst 2: 24 of 24 got the time; slowest: 520 ms: 2026-12-15T03:41:01,453361319+00:00$ rc=0; failures: []
    burst 3: 24 of 24 got the time; slowest: 538 ms: 2026-12-15T03:41:05,020148023+00:00$ rc=0; failures: []
    qubes.GetDate scripts and qrexec-client processes for test-clock left in dom0: 0, 0
--- run 2, qubes.GetDate with the commit: ab7230183c936412...
    burst 1: 20 of 24 got the time; slowest: 523 ms: 2026-12-15T03:41:08,602646155+00:00$ rc=0; failures: [157 ms: rc=1;189 ms: rc=1;197 ms: rc=1;197 ms: rc=1;]
    burst 2: 24 of 24 got the time; slowest: 548 ms: 2026-12-15T03:41:12,250163672+00:00$ rc=0; failures: []
    burst 3: 24 of 24 got the time; slowest: 561 ms: 2026-12-15T03:41:15,844262121+00:00$ rc=0; failures: []
    qubes.GetDate scripts and qrexec-client processes for test-clock left in dom0: 0, 0
--- run 3, stock qubes.GetDate again: f5d19dec3b2d13ca...
    burst 1: 22 of 24 got the time; slowest: 514 ms: 2026-12-15T03:41:19,483383346+00:00$ rc=0; failures: [233 ms: rc=1;248 ms: rc=1;]
    burst 2: 22 of 24 got the time; slowest: 470 ms: 2026-12-15T03:41:22,979397338+00:00$ rc=0; failures: [356 ms: rc=1;365 ms: rc=1;]
    burst 3: 18 of 24 got the time; slowest: 554 ms: 2026-12-15T03:41:26,615646192+00:00$ rc=0; failures: [144 ms: rc=1;214 ms: rc=1;242 ms: rc=1;250 ms: rc=1;266 ms: rc=1;273 ms: rc=1;]
    qubes.GetDate scripts and qrexec-client processes for test-clock left in dom0: 0, 0
clockvm after: clockvm - None
f5d19dec3b2d13ca6f468cfd6ffe497ba271b9d5a49f512c4b73a4c602b40a79  /etc/qubes-rpc/qubes.GetDate
-rwxr-xr-x 1 root root 1780  /etc/qubes-rpc/qubes.GetDate
rpm -V CHANGED:
0a1
> .......T.    /etc/qubes-rpc/qubes.GetDate
suspended device-mapper devices after: []
== 2026-12-15T03:41:30Z lock released
```

```text
== 2026-12-15T03:43:19Z journal of the bursts on dom0 (boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da), read only
--- policy lines per second for calls from the caller qube (one line per call that reached dom0's policy check)
    total allowed: 217
          1 03:40:56
         24 03:40:57
         24 03:41:01
         24 03:41:04
         24 03:41:08
          9 03:41:11
         15 03:41:12
         24 03:41:15
         24 03:41:19
         20 03:41:22
          4 03:41:23
         24 03:41:26
--- other qrexec lines in that window (refusals, errors, limits)
      1 2026-12-15T03:41:19+00:00 dom0 NetworkManager[1511]: <warn>  [1797306079.1741] device (enp3s0f1): Activation: failed for connection 'wired-dhcp'
      1 2026-12-15T03:41:19+00:00 dom0 NetworkManager[1511]: <info>  [1797306079.1742] device (enp3s0f1): state change: failed -> disconnected (reason 'none', managed-type: 'full')
      1 2026-12-15T03:41:19+00:00 dom0 NetworkManager[1511]: <info>  [1797306079.1739] device (enp3s0f1): state change: ip-config -> failed (reason 'ip-config-unavailable', managed-type: 'full')
      1 2026-12-15T03:40:57+00:00 dom0 xenstored[1532]: write rate limit: domain 2862 is affected
      1 2026-12-15T03:40:56+00:00 dom0 audit[2708797]: USER_START pid=2708797 uid=0 auid=0 ses=9963 msg='op=PAM:session_open grantors=pam_selinux,pam_loginuid,pam_selinux,pam_namespace,pam_keyinit,pam_keyinit,pam_limits,pam_syst
```

</details>

<details><summary>Unit tests and CI's commands</summary>

`074da490` is the commit of this branch before it was signed. Signing doesn't change its tree, `8e99ab47`. The 50 tests that fail on both `main` and the commit in the container are listed in `raw/ci.txt` of the test record.

```text
# PR 1016 revision, unit arms. 2026-12-15T10:50:06Z; container f41-test (Fedora 41, Python 3.13.9, pytest 8.3.4)
# commit 074da4904e891eb9ab31f242b1dc4789cdcc3574 (tree 8e99ab47c6b7a3ba9fb8089619dd075f93744a87) in a plain clone; changes: 0
# $ PYTHONPATH=test-packages:<qubes-core-qrexec> ./run-tests -q -p no:cacheprovider qubes/tests/rpc_getdate.py
--- arm 1: the commit (fix + tests)
losetup: /tmp/tmp.3Rm8ND8xYQ: failed to set up loop device: No such file or directory
2 passed, 1 warning in 0.39s
--- arm 2: qubes-rpc/qubes.GetDate and qvm-tools/qvm-sync-clock from main 54618967 (fix reverted), tests kept
losetup: /tmp/tmp.VGg3lOjxnW: failed to set up loop device: No such file or directory
E       AssertionError: SystemExit not raised
E       AssertionError: SystemExit not raised
FAILED qubes/tests/rpc_getdate.py::TC_00_GetDate::test_000_getdate_clockvm_timeout
FAILED qubes/tests/rpc_getdate.py::TC_00_GetDate::test_001_sync_clock_clockvm_timeout
2 failed, 1 warning in 60.19s (0:01:00)
--- arm 3: the commit again
losetup: /tmp/tmp.CBlc8tBnEK: failed to set up loop device: No such file or directory
2 passed, 1 warning in 0.33s
--- mutation 1: both p.kill() lines removed: both tests must fail
losetup: /tmp/tmp.8M8npFUOD5: failed to set up loop device: No such file or directory
E       AssertionError: 0 != -9
E       AssertionError: 0 != -9
FAILED qubes/tests/rpc_getdate.py::TC_00_GetDate::test_000_getdate_clockvm_timeout
FAILED qubes/tests/rpc_getdate.py::TC_00_GetDate::test_001_sync_clock_clockvm_timeout
2 failed, 1 warning in 60.16s (0:01:00)
--- mutation 2: qvm-sync-clock reads before it waits: its test must fail
 1 file changed, 1 insertion(+), 1 deletion(-)
losetup: /tmp/tmp.EYreN8sZZn: failed to set up loop device: No such file or directory
E       AssertionError: SystemExit not raised
FAILED qubes/tests/rpc_getdate.py::TC_00_GetDate::test_001_sync_clock_clockvm_timeout
1 failed, 1 passed, 1 warning in 30.28s
--- black -l80 --check on the new test module (CI's black runs on qubes/)
All done! ✨ 🍰 ✨
2 files would be left unchanged.
--- git status and diff stat against main
0
 qubes-rpc/qubes.GetDate    | 11 +++++-
 qubes/tests/__init__.py    |  1 +
 qubes/tests/rpc_getdate.py | 95 ++++++++++++++++++++++++++++++++++++++++++++++
 qvm-tools/qvm-sync-clock   | 11 ++++++
 rpm_spec/core-dom0.spec.in |  1 +
 5 files changed, 118 insertions(+), 1 deletion(-)
--- in a git worktree whose git directory the container can't see: the tests run, because they no longer depend on git
losetup: /tmp/tmp.UD7s2WYVLW: failed to set up loop device: No such file or directory
2 passed, 1 warning in 0.38s

# Where the tests take the two scripts from, and when they are skipped. $ python3 -m unittest -v <tests>, from the directory named in each line
--- the clone's tests, run from inside another git checkout (qubes-core-qrexec): they run and load the clone's own scripts
1 OK
1 Ran 2 tests in 0.277s
--- a copy of only the qubes/ package directory, as the installed package has it, run from / (not a git checkout): skipped
1 OK (skipped=2)
1 qubes.tests.rpc_getdate/TC_00_GetDate/test_000_getdate_clockvm_timeout ... skipped 'outside the source tree'
1 qubes.tests.rpc_getdate/TC_00_GetDate/test_001_sync_clock_clockvm_timeout ... skipped 'outside the source tree'
1 Ran 2 tests in 0.000s
--- the same copy, run from inside a git checkout: skipped as well
1 OK (skipped=2)
1 qubes.tests.rpc_getdate/TC_00_GetDate/test_000_getdate_clockvm_timeout ... skipped 'outside the source tree'
1 qubes.tests.rpc_getdate/TC_00_GetDate/test_001_sync_clock_clockvm_timeout ... skipped 'outside the source tree'
1 Ran 2 tests in 0.000s
0
ARMS-DONE
```

```text
# CI's lint commands on the final commit, in a plain clone, container f41-test
===== arm c1016: 074da4904e891eb9ab31f242b1dc4789cdcc3574 dirty=0
--- black, 26.12.0 (compiled: yes): black -l80 -v --diff --color --check --extend-exclude artifacts/ qubes
black exit=0
All done! ✨ 🍰 ✨
135 files would be left unchanged.
--- pylint 4.2.0: PYTHONPATH=test-packages:~/qubes-core-qrexec python3 -m pylint qubes
pylint exit=0
pylint messages: 0
Your code has been rated at 10.00/10
--- mypy 1.16.0 (compiled: no): mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes
mypy exit=0
Success: no issues found in 63 source files
LINT-DONE c1016

# CI's lint commands on main 54618967, in a plain clone, same container
===== arm cmain: 54618967645f712a6cab3f412b29584d8a2a75d1 dirty=0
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
LINT-DONE cmain

# pylint on the two scripts, which CI doesn't lint: $ python3 -m pylint --disable=import-error qubes-rpc/qubes.GetDate qvm-tools/qvm-sync-clock
--- c1016 (074da490)
qubes-rpc/qubes.GetDate: C0301: Line too long (93/80) (line-too-long)
qubes-rpc/qubes.GetDate: C0325: Unnecessary parens after 'not' keyword (superfluous-parens)
qubes-rpc/qubes.GetDate: W0613: Unused argument 'argv' (unused-argument)
qvm-tools/qvm-sync-clock: C0103: Module name "qvm-sync-clock" doesn't conform to '(([a-z_][a-z0-9_]*)|([A-Z][a-zA-Z0-9]+))$' pattern (invalid-name)
qvm-tools/qvm-sync-clock: C0301: Line too long (88/80) (line-too-long)
qvm-tools/qvm-sync-clock: C0301: Line too long (89/80) (line-too-long)
qvm-tools/qvm-sync-clock: C0305: Trailing newlines (trailing-newlines)
--- cmain (54618967)
qubes-rpc/qubes.GetDate: C0301: Line too long (93/80) (line-too-long)
qubes-rpc/qubes.GetDate: C0325: Unnecessary parens after 'not' keyword (superfluous-parens)
qubes-rpc/qubes.GetDate: W0613: Unused argument 'argv' (unused-argument)
qvm-tools/qvm-sync-clock: C0103: Module name "qvm-sync-clock" doesn't conform to '(([a-z_][a-z0-9_]*)|([A-Z][a-zA-Z0-9]+))$' pattern (invalid-name)
qvm-tools/qvm-sync-clock: C0301: Line too long (88/80) (line-too-long)
qvm-tools/qvm-sync-clock: C0301: Line too long (89/80) (line-too-long)
qvm-tools/qvm-sync-clock: C0305: Trailing newlines (trailing-newlines)

# Full unit suite, CI's command, in plain clones of main and of the final commit
# arm cmain: 54618967645f712a6cab3f412b29584d8a2a75d1 dirty=0
# Fedora release 41 (Forty One); Python 3.13.9; pytest 8.3.4
# $ PYTHONPATH=test-packages:~/qubes-core-qrexec ./run-tests -q -rfE -p no:cacheprovider
14 failed, 1073 passed, 125 skipped, 3 xfailed, 49 warnings, 36 errors in 292.42s (0:04:52)
exit=1
# arm c1016: 074da4904e891eb9ab31f242b1dc4789cdcc3574 dirty=0
# Fedora release 41 (Forty One); Python 3.13.9; pytest 8.3.4
# $ PYTHONPATH=test-packages:~/qubes-core-qrexec ./run-tests -q -rfE -p no:cacheprovider
14 failed, 1075 passed, 125 skipped, 3 xfailed, 49 warnings, 36 errors in 275.53s (0:04:35)
exit=1

# Test ids that fail in one run and not in the other (< main only, > commit only)
(end of diff)
```

</details>

Related to QubesOS/qubes-issues#11373

Models used: finding by unknown, verification by Claude Fable 5.2 and Claude Opus 5.5, patch by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2, text by Claude Opus 5.5.

Written with AI assistance.
