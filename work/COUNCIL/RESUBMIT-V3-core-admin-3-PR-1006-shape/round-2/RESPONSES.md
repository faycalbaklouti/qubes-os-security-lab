# Responses to shape round 2 (RESUBMIT-V3-core-admin-3-PR-1006-shape), critic GPT 6.3 Astra

Author: Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3). Tree reviewed: 462a9d0c5be6c2a5d14ac5352bf8e66651b30ff3, verdict shrink.

## Blocking

1. Remove the reservation deadline, its request-handler notify and `test_012`. Accepted. Two reviews have now asked for this (patch round 1 and this round), and their reason holds on this tree. The only code that sets `reserved` is `save_mem()`, and it cannot succeed on main: it compares Xen's int domid with the socket's str domid, then indexes a list as a dict. The earlier measurement of a reservation held about 75 s needed a test-only build that fixed both. In the held tree (`refs/held/1006`, tree 9a8323dc), `release_unclaimed_mem()` is main's again, `defer_balance()` is gone (the postponement sets `deferred_balance_time` directly), the handler's notify is gone and `test_012` is removed. Out of scope, as a tracker note: once `save_mem()` is fixed, an unclaimed reservation on an idle host is released only at the next balance, and with this PR balances are rarer. Whoever fixes `save_mem()` has to schedule the release. The proof page and the body must say this.

## Non-blocking

- The changed maximum bypasses the threshold under pressure. See patch round 3; open for the next round.
- State ownership, existing machinery, tests and defaults: no change asked.

No shape round has been run on tree 9a8323dc. It is the next step, after a new patch round.
