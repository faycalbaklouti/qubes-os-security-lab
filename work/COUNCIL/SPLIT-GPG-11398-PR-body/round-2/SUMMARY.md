# Council SPLIT-GPG-11398-PR-body, round 2 (prose, QubesOS/qubes-app-linux-split-gpg), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-pre-round2.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 35 s |
| reader body-pre-round2.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-pre-round2.md

Cut text: `/srv/lanes/council/SPLIT-GPG-11398-PR-body/round-2/cut-body-pre-round2.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The client controls the gpg options it sends, and `--trusted-key <key>` is enough." WITH "The client controls the gpg options it sends. `--trusted-key <key>` suffices."
- REPLACE "GnuPG stores that key as ultimately trusted in the backend's trust database, and the trust stays after the request." WITH "GnuPG records ultimate trust in that key in the backend's trust database, where it persists after the request."
- REPLACE "The client refuses it too, because both use the same table." WITH "The client shares the table and refuses it too."
- REPLACE "Decryption still works, including for previously encrypted files." WITH "Decryption still works, even for older files."
- REPLACE "Alternatively, the wrapper could substitute it only if the named key is the sole recipient and refuse all other such requests." WITH "Or the wrapper could do this only if the named key is the sole recipient and refuse all other such requests."
- REPLACE "I built packages from main (7cf7339), from this branch, and from this branch with the fix reverted." WITH "I built packages from main (7cf7339) and this branch with and without the fix."
- REPLACE "Normal use through the wrapper worked the same as on main. I checked" WITH "These wrapper checks gave the same results as on main:"
- REPLACE "With the fix, all 15 TC_00_Direct tests pass, including the new test." WITH "With the fix, all 15 TC_00_Direct tests pass."

### Reader

1. A Split GPG client can permanently change which keys the backend trusts, affecting signature verification in other qubes. The PR blocks the option responsible, at the cost of breaking sops encryption through the wrapper.

2. Anyone sharing a backend between qubes through a user-added `qubes.Gpg` policy is affected. A compromised client can grant ultimate trust to a key already in the backend’s keyring. Ordinary sops encryption also leaves its recipients ultimately trusted.

3. It removes `--trusted-key` from the shared allow-list. Either updated side rejects the option, so an old client cannot bypass an updated backend. Existing trust changes remain until the user resets them. sops decryption still works.

4. Rejecting the option prevents lasting changes to the backend’s trust database. Substituting `--always-trust` would skip validity checks for every recipient in the request. The PR leaves the narrower single-recipient alternative open for discussion.

5. I’d check that an updated backend rejects the option from an old client without changing trust, and that the linked issue explains how to identify and reset affected keys. I’d also want a decision on whether to accept the sops regression or support the single-recipient case before merging.

6. I skimmed these sentences:
   - “The client controls the gpg options it sends.”
   - “`--trusted-key` has been allowed since d1b3dff, for sops.”
   - “Written with AI assistance: Claude Opus 5.5 wrote the fix, the test and this text and ran the tests, GPT 6.3 Astra reviewed them, and no person checked them by hand.”

7. Yes. I’d want to see the before-and-after trust result from the second qube, the old-client test, and whether files encrypted before the update still decrypt afterward.
