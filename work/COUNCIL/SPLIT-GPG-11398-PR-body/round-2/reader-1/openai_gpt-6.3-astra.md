1. A Split GPG client can permanently change which keys the backend trusts, affecting signature verification in other qubes. The PR blocks the option responsible, at the cost of breaking sops encryption through the wrapper.

2. Anyone sharing a backend between qubes through a user-added `qubes.Gpg` policy is affected. A compromised client can grant ultimate trust to a key already in the backend’s keyring. Ordinary sops encryption also leaves its recipients ultimately trusted.

3. It removes `--trusted-key` from the shared allow-list. Either updated side rejects the option, so an old client cannot bypass an updated backend. Existing trust changes remain until the user resets them. sops decryption still works.

4. Rejecting the option prevents lasting changes to the backend’s trust database. Substituting `--always-trust` would skip validity checks for every recipient in the request. The PR leaves the narrower single-recipient alternative open for discussion.

5. I’d check that an updated backend rejects the option from an old client without changing trust, and that the linked issue explains how to identify and reset affected keys. I’d also want a decision on whether to accept the sops regression or support the single-recipient case before merging.

6. I skimmed these sentences:
   - “The client controls the gpg options it sends.”
   - “`--trusted-key` has been allowed since d1b3dff, for sops.”
   - “Written with AI assistance: Claude Opus 5.5 wrote the fix, the test and this text and ran the tests, GPT 6.3 Astra reviewed them, and no person checked them by hand.”

7. Yes. I’d want to see the before-and-after trust result from the second qube, the old-client test, and whether files encrypted before the update still decrypt afterward.
