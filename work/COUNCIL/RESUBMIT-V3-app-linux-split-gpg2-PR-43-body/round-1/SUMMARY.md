# Council RESUBMIT-V3-app-linux-split-gpg2-PR-43-body, round 1 (prose, QubesOS/qubes-app-linux-split-gpg2), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-round1.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 39 s |
| reader body-round1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-round1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-app-linux-split-gpg2-PR-43-body/round-1/cut-body-round1.md` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A client qube that the qrexec policy allows to call `qubes.Gpg2`, for example a compromised mail qube, controls every Assuan command the vault's split-gpg2 server receives." WITH "A client qube allowed by qrexec policy to call `qubes.Gpg2` controls every Assuan command the vault's split-gpg2 server receives."
- REPLACE "With that, it can get signatures from the vault's RSA signing key without the signing prompt." WITH "It can get signatures from the vault's RSA signing key without the signing prompt."
- REPLACE "On Qubes OS 4.3.2 with split-gpg2 1.1.16, I got a valid signature by the vault's signing subkey over a message nobody approved for signing." WITH "The vault's signing subkey produced a valid signature over a message nobody approved for signing."
- REPLACE "With the default setting, the vault user sees a decryption prompt, and approving it gives the client a signature." WITH "By default, approving the vault's decryption prompt gives the client a signature."
- REPLACE "split-gpg2 now remembers the usage flags of the key that SIGKEY or SETKEY selected, and forgets them on RESET. Both commands have to be tracked because gpg-agent keeps one selected key for both." WITH "SIGKEY and SETKEY select the same key slot in gpg-agent. split-gpg2 now tracks the selected key's usage flags until RESET."
- REPLACE "PKDECRYPT is refused for a key without `e` or `r`. The `r` flag is restricted encryption, which ADSKs use." WITH "PKDECRYPT requires `e` or `r` (restricted encryption, used by ADSKs)."
- REPLACE "PKSIGN is refused for a key without `s`, `c` or `a`." WITH "PKSIGN requires `s`, `c` or `a`."
- REPLACE "The refusal comes before any prompt and keeps the connection open. That matters for messages to a hidden recipient, because gpg 2.4 tries the RSA signing key first and goes on to the next key after an error." WITH "Refusals precede any prompt and keep the connection open. For hidden recipients, gpg 2.4 tries the RSA signing key first and needs the connection to try the next key after an error."
- REPLACE "A key whose own flags allow both signing and encryption can still be used both ways, but GnuPG doesn't create such keys by default. The note in the example configuration now names this case." WITH "The example configuration now notes that keys flagged for both signing and encryption still allow both operations. GnuPG doesn't create such keys by default."
- REPLACE "With the official 1.1.16 package, PKDECRYPT with the signing subkey selected returned a valid signature by that subkey, and PKSIGN signed with the encryption subkey." WITH "With the official 1.1.16 package, PKDECRYPT returned a valid signature by the signing subkey, and PKSIGN signed with the encryption subkey."
- REPLACE "With a package built from this branch, these requests got `ERR 67108989 Wrong key usage` and no prompt was shown." WITH "The package built from this branch returned `ERR 67108989 Wrong key usage` without a prompt for both requests."
- REPLACE "Normal use worked the same with both packages: normal and `--throw-keyids` messages decrypted for RSA and ed25519/cv25519 keys, and RSA signing was denied and approved at the prompt." WITH "Both packages decrypted normal and `--throw-keyids` messages for RSA and ed25519/cv25519 keys and honored both denial and approval at the RSA signing prompt."

### Reader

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
