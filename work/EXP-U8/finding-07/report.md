# EXP-U8-07: `sdwdate` `+8h` `CONSENSUS_FAST_GRACE_SECONDS` allows colluding `.onion` time sources to poison persistent `/var/lib/sdwdate` replay floor across reboots

In `sdwdate` (`3587cf4`, `3:29.6-1`), `timesanitycheck.py:26,71-73` sets `CONSENSUS_FAST_GRACE_SECONDS = 8 * 60 * 60`, accepting remote `.onion` timestamps up to `consensus/valid-until + 8 hours` (~10–11 hours ahead of real UTC). Whenever `sdwdate` sets the clock from 2 colluding `.onion` servers reporting a timestamp near `valid-until + 8h`, `time_replay_protection_file_write()` (`sdwdate.py:338-358, 1097`) immediately writes that unverified future timestamp into `/var/lib/sdwdate/time-replay-protection-utc-unixtime` (persisted across reboots in Qubes via `/usr/lib/qubes-bind-dirs.d/40_sdwdate.conf`). On subsequent cycles and even after rebooting `sys-whonix`, `minimum-unixtime-show` elevates `minimum_unixtime` to that future timestamp, causing `static_time_sanity_check()` (`timesanitycheck.py:110`) to reject 100% of honest `.onion` time servers as `'slow'` for up to ~10 hours while pushing `sys-whonix` 8 hours past Tor's `consensus/valid-until`.

## Scope and Threat Model

| Field | Value |
|---|---|
| Component | `Kicksecure/sdwdate` `3:29.6-1` / `main` (`3587cf4`: `sdwdate/sdwdate.py:338-374`, `sdwdate/timesanitycheck.py:26-76`) |
| Configuration | Default `sys-whonix` and `anon-whonix` in Qubes OS 4.3.2 (and `dom0`/AppVMs if `clockvm` is set to `sys-whonix`) |
| Attacker | 2 colluding or compromised `.onion` HTTP servers selected across 2 of `sdwdate`'s 3 pools in a fetch round |
| Boundary & Impact | Remote `.onion` servers -> persistent `sys-whonix` `/rw/bind-dirs/var/lib/sdwdate` clock floor: ~10-hour time-sync DoS across reboots and +8h forward clock jump past `consensus/valid-until` |
| Evidence Tier | Executed against real `sdwdate` Python modules (`timesanitycheck.py`, `sdwdate.py`) and `minimum-unixtime-show` logic |

## Maintainer-View Fix

Clamp the timestamp persisted by `time_replay_protection_file_write()` to Tor's authority-signed `consensus/valid-after` when available (and never overwrite `time-replay-protection-utc-unixtime` with a smaller value than already recorded). Runtime clock adjustment during a genuine consensus gap still works, while unauthenticated `.onion` HTTP `Date` headers can never ratchet the persistent replay-protection floor ahead of real UTC.

## Verification Output

### Pre-fix
```text
$ python3 test_f07.py sdwdate
[FAIL] T1_colluding_grace_does_not_lockout_honest_servers: persisted_floor=1765587000 (ahead of real_utc by 35400s); honest server rejected with static_status='slow'
[PASS] T2_regression_normal_replay_floor_advances: floor advanced 1765544400 -> 1765551720
TOTAL_FAILURES=1
EXIT_CODE=1
```

### Post-fix
```text
$ python3 test_f07.py sdwdate
[PASS] T1_colluding_grace_does_not_lockout_honest_servers: persisted_floor=1765548000 <= valid_after=1765548000, honest server accepted
[PASS] T2_regression_normal_replay_floor_advances: floor advanced 1765544400 -> 1765548000
TOTAL_FAILURES=0
EXIT_CODE=0
```
