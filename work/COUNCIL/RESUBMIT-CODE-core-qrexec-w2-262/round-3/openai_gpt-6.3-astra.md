BLOCKING: none

NON-BLOCKING:
- Smallest fix | Parse the generated rule before opening the policy file and refuse registration if parsing fails. The production diff does only that.
- State ownership | `main()` in `qubes-rpc-dom0/policy.RegisterArgument:131-153` owns registration under the existing lock. Lines 133-137 check uniqueness, 138-142 format the rule once, 143-147 validate it once, and 148-153 append that same string. No duplicate validation or scheduling.
- Existing helpers | I searched for `RegisterArgument`, `60-registered-arguments`, `Rule.from_line`, `validate_service_and_argument`, script loaders and policy directory fixtures. `qrexec/policy/parser.py:1488-1521` supplies the same parser used at lines 1699-1705. `qrexec/tests/policy/admin.py:45-49` supplies the directory fixture. I found no existing registration test helper.
- Deletions | Keep both tests at `qrexec/tests/policy/admin.py:322-332`. One checks the exact rule written; the other checks refusal and absence of the file. Neither merely exercises a guard. The recorded invalid-service test fails on the base, passes with the fix and fails after reversion.
- Scope | No operator, default, file mode, duplicate check or existing test changes. `revision.patch:12` still says `Fixes` although the permissions complaint remains unresolved. Drop `Fixes` if that complaint should remain open.
- Exact tree | `2631d00ee7a104137adf75b0e9e1c4bc50460086` matches the supplied patch against `af105736`. The shape check reported zero failures and zero warnings.

CHOICE: n/a

VERDICT: ship
