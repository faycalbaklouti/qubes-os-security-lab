1. A qube can read a feature that a custom qrexec policy explicitly denies because qubesd ignores unknown options. This affects two feature lookup methods in R4.4 development, not R4.3 or any shipped policy.

2. Users who deny access to individual features but allow other lookups with a wildcard can inadvertently expose those denied values to the calling qube. The demonstrated impact is read access only.

3. The fix rejects unknown options with `ProtocolError` instead of silently discarding them.

4. Rejecting invalid arguments prevents qubesd from treating a policy-allowed request as equivalent to a denied one. `+deferred` is the only valid option.

5. The reproduction shows that an unknown option is ignored, but its policy contains no deny rule. I'd check the linked policy test for the actual access violation, both methods, and whether legitimate lookups with and without `+deferred` still work. I'd also ask whether “only read one denied feature value” means per request or an overall limitation.

6. I skimmed these sentences:
   - “The caller controls the argument.”
   - “the denied feature was refused as `+test-secret` and `+test-secret+deferred`.”
   - “It was returned as `+test-secret+x`, `+test-secret+` and `+test-secret+deferred+x`, on both affected calls.”
   - “Written with AI assistance: AI models found the bug, ran the steps on a Qubes OS 4.3.2 dom0 with qubes-core-dom0 built from main and wrote this text; no person re-ran the steps by hand.”

7. There is no “Testing and verification” section. I'd open the linked policy test first because it addresses the security claim that the visible reproduction doesn't demonstrate.
