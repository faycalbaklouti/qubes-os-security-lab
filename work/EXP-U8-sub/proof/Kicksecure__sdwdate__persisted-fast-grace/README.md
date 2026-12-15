# sdwdate: a time accepted inside the valid-until grace is written to the persistent replay-protection floor

`time_replay_protection_file_write()` stores the current clock in `/var/lib/sdwdate/time-replay-protection-utc-unixtime` after every successful run. Since commit `e9663cc` ("Grace Tor consensus valid-until by 8h", in 3:29.6-1 and later) sdwdate accepts remote times up to `consensus/valid-until + 8h`. If the pool median lands near that limit, the floor is written up to about 10 hours ahead of real time. `static_time_sanity_check()` then calls every honest time source "slow" until real time catches up, and on Qubes the file survives reboots of sys-whonix (bind-dirs).

Precondition: the time sdwdate accepts has to come from the pool median, so two of the three pools must return the same wrong time in one run.

Evidence tier: harness that imports the real `sdwdate` modules from `main` with small stand-ins for `stem`, `sdnotify`, `guimessages` and `sanitize_string`, plus a read-only check in a live sys-whonix. The attack itself was not run against real onion services.

## Versions

| What | Version |
|---|---|
| sdwdate `main` (harness) | `8bc75a5fcfb5cd74986b5029e59433d64b862c76` (3:29.7-1) |
| Live sys-whonix | whonix-gateway-18 template, sdwdate `3:28.5-1`, on Qubes OS 4.3.2 (nested lab) |

## Harness (`sdwdate-harness.log`)

Real UTC is set to 15:00, the consensus is valid 14:00-17:00, and the colluding median is `valid-until + 7h50m` (09:50 ahead of real time), which `time_consensus_sanity_check()` accepts on `main`.

| | main | with `sdwdate-floor-clamp.patch` |
|---|---|---|
| floor written | `1765587000` (+35400 s ahead of real UTC) | `1765548000` (= valid-after) |
| honest server at real time + 60 s | rejected, `static_status='slow'` | accepted |
| normal run (control) | floor advances | floor advances |

The patch is only one way to do it (clamp the persisted value to `consensus/valid-after`, never lower an existing floor). It is here for discussion, not as a submission.

## Live sys-whonix (`sys-whonix-live.log`)

Read-only commands as root in sys-whonix. They show the shipped 3:28.5-1 does not have the 8 h grace yet (line 64 compares against `consensus_valid_until_unixtime` alone), that the floor file is the value `minimum-unixtime-show` prints, and that `/var/lib/sdwdate` is a bind-dir on the private volume, so it persists across reboots:

```
sdwdate	3:28.5-1
1797092522                       <- time-replay-protection-utc-unixtime
2026-12-12 16:22:02 / 1797092522 <- minimum-unixtime-show
binds+=( '/var/lib/sdwdate' )
64:        if int(unixtime) > int(consensus_valid_until_unixtime):
/var/lib/sdwdate /dev/xvdb[/bind-dirs/var/lib/sdwdate] ext4
```

With 3:28.5-1 the same mechanism is bounded by `valid-until` (a floor up to about 2-3 hours ahead). Not tested: what sdwdate does at the next boot of sys-whonix with a floor in the future.
