# Context for the prose round of QubesOS/qubes-builder-gentoo#15

The body replaces the description of an open PR whose branch is force-pushed to the revision below. Every claim in the body must be visible on the proof page it links (PROOF_URL, the README below). The fact sheet the writer used and the final diff follow.

## Proof page (README of the proof folder that PROOF_URL points to)

# QubesOS/qubes-builder-gentoo#15: the stage3 is checked against its detached signature

An attacker on the download path could make the Gentoo template build extract a stage3 of their own as root. The build checked the signature of the stage3 hash file, `.DIGESTS`, but it also trusted hash lines appended after the signature. The fix checks the tarball against the detached signature that Gentoo publishes next to it. These runs, from 16 Dec 2026, show the bypass on `main`, the fix refusing five forged variants, and the bypass coming back when the fix is reverted. They also show that Gentoo's real stage3 still verifies with the fix, from distfiles.gentoo.org and from a mirror.

None of the R4.3 template repositories lists a Gentoo template, so only people who build one themselves are affected ([template-repos-check.sh](scripts/template-repos-check.sh), [log](logs/template-repos-check.log)).

## What ran

- Three trees of qubes-builder-gentoo. The first is `main` at `c668a71`. The second is the fix, tree `b6937a1`, which the logs name by an unsigned commit, `b13bab7`. The third reverts the fix on top of it, so its build script is the same as on `main`.
- qubes-builderv2 at `12fc331`, with its podman executor. The image comes from `dockerfiles/fedora.Dockerfile` of qubes-builderv2: Fedora 42 with GnuPG 2.4.9 and wget2 2.2.1 ([image-versions.log](logs/image-versions.log)). The Arch Linux devtools step is left out, because gitlab.archlinux.org refused the clone with HTTP 403, and Gentoo builds don't use it ([executor-image.diff](scripts/executor-image.diff)).
- Two test-only layers on that image. [test-layer-sudo.Dockerfile](scripts/test-layer-sudo.Dockerfile) turns off the PAM account check of sudo: without it, sudo failed in privileged containers on this host before any build step. [test-layer-gnupg-home.Dockerfile](scripts/test-layer-gnupg-home.Dockerfile) creates the GnuPG home of root before the build (see the last section).
- [final-runs.sh](scripts/final-runs.sh) runs everything below. Linux host with podman 4.9.3 and KSM on. Nothing here depends on timing or memory. Paths in the logs are shortened to `/home/user/gentoo-test`.

## The attack

[attack-run.sh](scripts/attack-run.sh) starts the executor image with `--add-host distfiles.gentoo.org:127.0.0.1` and a web server on port 80 that plays the attacker. The build downloads from `http://distfiles.gentoo.org` by default. The script runs the first two stage scripts as root, in the environment that `prepare-image` of qubes-builderv2 sets up: `env -i` with the variables of the template Makefile. The server sends what [make-forged-roots.sh](scripts/make-forged-roots.sh) prepares:

- Gentoo's real, signed `latest-stage3-amd64-systemd.txt`;
- a dummy stage3 that holds one file, `MODIFIED`;
- as `.DIGESTS`, that signed list with `# SHA512 HASH` and the dummy's hash appended.

The build doesn't verify the stage3 list, so the attacker also chooses the file name. In runs B6 and B7 the list names the stage3 `-h` or `--help` ([make-dash-roots.sh](scripts/make-dash-roots.sh)). The fix passes full paths to gpg, so it can't read such a name as an option.

| Run | Tree | Served as `<stage3>.asc` | Result | `MODIFIED` extracted |
|---|---|---|---|---|
| [B1](logs/attack-B1-main-forged-digests.log) | `main` | not fetched (`main` uses `.DIGESTS`) | `Good signature`, then `stage3-...tar.xz: OK` | yes |
| [B2](logs/attack-B2-fix-no-asc.log) | fix | nothing (HTTP 404) | wget exits 8 | no |
| [B3](logs/attack-B3-fix-forged-digests-as-asc.log) | fix | the forged `.DIGESTS` | `not a detached signature` | no |
| [B4](logs/attack-B4-fix-real-asc.log) | fix | Gentoo's real `.asc` for the real stage3 | `BAD signature` | no |
| [B5](logs/attack-B5-fix-reverted-forged-digests.log) | fix reverted | not fetched | `Good signature`, then `OK` | yes |
| [B6](logs/attack-B6-fix-name-dash-h.log) | fix | Gentoo's real `.asc`, stage3 named `-h` | `BAD signature` | no |
| [B7](logs/attack-B7-fix-name-dash-help.log) | fix | Gentoo's real `.asc`, stage3 named `--help` | `BAD signature` | no |

B1 on `main`:

```text
gpg: Good signature from "Gentoo Linux Release Engineering (Automated Weekly Release Key) <releng@gentoo.org>" [expired]
stage3-amd64-systemd-20261213T170451Z.tar.xz: OK
  --> Extracting Gentoo gentoo stage3...
### install dir: MODIFIED present
```

B4 with the fix:

```text
gpg: BAD signature from "Gentoo Linux Release Engineering (Automated Weekly Release Key) <releng@gentoo.org>" [expired]
    --> Wrong signature for stage3-amd64-systemd-20261213T170451Z.tar.xz
### install dir: MODIFIED absent
```

## Normal use

