# Council RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11386, round 1 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 32 s |
| reader body.md: openai/gpt-6.3-astra | ok | 1 | not stated: 3 | 33 s |

RESULT: blocking (1 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11386/round-1/cut-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The build then extracts that stage3 as root and makes the template from it, and the attacker needs no signing key." WITH "The build extracts it as root and builds the template from it. The attacker needs no signing key."
- REPLACE "I reproduced this with the build script alone on Linux. It reported a good signature on Gentoo's signed stage3 list with an unsigned hash line added to the end." WITH "Tested alone on Linux, the build script reported a good signature on Gentoo's stage3 list despite an unsigned hash appended to it."
- DELETE "It accepted that hash and extracted a dummy tarball."
- REPLACE "The build checks the signature of the `.DIGESTS` file. Then it reads hash lines from the whole file, whether they are signed or not." WITH "The build checks the `.DIGESTS` signature but reads hash lines from the entire file, including unsigned lines."
- REPLACE "An added hash is accepted if the signed part has no SHA512 hash of its own." WITH "The build accepts an added hash if the signed part lacks a SHA512 hash."
- REPLACE "It serves a dummy stage3 and its `.DIGESTS` from a local web server, so you don't need a network attacker." WITH "A local web server supplies the dummy stage3 and its `.DIGESTS`."
- REPLACE "The build script stops before it extracts the tarball, because the signed part of the `.DIGESTS` file has no hash for it." WITH "The build stops before extraction because the signed part of `.DIGESTS` has no hash for the tarball."
- REPLACE "After the extraction, the script exits 1 at a `touch`, because the dummy tarball has no `etc` directory." WITH "After extraction, `touch` fails and the script exits 1 because the dummy tarball lacks `etc`."
- REPLACE "Limitation: this only affects people who build a Gentoo template themselves." WITH "Only people who build their own Gentoo template are affected."

### Reader

1. A Gentoo template build can accept a stage3 tarball whose hash Gentoo never signed. The build verifies the signature on one part of the file but reads hashes from the whole file, then extracts the tarball as root.

2. Anyone controlling the mirror or network path can substitute their own tarball without a signing key. This affects people who build their own Gentoo templates. Neither R4.3 template repository distributes one.

3. The linked fix rejects the substituted tarball before extraction. How it changes signature or checksum verification is not stated.

4. Not stated.

5. I’d check that the fix accepts hashes only from the signed content and that a normal Gentoo template build still succeeds. I’d also ask why GnuPG reports an expired key, whether the test ran as root, and whether the full template build was tested. The proof link is still `PROOF_URL`.

6. I would have skimmed these sentences:
   > Tested alone on Linux, the build script reported a good signature on Gentoo's stage3 list despite an unsigned hash appended to it.

   > Written with AI assistance: an AI agent ran the steps and wrote this text, and no person checked them by hand.

7. There’s no “Testing and verification” section to open. I’d follow the proof link once it works to check the before and after logs, especially the expired key warning and where the patched script stops.
