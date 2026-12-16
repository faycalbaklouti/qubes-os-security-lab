# Council RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11366, round 2 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut title.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 18 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 33 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11366/round-2/cut-title.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "through a decryption request" WITH "by requesting decryption"

### Reader

1. A client qube can get split-gpg2 to sign with an RSA subkey by asking it to decrypt something. The title reports this as a security issue of medium priority.

2. A client qube can obtain a signature through a decryption request. Who is affected and what permissions the client needs are not stated.

3. Not stated.

4. Not stated.

5. Can a client allowed to decrypt but denied signing produce a valid signature? Which RSA subkeys are affected, and does the fix preserve legitimate decryption?

6. None. I read the entire title.

7. Yes, if available. I’d want to see a valid signature produced despite a signing restriction, and the same request failing after the fix. No testing section is visible here.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11366/round-2/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A compromised client qube allowed by policy to use split-gpg2 can get signatures from the RSA signing subkey in another qube, the vault, without signing confirmation." WITH "A compromised client qube with policy access to split-gpg2 can sign with the vault qube's RSA signing subkey without signing confirmation."
- REPLACE "Otherwise the user sees a decryption prompt." WITH "Otherwise a decryption prompt appears."
- REPLACE "Reproduced on bare-metal Qubes OS 4.3.2: a decryption request with the signing subkey returned a valid signature over a message nobody approved." WITH "On bare-metal Qubes OS 4.3.2, a decryption request returned a valid signature over an unapproved message."
- REPLACE "In a vault qube, create an RSA key with a signing (`[S]`) subkey and an encryption (`[E]`) subkey." WITH "In the vault, create an RSA key with signing (`[S]`) and encryption (`[E]`) subkeys."
- REPLACE "The probe checks the result with the `[S]` subkey's public key using `pow(result, e, n)`." WITH "The probe verifies the signature with `pow(result, e, n)` using the `[S]` public key."
- REPLACE "`PKDECRYPT` returns a valid RSA signature by the `[S]` subkey, and no signing prompt appears." WITH "`PKDECRYPT` returns a valid RSA signature by the `[S]` subkey without a signing prompt."
- REPLACE "split-gpg2 reads each key's usage flags from `gpg --with-colons` but never checks them when a client selects a key." WITH "split-gpg2 reads usage flags from `gpg --with-colons` but never checks them at key selection."
- REPLACE "Until this is fixed, keep `pkdecrypt_autoaccept` off and deny unexpected decryption requests." WITH "Until fixed, keep `pkdecrypt_autoaccept` off and deny unexpected decryption requests."

### Reader

1. A compromised client qube can trick split-gpg2 into using the vault's RSA signing subkey for a decryption request that produces a valid signature. This bypasses signing confirmation because split-gpg2 doesn't enforce the subkey's permitted uses.

2. Users who grant a client qube access to an RSA signing subkey can have messages signed without their knowledge. With automatic decryption approval enabled, there's no prompt. Otherwise, the user sees a decryption prompt rather than a signing prompt.

3. The expected fix rejects keys whose usage flags don't permit the requested operation, before prompting the user or calling `gpg-agent`. The issue links to PR #43 but doesn't describe its implementation.

4. split-gpg2 already reads the OpenPGP usage flags, whereas `gpg-agent` doesn't know them. That makes split-gpg2 the right place to enforce them.

5. I'd check that the fix rejects both directions of misuse before prompting, that ordinary signing and decryption still work, and that keys permitted to do both still work.

6. “Written with AI assistance: AI models found the bug, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.”

7. There is no “Testing and verification” section. I'd open the stock-vault trace to check the signature verification and the vault's approval log, then follow the proof link for the result with the fix.
