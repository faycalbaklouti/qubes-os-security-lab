A malicious qube that dom0's policy allows to call admin.vm.feature.CheckWithTemplate or admin.vm.feature.CheckWithTemplateAndAdminVM can bypass a deny rule for "+NAME" and read the feature by asking for "+NAME+x". This was shown on a main build in a Qubes OS 4.3.2 dom0: the policy refused "+test-secret", but "+test-secret+x" returned the secret value.

Both methods accept "+deferred" after the feature name. The parser ignores unknown options. Both methods now reject unknown options with ProtocolError, as vm_shutdown does.

Policies must still deny both "+NAME" and "+NAME+deferred". No shipped policy denies single features of these methods. Only main is affected: release4.3 lacks the parser introduced in c62902d2.

<details><summary><strong>Testing and verification</strong></summary>

I installed qubes-core-dom0 built from main d6f47cb4 in a Qubes OS 4.3.2 dom0 under KVM, and ran it without the fix, with it, then without it again. A management qube called both methods under a policy that denies "+test-secret" and "+test-secret+deferred": "+test-secret+x" and two similar arguments returned the secret without the fix and ended with ProtocolError with it. Other lookups, qvm-features, qvm-ls and restarting the management qube worked the same in all three runs. The new test fails without the fix and passes with it, including on today's main. I didn't install today's main or run the client code that asks for deferred features. Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/13f990f7e995180d201cd90452e46255da708eeb/proofs/QubesOS__qubes-core-admin__1017-r2/README.md

</details>

<details><summary>Decisive lines</summary>

Without the fix (run 1; run 3 was the same):

```
admin.vm.feature.CheckWithTemplate+test-secret
    -> Request refused
admin.vm.feature.CheckWithTemplate+test-secret+x
    -> 0|secret-from-active-template [exit 0]
```

With the fix (run 2):

```
admin.vm.feature.CheckWithTemplate+test-secret+x
    -> 2|ProtocolError||Option must match: deferred| [exit 0]
```

</details>

Fixes QubesOS/qubes-issues#11374

Written with AI assistance: AI models found the bug, wrote the fix, the test and this text, and ran the tests on Qubes OS 4.3.2 and in a container, with no check by hand.
