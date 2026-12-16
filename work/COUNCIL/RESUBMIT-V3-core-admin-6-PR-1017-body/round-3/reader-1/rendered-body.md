A malicious qube that dom0's policy allows to call admin.vm.feature.CheckWithTemplate or admin.vm.feature.CheckWithTemplateAndAdminVM can bypass a deny rule for "+NAME" and read the feature by asking for "+NAME+x". On a build of main, the policy refused "+test-secret", but "+test-secret+x" returned the secret value.

Both methods accept "+deferred" after the feature name. Like vm_shutdown, both methods now raise ProtocolError for unknown options instead of ignoring them.

Policies must still deny both "+NAME" and "+NAME+deferred". No shipped policy denies single features of these methods. Only main is affected: release4.3 lacks the parser introduced in c62902d2.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Fixes QubesOS/qubes-issues#11374

Written with AI assistance: AI models found the bug, wrote the fix, the test and this text, and ran the tests on Qubes OS 4.3.2 and in a container, with no check by hand.
