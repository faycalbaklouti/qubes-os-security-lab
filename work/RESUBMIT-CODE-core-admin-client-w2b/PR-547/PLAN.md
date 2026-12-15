# PR 547 (QubesOS/qubes-core-admin-client): plan for the revision

Plan by Claude Opus 5.5 (lane RESUBMIT-CODE-core-admin-client-w2b), 15 Dec 2026. The code was written by Claude Opus 5.5 in lane IF1 (13 Dec).

## Problem

#547 "vm: fix klass of dom0 without a cached class [bug:low]" fixes qubes-issues#10926 (filed by marmarek): `qvm-remove A B` ends in an `AssertionError` traceback when B is in use, because `QubesVM.klass` asserts a one-line `admin.vm.List` reply, and called on dom0 that method lists every qube. Head c12b4e7 on main 9bd168a0, +6/-4 in `qubesadmin/vm/__init__.py` and a 9-line test, no review or comment yet.

Under the 14 Dec rules two things are wrong with the branch, not with the change: the commit carries `Co-authored-by: sisyphus-dev-ai` (C5.3: no tool or model trailer), and its base still has the pylint W1508 messages that main fixed in 38dc70d, so `checks:pylint` is red for reasons unrelated to the PR.

## Options

A. Keep the change as it is; commit it again on current main e0746d6 without the trailer (same diff, same message otherwise).
B. Special-case dom0 in `klass` (`AdminVM` without asking qubesd). Smaller, but hardcodes a class qubesd owns, and it isn't what the reply-parsing code does anywhere else.
C. Share one `admin.vm.List` parser between `klass` and `VMCollection.refresh_cache()`. A new helper and an `app.py` change for a one-property bug (C3.2, C3.3).

## Preference: A

- The owner of the state is `klass`: it is the one place that turns one qube's `admin.vm.List` reply into its class, and it is reached both from `refresh_cache()` and from `get_blind("dom0").klass`, which the proof also shows failing.
- The change is the smallest that keeps the existing sanity check: take the qube's own line from the reply (a missing line raises `KeyError` where the assert raised before). It uses the same `split(" ", 1)` per line as `refresh_cache()`.
- The test sits in the existing `TC_01_SpecialCases` next to `test_020_klass`, with `expected_calls`.
- No maintainer asked for anything on the PR, so no reply is owed.

## Checks

Diff against the base byte-identical before and after the re-commit; unit tests (the new test fails on main, passes with the change, fails with it reverted); CI's pylint on the new tree. The end-to-end proof (qvm-remove before and after on Qubes OS 4.3.2, 4.3.36 RPMs with the change) covers this exact code change and stays valid: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/651eb7a3aaf4cdb2106832c8966100b1c9e38202/proofs/QubesOS__qubes-core-admin-client__vm-klass-dom0/README.md
