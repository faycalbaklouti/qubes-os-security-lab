# Council RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11398-hold, round 3 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut issue-as-read.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 37 s |
| reader issue-as-read.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## issue-as-read.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11398-hold/round-3/cut-issue-as-read.md` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "GnuPG records that trust in the backend's trust database, affecting all clients of that backend." WITH "GnuPG stores that trust in the backend's trust database, affecting all its clients."
- REPLACE "I reproduced this between real qubes on Qubes OS 4.3.2: after client A's request, verifying a third-party signature in client B went from `TRUST_UNDEFINED` to `TRUST_ULTIMATE`." WITH "After client A's request, client B's result for the same third-party signature changed from `TRUST_UNDEFINED` to `TRUST_ULTIMATE`."
- REPLACE "`--trusted-key` is on the allowed list so that sops can use it through `qubes-gpg-client-wrapper` (d1b3dff, #5595)." WITH "`--trusted-key` is allowed for sops via `qubes-gpg-client-wrapper` (d1b3dff, #5595)."
- REPLACE "Each sops run through the wrapper leaves its recipients ultimately trusted in the backend." WITH "Each such run leaves the recipients ultimately trusted in the backend."
- REPLACE "It disallows `--trusted-key` and makes the wrapper send `--always-trust` instead." WITH "It blocks `--trusted-key` and switches the wrapper to `--always-trust`."

### Reader

1. A compromised classic Split GPG client can permanently change how a shared backend trusts a third-party key. Other clients then see that key as ultimately trusted when verifying the same signature, even though they never changed their trust settings.

2. Users who allow multiple clients to share a classic `qubes.Gpg` backend are affected. One compromised client can change the trust assigned to any key already in the backend’s keyring. `qubes.Gpg2` is unaffected.

3. The patch rejects `--trusted-key` at the backend and changes the wrapper to use `--always-trust`. The reported tests show that sops still encrypts and decrypts without leaving persistent trust behind.

4. The wrapper needs to support sops encryption without changing trust for other clients. Blocking the option at the backend also protects against clients that haven't been updated.

5. I'd check whether `--always-trust` applies more broadly than intended, whether existing clients besides sops rely on `--trusted-key`, and whether the workaround restores the original verification result. I'd also ask how users can identify affected keys when `--export-ownertrust` omits them.

6. I would skim these sentences:
   - “Also reproduced on main (7cf7339, 2.0.89).”
   - “It prints `TRUST_UNDEFINED`.”
   - “Step 4 prints `TRUST_UNDEFINED`.”
   - “Written with AI assistance: an AI agent ran the test between real qubes and wrote this text, and no person checked them by hand.”

7. There is no “Testing and verification” section in the rendered issue. I'd open the linked proof page before accepting the patch to check the sops regression test and confirm that the replacement leaves the backend’s trust database unchanged.
