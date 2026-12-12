# core-admin#1006: why a raised `maxmem` reaches the qube later with the PR

PR: https://github.com/QubesOS/qubes-core-admin/pull/1006 (head `8b194aea`, merge base `e27c86b6`).
Follow-up to the end-to-end record at tracker `8cedad9` (`proofs/QubesOS__qubes-core-admin__1006/`), where raising a
running qube's `maxmem` from 2000 to 4000 MiB reached `memory/target` after 0.3-0.4 s on `main` and after
2.3-2.5 s with the PR.

## Result

The raised-maximum rule works: in every traced raise with the PR (8 of 8), the first balance that ran after dom0
wrote the new `memory/hotplug-max` applied the new maximum at once. None was postponed.

The delay comes before that balance. qmemman has no watch on `memory/hotplug-max`; it only runs a balance when some
qube writes `memory/meminfo` (or a VM start ends). That is the same on `main`. On `main`, each balance re-targets
every qube, and the ballooning that follows makes the qubes post new `meminfo` values, which start the next balance.
That loop alone gives about 16 `meminfo` updates per second, even with every test qube idle. So on `main` an update
arrives within about 0.1 s of any change. The PR cuts this loop (that is its purpose), so only real usage changes
remain: 0.8-3 updates per second here, 0.1-1.1 per second in the `8cedad9` run. A raise now waits for the next real
`meminfo` update.

The `8cedad9` run fits this: its PR windows had 1.1 and 0.1 `meminfo` updates per second, an expected wait of 2.7 s
and 17 s from a random moment to the next update. No VM start or qmemman warning was logged at either raise.

Verdict: expected behaviour of the PR, not a bug in `is_balance_req_for_raised_max()`. The PR text should say
"not postponed" rather than "at once".

## Runs (this record)

Bare-metal Qubes OS 4.3.2 host (Xen 4.19.6, dom0 kernel 6.18.64, KSM off in dom0, boot_id
`2b9452b8-8c8e-474c-81a2-e988c10e27da`), whole `main` qubes-core-dom0 built as RPMs, `e27c86b6` and `8b194aea`
alternating (base, new, base, new), qmemman `log-level = 10` for the run, stock 4.3.53 RPM and
`/etc/qubes/qmemman.conf` restored afterwards (`rpm -V` clean). Four throwaway qubes (400 MiB, m4 `maxmem` 2000):
m4 holds 1900 MiB, then `qvm-prefs m4 maxmem 4000`. Two raises per arm. `rec.py` logs every xenstore write under
`/local/domain/*/memory`; times below are from dom0's `memory/hotplug-max` write.

With three qubes allocating and freeing 85 MiB every second (`logs/`):

| raise | next `meminfo` (any qube) | first balance | `memory/target` > old max | `meminfo`/s before |
|---|---|---|---|---|
| main 1a | +0.002 s | +0.416 s | +0.416 s | 14.7 |
| main 1b | +0.042 s | +0.511 s | +0.841 s | 12.8 |
| main 3a | +0.159 s | +0.266 s | +0.597 s | 16.3 |
| main 3b | +0.010 s | +0.058 s | +0.379 s | 6.1 |
| PR 2a | +0.509 s | +0.509 s | +0.840 s | 0.8 |
| PR 2b | +0.838 s | +1.661 s (VM start held the lock) | +1.989 s | 3.2 |
| PR 4a | +0.431 s | +0.431 s | +0.752 s | 0.8 |
| PR 4b | +0.187 s | +0.187 s | +0.641 s | 3.0 |

With the three other qubes idle (`logs-nochurn/`):

| raise | next `meminfo` (any qube) | first balance | `memory/target` > old max | `meminfo`/s before |
|---|---|---|---|---|
| main 1a | +0.152 s | +0.064 s | +0.402 s | 16.5 |
| main 1b | +0.002 s | +0.013 s | +0.434 s | 15.9 |
| main 3a | +0.047 s | +0.066 s | +0.386 s | 15.9 |
| main 3b | +0.017 s | +0.054 s | +0.377 s | 15.7 |
| PR 2a | +0.235 s | +0.235 s | +0.572 s | 0.8 |
| PR 2b | +0.541 s | +0.979 s (VM start held the lock) | +1.306 s | 1.6 |
| PR 4a | +1.779 s | +2.080 s (VM start held the lock) | +2.403 s | 0.8 |
| PR 4b | +0.723 s | +0.724 s | +1.059 s | 0.8 |

"First balance" is the first `do_balance()` logged after the write (on `main` a balance already running can pick up
the new maximum, so it can come before the next `meminfo`). After it, the balance waits up to 0.5 s for donors to
give memory back before raising m4's target; that wait is the same on both versions. Every PR first balance logged
`dom <m4> is below pref, allowing balance` and set m4 to 4000 MiB. "VM start held the lock": another lane started a
qube on the shared host during the raise; qmemman holds `GLOBAL_LOCK` from `do_balloon()` until qubesd disconnects,
which blocks balances on both versions.

The 240 s `meminfo` rates of the `8cedad9` run (`logs/L1-meminfo-rate.txt`):

```
base1  main events  3750  per s  15.6  gap p50 0.043 p90 0.137 max  2.789 s  mean wait from a random instant to the next event 0.090 s
new2   PR   events   259  per s   1.1  gap p50 0.268 p90 1.783 max 17.565 s  mean wait from a random instant to the next event 2.725 s
base3  main events  3350  per s  14.0  gap p50 0.047 p90 0.152 max  4.153 s  mean wait from a random instant to the next event 0.126 s
new4   PR   events    33  per s   0.1  gap p50 2.881 p90 13.230 max 77.894 s  mean wait from a random instant to the next event 17.118 s
```

## Key journal lines (PR, raise 2b, times from the raise command)

```
+0.054 qmemman.systemstate do_balloon(mem_size=430047232)          <- another lane's qube starting
+1.926 qmemman.daemon.reqhandler client disconnected, resuming membalance
+1.930 qmemman.systemstate do_balance()                             <- triggered by a meminfo update
+1.932 qmemman.systemstate dom 1683 is below pref, allowing balance <- m4, not postponed
+2.257 qmemman.systemstate mem-set domain 1683 to 4194304000
```

## Possible follow-up (not part of #1006)

A xenstore watch on `memory/hotplug-max` in `XSWatcher` would make qmemman react to a raise without waiting for a
`meminfo` update, on `main` too. dom0 writes that key and the qube can't, so the watch adds no input a qube controls.
It isn't needed for this PR and isn't implemented here.

## Files

- `raw/run.sh`, `raw/setup.sh`: the run (inside `flock /root/e2e/LOCK`, `SWAP.log` entries, restore with `rpm -V`).
- `raw/rec.py`, `raw/raise.py`, `raw/churn.py`, `raw/hold.py`: recorder and load (same as `8cedad9`).
- `raw/analyze.py`: builds the tables from `rec-*.txt` and `journal-*.txt`.
- `raw/logs/`, `raw/logs-nochurn/`: `run.log`, `analysis.txt`, xenstore records `rec-*.txt`, qmemman debug journals
  `journal-*.txt` (`journalctl -o short-monotonic`, same clock as `rec.py`), and `L1-meminfo-rate.txt`.
