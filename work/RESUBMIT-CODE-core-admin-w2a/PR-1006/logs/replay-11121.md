# Model replay of the QubesOS/qubes-issues#11121 log (not a live test)

Evidence tier: model. The 661 `memory/meminfo` reports of the 82 s in marmarek's `qmemman2.log` (attached to the
issue on 4 Nov, recorded on qubes-core-dom0 4.3.53) are fed, with their recorded times, into qmemman's own
`SystemState` and `XSWatcher` code running against a simulated Xen (`sim.py` from our earlier performance review:
fake `xc`/`xs`, a simulated clock, guests that follow their target at 1000 MiB/s or at once). The decisions come
from the real code; balloon speed and processing cost are modelled.

Code under replay: `qubes/qmemman/systemstate.py` of v4.3.53, and the same file with the two commits of this
revision cherry-picked onto v4.3.53 (650fe6ac, the file that is in the tested package). The interval constant was
set to each value in turn. The simulated monotonic clock starts at 1000 s: a host's clock counts from boot and is
far past the interval when qmemman runs (18 s at the service's first start on both of our bare-metal hosts). With
a clock that starts at zero, the change skips the one surplus balance of the first 5 seconds, and each count
below is lower by one.

| code | interval | balloon model | balances applied | target writes | writes of an unchanged target | balances stopped by a slow donor | qube-seconds more than 15 MiB below preferred memory | lock held |
|---|---|---|---|---|---|---|---|---|
| stock 4.3.53 | - | 1000 MiB/s | 337 | 2696 | 1274 | 0 | 0.0 | 82% |
| stock 4.3.53 | - | instant | 356 | 2848 | 1341 | 0 | 0.0 | 37% |
| 4.3.53 + this change | 1 s | 1000 MiB/s | 67 | 516 | 237 | 31 | 0.0 | 44% |
| 4.3.53 + this change | 1 s | instant | 67 | 536 | 248 | 0 | 0.0 | 10% |
| 4.3.53 + this change | 2 s | 1000 MiB/s | 36 | 274 | 129 | 16 | 0.0 | 23% |
| 4.3.53 + this change | 2 s | instant | 36 | 288 | 138 | 0 | 0.0 | 5% |
| 4.3.53 + this change | 3 s | 1000 MiB/s | 26 | 200 | 84 | 6 | 0.0 | 10% |
| 4.3.53 + this change | 3 s | instant | 26 | 208 | 89 | 0 | 0.0 | 5% |
| 4.3.53 + this change | 5 s | 1000 MiB/s | 15 | 114 | 50 | 8 | 0.0 | 12% |
| 4.3.53 + this change | 5 s | instant | 15 | 120 | 54 | 0 | 0.0 | 3% |
| 4.3.53 + this change | 10 s | 1000 MiB/s | 9 | 72 | 30 | 0 | 0.0 | 5% |
| 4.3.53 + this change | 10 s | instant | 9 | 72 | 30 | 0 | 0.0 | 3% |

events replayed: 661, span: 82.3 s

Reading: with stock code qmemman applied 337 balances in 82 s and held its lock 82% of the time. With the change
the count falls with the interval; no qube was more than 15 MiB below its preferred memory in any run. A balance
"stopped by a slow donor" is one where `do_balance()` gave up waiting 0.5 s for a qube to release memory and
handed out what was free; this happens with the 1000 MiB/s model because one balance now moves more memory, and
not with instant ballooning. The share of such balances does not fall steadily with the interval (1 s: 31 of 67,
3 s: 6 of 26, 5 s: 8 of 15, 10 s: 0 of 9), so the model gives no reason to prefer 3 s over 5 s. 5 s is kept.

Files (sha256):

```
2694ab8b837045a038716bbc3dca8ce84f60a12da1cb95104fecd6f153417d2e  sim/variants/base/systemstate.py
bc4f6178590551c7a531e29075512f5187c039c51fa7980d713228ddec39e504  sim/variants/B/systemstate.py
11963e2cf1a4c0bdc2d3e1293a3b7bcadf6a0a7a47955e730ab6b1c85edf8947  sim/qmemman2.log
6e485c1f229c3913d303ec426a3f2db213190ce08a15be9197775b218a644bb2  sim/sim.py
fcc1eb4afbb3521194e6d249f6822ad30294db031b83b0969f4393478c8b65a8  sim/replay_b.py
695d869058dcf41c2fdc675ef35410d583c586ebb1fb15d4a07cc8aa78888e6c  sim/logparse.py
```
