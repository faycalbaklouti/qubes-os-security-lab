# EXP-U17-06: `qmemman` shrinks acceptors (`dom0`) below `mem_actual` on stuck-donor fallback, crashes on dying uninitialized domains, and miscounts `target == mem_max` acceptors

Three memory-balancing and state-lifecycle bugs in `qubes/qmemman/systemstate.py` and `qubes/qmemman/algo.py` affect `qmemmand` under low Xen free memory or rapid domain teardown:
1. When a donor fails to balloon down within 5 retries and `get_free_xen_mem() < XEN_FREE_MEM_LEFT` (`50 MiB`), `SystemState.do_balance()` (`systemstate.py:539-544`) sets the current acceptor (starting with `dom0`) to `get_free_xen_mem() + dom.mem_actual - XEN_FREE_MEM_LEFT`, shrinking the acceptor below `dom.mem_actual` (and sleeping on donors before shrinking them when `get_free_xen_mem()` is negative).
2. When a short-lived domain added to `dom_dict` writes `memory/meminfo` and exits before `refresh_mem_actual()` sees it in `xc.domain_getinfo()`, `dom.mem_actual` and `dom.mem_max` remain `None`, crashing `do_balance()` with `AssertionError` at `systemstate.py:169`.
3. In `algo.balance_when_enough_mem()` (`algo.py:132`), `if target > dom.mem_max:` (instead of `>=`) counts domains already capped at `target == dom.mem_max` in `acceptors_count`, leaving `1 / acceptors_count` of `mem_left` unallocated.

| Field | Value |
|---|---|
| Repository | `QubesOS/qubes-core-admin` (`main` `d6f47cb426bfe65aff8cc444d37cde7e147d5c3d`, also verified unfixed in open PR `#1006`) |
| Shipped R4.3.2 package | `qubes-core-dom0-4.3.53-1.fc41.noarch` (`qubes/qmemman/systemstate.py:160-175, 518-545`, `qubes/qmemman/algo.py:81, 124-138, 244`) |
| Boundary crossed | Availability / memory-accounting reliability in `dom0` `qmemmand` (DoS-only; non-security per Qubes threat model & `EXP-RULES.md`) |
| Configuration | Default |
| Severity / proposed tag | **LOW** (`[bug:low]`) |
| Upstream disposition | `tracker-only` (DoS / memory-accounting bugs found by code analysis with no matching open user report, per `qubes-devel` steer) |
| Evidence | `poc/test_finding_06.py`, `poc/before.txt`, `poc/after.txt`, `patch/0001-qmemman-guard-stuck-balance-fallback-uninitialized-d.patch` |

## Verification

- Pre-fix (`poc/before.txt`): All 3 tests in `test_finding_06.py` FAIL (`Acceptor dom0 was shrunk below 1500 MiB: [1016956201]` — losing 530 MiB on one balance cycle; `AssertionError` on dying domain `65`; `d3` losing half of `mem_left`).
- Post-fix (`poc/after.txt`): `3 passed in 0.09s`, upstream `qubes/tests/qmemman.py` (`7 passed`), `git apply --check --whitespace=error` exit `0`.
