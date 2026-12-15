BLOCKING: none

NON-BLOCKING:
- The smallest fix is one explicit inter-qube UDP deny before later rules can grant access. The diff does only that. | Keep the single active rule at `qubes-rpc-policy/90-default.policy:26`.
- The default policy owns this decision. Line 26 is the only new filter; lines 24–25 are comments. No function duplicates the decision or schedules work. | Keep the rule beside its TCP counterpart at line 22.
- I searched the checkout for `qubes.ConnectUDP`, `qubes.ConnectTCP`, `90-default.policy` and policy fixtures. The existing first-match rule at line 11 and TCP pattern at lines 21–22 suffice. `qubes/tests/__init__.py:332–389,1335–1350` provides an earlier `10-test-*.policy` override, not a late-rule fixture. | No additional helper, fixture or packaging change is needed.
- Delete no hunks, branches or tests. The warning follows the [merged policy precedent](https://github.com/QubesOS/qubes-core-admin/commit/9cc6050e7caaab96079ec9e1fa3b78c2650f3a14), and the example shows a narrow exception. No guard-only tests were added. | Keep lines 24–27.
- The explicit deny supersedes all later matching UDP rules, including port-specific allows and `ask` rules. Earlier exceptions still win. Unmatched calls were already refused. TCP, dom0 policy, operators and existing tests are unchanged. | No further change to tree `0a3e698ab6af4112d8b9b214e3daf44ae83248a9`.

CHOICE: n/a

VERDICT: ship
