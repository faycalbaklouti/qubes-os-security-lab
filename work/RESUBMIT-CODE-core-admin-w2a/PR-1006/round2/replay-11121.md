# Model replay of the QubesOS/qubes-issues#11121 log (not a live test)

Evidence tier: model. The 661 `memory/meminfo` reports of the 82 s in marmarek's `qmemman2.log` (attached to the
issue on 4 Nov, recorded on qubes-core-dom0 4.3.53) are fed, with their recorded times, into qmemman's own
`SystemState` and `XSWatcher` code running against a simulated Xen (`sim.py` from our earlier performance review:
fake `xc`/`xs`, a simulated clock, guests that follow their target at 1000 MiB/s or at once). The decisions come
from the real code; balloon speed and processing cost are modelled.

Code under replay: `qubes/qmemman/systemstate.py` of v4.3.53, and the same file with this revision's diff applied
(`patch` applied all 7 hunks, the `del_domain()` one with fuzz 2 because 4.3.53 has no reboot reservation). The
interval constant was set to each value in turn.

| code | interval | balloon model | balances applied | target writes | writes of an unchanged target | balances stopped by a slow donor | qube-seconds more than 15 MiB below preferred memory | lock held |
|---|---|---|---|---|---|---|---|---|
| stock 4.3.53 | - | 1000 MiB/s | 337 | 2696 | 1274 | 0 | 0.0 | 82% |
| stock 4.3.53 | - | instant | 356 | 2848 | 1341 | 0 | 0.0 | 37% |
| 4.3.53 + this change | 1 s | 1000 MiB/s | 66 | 508 | 233 | 31 | 0.0 | 44% |
| 4.3.53 + this change | 1 s | instant | 66 | 528 | 244 | 0 | 0.0 | 10% |
| 4.3.53 + this change | 2 s | 1000 MiB/s | 35 | 266 | 124 | 17 | 0.0 | 23% |
| 4.3.53 + this change | 2 s | instant | 35 | 280 | 133 | 0 | 0.0 | 5% |
| 4.3.53 + this change | 3 s | 1000 MiB/s | 25 | 192 | 80 | 6 | 0.0 | 10% |
| 4.3.53 + this change | 3 s | instant | 25 | 200 | 85 | 0 | 0.0 | 5% |
| 4.3.53 + this change | 5 s | 1000 MiB/s | 14 | 106 | 46 | 7 | 0.0 | 12% |
| 4.3.53 + this change | 5 s | instant | 14 | 112 | 50 | 0 | 0.0 | 3% |
| 4.3.53 + this change | 10 s | 1000 MiB/s | 8 | 64 | 26 | 0 | 0.0 | 5% |
| 4.3.53 + this change | 10 s | instant | 8 | 64 | 26 | 0 | 0.0 | 3% |

events replayed: 661.0 span: 82.3 s

Reading: with stock code qmemman applied 337 balances in 82 s and held its lock 82% of the time. With the change
the count falls with the interval; no qube was more than 15 MiB below its preferred memory in any run. A balance
"stopped by a slow donor" is one where `do_balance()` gave up waiting 0.5 s for a qube to release memory and
handed out what was free; this happens with the 1000 MiB/s model because one balance now moves more memory, and
not with instant ballooning. The share of such balances does not fall steadily with the interval (1 s: 31 of 66,
3 s: 6 of 25, 5 s: 7 of 14, 10 s: 0 of 8), so the model gives no reason to prefer 3 s over 5 s. 5 s is kept.

Files (sha256):

```
2694ab8b837045a038716bbc3dca8ce84f60a12da1cb95104fecd6f153417d2e  sim/variants/base/systemstate.py
4529b5b78deed7307353a15d8d44fb97d7e8d617f1a4a155147ac02e9572515e  sim/variants/B/systemstate.py
11963e2cf1a4c0bdc2d3e1293a3b7bcadf6a0a7a47955e730ab6b1c85edf8947  sim/qmemman2.log
6e485c1f229c3913d303ec426a3f2db213190ce08a15be9197775b218a644bb2  sim/sim.py
515b32badcc62c17f8ab4f9de172e3e190f3fb56ea0b2ac091b6683d37633d0e  sim/replay_b.py
695d869058dcf41c2fdc675ef35410d583c586ebb1fb15d4a07cc8aa78888e6c  sim/logparse.py
```
