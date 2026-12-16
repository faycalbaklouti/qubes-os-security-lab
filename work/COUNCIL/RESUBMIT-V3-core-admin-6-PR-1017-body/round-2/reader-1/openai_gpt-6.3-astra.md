1. A qube can read a feature that dom0 policy explicitly denies by appending an unknown option to the request. The fix makes both feature lookup methods reject unknown options instead of silently ignoring them.

2. Users running `main` with custom policies that allow either method but deny access to specific features can have those features disclosed to an untrusted qube. No shipped policy uses such restrictions, and `release4.3` is unaffected.

3. Both methods now raise `ProtocolError` for unknown options. The valid `+deferred` option remains available, so policies must still deny both valid forms.

4. Rejecting unknown options prevents the parser from treating a differently spelled request as the denied feature lookup. It also follows the existing `vm_shutdown` convention.

5. I'd check that both methods reject unknown options, including when combined with `+deferred`, and that both valid forms still work. I'd also check which revision was installed for the Qubes OS 4.3.2 test, since the affected parser exists only on `main`.

6. “Written with AI assistance: AI models found the bug, wrote the fix, the test and this text, and ran the tests on Qubes OS 4.3.2 and in a container, with no check by hand.”

7. Yes. I'd want to see the policy denial and the successful read before the fix, the rejection afterward, and confirmation that the live test ran the affected code.
