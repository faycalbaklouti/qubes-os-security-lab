# qubes-core-admin#1006: why a raised `maxmem` reaches the qube later with the PR

With the pull request, the first balance after dom0 raised a qube's maximum memory applied the new maximum at once in all 8 traced raises. The delay comes before that balance: qmemman has no watch on `memory/hotplug-max`, so a raise waits for the next `meminfo` update of some qube, and with the PR those updates are much rarer. This bare-metal record on Qubes OS 4.3.2 explains the slower raise that the [end-to-end record](../QubesOS__qubes-core-admin__1006/README.md) measured, at tracker commit `8cedad9`. There a raise took 0.3 to 0.4 s on `main`, and 2.3 to 2.5 s with the PR. The raw logs are in [`raw/logs/`](raw/logs/) and [`raw/logs-nochurn/`](raw/logs-nochurn/).

The pull request is [QubesOS/qubes-core-admin#1006](https://github.com/QubesOS/qubes-core-admin/pull/1006), head `8b194aea`, merge base `e27c86b6`. Its text was changed on 12 December 2026 to say that such balances are not postponed, instead of promising immediate handling. The audit withdrew the pull request on 16 December 2026 for other reasons, which the [withdrawal record](../QubesOS__qubes-core-admin__1006-withdraw/README.md) lists.

## Result

qmemman only runs a balance when some qube writes `memory/meminfo`, or when a VM start ends. That is the same on `main`. On `main` each balance re-targets every qube, and the ballooning that follows makes the qubes post new `meminfo` values, which start the next balance. With the test qubes idle, `main` still saw 15.7 to 16.5 `meminfo` updates per second, against 0.8 to 1.6 with the PR. So on `main` the wait for the next update is about 0.1 s on average. In the windows of the end-to-end record below it was 0.090 s and 0.126 s, and the longest gaps were 2.789 s and 4.153 s.

The PR cuts this loop. `meminfo` updates then fell to 0.8 to 3.2 per second in this record. In the two PR windows of the end-to-end record they fell to 1.1 and 0.1 per second. In those two windows, the expected wait from a random moment to the next update was 2.7 s and 17 s. No VM start and no qmemman warning was logged at either raise there.

So the slower raise is expected behaviour of the PR, not a bug in `is_balance_req_for_raised_max()`.

The 240 s `meminfo` rates of the end-to-end record ([`raw/logs/L1-meminfo-rate.txt`](raw/logs/L1-meminfo-rate.txt), lines 2 to 5):

```text
base1  main events  3750  per s  15.6  gap p50 0.043 p90 0.137 max  2.789 s  mean wait from a random instant to the next event 0.090 s
new2   PR   events   259  per s   1.1  gap p50 0.268 p90 1.783 max 17.565 s  mean wait from a random instant to the next event 2.725 s
base3  main events  3350  per s  14.0  gap p50 0.047 p90 0.152 max  4.153 s  mean wait from a random instant to the next event 0.126 s
new4   PR   events    33  per s   0.1  gap p50 2.881 p90 13.230 max 77.894 s  mean wait from a random instant to the next event 17.118 s
```

## The raises

Each package ran in two arms, base, new, base, new, with two raises per arm. In the analysis files the arms are `base1` and `base3` for `main`, and `new2` and `new4` for the PR. `a` and `b` are the two raises.

| Time until the target passed the old maximum, 4 raises each | With load | Idle |
|---|---|---|
| `main` | 0.38 to 0.84 s | 0.38 to 0.43 s |
| PR | 0.64 to 1.99 s | 0.57 to 2.40 s |

With load means that three qubes allocate and free 85 MiB every second ([`raw/logs/`](raw/logs/)). Idle means that those three qubes don't ([`raw/logs-nochurn/`](raw/logs-nochurn/)). [`raw/analyze.py`](raw/analyze.py) builds these files from the XenStore records `rec-*.txt` and the qmemman journals `journal-*.txt`:

With load, [`raw/logs/analysis.txt`](raw/logs/analysis.txt):

```text
tag       hp_write   next_mi   1st_bal lock_wait   target>     mi/s  first balance decision
base1-a      0.000    +0.002    +0.416         -    +0.416     14.7  not significant
base1-b      0.000    +0.042    +0.511         -    +0.841     12.8  urgent (below pref)
new2-a       0.000    +0.509    +0.509         -    +0.840      0.8  urgent (below pref)
new2-b       0.000    +0.838    +1.661      1.66    +1.989      3.2  urgent (below pref)
base3-a      0.000    +0.159    +0.266         -    +0.597     16.3  urgent (below pref)
base3-b      0.000    +0.010    +0.058         -    +0.379      6.1  urgent (below pref)
new4-a       0.000    +0.431    +0.431         -    +0.752      0.8  urgent (below pref)
new4-b       0.000    +0.187    +0.187         -    +0.641      3.0  urgent (below pref)
```

Idle, [`raw/logs-nochurn/analysis.txt`](raw/logs-nochurn/analysis.txt):

```text
tag       hp_write   next_mi   1st_bal lock_wait   target>     mi/s  first balance decision
base1-a      0.000    +0.152    +0.064         -    +0.402     16.5  urgent (below pref)
base1-b      0.000    +0.002    +0.013         -    +0.434     15.9  urgent (below pref)
new2-a       0.000    +0.235    +0.235         -    +0.572      0.8  urgent (below pref)
new2-b       0.000    +0.541    +0.979         -    +1.306      1.6  urgent (below pref)
base3-a      0.000    +0.047    +0.066         -    +0.386     15.9  urgent (below pref)
base3-b      0.000    +0.017    +0.054         -    +0.377     15.7  urgent (below pref)
new4-a       0.000    +1.779    +2.080      2.08    +2.403      0.8  urgent (below pref)
new4-b       0.000    +0.723    +0.724         -    +1.059      0.8  urgent (below pref)
```

| Column | Meaning |
|---|---|
| `hp_write` | time zero: when the recorder saw dom0's write of `memory/hotplug-max` |
| `next_mi` | the next `memory/meminfo` event of any qube |
| `1st_bal` | the first `do_balance()` that qmemman logged after it |
| `lock_wait` | how long a VM start held qmemman's lock during the raise |
| `target>` | when the raised qube's `memory/target` passed the old maximum |
| `mi/s` | `meminfo` events per second in the 10 s before the raise |

On `main` a balance that is already running can pick up the new maximum, so the first balance can come before the next `meminfo`. After the first balance, qmemman waits up to 0.5 s for donors to give memory back before it raises the target of m4. That wait is the same on both versions. Every first balance with the PR logged `dom <m4> is below pref, allowing balance` and asked for 4000 MiB for m4 (`mem-set domain ... to 4194304000`).

In three PR raises another test started a qube on the same host during the raise: 2b with load, and 2b and 4a idle. qmemman holds `GLOBAL_LOCK` from `do_balloon()` until qubesd disconnects, which blocks balances on both versions. For 2b idle the column shows `-`, because `analyze.py` only looks for VM starts from 0.5 s before the raise. Its journal has `do_balloon` 1.05 s before the write of `memory/hotplug-max`, and `client disconnected, resuming membalance` 0.977 s after it ([`raw/logs-nochurn/journal-new2-b.txt`](raw/logs-nochurn/journal-new2-b.txt), lines 119 and 167).

<details><summary>Key journal lines of raise 2b with load (PR), with times from the raise command</summary>

```text
+0.054 qmemman.systemstate do_balloon(mem_size=430047232)          <- another lane's qube starting
+1.926 qmemman.daemon.reqhandler client disconnected, resuming membalance
+1.930 qmemman.systemstate do_balance()                             <- triggered by a meminfo update
+1.932 qmemman.systemstate dom 1683 is below pref, allowing balance <- m4, not postponed
+2.257 qmemman.systemstate mem-set domain 1683 to 4194304000
```

</details>

## How it was run

The runs were on a bare-metal Qubes OS 4.3.2 host with Xen 4.19.6 and dom0 kernel 6.18.64, with KSM off in dom0 and the boot_id `2b9452b8-8c8e-474c-81a2-e988c10e27da`. The whole `main` qubes-core-dom0 was built as RPMs, and `e27c86b6` and `8b194aea` alternated. qmemman had `log-level = 10` for the run. Afterwards the stock 4.3.53 RPM and `/etc/qubes/qmemman.conf` were restored, and `rpm -V` was clean apart from the pre-existing `/var/run/qubes` mode note ([`raw/logs/run.log`](raw/logs/run.log), line 63).

Four throwaway qubes had 400 MiB, and m4 had `maxmem` 2000. A holder in m4 took 1900 MiB, then dom0 ran `qvm-prefs m4 maxmem 4000`. `rec.py` records the XenStore events under `/local/domain/*/memory`.

## Possible follow-up, not part of #1006

A XenStore watch on `memory/hotplug-max` in `XSWatcher` would make qmemman react to a raise without waiting for a `meminfo` update, on `main` too. dom0 writes that key and the qube can't, so the watch adds no input that a qube controls. It isn't needed for this PR and isn't implemented here.

## Files

| File | What it holds |
|---|---|
| [raw/run.sh](raw/run.sh), [raw/setup.sh](raw/setup.sh) | the run, inside `flock /root/e2e/LOCK`, with `SWAP.log` entries and the restore with `rpm -V` |
| [raw/rec.py](raw/rec.py), [raw/raise.py](raw/raise.py), [raw/churn.py](raw/churn.py), [raw/hold.py](raw/hold.py) | the recorder and the load, the same as in the end-to-end record |
| [raw/analyze.py](raw/analyze.py) | builds the analysis files from `rec-*.txt` and `journal-*.txt` |
| [raw/logs/](raw/logs/), [raw/logs-nochurn/](raw/logs-nochurn/) | `run.log`, `analysis.txt`, the XenStore records `rec-*.txt` and the qmemman debug journals `journal-*.txt` (`journalctl -o short-monotonic`, the same clock as `rec.py`), and `L1-meminfo-rate.txt` |

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
