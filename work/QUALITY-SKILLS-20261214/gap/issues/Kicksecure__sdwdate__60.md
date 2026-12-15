Target: https://github.com/Kicksecure/sdwdate/issues/60 (no comments; checked 14 Dec 2026)
Current visible words: 388. Proposed: see the count in GAP-REPORT.md.
What changes: it leads with the effect on the user, keeps one harness line (the FAIL) and one live line (the bind-dir), and moves the template-version nuance into one sentence. The proposed fix stays as a single offer.

--- TITLE ---
Time accepted inside the valid-until grace is persisted as the replay-protection floor [bug:low]

--- BODY ---
Since the 8-hour grace on `consensus/valid-until` (commit e9663cc, sdwdate 3:29.6-1 and later), a time that sdwdate accepts inside that grace is also written to `/var/lib/sdwdate/time-replay-protection-utc-unixtime`. That file is the floor `static_time_sanity_check()` uses. If the accepted time was up to about 10 hours ahead, every honest time source is then rejected as "slow" until real time catches up. On Qubes the file is in a bind-dir, so it survives reboots of sys-whonix.

This needs two of the three pools to return the same future time in one run, and the comment on `CONSENSUS_FAST_GRACE_SECONDS` names the replay protection as a remaining guard, so it may be an accepted trade-off. What seems worth a look is that one bad run is persisted and then blocks the honest pools that would have corrected it.

`time_replay_protection_file_write()` stores the rounded `time.time()` as is ([sdwdate.py#L338-L358](https://github.com/Kicksecure/sdwdate/blob/8bc75a5fcfb5cd74986b5029e59433d64b862c76/usr/lib/python3/dist-packages/sdwdate/sdwdate.py#L338-L358)). A harness that imports the real modules from `main` (8bc75a5) shows it:

```
[FAIL] T1_colluding_grace_does_not_lockout_honest_servers: persisted_floor=1765587000 (ahead of real_utc by 35400s); honest server rejected with static_status='slow'
```

The whonix-gateway-18 template still ships 3:28.5-1, without the grace, so there the floor can be at most about 2-3 hours ahead. Not run against real onion services.

Clamping the persisted value to `consensus/valid-after`, which Tor has authenticated, and never lowering an existing floor makes the harness pass while a normal run still moves the floor forward. Record, live check and that patch: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8b2f0adf37a48255560e12cd4131bb9802735318/proofs/Kicksecure__sdwdate__persisted-fast-grace/README.md. I can send it as a PR if you'd like this changed.

Written with AI assistance.
