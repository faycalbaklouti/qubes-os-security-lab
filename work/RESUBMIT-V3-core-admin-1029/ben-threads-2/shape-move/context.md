# Shape review context: draft PR "Detach the old net qube in property-set:netvm" (QubesOS/qubes-core-admin)

Exact tree to ship: ef1bd7e445e11fb7d2ebd56583aad96bc4acf467 (head 8bea6f57541773f804dc1ae171b364a7c5453e54, base main fb2b66d8).
Writer: Claude Opus 5.5. Patch rounds 1-3 by GPT 6.3 Astra, round 3 clean ("ready after the non-blocking changes"; the PR opens as a discussion draft because a failed detach now happens after the value is stored).

What ben-grande asked (review comment r4959664519 on QubesOS/qubes-core-admin#1029): move `detach_network()` to `property-set:netvm`, "because in the future, there might be a some rejection/exception raised on `property-pre-set:netvm`, and `pre_event` handlers should really avoid writing things. Even if it is a PR separate from this one."

Mechanical shape check: INFO tree: ef1bd7e445e11fb7d2ebd56583aad96bc4acf467 (record this hash with the shape review; push only this tree)
WARN size: 49 changed non-test code lines (above 30 needs a written reason, C3.1)
INFO test-ratio: 42 test code lines for 13 non-test lines
INFO review-gap: 7.0 h after the last review by another person (no fixed wait, C6.2)
result: 0 failures, 1 warnings

Reason for the size warning: moving the detachment means removing it from the pre-set handler and adding it to the set handler (each line counts twice); the deferred-feature write moves with it (ben's reason); a deferred removal must fire property-set:netvm; the guard in detach_network() on self.netvm is wrong once it runs after the value changed. Net 18 insertions, 31 deletions in non-test code.

Unit arms:
```
Unit arms (CI container localhost/qubes-ci-ca: qubes/tests/vm/mix/net.py plus TC_90_Qubes test_208..211), tests commit 8bea6f57
=== main + tests
content tree dd426377
FAILED qubes/tests/app.py::TC_90_Qubes::test_210_default_netvm_set_same
FAILED qubes/tests/app.py::TC_90_Qubes::test_211_default_netvm_change_refused
2 failed, 15 passed, 1 skipped, 26 subtests passed in 2.07s

=== fix + tests
content tree ef1bd7e4
17 passed, 1 skipped, 26 subtests passed in 2.10s

=== fix reverted
content tree dd426377
FAILED qubes/tests/app.py::TC_90_Qubes::test_210_default_netvm_set_same
FAILED qubes/tests/app.py::TC_90_Qubes::test_211_default_netvm_change_refused
2 failed, 15 passed, 1 skipped, 26 subtests passed in 2.30s

=== mutant: early deferred write only
content tree f7fab3aa
FAILED qubes/tests/app.py::TC_90_Qubes::test_211_default_netvm_change_refused
1 failed, 16 passed, 1 skipped, 26 subtests passed in 2.49s

```
