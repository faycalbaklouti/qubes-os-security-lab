sdwdate saves a time it accepted inside the 8 hour valid-until grace as its replay-protection floor. If that time was up to about 10 hours ahead, `static_time_sanity_check()` then rejects every honest time source as "slow" until real time catches up. On Qubes the floor file is in a bind-dir, so it survives reboots of sys-whonix. The grace came with commit e9663cc and is first in 3:29.7-1, which so far is only in the trixie-developers repository.

This needs the pool median itself to be wrong: two of the three pools have to return the same future time in one run. The comment on `CONSENSUS_FAST_GRACE_SECONDS` already names the replay protection and the multi-pool median as the remaining guards, so this may be a trade-off you've accepted. I think the part worth a look is the persistence. One bad run is saved, and the saved value then blocks the honest pools that would have corrected it.

`time_replay_protection_file_write()` stores the rounded `time.time()` as is ([sdwdate.py#L338-L358](https://github.com/Kicksecure/sdwdate/blob/8bc75a5fcfb5cd74986b5029e59433d64b862c76/usr/lib/python3/dist-packages/sdwdate/sdwdate.py#L338-L358)). I ran a harness that imports the real modules from `main` (8bc75a5, 3:29.7-1), with real UTC at 15:00, a consensus valid 14:00-17:00 and an accepted time of `valid-until + 7h50m`:

```
[FAIL] T1_colluding_grace_does_not_lockout_honest_servers: persisted_floor=1765587000 (ahead of real_utc by 35400s); honest server rejected with static_status='slow'
[PASS] T2_regression_normal_replay_floor_advances: floor advanced 1765544400 -> 1765551720
```

The stable Kicksecure repository, which Whonix 18 also uses, still has 3:29.6-1 without the grace, and the whonix-gateway-18 template I tested had 3:28.5-1. In both the same effect is bounded by `valid-until`, which gives a floor up to about 2-3 hours ahead. A read-only check in a sys-whonix based on that template, on Qubes OS 4.3.2, shows the version, that `minimum-unixtime-show` prints the file's value, and that the file is on the persistent volume:

```
sdwdate	3:28.5-1
1797092522                        (time-replay-protection-utc-unixtime)
2026-12-12 16:22:02 / 1797092522  (minimum-unixtime-show)
binds+=( '/var/lib/sdwdate' )
/var/lib/sdwdate /dev/xvdb[/bind-dirs/var/lib/sdwdate] ext4
```

I didn't run this against real onion services, and I didn't test what happens at the next boot with a floor in the future.

One way to avoid it is to clamp the persisted value to `consensus/valid-after`, which Tor has authenticated, and to never lower an existing floor. With that change the harness passes (`persisted_floor=1765548000 <= valid_after=1765548000, honest server accepted`), and a normal run still moves the floor forward. The harness, its output and the live check are here: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8b2f0adf37a48255560e12cd4131bb9802735318/proofs/Kicksecure__sdwdate__persisted-fast-grace/README.md

Models used: finding by Gemini 4 Carbon, verification by Gemini 4 Neon and Claude Opus 5.5, patch by Gemini 4 Neon, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.

Written with AI assistance.
