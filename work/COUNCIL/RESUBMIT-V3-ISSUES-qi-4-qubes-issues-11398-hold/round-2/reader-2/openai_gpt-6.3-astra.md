1. A compromised classic Split GPG client can change which keys the shared backend trusts. Other clients then see signatures from those keys as ultimately trusted, even though their users never granted that trust. The report proposes blocking `--trusted-key` while preserving sops compatibility.

2. Users who allow multiple clients to share a classic Split GPG backend are affected. One client can grant persistent ultimate trust to a key already in the backend's keyring. Even ordinary sops use through the wrapper leaves recipients ultimately trusted. `qubes.Gpg2` is unaffected.

3. The patch rejects `--trusted-key` at the backend, including requests from unpatched clients. The wrapper sends `--always-trust` instead.

4. The option was allowed for sops compatibility. The replacement lets sops encrypt and decrypt without leaving persistent trust in the backend.

5. Does `--always-trust` bypass validity checks for recipients beyond those sops explicitly selected? I'd also check what happens with an old wrapper and a patched backend, and whether users can identify previously affected keys given that `--export-ownertrust` omits them.

6. I skimmed these sentences because the summary and trace already established the result:
   - “It prints `TRUST_UNDEFINED`.”
   - “Step 4 prints `TRUST_UNDEFINED`.”
   - “Step 4 prints `TRUST_ULTIMATE`:”

7. There is no “Testing and verification” fold in the rendered text. I'd open the proof page to see how the patched sops run was checked for persistent trust changes. The visible trace already establishes the original problem.
