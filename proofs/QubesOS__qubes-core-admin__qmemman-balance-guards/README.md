# qmemman: a stuck balance, a domain that exits early, and a domain at its mem_max (tracker only)

Code analysis found three reliability bugs in qmemman, the memory balancer of dom0. No open user report matches them, so they stay in this tracker, rated `[bug:low]`. They are no security issue under the Qubes threat model: they can deny memory or service, and they skew the memory accounting. A harness reproduces all three upstream and confirms the fixes. The log is [pytest-before-after-and-upstream.txt](pytest-before-after-and-upstream.txt).

## Result

The patch is [fix.patch](fix.patch), and the base is upstream `d6f47cb4`.

1. Stuck donor when `get_free_xen_mem() < 50 MiB`. On stock, the dom0 acceptor shrunk to `1016956201` bytes (`< 1500 MiB`). With the patch, dom0 never shrunk below `mem_actual` (`PASS`).
2. Short-lived domain exits before `refresh_mem_actual()` sets `mem_actual`. On stock, an `AssertionError` at `systemstate.py:169`. With the patch, the domain is skipped cleanly (`PASS`).
3. Domain at exact `target == dom.mem_max` in `balance_when_enough_mem()`. On stock, it is counted in `acceptors_count`, stranding half of `mem_left`. With the patch, it is excluded via `target >= dom.mem_max` (`PASS`). And `7/7` upstream `qubes/tests/qmemman.py` pass.

## How it was tested

The base is upstream `main` at `d6f47cb426bfe65aff8cc444d37cde7e147d5c3d`. The bugs were also still present in QubesOS/qubes-core-admin#1006, a qmemman pull request of this audit that was open then. It was closed without a merge on 16 Dec 2026.

A pytest harness ran in a Fedora 41 container against the upstream `systemstate.py` and `algo.py` of qmemman. The upstream tests in `qubes/tests/qmemman.py` ran too. No live bare-metal test ran. The nested test systems run with KSM on at the KVM host, which makes them unsuitable for runs that measure memory accounting.

## Files

- [pytest-before-after-and-upstream.txt](pytest-before-after-and-upstream.txt): the three checks on the stock code and with the patch, and the upstream qmemman tests.
- [fix.patch](fix.patch): the patch.

Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier steps by models this record does not name.

Written with AI assistance.
