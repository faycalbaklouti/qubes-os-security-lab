# sdwdate: a time accepted inside the valid-until grace becomes the persistent replay-protection floor (sdwdate#60)

sdwdate stores the current clock as its replay-protection floor after every successful run, and it now accepts remote times up to 8 hours past the end of the Tor consensus. So a pool median near that limit is written to disk as the floor, hours ahead of real time. In the harness the floor was 9 hours 50 minutes ahead of UTC, and an honest time source 60 seconds ahead of UTC was then rejected as slow. A patch that clamps the stored value fixed both, and a normal run still advanced the floor.

The harness imports the real sdwdate modules from the main branch, with small stand-ins for the stem, sdnotify, guimessages and sanitize_string modules. A read-only check in a live sys-whonix adds what the shipped package does. The attack itself was not run against real onion services. The harness output is in [`sdwdate-harness.log`](sdwdate-harness.log).

Issue: [Kicksecure/sdwdate#60](https://github.com/Kicksecure/sdwdate/issues/60), open on 18 December 2026.

## How the floor goes wrong

`time_replay_protection_file_write()` stores the clock in `/var/lib/sdwdate/time-replay-protection-utc-unixtime` after every successful run. Since commit `e9663cc` ("Grace Tor consensus valid-until by 8h", in 3:29.6-1 and later), sdwdate accepts remote times up to `consensus/valid-until + 8h`. If the pool median lands near that limit, the floor is written up to about 10 hours ahead of real time.

By the code, `static_time_sanity_check()` then calls an honest time source "slow" as long as real time is behind that floor. On Qubes OS the file survives reboots of sys-whonix, because `/var/lib/sdwdate` is in the bind-dirs.

Precondition: the time that sdwdate accepts has to come from the pool median. So two of the three pools must return the same wrong time in one run.

## Versions

- Harness: sdwdate `main` at `8bc75a5fcfb5cd74986b5029e59433d64b862c76` (3:29.7-1).
- Live sys-whonix: a qube from the whonix-gateway-18 template, sdwdate `3:28.5-1`, on Qubes OS 4.3.2 running nested in a VM.

## Harness result

Real UTC is set to 15:00, and the consensus is valid 14:00-17:00. The harness supplies `valid-until + 7h50m` as the pool median, 09:50 ahead of real time. On `main`, `time_consensus_sanity_check()` accepts it. The patched column is `main` with `sdwdate-floor-clamp.patch`:

| Check | main | patched |
|---|---|---|
| floor written | `1765587000` (+35400 s ahead of real UTC) | `1765548000` (= valid-after) |
| honest server at real time + 60 s | rejected as slow | accepted |
| normal run, as a control | floor advances | floor advances |

The lines from [`sdwdate-harness.log`](sdwdate-harness.log):

```text
## A. sdwdate main, unmodified
$ python3 test_f07.py sdwdate
[FAIL] T1_colluding_grace_does_not_lockout_honest_servers: persisted_floor=1765587000 (ahead of real_utc by 35400s); honest server rejected with static_status='slow'
[PASS] T2_regression_normal_replay_floor_advances: floor advanced 1765544400 -> 1765551720
TOTAL_FAILURES=1
EXIT_CODE=1
```

```text
## B. with sdwdate-replay-floor-clamp.patch
patching file usr/lib/python3/dist-packages/sdwdate/sdwdate.py
patching file usr/lib/python3/dist-packages/sdwdate/timesanitycheck.py
$ python3 test_f07.py sdwdate
[PASS] T1_colluding_grace_does_not_lockout_honest_servers: persisted_floor=1765548000 <= valid_after=1765548000, honest server accepted
[PASS] T2_regression_normal_replay_floor_advances: floor advanced 1765544400 -> 1765548000
TOTAL_FAILURES=0
EXIT_CODE=0
```

The log calls the harness `test_f07.py` and the patch `sdwdate-replay-floor-clamp.patch`. In this folder they are [`test_replay_floor.py`](test_replay_floor.py), which prints the same test names, and [`sdwdate-floor-clamp.patch`](sdwdate-floor-clamp.patch).

The patch clamps the stored value to `consensus/valid-after` and never lowers an existing floor. It is for discussion only.

## Live sys-whonix

These are read-only commands as root in sys-whonix, from [`sys-whonix-live.log`](sys-whonix-live.log). The shipped 3:28.5-1 doesn't have the 8-hour grace yet: line 64 of `timesanitycheck.py` compares against `consensus_valid_until_unixtime` alone. The floor file holds the value that `minimum-unixtime-show` prints. And `/var/lib/sdwdate` is a bind-dir on the private volume, so it persists across reboots.

The lines below come from that log, with the source of each value after `<-`:

```text
sdwdate	3:28.5-1
1797092522                       <- time-replay-protection-utc-unixtime
2026-12-12 16:22:02 / 1797092522 <- minimum-unixtime-show
binds+=( '/var/lib/sdwdate' )
64:        if int(unixtime) > int(consensus_valid_until_unixtime):
/var/lib/sdwdate /dev/xvdb[/bind-dirs/var/lib/sdwdate] ext4
```

With 3:28.5-1 the same mechanism is bounded by `valid-until`, which allows a floor up to about 2-3 hours ahead.

## Not covered

- The attack against real onion services.
- What sdwdate does at the next boot of sys-whonix with a floor in the future.

## Files

- [`sdwdate-harness.log`](sdwdate-harness.log): the harness runs without and with the patch.
- [`test_replay_floor.py`](test_replay_floor.py): the harness.
- [`sdwdate-floor-clamp.patch`](sdwdate-floor-clamp.patch): the patch for discussion.
- [`sys-whonix-live.log`](sys-whonix-live.log): the read-only check in the live sys-whonix.

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
