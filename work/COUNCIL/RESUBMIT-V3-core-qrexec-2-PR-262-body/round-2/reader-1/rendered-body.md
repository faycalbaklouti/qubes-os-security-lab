If a bad registration prevents the policy from loading, qrexec denies every call that needs it until someone fixes the file. `policy.RegisterArgument` appends a rule to `60-registered-arguments.policy` without checking the service name from the call's argument. The parser rejects the rule if the name contains `+` or is empty. This requires a policy that lets a qube register arguments for any service name. Under the documented `+u2f.Authenticate` rule, the line always parses.

The script now checks the formatted rule with `Rule.from_line()`. On a parse error, it refuses registration as it would a duplicate, reports the parser's reason and writes nothing.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Fixes QubesOS/qubes-issues#11378

Written with AI assistance: AI models found the problem, wrote the patch, the tests and this text, and ran the tests on bare-metal Qubes OS 4.3.2 and in a container, with nothing checked by hand.
