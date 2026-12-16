# Council RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11398-hold, round 2 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 28 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 1 | not stated: 3 | 30 s |
| cut body.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 32 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 55 s |

RESULT: blocking (1 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11398-hold/round-2/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. A Split GPG client can change which keys the backend trusts. That decision affects every client sharing the backend.

2. One client can make the backend trust an arbitrary key already in its keyring, affecting other clients that rely on the same backend.

3. Not stated.

4. Not stated.

5. What permissions does the client need? Does the trust change persist, and how does it affect operations performed by another client? What prevents it after the fix?

6. None.

7. Yes. I'd want to see one client change the trust setting and a second client observe the effect, before and after the fix. No testing section is visible here.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11398-hold/round-2/cut-body.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "I also reproduced it with a build of main (7cf7339, 2.0.89)." WITH "Also reproduced on main (7cf7339, 2.0.89)."
- REPLACE "A compromised client qube of classic Split GPG can make the backend mark any key in its keyring as ultimately trusted. Sending `--trusted-key KEYID` is enough." WITH "A compromised classic Split GPG client can make the backend mark any key in its keyring as ultimately trusted with `--trusted-key KEYID`."
- REPLACE "GnuPG stores that trust in the backend's trust database. The backend then vouches for the key towards other qubes that use it." WITH "GnuPG records that trust in the backend's trust database, affecting all clients sharing it."
- REPLACE "I reproduced this between real qubes on Qubes OS 4.3.2: after a request from client A, the check of a third-party signature in client B went from `TRUST_UNDEFINED` to `TRUST_ULTIMATE`." WITH "After client A's request, verifying a third-party signature in client B went from `TRUST_UNDEFINED` to `TRUST_ULTIMATE`."
- REPLACE "This requires classic Split GPG, a user-added `qubes.Gpg` policy, multiple clients sharing a backend and a key already in its keyring." WITH "This requires a user-added `qubes.Gpg` policy, a shared backend and a key already in its keyring."
- REPLACE "Use a backend qube `vault` that has its own key and a third party's public key imported, with no trust set." WITH "Use a backend `vault` with its own key and an imported third-party public key with no trust set."
- REPLACE "So every sops run through the wrapper leaves its recipients ultimately trusted in the backend." WITH "Each sops run through the wrapper leaves its recipients ultimately trusted in the backend."
- REPLACE "It removes `--trusted-key` from the allowed options, and the wrapper sends `--always-trust` in its place." WITH "It disallows `--trusted-key` and makes the wrapper send `--always-trust` instead."
- REPLACE "With the patch, the backend refuses the request above (`Forbidden option: --trusted-key`), even when the client is unpatched." WITH "The patched backend rejects the request (`Forbidden option: --trusted-key`) even from an unpatched client."
- REPLACE "Proof, with logs, scripts and the same run on main:" WITH "Logs, scripts and the same run on main:"

### Reader

1. A compromised classic Split GPG client can change which keys the shared backend trusts. Other clients then see signatures from those keys as ultimately trusted, even though their users never granted that trust. The report proposes blocking `--trusted-key` while preserving sops compatibility.

2. Users who allow multiple clients to share a classic Split GPG backend are affected. One client can grant persistent ultimate trust to a key already in the backend's keyring. Even ordinary sops use through the wrapper leaves recipients ultimately trusted. `qubes.Gpg2` is unaffected.

3. The patch rejects `--trusted-key` at the backend, including requests from unpatched clients. The wrapper sends `--always-trust` instead.

4. The option was allowed for sops compatibility. The replacement lets sops encrypt and decrypt without leaving persistent trust in the backend.

5. Does `--always-trust` bypass validity checks for recipients beyond those sops explicitly selected? I'd also check what happens with an old wrapper and a patched backend, and whether users can identify previously affected keys given that `--export-ownertrust` omits them.

6. I skimmed these sentences because the summary and trace already established the result:
   - “It prints `TRUST_UNDEFINED`.”
   - “Step 4 prints `TRUST_UNDEFINED`.”
   - “Step 4 prints `TRUST_ULTIMATE`:”

7. There is no “Testing and verification” fold in the rendered text. I'd open the proof page to see how the patched sops run was checked for persistent trust changes. The visible trace already establishes the original problem.
