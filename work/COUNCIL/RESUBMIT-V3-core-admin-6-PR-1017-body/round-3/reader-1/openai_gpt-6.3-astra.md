1. A qube allowed to query features can read a feature that policy explicitly denies by appending an unknown option to its name. The fix makes both feature lookup methods reject unknown options.

2. Users running `main` with custom policies that deny access to individual features are affected. A permitted caller can bypass those restrictions and read the denied value. No shipped policy uses such restrictions, and `release4.3` lacks the affected parser.

3. Both methods now raise `ProtocolError` for unknown options. They still accept `+deferred`, so policies must deny that form separately.

4. Rejecting unknown options closes the gap between what policy checks and what the method reads. It also follows the existing `vm_shutdown` convention.

5. I'd check that both methods reject unknown options, including extra options after `+deferred`, and that ordinary lookups and valid deferred lookups still work.

6. I skimmed the disclosure: “Written with AI assistance: AI models found the bug, wrote the fix, the test and this text, and ran the tests on Qubes OS 4.3.2 and in a container, with no check by hand.”

7. Yes. I'd want to see which build ran on Qubes OS 4.3.2, given that only `main` is affected, and confirm that the same policy and request demonstrated the bypass before the fix and its rejection afterward.
