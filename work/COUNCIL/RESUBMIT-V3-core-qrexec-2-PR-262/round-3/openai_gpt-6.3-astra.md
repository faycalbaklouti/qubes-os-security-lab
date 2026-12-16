BLOCKING: none

NON-BLOCKING:
- `final.patch:10-11` (first commit message) | Delete “only”. An exact registration rule can also permit a malformed service name. `qrexec/policy/parser.py:116-118,166-182,1598-1600` splits at the first `+`, permits `+` in arguments and matches them exactly. Wildcard permission is sufficient, not necessary.
- Smallest fix and ownership | Keep `qubes-rpc-dom0/policy.RegisterArgument:138-147`. `main()` owns the append. It formats the candidate once at lines 138-142 and checks it once at line 144 before opening the file at line 148. The existing duplicate check at lines 133-137 serves a different purpose.
- Existing helpers and fixtures | Keep `Rule.from_line()` and `die()`. I searched for service validators, rule loaders, script loaders and policy directory fixtures. `qrexec/policy/parser.py:1488-1521` checks field count and delegates service validation. `qrexec/utils.py:80-83` permits `+`, so its sanitizer cannot replace that check. The tests reuse `policy_dir` at `qrexec/tests/policy/admin.py:44-49`.
- Tests and scope | Delete no hunks, branches or tests. `qrexec/tests/policy/admin.py:320-341` checks the written rule or refusal, exit status, file absence and diagnostic. Neither test merely reaches a guard. Keep the skip at lines 292-293: the RPM packages the tests separately from the dom0 script. Moving the `mock` import changes no existing assertion. No operators, defaults or valid registration behaviour change.

CHOICE: n/a

VERDICT: ship
