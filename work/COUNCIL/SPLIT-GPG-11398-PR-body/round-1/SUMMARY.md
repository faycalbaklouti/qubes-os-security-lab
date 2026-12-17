# Council SPLIT-GPG-11398-PR-body, round 1 (prose, QubesOS/qubes-app-linux-split-gpg), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-pre-round1.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 37 s |
| reader body-pre-round1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |
| cut pr-title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 19 s |
| reader pr-title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 26 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-pre-round1.md

Cut text: `/srv/lanes/council/SPLIT-GPG-11398-PR-body/round-1/cut-body-pre-round1.md` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A compromised client qube of a Split GPG backend can make the backend ultimately trust any key in its keyring, for all other qubes that use the backend." WITH "A compromised Split GPG client qube can make the backend ultimately trust any key in its keyring for all other clients."
- REPLACE "I reproduced this on Qubes OS 4.3.2: one key listing with `--trusted-key` from client A changed client B's check of a signature made with that key from TRUST_UNDEFINED to TRUST_ULTIMATE." WITH "On Qubes OS 4.3.2, one key listing by client A changed client B's result for a signature made with that key from TRUST_UNDEFINED to TRUST_ULTIMATE."
- REPLACE "This needs two conditions. First, a qubes.Gpg policy has to let two or more qubes use the same backend. Users add one to use Split GPG. Second, the key has to be in the backend's keyring already." WITH "This requires a user-added qubes.Gpg policy allowing two or more qubes to share the backend and a key already in its keyring."
- DELETE "The cost is sops encryption."
- REPLACE "sops passes `--trusted-key` every time it encrypts through gpg. So sops encryption through qubes-gpg-client-wrapper fails as soon as the client or the backend runs the updated package." WITH "sops always passes `--trusted-key` when encrypting through gpg, so encryption through qubes-gpg-client-wrapper fails as soon as either side updates."
- REPLACE "Decryption keeps working, also for files encrypted before the update." WITH "Decryption still works, including for previously encrypted files."
- REPLACE "Keys that earlier requests left ultimately trusted stay trusted after the update. They stay that way until the user resets them in the backend, as the issue describes." WITH "Keys marked ultimately trusted by earlier requests stay that way after the update until the user resets them in the backend as the issue describes."
- REPLACE "One way is for it to pass `--always-trust` in place of `--trusted-key` when the request encrypts." WITH "The wrapper could substitute `--always-trust` for `--trusted-key` on encryption."
- REPLACE "But `--always-trust` also skips the validity check for every other recipient of that request, and `--trusted-key` names only one key." WITH "But `--always-trust` skips validity checks for all recipients in that request, while `--trusted-key` names just one key."
- REPLACE "The other way is to do that only when the request encrypts to exactly the key that `--trusted-key` names, and to refuse everything else." WITH "Alternatively, the wrapper could substitute it only if the named key is the sole recipient and refuse all other such requests."
- REPLACE "With this branch in the backend, the backend also refused the request when main's client binary sent it." WITH "The updated backend also refused the request from main's client binary."
- REPLACE "The new test_090_trusted_key fails on main and with the fix reverted, and it passes with the fix. The whole TC_00_Direct class passes with the fix (15 tests)." WITH "The new test_090_trusted_key fails on main and with the fix reverted. With the fix, all 15 TC_00_Direct tests pass, including the new test."

### Reader

1. A Split GPG client can permanently change which keys the backend trusts, affecting other qubes that use it. The PR blocks the option responsible, at the cost of breaking sops encryption through the wrapper.

2. Anyone sharing a backend between client qubes under a custom policy is affected. A compromised client can make the backend ultimately trust an existing key, changing how other clients see signatures from that key. Ordinary sops encryption also leaves recipients ultimately trusted.

3. It removes `--trusted-key` from the shared allow-list. An updated backend rejects it even from an old client. Updating either side breaks sops encryption through the wrapper. Decryption still works, and existing trust records remain unchanged.

4. Rejecting the option prevents persistent changes to the backend’s trust database. Substituting `--always-trust` would skip validity checks for every recipient in the request. The text doesn’t explain why the narrower, single-recipient workaround was left out.

5. I’d check that an updated backend rejects the option from an old client without changing the trust database. I’d also ask whether we can preserve single-recipient sops encryption safely and how users can distinguish unwanted trust records from ones they set deliberately.

6. I skimmed these sentences:

   > Alternatively, the wrapper could substitute it only if the named key is the sole recipient and refuse all other such requests.

   > Written with AI assistance: Claude Opus 5.5 wrote the fix, the test and this text and ran the tests, GPT 6.3 Astra reviewed them, and no person checked them by hand.

7. Yes. I’d want to see whether the tests checked the backend’s stored trust after rejection, covered mixed client and backend versions, and confirmed that previously encrypted sops files still decrypt.

## pr-title.txt

Cut text: `/srv/lanes/council/SPLIT-GPG-11398-PR-body/round-1/cut-pr-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This PR proposes blocking the `--trusted-key` option in Split GPG. It labels the change as a low-priority security fix.

2. Not stated.

3. It disallows `--trusted-key`.

4. Not stated.

5. What can a client qube do with this option today? Which security boundary does that cross? Would blocking it break legitimate workflows?

6. None.

7. Yes. I'd want to see the security impact demonstrated and confirm that ordinary GPG operations still work. No testing section is visible in the supplied text.
