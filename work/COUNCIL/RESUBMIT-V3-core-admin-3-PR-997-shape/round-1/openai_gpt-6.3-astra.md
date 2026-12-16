BLOCKING: none

NON-BLOCKING:
- Smallest fix | One `qubes.ConnectUDP` deny before later wildcard rules suffices. The diff adds only that rule, its warning and an example.
- Ownership | `qubes-rpc-policy/90-default.policy:26` is the sole new filter. Qrexec's `AbstractPolicy.find_matching_rule()` owns first-match selection. No duplicate computation or scheduling.
- Reuse | Searched for `ConnectTCP`, `ConnectUDP`, `90-default.policy` and policy fixtures. Lines 21–22 provide the existing pattern. `qubes/tests/__init__.py:1335` supplies temporary policy overrides, not the shipped default.
- Removals | None. Lines 24–25 follow the adjacent TCP example and the [existing warning convention](https://github.com/QubesOS/qubes-core-admin/commit/9cc6050e7caaab96079ec9e1fa3b78c2650f3a14). No branches or tests were added.
- Behaviour | The deny takes precedence over all later matching rules, including explicit UDP allows and asks. Earlier overrides, unmatched denials, dom0, TCP, operators and existing tests are unchanged.

CHOICE: n/a

VERDICT: ship
