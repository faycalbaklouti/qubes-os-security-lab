A qube that dom0's policy allows to call admin.vm.feature.CheckWithTemplate or admin.vm.feature.CheckWithTemplateAndAdminVM can read a feature that a deny rule for "+NAME" withholds from it. It only has to ask for "+NAME+x" instead. On a main build in a Qubes OS 4.3.2 dom0, the policy refused "+test-secret", but "+test-secret+x" returned the secret value. With this change, that call ends with ProtocolError.

Both methods accept "+deferred" after the feature name. The option parser ignores any other text in that place and looks the feature up as if no option was given. Now any option other than "deferred" ends the call with ProtocolError, as vm_shutdown already does for its options.

A policy that denies a feature still has to name both "+NAME" and "+NAME+deferred", because the deferred option works as designed. No shipped policy denies single features of these methods. Only main is affected, since the parser came with c62902d2 and release4.3 doesn't have it.

<details><summary><strong>Testing and verification</strong></summary>

I installed qubes-core-dom0 built from main d6f47cb4 in a Qubes OS 4.3.2 dom0 in a nested KVM lab. I ran it three times: without the fix, with it, and without it again. In each run a management qube called both methods with qrexec-client-vm, under a policy that denies "+test-secret" and "+test-secret+deferred". Without the fix, "+test-secret+x", "+test-secret+" and "+test-secret+deferred+x" returned the secret. With the fix, these calls ended with ProtocolError. "+test-public" with and without +deferred, qvm-features, qvm-ls and restarting the management qube worked the same in all three runs. The new test fails without the fix and passes with it, also when merged into today's main. I didn't install today's main or run the client code that asks for deferred features. Proof: PROOF_URL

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
