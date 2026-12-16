If sdwdate accepts a time several hours ahead, subsequent runs reject all correct sources as `slow` until the real clock catches up with the stored minimum. I think this is possible since e9663cc ("Grace Tor consensus valid-until by 8h"), which is in 3:29.7-1 and not in 3:29.6-1.

After a successful run, `time_replay_protection_file_write()` stores the current clock in /var/lib/sdwdate/time-replay-protection-utc-unixtime. `static_time_sanity_check()` reads that value through minimum-unixtime-show and calls any earlier time `slow`. Since the grace commit, sdwdate accepts times up to 8 hours past `consensus/valid-until`, so the stored minimum can end up that far ahead. Since sdwdate takes the median of three pools, two must report a time that far ahead in the same run. The code is here: https://github.com/Kicksecure/sdwdate/blob/8bc75a5fcfb5cd74986b5029e59433d64b862c76/usr/lib/python3/dist-packages/sdwdate/sdwdate.py#L338-L358

Steps in a harness importing sdwdate modules from master 8bc75a5:

1. Real UTC is 15:00 and the consensus is valid 14:00-17:00.
2. Two of the three pools return valid-until + 7h50m; run sdwdate once.
3. Run sdwdate again with a source that reports the correct time.

Expected: the stored minimum is no later than the real clock, and the correct source is accepted.
Actual: the stored minimum is 35400 s ahead of the real clock, and the correct source is rejected as `slow`.

On Qubes OS, sys-whonix keeps /var/lib/sdwdate on its private volume. I didn't test rebooting with a future minimum or using real onion services. The whonix-gateway-18 template I checked has 3:28.5-1, where `valid-until` caps the stored minimum without grace.

One possible change: store at most `consensus/valid-after`, which Tor has authenticated, and never lower an existing minimum. The minimum can then lag the real clock by the age of the current consensus, slightly weakening replay protection. In the harness, the patch accepts the correct source and normal runs still advance the minimum. I'm not proposing the patch as a pull request.

<details><summary>Decisive lines from the harness and the live check</summary>

Harness against master 8bc75a5 (3:29.7-1):

```
[FAIL] T1_colluding_grace_does_not_lockout_honest_servers: persisted_floor=1765587000 (ahead of real_utc by 35400s); honest server rejected with static_status='slow'
[PASS] T2_regression_normal_replay_floor_advances: floor advanced 1765544400 -> 1765551720
```

Same harness with the patch: `persisted_floor=1765548000 <= valid_after=1765548000, honest server accepted`

Read-only check in a running sys-whonix on Qubes OS 4.3.2, whonix-gateway-18 template:

```
sdwdate	3:28.5-1
+ cat /var/lib/sdwdate/time-replay-protection-utc-unixtime
1797092522
+ /usr/bin/minimum-unixtime-show
2026-12-12 16:22:02
1797092522
+ findmnt /var/lib/sdwdate
/var/lib/sdwdate /dev/xvdb[/bind-dirs/var/lib/sdwdate] ext4   rw,nosuid,nodev,relatime,discard
```

</details>

Full logs, harness and patch: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cf0aada90160adaeebcd6ff8fd5c922822dc2ee9/proofs/Kicksecure__sdwdate__issue-60-v3/README.md

Should a time accepted only through the 8-hour grace also raise the stored minimum?

Written with AI assistance: AI models found the bug, ran the harness and the live check and wrote this text; nobody re-ran them by hand.
