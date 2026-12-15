# Live thread as read from the GitHub snapshot (taken 2026-12-15T13:08Z)

URL: https://github.com/Kicksecure/sdwdate/issues/60
Title: Time accepted inside the valid-until grace is persisted as the replay-protection floor [bug:low]
State: OPEN
Linked items: []

## Current body (verbatim)

Since the 8 hour grace on `consensus/valid-until` (commit e9663cc, in 3:29.6-1 and later), a time that sdwdate accepts inside that grace is also written to `/var/lib/sdwdate/time-replay-protection-utc-unixtime`. That file is the floor `static_time_sanity_check()` uses, so if the accepted time was up to about 10 hours ahead, every honest time source is rejected as "slow" afterwards until real time catches up. On Qubes the file is in a bind-dir and survives reboots of sys-whonix.

This needs the pool median itself to be wrong: two of the three pools have to return the same future time in one run. The comment on `CONSENSUS_FAST_GRACE_SECONDS` already names the replay protection and the multi-pool median as the remaining guards, so this may be a trade-off you've accepted. What I think is worth a look is that one bad run gets persisted, and the persisted value then blocks the honest pools that would have corrected it.

`time_replay_protection_file_write()` stores the rounded `time.time()` as is ([sdwdate.py#L338-L358](https://github.com/Kicksecure/sdwdate/blob/8bc75a5fcfb5cd74986b5029e59433d64b862c76/usr/lib/python3/dist-packages/sdwdate/sdwdate.py#L338-L358)). In a harness that imports the real modules from `main` (8bc75a5, 3:29.7-1), with real UTC at 15:00, a consensus valid 14:00-17:00 and an accepted time of `valid-until + 7h50m`:

```
[FAIL] T1_colluding_grace_does_not_lockout_honest_servers: persisted_floor=1765587000 (ahead of real_utc by 35400s); honest server rejected with static_status='slow'
[PASS] T2_regression_normal_replay_floor_advances: floor advanced 1765544400 -> 1765551720
```

The shipped whonix-gateway-18 template still has sdwdate 3:28.5-1, without the grace, so there the same effect is bounded by `valid-until` (a floor up to about 2-3 hours ahead). A read-only check in a live sys-whonix on Qubes OS 4.3.2 shows the version, that `minimum-unixtime-show` prints the file's value, and that the file is on the persistent volume:

```
sdwdate	3:28.5-1
1797092522                        (time-replay-protection-utc-unixtime)
2026-12-12 16:22:02 / 1797092522  (minimum-unixtime-show)
binds+=( '/var/lib/sdwdate' )
/var/lib/sdwdate /dev/xvdb[/bind-dirs/var/lib/sdwdate] ext4
```

I didn't run this against real onion services, and I didn't test what happens at the next boot with a floor in the future.

One way to avoid it would be to clamp the value that gets persisted to `consensus/valid-after`, which Tor has authenticated, and never lower an existing floor. With that the harness passes (`persisted_floor=1765548000 <= valid_after=1765548000, honest server accepted`) and a normal run still moves the floor forward. The harness, its output, the live check and that patch are here: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8b2f0adf37a48255560e12cd4131bb9802735318/proofs/Kicksecure__sdwdate__persisted-fast-grace/README.md. I haven't opened a PR and can send one if you'd like this changed.

Written with AI assistance.


## Comments

(none)
