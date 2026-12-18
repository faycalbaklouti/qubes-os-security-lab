# qubes-core-admin#1006: qmemman re-balances on nearly every meminfo update (withdrawn)

With the pull request, dom0's memory balancer ran far fewer balances on bare-metal Qubes OS 4.3.2. With three qubes that change their memory use by 85 MiB once a second, qmemman on `main` rebalanced about 1900 times per 240 s, and the pull request cut that to 85 and 22. The trade-off: a raised maximum memory reached a running qube's target in 2.3 to 2.5 s instead of 0.3 to 0.4 s. The run was on 12 December 2026 from 13:56 to 14:20 UTC, and its log is [`raw/run-1006.log`](raw/run-1006.log).

The pull request is [QubesOS/qubes-core-admin#1006](https://github.com/QubesOS/qubes-core-admin/pull/1006), "qmemman: do not re-balance surplus on every meminfo update". At the time of the test it was titled "perf(qmemman): do not re-balance surplus on every meminfo update". This record tested its head `8b194aea68299f6d2bf55f207056e5f8ec62d998`, with 2 commits, tests and then the change, as asked in review, on the base `main`. On 16 December 2026 the audit [closed the pull request without merging it](https://github.com/QubesOS/qubes-core-admin/pull/1006#issuecomment-7770035908). Each review of a local rework had found another case where the change leaves a memory target wrong that `main` corrects on the next update, so the approach needs a design discussion first. The [withdrawal record](../QubesOS__qubes-core-admin__1006-withdraw/README.md) lists those cases.

## Result

Base is `main` at `e27c86b6`, and the PR head is `8b194aea`.

| | Base | PR head |
|---|---|---|
| balances per 240 s | 1902, 1803 | 85, 22 |
| `memory/target` events per 240 s | 21119, 20243 | 581, 168 |
| qmemman "too small" log lines | 233, 269 | 10, 1 |
| tracebacks | 0, 0 | 0, 0 |
| raised maximum: target above 2000 MiB after | 0.32 s, 0.39 s | 2.49 s, 2.28 s |

Each cell shows two 240 s windows, one per arm for each package. A balance is a burst of `memory/target` events less than 50 ms apart. The "too small" lines are qmemman's "Xen free ... too small" messages in each window. The first PR head, `221dc04d`, ran only the raised-maximum case, once: its target was above 2000 MiB after 1.64 s. In every arm m4 then reached a target of 3984 MiB, and the holder in m4 kept its 1856 MiB.

The core windows, lines 14 to 15, 31 to 32, 48 to 49 and 65 to 66 of [`raw/run-1006.log`](raw/run-1006.log):

```text
[14:01:09] [base] core window: window 240 s: memory/target writes=21119 balances(bursts of writes)=1902 domains written=12
[14:01:09] [base] qmemman journal lines in window: 235; tracebacks: 0; 'too small' errors: 233
[14:06:46] [new] core window: window 240 s: memory/target writes=581 balances(bursts of writes)=85 domains written=17
[14:06:46] [new] qmemman journal lines in window: 10; tracebacks: 0; 'too small' errors: 10
[14:12:22] [base] core window: window 240 s: memory/target writes=20243 balances(bursts of writes)=1803 domains written=12
[14:12:22] [base] qmemman journal lines in window: 269; tracebacks: 0; 'too small' errors: 269
[14:17:59] [new] core window: window 240 s: memory/target writes=168 balances(bursts of writes)=22 domains written=12
[14:17:59] [new] qmemman journal lines in window: 1; tracebacks: 0; 'too small' errors: 1
```

<details><summary>The raised maximum in the five arms: the time until the target passed the old maximum</summary>

Lines 17 to 18, 34 to 35, 51 to 52, 68 to 69 and 83 to 84 of [`raw/run-1006.log`](raw/run-1006.log), in the order base, new, base, new, old:

```text
      e2e-l1-m4 xid=1521 maxmem 2000 -> 4000; before: target=1984 MiB hotplug-max=2000 MiB
      qvm-prefs returned after 0.14 s; hotplug-max raised at 0.14 s; target above old maxmem at 0.32 s; target now 3984 MiB
      e2e-l1-m4 xid=1527 maxmem 2000 -> 4000; before: target=1984 MiB hotplug-max=2000 MiB
      qvm-prefs returned after 0.13 s; hotplug-max raised at 0.13 s; target above old maxmem at 2.49 s; target now 3984 MiB
      e2e-l1-m4 xid=1536 maxmem 2000 -> 4000; before: target=1984 MiB hotplug-max=2000 MiB
      qvm-prefs returned after 0.14 s; hotplug-max raised at 0.14 s; target above old maxmem at 0.39 s; target now 3984 MiB
      e2e-l1-m4 xid=1540 maxmem 2000 -> 4000; before: target=1984 MiB hotplug-max=2000 MiB
      qvm-prefs returned after 0.14 s; hotplug-max raised at 0.14 s; target above old maxmem at 2.28 s; target now 3984 MiB
      e2e-l1-m4 xid=1546 maxmem 2000 -> 4000; before: target=1984 MiB hotplug-max=2000 MiB
      qvm-prefs returned after 0.14 s; hotplug-max raised at 0.14 s; target above old maxmem at 1.64 s; target now 3984 MiB
```

</details>

## The slower raise

The commit `8b194aea` adds `is_balance_req_for_raised_max()`, so that a balance that uses a maximum raised by dom0 is not postponed. Both measured delays fell within the 5 s interval, but the PR did not apply the raise immediately. This run didn't trace the cause, because qmemman logs at INFO level and the decision about a raised maximum is logged at DEBUG. The [follow-up record](../QubesOS__qubes-core-admin__1006-maxmem-latency/README.md) measured where the time goes. On 12 December 2026 the text of the pull request was changed to say that such balances are not postponed, instead of promising immediate handling.

## How it was tested

The run was live, on bare metal, with KSM off in dom0 (`/sys/kernel/mm/ksm/run` = 0), and Xen does no page sharing. The whole `main` qubes-core-dom0 package was installed, built as RPMs. Base is `main` `e27c86b6`, the merge base, and new is the PR head. Old is the first PR head `221dc04d`, tested on 10 December and here only for the raised-maximum case. qmemman was restarted with each package. Other tests used the same machine, and 13 qubes were running in every window.

Four throwaway qubes had `memory` 400 MiB and `maxmem` 4000 MiB, except m4, which had `maxmem` 2000 MiB. In m1 to m3, [`raw/churn.py`](raw/churn.py) allocates and frees 85 MiB every second, and the log checks that it runs in each window. The arms ran in the order base, new, base, new, old ([`raw/run-1006.sh`](raw/run-1006.sh)).

1. Core window: after 30 s of warm-up, `rec.py` records the XenStore watch events under `/local/domain/*/memory` for 240 s. [`raw/count.py`](raw/count.py) counts the events on `memory/target`, which its output calls writes, and the balances.
2. Raised maximum: [`raw/hold.py`](raw/hold.py) in m4 asks for 1900 MiB in 64 MiB chunks, which is 1856 MiB, near the 2000 MiB maximum. dom0 then runs `qvm-prefs m4 maxmem 4000` while the churn goes on, and [`raw/raise.py`](raw/raise.py) polls the `memory/target` of m4 every 20 ms until it is above 2000 MiB.

After the run the stock package was installed again, and `rpm -V qubes-core-dom0` was clean apart from the pre-existing `/var/run/qubes` mode note (lines 92 and 93 of the log).

| Item | Version |
|---|---|
| Machine | bare-metal Qubes OS 4.3.2 test machine, 32 GiB |
| Xen | 4.19.6 |
| dom0 kernel | 6.18.64-1.qubes.fc41 |
| `qubes-core-dom0`, outside the test | 4.3.53-1.fc41, stock |
| `python3-qubesadmin`, `qubes-core-admin-client` | 4.3.36 |
| `qubes-core-qrexec-dom0` | 4.3.15 |
| Test qubes | based on fedora-44-xfce |

In the log the test qubes have a lab prefix before m1 to m4.

## Not covered

- Memory pressure, with qubes that need more than the host has, suspend and resume, and preloaded disposables were not run again on this head. The earlier bare-metal run covered them for `221dc04d`.
- Each arm had one window, and each package two arms, on a shared machine.

## Files

| File | What it holds |
|---|---|
| [raw/run-1006.log](raw/run-1006.log) | the run |
| [raw/1006/](raw/1006/) | the XenStore traces `rec-*.txt` and the qmemman journals of each arm |
| [raw/run-1006-try1-nochurn.log](raw/run-1006-try1-nochurn.log) | an earlier attempt in which the churn processes did not start, kept for completeness |
| [raw/run-1006.sh](raw/run-1006.sh), [raw/count.py](raw/count.py), [raw/raise.py](raw/raise.py), [raw/hold.py](raw/hold.py), [raw/churn.py](raw/churn.py) | the scripts |
| [traces.md](traces.md), [traces/](traces/) | the run as folds, and the same steps as separate text files |
| [tested-paragraph.md](tested-paragraph.md) | the test summary written for the PR description |

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
