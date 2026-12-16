# Facts: QubesOS/qubes-builder-gentoo#15

Title: `prepare-chroot-base: verify the stage3 detached signature [sec:low]` (the commit subject plus the tag).
Audience: the package maintainer (fepitre wrote every line of this script). Placement marks: V visible, T in the bold Testing and verification fold, F in a plain trace fold, X leave out.

## Security grounds (V, first paragraph)

- Attacker: someone on the network path of a Gentoo template build. The build downloads from `http://distfiles.gentoo.org`, plain HTTP, by default. qubes-builderv2 doesn't pass `GENTOO_DISTFILES` to the template scripts, so its builds always use that default.
- What they control: the stage3 list (`latest-stage3-amd64-systemd.txt`, which the build doesn't verify), the stage3 tarball and the `.DIGESTS` file the build downloads.
- Boundary: the build's signature check, which should let only a stage3 that Gentoo signed into the template. The build extracts the stage3 as root into the template's root image.
- Precondition: a Gentoo template build. None of the R4.3 template repositories lists a Gentoo template (checked 16 Dec 2026: templates-itl, templates-itl-testing, templates-community, templates-community-testing). The stage3 check must also work at all. In a new qubes-builderv2 Fedora executor container it currently fails for every stage3, before anything is extracted, because gpg 2.4 there ignores the script's `--keyring` (a separate, fail-closed bug, kept out of this PR). It works where root's GnuPG home exists before the build, or with a gpg that doesn't default to keyboxd, such as Ubuntu's.
- Shown: in qubes-builderv2's Fedora executor image, with a local web server answering for distfiles.gentoo.org, `main` extracted a dummy tarball that Gentoo never signed. With the fix the build refused it.

## What breaks and why (V)

- `main` runs `gpg --verify` on the clearsigned `<stage3>.DIGESTS`, then takes SHA512 lines from the whole file with `awk` and checks them with `sha512sum -c`. Lines appended after the signature are read too.
- So an attacker serves a file Gentoo signed that has no SHA512 section of its own (for example `latest-stage3-amd64-systemd.txt`, which is clearsigned), with `# SHA512 HASH` and the hash of their tarball appended. gpg reports a good signature on the signed part, and `sha512sum` accepts the appended line.

## The change (V)

- Download `<stage3>.asc`, the detached signature Gentoo publishes next to each stage3, instead of `.DIGESTS`. Check it with `gpg $GPG_OPTS --verify "${STAGE_DIR}/${STAGE_FILE}.asc" "${STAGE_DIR}/${STAGE_FILE}"`. The hash check and the `pushd`/`popd` around it go: nothing is left to parse, and nothing uses the working directory.
- Why this design: the script already checks the Portage snapshot with a detached signature and gpg's exit status. It adds no dependency and keeps the keys and the error message as they are.
- Why full paths: the stage3 file name comes from the stage3 list, which the build doesn't verify. gpg would read a name starting with a dash as an option. With a bare `--help`, gpg prints its help and exits 0.
- Diff: 1 file, 2 insertions, 8 deletions.
- Mirrors: a mirror set in `GENTOO_DISTFILES` must now serve the `.asc` instead of `.DIGESTS`. Gentoo mirrors carry both: gentoo.osuosl.org, mirror.leaseweb.com/gentoo and ftp.fau.de/gentoo each served the current stage3's `.asc` on 16 Dec 2026 (T or X).
- DemiMarie asked on this PR whether Sequoia should be used. `sqv` would also reject the expired copy of the release key in `keys/`, which gpg accepts with a note. But it needs current Gentoo keys here and `sequoia-sqv` in the qubes-builderv2 executor package lists. This PR keeps gpg. (For the reply; in the body at most one clause, or X.)

## Verification (T: 3-5 plain sentences; F: decisive lines)

- Where: qubes-builderv2 `12fc331` with its podman executor, and an image built from its Fedora Dockerfile (Fedora 42, GnuPG 2.4.9). The image leaves out the Arch Linux devtools step, which Gentoo builds don't use, and adds two test-only layers: sudo without the PAM account check, and root's GnuPG home created before the build. Not on a Qubes OS system; the change is in a build script.
- Before and after: a web server answering for distfiles.gentoo.org served Gentoo's signed stage3 list with a dummy tarball's hash appended as `.DIGESTS`. `main` extracted the dummy tarball. The fix refused it with Gentoo's real `.asc` (`BAD signature`), with the forged file served as the `.asc` (`not a detached signature`) and with no `.asc` (the download fails). It also refused a list that names the stage3 `-h` or `--help`. Reverting the fix brought the extraction back.
- Normal use: `./qb -t gentoo-minimal template prep` with the real files from distfiles.gentoo.org verified and extracted the stage3 on `main` and with the fix. With `GENTOO_DISTFILES=https://gentoo.osuosl.org` the fix did the same. Every run then stops at the Portage snapshot download, on `main` too: the snapshot listing changed, and the script picks a broken file name (separate bug).
- New container: without root's GnuPG home, the stage3 check fails for every stage3 on `main` and with the fix (`gpg: Note: Specified keyrings are ignored due to option "use-keyboxd"`, `gpg: Can't check signature: No public key`). That's why the runs above create the home first.
- Not tested: the Qubes executor (a disposable); a full template build, which stops on `main` at the Portage snapshot download.
- Proof page with all logs, scripts and image layers: PROOF_URL

Decisive lines (F):

Before, `main` (run B1):
```text
gpg: Good signature from "Gentoo Linux Release Engineering (Automated Weekly Release Key) <releng@gentoo.org>" [expired]
stage3-amd64-systemd-20261213T170451Z.tar.xz: OK
  --> Extracting Gentoo gentoo stage3...
### install dir: MODIFIED present
```

After, the fix with Gentoo's real `.asc` (run B4):
```text
gpg: BAD signature from "Gentoo Linux Release Engineering (Automated Weekly Release Key) <releng@gentoo.org>" [expired]
    --> Wrong signature for stage3-amd64-systemd-20261213T170451Z.tar.xz
### install dir: MODIFIED absent
```

Normal use, the fix through `./qb -t gentoo-minimal template prep` with the real files:
```text
gpg: Good signature from "Gentoo Linux Release Engineering (Automated Weekly Release Key) <releng@gentoo.org>" [expired]
  --> Extracting Gentoo gentoo stage3...
  --> Downloading latest Portage...
```

## Limits

- The fix accepts any stage3 that Gentoo signed, an older one included, like any detached-signature check (T or X).
- gpg still accepts the expired copy of the release key in `keys/`, as on `main` (T or X).

## References

- Last lines of the body: `Fixes QubesOS/qubes-issues#11386`.
- The disclosure sentence is added after the writer, from the lane records.
