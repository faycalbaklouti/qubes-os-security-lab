1. A Split GPG client can permanently change which keys the backend trusts, affecting other qubes that use it. The PR blocks the option responsible, at the cost of breaking sops encryption through the wrapper.

2. Anyone sharing a backend between client qubes under a custom policy is affected. A compromised client can make the backend ultimately trust an existing key, changing how other clients see signatures from that key. Ordinary sops encryption also leaves recipients ultimately trusted.

3. It removes `--trusted-key` from the shared allow-list. An updated backend rejects it even from an old client. Updating either side breaks sops encryption through the wrapper. Decryption still works, and existing trust records remain unchanged.

4. Rejecting the option prevents persistent changes to the backend’s trust database. Substituting `--always-trust` would skip validity checks for every recipient in the request. The text doesn’t explain why the narrower, single-recipient workaround was left out.

5. I’d check that an updated backend rejects the option from an old client without changing the trust database. I’d also ask whether we can preserve single-recipient sops encryption safely and how users can distinguish unwanted trust records from ones they set deliberately.

6. I skimmed these sentences:

   > Alternatively, the wrapper could substitute it only if the named key is the sole recipient and refuse all other such requests.

   > Written with AI assistance: Claude Opus 5.5 wrote the fix, the test and this text and ran the tests, GPT 6.3 Astra reviewed them, and no person checked them by hand.

7. Yes. I’d want to see whether the tests checked the backend’s stored trust after rejection, covered mixed client and backend versions, and confirmed that previously encrypted sops files still decrypt.
