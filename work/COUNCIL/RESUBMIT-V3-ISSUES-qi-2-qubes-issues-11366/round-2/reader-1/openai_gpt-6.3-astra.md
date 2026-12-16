1. A client qube can get split-gpg2 to sign with an RSA subkey by asking it to decrypt something. The title reports this as a security issue of medium priority.

2. A client qube can obtain a signature through a decryption request. Who is affected and what permissions the client needs are not stated.

3. Not stated.

4. Not stated.

5. Can a client allowed to decrypt but denied signing produce a valid signature? Which RSA subkeys are affected, and does the fix preserve legitimate decryption?

6. None. I read the entire title.

7. Yes, if available. I’d want to see a valid signature produced despite a signing restriction, and the same request failing after the fix. No testing section is visible here.
