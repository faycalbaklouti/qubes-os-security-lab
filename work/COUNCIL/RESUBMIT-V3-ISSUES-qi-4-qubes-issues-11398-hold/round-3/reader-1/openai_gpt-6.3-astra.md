1. A compromised classic Split GPG client can permanently change how a shared backend trusts a third-party key. Other clients then see that key as ultimately trusted when verifying the same signature, even though they never changed their trust settings.

2. Users who allow multiple clients to share a classic `qubes.Gpg` backend are affected. One compromised client can change the trust assigned to any key already in the backend’s keyring. `qubes.Gpg2` is unaffected.

3. The patch rejects `--trusted-key` at the backend and changes the wrapper to use `--always-trust`. The reported tests show that sops still encrypts and decrypts without leaving persistent trust behind.

4. The wrapper needs to support sops encryption without changing trust for other clients. Blocking the option at the backend also protects against clients that haven't been updated.

5. I'd check whether `--always-trust` applies more broadly than intended, whether existing clients besides sops rely on `--trusted-key`, and whether the workaround restores the original verification result. I'd also ask how users can identify affected keys when `--export-ownertrust` omits them.

6. I would skim these sentences:
   - “Also reproduced on main (7cf7339, 2.0.89).”
   - “It prints `TRUST_UNDEFINED`.”
   - “Step 4 prints `TRUST_UNDEFINED`.”
   - “Written with AI assistance: an AI agent ran the test between real qubes and wrote this text, and no person checked them by hand.”

7. There is no “Testing and verification” section in the rendered issue. I'd open the linked proof page before accepting the patch to check the sops regression test and confirm that the replacement leaves the backend’s trust database unchanged.
