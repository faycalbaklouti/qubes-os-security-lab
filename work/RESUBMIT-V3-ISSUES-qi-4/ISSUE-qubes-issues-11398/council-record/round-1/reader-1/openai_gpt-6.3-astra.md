1. A compromised classic Split GPG client can permanently change how the shared backend trusts a third party’s key. Other clients then see that key as ultimately trusted when verifying signatures.

2. Users who allow multiple client qubes to share a classic Split GPG backend are affected. One client can change another client’s verification result without the user approving a trust change. Split GPG 2 is unaffected.

3. The proposed patch rejects `--trusted-key` in the backend and substitutes `--always-trust` in the wrapper so sops can still encrypt and decrypt without leaving persistent trust changes.

4. Blocking the option in the backend protects against unpatched or compromised clients. The wrapper substitution preserves the sops functionality that originally prompted the exception.

5. Does `--always-trust` broaden trust beyond the recipients sops explicitly selects? I’d also check how users can identify and repair existing trust changes, given that `--export-ownertrust` omits the affected key.

6. I skimmed these sentences:
   - “I also reproduced it with a build of main (7cf7339, 2.0.89).”
   - “Sending `--trusted-key KEYID` is enough.”
   - “Written with AI assistance: an AI agent ran the test between real qubes and wrote this text, and no person checked them by hand.”

7. There’s no collapsed “Testing and verification” section in the rendered issue. I’d open the linked proof page to check the sops compatibility test and confirm that the patched backend leaves trust unchanged. The visible trace already establishes the original problem.
