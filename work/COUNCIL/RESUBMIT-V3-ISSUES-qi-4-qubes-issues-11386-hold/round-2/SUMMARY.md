# Council RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11386-hold, round 2 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 34 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11386-hold/round-2/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "I reproduced this on Linux: the build script alone" WITH "On Linux, the build script alone"
- REPLACE "The default download URL is plain http://distfiles.gentoo.org." WITH "Downloads default to http://distfiles.gentoo.org."
- REPLACE "The build script accepts the unsigned hash and extracts the dummy tarball:" WITH "The script accepts the unsigned hash and extracts the dummy tarball:"
- REPLACE "After extraction, the missing `etc` makes `touch` fail and the script exit 1." WITH "After extraction, `touch` fails without `etc`, so the script exits 1."
- REPLACE "reads hashes only from verified signed output, ignoring appended lines." WITH "reads hashes only from verified signed output."
- REPLACE "Proof (script and both logs, run on 16 Dec 2026 on Ubuntu 24.04 with GnuPG 2.4.4):" WITH "Proof (script and both logs, 16 Dec 2026, Ubuntu 24.04, GnuPG 2.4.4):"

### Reader

1. The Gentoo template builder can accept a stage3 archive whose checksum Gentoo never signed. The report demonstrates this with a dummy archive and points to a fix that rejects it.

2. Anyone controlling a mirror or the download path can substitute the archive that the builder extracts as root. This affects people building their own Gentoo templates, not users installing templates from the R4.3 repositories.

3. The linked PR switches downloads to HTTPS and reads checksums only from the content whose signature was verified.

4. The current signature check and checksum lookup cover different parts of the file. Reading only verified content closes that gap even if the mirror itself is compromised.

5. I’d check that a legitimate stage3 still builds, that a missing signed checksum stops extraction, and whether the expired signing key shown in the trace affects the result. I’d also want to know whether the fix was tested in a full template build.

6. I would have skimmed these sentences:
   - “A local web server supplies the dummy stage3 and its `.DIGESTS`.”
   - “Neither R4.3 template repository lists a Gentoo template ([templates-community](https://yum.qubes-os.org/r4.3/templates-community/rpm/), [templates-community-testing](https://yum.qubes-os.org/r4.3/templates-community-testing/rpm/)).”
   - “Written with AI assistance: AI agents found the bug, ran the steps and wrote this text, and no person checked them by hand.”

7. There is no “Testing and verification” section in the rendered issue. I’d open the linked proof to check the signing-key output and see whether it includes a successful build with a legitimate archive.
