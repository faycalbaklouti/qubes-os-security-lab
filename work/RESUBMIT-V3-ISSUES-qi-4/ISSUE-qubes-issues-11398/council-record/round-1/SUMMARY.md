# Council RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11398, round 1 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 38 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11398/round-1/cut-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The client only has to send `--trusted-key KEYID`, and GnuPG keeps that trust in the trust database of the backend." WITH "Sending `--trusted-key KEYID` is enough. GnuPG stores that trust in the backend's trust database."
- REPLACE "The backend then vouches for the key towards other qubes that use it." WITH "The backend then vouches for that key to its other clients."
- REPLACE "I reproduced this between real qubes on Qubes OS 4.3.2: after a request from client A, the check of a third-party signature in client B went from `TRUST_UNDEFINED` to `TRUST_ULTIMATE`." WITH "After client A's request, client B's check of a third-party signature went from `TRUST_UNDEFINED` to `TRUST_ULTIMATE`."
- REPLACE "This only affects classic Split GPG with a user-added `qubes.Gpg` policy, where more than one client uses the same backend and the key is already in the backend's keyring." WITH "This requires classic Split GPG, a user-added `qubes.Gpg` policy, multiple clients sharing a backend and a key already in its keyring."
- REPLACE "In `client-b`, run step 2 again." WITH "Repeat step 2."
- REPLACE "Step 4 prints `TRUST_UNDEFINED`, as in step 2." WITH "Step 4 prints `TRUST_UNDEFINED`."
- REPLACE "Because of this, every sops run through the wrapper also leaves its recipients ultimately trusted in the backend." WITH "So every sops run through the wrapper leaves its recipients ultimately trusted in the backend."
- REPLACE "The key also doesn't show up in `gpg --export-ownertrust`." WITH "`gpg --export-ownertrust` omits the key."
- REPLACE "Would you accept this approach as a PR, with the wrapper sending `--always-trust` instead of `--trusted-key`?" WITH "Would you accept this approach as a PR?"

### Reader

1. A compromised classic Split GPG client can permanently change how the shared backend trusts a third party’s key. Other clients then see that key as ultimately trusted when verifying signatures.

2. Users who allow multiple client qubes to share a classic Split GPG backend are affected. One client can change another client’s verification result without the user approving a trust change. Split GPG 2 is unaffected.

3. The proposed patch rejects `--trusted-key` in the backend and substitutes `--always-trust` in the wrapper so sops can still encrypt and decrypt without leaving persistent trust changes.

4. Blocking the option in the backend protects against unpatched or compromised clients. The wrapper substitution preserves the sops functionality that originally prompted the exception.

5. Does `--always-trust` broaden trust beyond the recipients sops explicitly selects? I’d also check how users can identify and repair existing trust changes, given that `--export-ownertrust` omits the affected key.

6. I skimmed these sentences:
   - “I also reproduced it with a build of main (7cf7339, 2.0.89).”
   - “Sending `--trusted-key KEYID` is enough.”
   - “Written with AI assistance: an AI agent ran the test between real qubes and wrote this text, and no person checked them by hand.”

7. There’s no collapsed “Testing and verification” section in the rendered issue. I’d open the linked proof page to check the sops compatibility test and confirm that the patched backend leaves trust unchanged. The visible trace already establishes the original problem.
