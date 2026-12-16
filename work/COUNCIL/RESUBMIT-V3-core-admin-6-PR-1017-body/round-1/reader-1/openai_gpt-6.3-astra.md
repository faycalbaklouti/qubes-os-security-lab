1. A qube can read a feature that dom0 policy explicitly denies by appending an invalid option to the request. The PR makes both feature lookup methods reject unknown options.

2. On `main`, a qube allowed to call either method can bypass a custom deny rule for a specific feature. No shipped policy uses such a rule, and `release4.3` lacks the affected parser.

3. Both methods return `ProtocolError` for unknown options. They still accept `+deferred`, so policies must deny both valid forms to block access to a feature.

4. The parser currently ignores unknown options, letting different policy arguments resolve to the same feature. Rejecting them follows the existing `vm_shutdown` convention.

5. I'd check that both methods reject malformed arguments and still handle ordinary and deferred lookups correctly. I'd also check which revision ran on Qubes OS 4.3.2, since the release branch is unaffected. The policy guidance needs a closing quote and a period after `+NAME+deferred`.

6. “Written with AI assistance: AI models found the bug, wrote the fix, the test and this text, and ran the tests on Qubes OS 4.3.2 and in a container, with no check by hand.”

7. Yes. I'd want to see how the test exercised the affected `main` code on a 4.3.2 system and whether it covered both methods and the valid `+deferred` option.