`./qb -t gentoo-minimal template prep` downloads the real files from distfiles.gentoo.org ([prep-runs.sh](scripts/prep-runs.sh), [main.yml](scripts/main.yml), [fix.yml](scripts/fix.yml)):

| Tree | Result |
|---|---|
| `main` ([log](logs/qb-main-gnupg-home.log)) | `Good signature` on `.DIGESTS`, `OK`, stage3 extracted, stops at "Downloading latest Portage" |
| fix ([log](logs/qb-fix-gnupg-home.log)) | `Good signature` on the `.asc`, stage3 extracted, stops at the same step |

The fix also verifies and extracts the stage3 from a mirror, `GENTOO_DISTFILES=https://gentoo.osuosl.org` ([live-runs.sh](scripts/live-runs.sh), [log](logs/mirror-fix-osuosl.log)). It then stops at the same step. A mirror must now serve the `.asc` instead of `.DIGESTS`. Gentoo's own server and three mirrors serve both next to the current stage3 ([mirror-asc-check.sh](scripts/mirror-asc-check.sh), [log](logs/mirror-asc-check.log)).

Every run stops at the Portage snapshot download, with and without the fix. The snapshot list on distfiles.gentoo.org now has a `title` attribute on each link. So the pattern on `main` picks a broken file name, and wget exits 8 ([portage-listing-check.log](logs/portage-listing-check.log)):

```text
PORTAGE_LATEST=[portage-20261215.tar.bz2" title="portage-20261215.tar.bz2]
wget exit code: 8
```

## New executor containers

In a new executor container root has no GnuPG home. The key import in the script creates it with `use-keyboxd`, and from then on gpg ignores the `--keyring` option of the script ([gpg-home-probe.log](logs/gpg-home-probe.log), [gpg-home-probe.sh](scripts/gpg-home-probe.sh): no key is visible to the next call). So the stage3 check fails for every stage3, on `main` and with the fix:

```text
gpg: Note: Specified keyrings are ignored due to option "use-keyboxd"
gpg: Can't check signature: No public key
    --> Wrong signature for stage3-amd64-systemd-20261213T170451Z.tar.xz
```

The qb runs ([main](logs/qb-main-new-container.log), [fix](logs/qb-fix-new-container.log)) and the attack runs [A1](logs/attack-A1-main-new-container.log) and [A2](logs/attack-A2-fix-new-container.log) stop there, before anything is extracted. That's why the runs above create the GnuPG home of root first, as on a system where root has used gpg before. Ubuntu's gpg doesn't turn keyboxd on, so there the check works without it. GnuPG 2.4.4 on Ubuntu 24.04 sees all four keys in each case of the probe ([ubuntu-probe.sh](scripts/ubuntu-probe.sh), [log](logs/gpg-home-probe-ubuntu.log)).

## Not covered

- The Qubes executor (a disposable).
- A full template build: on `main` every build stops at the Portage snapshot download.
- An older stage3 that Gentoo signed, served with its own `.asc`: the fix accepts it, like any detached-signature check. `02_install_groups.sh` then updates all packages (`emerge --update --deep @world`).

Written with AI assistance: an AI agent ran these tests and wrote this page, and no step was checked by hand.

## Fact sheet given to the writer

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

## The revision (commit message and diff)

~~~diff
prepare-chroot-base: verify the stage3 detached signature

Anyone who can change the plain-HTTP download could make the build
extract a stage3 tarball of their own as root. The stage3 check
verified the signature of the clearsigned .DIGESTS file, but then took
SHA512 lines from the whole file, so a hash line appended after the
signature was trusted.

Verify the tarball against the detached signature that Gentoo
publishes next to it, as the script already does for the Portage
snapshot. Pass both files with their full path. The file name comes
from the stage3 list, which isn't verified, and gpg would read a name
starting with a dash as an option.

Fixes QubesOS/qubes-issues#11386

diff --git a/prepare-chroot-base b/prepare-chroot-base
index c724d33..4832daa 100755
--- a/prepare-chroot-base
+++ b/prepare-chroot-base
@@ -44,19 +44,13 @@ if ! [ -f "${INSTALLDIR}/etc/.prepared_base" ]; then
 
         # Download the stage3
         echo "  --> Downloading Gentoo $DISTRO stage3..."
-        wget -q -N -P "${STAGE_DIR}" "${STAGE_URL}"{,.DIGESTS}
+        wget -q -N -P "${STAGE_DIR}" "${STAGE_URL}"{,.asc}
 
         echo "  --> Verifying Gentoo $DISTRO stage3..."
-        pushd "$STAGE_DIR" || exit 1
-        if ! gpg $GPG_OPTS --verify "$STAGE_FILE.DIGESTS"; then
+        if ! gpg $GPG_OPTS --verify "${STAGE_DIR}/${STAGE_FILE}.asc" "${STAGE_DIR}/${STAGE_FILE}"; then
             echo "    --> Wrong signature for $STAGE_FILE"
             exit 1
         fi
-        if ! awk '/SHA512 HASH/{getline;print}' "$STAGE_FILE.DIGESTS" | sed '/CONTENTS/d' | sha512sum -c; then
-            echo "    --> Wrong checksum for $STAGE_FILE"
-            exit 1
-        fi
-        popd
 
         # Extract the stage3
         echo "  --> Extracting Gentoo $DISTRO stage3..."
~~~
