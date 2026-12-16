BLOCKING: none

NON-BLOCKING:
- The smallest fix is to mark a preload outdated when its firewall differs from its disposable template's firewall. | The production diff does only that.
- `DispVM.is_preload_outdated()` owns the decision at `qubes/vm/dispvm.py:626-627`. | Keep the single comparison. Existing callers in `qubes/vm/mix/dvmtemplate.py:738,771` handle refresh and requests without duplicating it.
- I searched for firewall comparisons, equality methods, preload callers and adjacent discard tests. | Reuse `Firewall.__eq__` at `qubes/firewall.py:460-463`, `test_024_is_preload_outdated` and the existing `TC_21_DispVM_Preload` fixture.
- No hunk, branch or test needs removal. | `qubes/tests/vm/dispvm.py:1196-1202` checks the mismatch reason and restored state. `qubes/tests/integ/dispvm.py:1831-1852` checks that the request returns a different disposable. Neither merely exercises a guard.
- Firewall equality includes comments, so changing only a rule comment also invalidates a preload (`qubes/firewall.py:266-267,386-400,436-438`). | Keep the existing equality semantics. No existing operator, default, API or assertion changes. Tags and expiry scheduling remain outside this fix.
- Verified tree `e5f5982c9f76e4bcc771abc1b3c15f988cb38728` matches the supplied diff exactly. | Static review only; I did not rerun the tests.

CHOICE: n/a

VERDICT: ship
