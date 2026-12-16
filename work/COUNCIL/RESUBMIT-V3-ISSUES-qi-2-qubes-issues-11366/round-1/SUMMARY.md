# Council RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11366, round 1 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 29 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11366/round-1/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A compromised client qube that the policy allows to use split-gpg2 can get signatures made with the signing key in another qube, the vault, without the signing confirmation. It needs an RSA signing subkey." WITH "A compromised client qube allowed by policy to use split-gpg2 can get signatures from the vault qube's RSA signing subkey without signing confirmation."
- REPLACE "With `pkdecrypt_autoaccept = yes` no prompt appears, otherwise the user sees a decryption prompt." WITH "With `pkdecrypt_autoaccept = yes` no prompt appears. Otherwise the user sees a decryption prompt."
- REPLACE "Reproduced on bare-metal Qubes OS 4.3.2: I sent `SETKEY` with the signing subkey and then `PKDECRYPT`, and got back a valid signature by that subkey over a message nobody approved." WITH "On bare-metal Qubes OS 4.3.2, the signing subkey produced a valid signature over a message nobody approved."
- REPLACE "Check the returned value with the `[S]` subkey's public key. The probe does this with `pow(result, e, n)`." WITH "The probe checks the result with the `[S]` subkey's public key using `pow(result, e, n)`."
- REPLACE "In the same run, `SIGKEY` with the encryption subkey followed by `PKSIGN` (prompt approved) made a signature with the encryption subkey." WITH "In the same run, `SIGKEY` followed by `PKSIGN` signed with the encryption subkey after prompt approval."
- REPLACE "If `pkdecrypt_autoaccept` is off, the request at least shows a decryption prompt. Until this is fixed, deny any decryption request you didn't expect." WITH "Until this is fixed, keep `pkdecrypt_autoaccept` off and deny unexpected decryption requests."

### Reader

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
