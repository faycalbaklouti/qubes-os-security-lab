# Council FINDINGS-EXP-U48-A2, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut readme.patch: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 36 s |
| reader readme.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## readme.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U48-A2/round-3/cut-readme.patch` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The four test certificates aren't published, because the tracker keeps no `.pem` files, and neither are their private keys." WITH "The tracker excludes `.pem` files, including the four test certificates. Their private keys are unpublished."
- REPLACE "The table lists each certificate's SHA-256 fingerprint and the `scripts/build.sh` line that made it. `build.sh` makes new keys on every run, so a rerun gives new fingerprints." WITH "Each `scripts/build.sh` run generates new keys, so the fingerprints change."
- REPLACE "What it was" WITH "Role"
- REPLACE "SHA-256 fingerprint of the certificate" WITH "Certificate SHA-256 fingerprint"
- REPLACE "second self-signed CA certificate with the same name, which dom0 doesn't trust (case F3)" WITH "second self-signed CA with the same name, untrusted by dom0 (case F3)"

### Reader

1. This corrects the documentation for the `update-heads` verification tests. It identifies the four test certificates used in the original run and explains why rebuilding them produces different fingerprints.

2. Anyone trying to reproduce the tests is told to look for certificates in `standin-evidence/` that the tracker excludes.

3. It corrects the directory description, lists each certificate’s role, fingerprint and generation step, and gives a command to print a fingerprint.

4. The tracker excludes `.pem` files, and each build generates fresh keys. Recording the original fingerprints identifies the certificates used without suggesting that a new build will reproduce them exactly.

5. I’d check the fingerprints against the original run and the certificate roles against `build.sh`. Can a reader verify the published signatures without the original public certificates?

6. None. I skimmed the fingerprint values, but no sentences.

7. No. There’s no “Testing and verification” section in the supplied excerpt. For this documentation change, I’d go straight to the original evidence and build script.
