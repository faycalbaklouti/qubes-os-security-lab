1. A compromised client qube can trick split-gpg2 into using the vault's RSA signing subkey for a decryption request that produces a valid signature. This bypasses signing confirmation because split-gpg2 doesn't enforce the subkey's permitted uses.

2. Users who grant a client qube access to an RSA signing subkey can have messages signed without their knowledge. With automatic decryption approval enabled, there's no prompt. Otherwise, the user sees a decryption prompt rather than a signing prompt.

3. The expected fix rejects keys whose usage flags don't permit the requested operation, before prompting the user or calling `gpg-agent`. The issue links to PR #43 but doesn't describe its implementation.

4. split-gpg2 already reads the OpenPGP usage flags, whereas `gpg-agent` doesn't know them. That makes split-gpg2 the right place to enforce them.

5. I'd check that the fix rejects both directions of misuse before prompting, that ordinary signing and decryption still work, and that keys permitted to do both still work.

6. “Written with AI assistance: AI models found the bug, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.”

7. There is no “Testing and verification” section. I'd open the stock-vault trace to check the signature verification and the vault's approval log, then follow the proof link for the result with the fix.
