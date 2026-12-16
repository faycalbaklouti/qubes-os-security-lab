1. A client qube with Split GPG access can get the vault to sign a message by asking it to decrypt instead. The fix checks whether the selected key permits the requested operation before asking the user for approval.

2. Users with an RSA signing key in their vault can unknowingly authorize a signature by approving a decryption prompt. If decryption is automatically allowed, the client can get a signature without any prompt.

3. The server tracks the selected key's usage flags until RESET and rejects signing or decryption requests that conflict with those flags. It keeps the connection open after rejection. Keys flagged for both operations still permit both.

4. SIGKEY and SETKEY share a key slot in gpg-agent, so the server needs to check the selected key when it handles the operation. Keeping the connection open lets GnuPG retry with another key when decrypting messages with hidden recipients.

5. I'd check that switching keys or issuing RESET can't leave stale usage flags, and that missing or unknown flags cause rejection. I'd also check normal signing, hidden-recipient decryption and restricted encryption subkeys. Does the documentation make clear that dual-use RSA keys remain exposed?

6. I would have skimmed these sentences:

   > The vault logged only "command PKDECRYPT automatically allowed".

   > GnuPG doesn't create such keys by default.

   > Written with AI assistance: AI models found the bug, wrote the fix, the tests and this text, and ran the tests on Qubes OS 4.3.2 and in containers, with nothing checked by hand.

7. Yes. I'd want to see that the signature verified before the fix, that the same request was rejected afterward, and that legitimate decryption still works when GnuPG tries the wrong key first.
