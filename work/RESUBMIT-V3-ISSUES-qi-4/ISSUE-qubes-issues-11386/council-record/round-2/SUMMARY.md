# Council RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11386, round 2 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 38 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 78 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11386/round-2/cut-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Anyone who controls a Gentoo mirror, or the network path of a Gentoo template build, can serve their own stage3 tarball and hash file." WITH "Anyone controlling a Gentoo mirror or the template build's network path can serve their own stage3 tarball and hash file."
- REPLACE "I reproduced this with the build script alone on Linux. It reported a good signature on Gentoo's stage3 list despite an unsigned hash appended to it, accepted that hash and extracted a dummy tarball." WITH "On Linux, the build script alone reported a good signature on Gentoo's stage3 list, accepted an unsigned hash appended to it and extracted a dummy tarball."
- REPLACE "The build checks the `.DIGESTS` signature but reads hash lines from the entire file, including unsigned lines. The build accepts an added hash if the signed part lacks a SHA512 hash." WITH "The build checks the `.DIGESTS` signature but reads hashes from the whole file. It accepts an appended hash if the signed part lacks a SHA512 hash."
- REPLACE "On a Linux machine with git, wget, xz, GnuPG and Python 3, save this as `repro.sh` in an empty directory." WITH "On Linux with git, wget, xz, GnuPG and Python 3, save this as `repro.sh` in an empty directory."
- REPLACE "The build stops before extraction because the signed part of `.DIGESTS` has no hash for the tarball." WITH "The build stops before extraction because `.DIGESTS` has no signed hash for the tarball."
- REPLACE "After extraction, `touch` fails and the script exits 1 because the dummy tarball lacks `etc`." WITH "After extraction, the missing `etc` makes `touch` fail and the script exit 1."
- REPLACE "reads the hashes only from the signature-checked output, so an appended line no longer counts, and downloads over HTTPS." WITH "downloads over HTTPS and reads hashes only from verified signed output, ignoring appended lines."
- REPLACE "With its current head (5c2610a), the same script stops with" WITH "At 5c2610a, the same script stops with"
- REPLACE "Only people who build their own Gentoo template are affected." WITH "Only users building their own Gentoo template are affected."

### Reader

1. The Gentoo template builder can accept a stage3 archive whose checksum Gentoo never signed. The report demonstrates this with a dummy archive and links a fix in `qubes-builder-gentoo#15`.

2. Anyone controlling the mirror or network path can substitute an archive that the builder extracts as root. This affects people building their own Gentoo templates on R4.3. The reproduction shows extraction, not a completed template build.

3. The fix switches downloads to HTTPS and reads checksums only from the signed content that GnuPG verified.

4. The current script verifies the signature but searches the entire file for checksums, including unsigned lines. Reading only the verified content closes that gap. HTTPS also protects the download in transit.

5. I’d check that a genuine Gentoo stage3 still builds successfully, how the builder handles the expired signing key shown in the trace, and whether the fix rejects the substituted archive for the stated reason. The proof link still says `PROOF_URL`.

6. “Neither R4.3 template repository lists a Gentoo template ([templates-community](https://yum.qubes-os.org/r4.3/templates-community/rpm/), [templates-community-testing](https://yum.qubes-os.org/r4.3/templates-community-testing/rpm/)).”

   “Written with AI assistance: an AI agent ran the steps and wrote this text, and no person checked them by hand.”

7. There’s no “Testing and verification” section here. I’d open one on the linked PR to see whether a normal build succeeds and how the signing key’s expiration affects the result.
