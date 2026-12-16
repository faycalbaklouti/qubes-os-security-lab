1. A compromised client qube can trick a split-gpg2 vault into signing a message through a decryption request. The vault doesn't enforce the OpenPGP usage flags that distinguish signing keys from encryption keys.

2. Users who allow a client qube to use split-gpg2 with an RSA signing subkey can have messages signed without their signing approval. If decryption is automatically allowed, they see no prompt. Otherwise, they see a decryption prompt.

3. The linked fix is intended to reject keys whose usage flags don't permit the requested operation, before prompting the user or contacting `gpg-agent`. The implementation isn't described here.

4. split-gpg2 already reads the usage flags, and `gpg-agent` doesn't know them. That makes split-gpg2 the place to enforce them.

5. I'd check that the fix covers both directions of misuse, that legitimate signing and decryption still work, and that keys authorized for both operations remain usable. I'd also check the before-and-after results for both prompt settings.

6. I would have skimmed these sentences:
   - “It sends `SETKEY <keygrip of the [S] subkey>`, then `PKDECRYPT` with a PKCS#1 v1.5 SHA-256 encoding of a message as the ciphertext.”
   - “The probe checks the result with the `[S]` subkey's public key using `pow(result, e, n)`.”
   - “Written with AI assistance: AI models found the bug, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.”

7. There is no “Testing and verification” section in the rendered issue. I'd open the collapsed probe output to check the reported result, then follow the proof link to see what happened with the fix installed.
