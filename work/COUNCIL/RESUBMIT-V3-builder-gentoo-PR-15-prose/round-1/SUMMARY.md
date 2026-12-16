# Council RESUBMIT-V3-builder-gentoo-PR-15-prose, round 1 (prose, QubesOS/qubes-builder-gentoo), author Claude Fable 5.1 (anthropic/claude-fable-5-1)

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r1.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 38 s |
| reader body-r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 27 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-builder-gentoo-PR-15-prose/round-1/cut-body-r1.md` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "An attacker on the network path of a Gentoo template build, which downloads over plain HTTP by default, controls the stage3 list, the tarball and its signed checksum file, and can get a tarball of their own past the signature check and extracted as root into the template." WITH "Gentoo template builds use plain HTTP by default. An attacker on the download path controls the stage3 list, tarball and signed checksum file. They can bypass the signature check and have the build extract their own tarball as root into the template."
- REPLACE "I showed this in qubes-builderv2's Fedora executor image, with a local web server answering for distfiles.gentoo.org: `main` extracted a dummy tarball that Gentoo never signed." WITH "In qubes-builderv2's Fedora executor image, `main` extracted a dummy tarball that Gentoo never signed."
- REPLACE "This needs a Gentoo template build, and no R4.3 template repository lists a Gentoo template." WITH "No R4.3 template repository lists a Gentoo template."
- REPLACE "The stage3 check must also work at all." WITH "The stage3 check must otherwise work."
- REPLACE "That is a separate, fail-closed bug and stays out of this PR." WITH "This separate bug fails closed."
- REPLACE "The check verifies the signature of the clearsigned digests file, then takes SHA512 lines from the whole file, so a hash line appended after the signature is trusted." WITH "The build verifies the clearsigned digests file but trusts SHA512 lines from the whole file, including those appended after the signature."
- REPLACE "Served as the digests file with a hash line appended, it gets a good signature and the appended hash passes." WITH "Served as the digests file, it passes both checks with an appended hash."
- DELETE "Nothing is left to parse."
- REPLACE "Both files are passed with their full path. The file name comes from the stage3 list, which isn't verified, and gpg would read a name starting with a dash as an option." WITH "The build passes both full paths so gpg won't read a name starting with a dash from the unverified stage3 list as an option."
- REPLACE "I ran this with qubes-builderv2's podman executor, in an image built from its Fedora Dockerfile with root's GnuPG home created before the build, so the stage3 check works at all." WITH "I used qubes-builderv2's podman executor with an image built from its Fedora Dockerfile and created root's GnuPG home before the build."
- REPLACE "With the local web server serving Gentoo's signed stage3 list plus a dummy tarball's hash as the digests file, `main` extracted the dummy tarball." WITH "A local server stood in for distfiles.gentoo.org and served Gentoo's signed stage3 list plus the dummy tarball's hash as `.DIGESTS`. `main` extracted it."
- REPLACE "`./qb -t gentoo-minimal template prep` with the real files, and with `GENTOO_DISTFILES=https://gentoo.osuosl.org`, verified and extracted the stage3 with the fix as on `main`, then stopped at the Portage snapshot download on both (a separate bug in the snapshot file name)." WITH "`./qb -t gentoo-minimal template prep` verified and extracted the real stage3 on `main` and with the fix. The fix also did so with `GENTOO_DISTFILES=https://gentoo.osuosl.org`. All three runs stopped at the Portage snapshot download due to a separate file name bug."

### Reader

1. This fixes a signature verification bypass in Gentoo template builds. Someone who controls the HTTP download can get the builder to extract a tarball Gentoo never signed. The fix checks Gentoo’s signature on the tarball itself.

2. People building their own Gentoo templates over HTTP are affected when the existing GnuPG check works. A fresh Fedora executor currently stops before extraction because of a separate GnuPG problem. No R4.3 template repository offers a Gentoo template.

3. The builder downloads the `.asc` file instead of `.DIGESTS` and verifies the tarball directly. It passes both files to GnuPG by their full paths so a filename from the unverified list cannot be interpreted as an option.

4. The current code accepts checksums outside the signed part of a file. Verifying the tarball directly removes that ambiguity, uses signatures Gentoo already publishes and follows the existing Portage snapshot verification code.

5. I’d check that a genuine stage3 still builds, that an unsigned or mismatched tarball is rejected before extraction, and that a missing signature stops the build. I’d also want to know exactly what changed in the Fedora executor setup to get past the separate GnuPG failure.

6. I would have skimmed these sentences:

   > The stage3 check must otherwise work.

   > This separate bug fails closed.

   > Written with AI assistance: AI agents found the bug, wrote the patch and this description and ran the tests in a qubes-builderv2 container, and nothing was checked by hand.

7. Yes. The first paragraph says the Fedora executor extracted an unsigned tarball, while the second says a fresh Fedora executor rejects every stage3. I’d open the section to see which setup reproduced the bypass and whether the fixed build accepted a genuine Gentoo tarball under the same conditions.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-builder-gentoo-PR-15-prose/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This is a low-priority security change to how the Gentoo builder prepares the base chroot. It concerns the authenticity of the stage3 archive.

2. Not stated.

3. `prepare-chroot-base` verifies the detached signature for stage3.

4. Not stated.

5. Which signing keys does the builder trust? Does it reject a missing or invalid signature before extracting the archive? Does a normal build still succeed?

6. None.

7. Yes. I'd look for evidence that the builder rejects a tampered archive and accepts a correctly signed one. The title alone doesn't establish either result.
