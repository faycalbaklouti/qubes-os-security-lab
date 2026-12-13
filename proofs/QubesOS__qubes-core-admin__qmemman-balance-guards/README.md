# Tracker-Only Proof: `QubesOS/qubes-core-admin` `qmemman` stuck-balance fallback, dying-domain guard, and `mem_max` cap

- **Disposition**: Tracker-only (`[bug:low]`, DoS / memory-accounting reliability bugs found by code analysis with no matching open user report; non-security under Qubes threat model).
- **Upstream base (`main`)**: `d6f47cb426bfe65aff8cc444d37cde7e147d5c3d` (also confirmed unfixed in open PR `qubes-core-admin#1006`).
- **Evidence tier**: Harness (`pytest` in Fedora 41 container against upstream `qubes/qmemman/{systemstate,algo}.py` and upstream `qubes/tests/qmemman.py`). Not tested live on bare metal (nested labs run with KSM on at L0, unsuitable for memory-accounting runs).

## Summary of Results

| Check | Stock (`d6f47cb4`) | Patched (`fix.patch`) | Raw Log |
|---|---|---|---|
| Stuck donor when `get_free_xen_mem() < 50 MiB` | `dom0` acceptor shrunk to `1016956201` bytes (`< 1500 MiB`) | `dom0` never shrunk below `mem_actual` (`PASS`) | [pytest-before-after-and-upstream.txt](pytest-before-after-and-upstream.txt) |
| Short-lived domain exits before `refresh_mem_actual()` sets `mem_actual` | `AssertionError` at `systemstate.py:169` | Skipped cleanly (`PASS`) | [pytest-before-after-and-upstream.txt](pytest-before-after-and-upstream.txt) |
| Domain at exact `target == dom.mem_max` in `balance_when_enough_mem()` | Counted in `acceptors_count`, stranding half of `mem_left` | Excluded via `target >= dom.mem_max` (`PASS`) + `7/7` upstream `qubes/tests/qmemman.py` pass | [pytest-before-after-and-upstream.txt](pytest-before-after-and-upstream.txt) |
