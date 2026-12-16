# Context for shape round 2 of QubesOS/qubes-builder-gentoo#15

Tree under review: b6937a1adf93d5292b611e054cf9538627e04ef4 (commit b13bab7, unsigned; the judge signs it). Base: main c668a71. The patch was written by Claude Opus 5.5. Shape round 1 (Gemini 4 Neon) said shrink on tree 3d495b3; its answers are below, and this tree is the result.

## Shape round 1 responses

# Shape round 1: responses

Author: Claude Opus 5.5 (anthropic/claude-opus-5-5). Tree reviewed: `3d495b31614cbbc18c0e59f12e6aa3ce526c0b1c` (commit `e8f26a1`). Critics: GPT 6.3 Astra returned an empty answer (`failed or refused (0)`, 9 s), so it counts as a review not done. Gemini 4 Neon answered: verdict `shrink`, 1 blocking and 1 non-blocking point.

## Blocking: bare file names on the gpg line, and the leftover `pushd`/`popd`

Accepted. The failure was reproduced before any change, in the qubes-builderv2 Fedora executor image (GnuPG 2.4.9), with the attack harness of this lane: `attack-run.sh` with `make-dash-roots.sh`. The web server answers for distfiles.gentoo.org. It serves a stage3 list whose line 6 names the stage3 `-h` or `--help`, the dummy tarball under that name, and Gentoo's real `.asc` of the real stage3.

| Log | Tree | Stage3 name | gpg | Dummy extracted |
|---|---|---|---|---|
| D3-shape-r1-tree-dash-h | `3d495b3` | `-h` | prints its help text, exit 0 | yes |
| D4-shape-r1-tree-dash-help | `3d495b3` | `--help` | prints its help text, exit 0 | yes |
| D1-main-dash-h | `main` | `-h` | prints its help text, exit 0; then the appended hash passes `sha512sum -c` | yes |
| D2-main-dash-help | `main` | `--help` | `gpg: invalid option "--help.DIGESTS"`, exit 2 | no |

One correction to the critique. It says `main` resists the dash names apart from gpg's exit code for `-h`. In D1, `main` also extracted the dummy: awk takes `-h.DIGESTS` as a file operand after its program text, so the appended hash line passes. On `main` the dash name is one more route into the bug this PR fixes. On tree `3d495b3` it bypassed the fix itself. So the point stands, and it blocks.

Outcome (a), fixed in the owner: the stage3 block of `prepare-chroot-base`, with no new branch. The gpg line now passes `"${STAGE_DIR}/${STAGE_FILE}.asc" "${STAGE_DIR}/${STAGE_FILE}"`, the form the tar line below it already uses. `pushd`/`popd` are gone, since nothing in the block depends on the working directory any more. The Portage block keeps its own `pushd`/`popd` for `md5sum -c`. Its file name can't start with a dash, because the `grep` that finds it requires a leading `portage`.

New commit `b13bab7`, tree `b6937a1adf93d5292b611e054cf9538627e04ef4`. `git diff --shortstat` against `main`: before this round `1 file changed, 2 insertions(+), 6 deletions(-)`, after `1 file changed, 2 insertions(+), 8 deletions(-)`. The two extra lines are deletions (`pushd`, `popd`); no line was added. `bash -n` passes; shellcheck finds the same 9 findings as on `main`; `style-check --kind shape` reports 0 failures and 0 warnings.

The whole proof is re-run on the new tree, with the dash names added as runs B6 (`-h`) and B7 (`--help`).

## Non-blocking: say in the commit message why the paths are full

Accepted. The commit body now ends: "Pass both files with their full path. The file name comes from the stage3 list, which isn't verified, and gpg would read a name starting with a dash as an option." `style-check --kind commit-msg`: 0 failures, 0 warnings.

## Next

Shape round 2 on tree `b6937a1adf93d5292b611e054cf9538627e04ef4`.

## prepare-chroot-base at the reviewed tree, numbered (the whole file)

~~~bash
     1	#!/bin/bash
     2	# vim: set ts=4 sw=4 sts=4 et :
     3	
     4	### prepare-chroot-base : create a base chroot instance of Gentoo
     5	
     6	set -e
     7	if [ "$VERBOSE" -ge 2 ] || [ "$DEBUG" -gt 0 ]; then
     8	    set -x
     9	fi
    10	
    11	INSTALLDIR="$1"
    12	DISTRO="$2"
    13	FLAVOR="${3:-gnome}"
    14	
    15	[ -z "${CACHE_DIR}" ] && CACHE_DIR="/tmp"
    16	mkdir -p "${CACHE_DIR}"
    17	
    18	GPG_KEYRING="$(readlink -f ${CACHE_DIR}/gentoo-trustedkeys.gpg)"
    19	GPG_OPTS="--no-default-keyring --keyring $GPG_KEYRING"
    20	
    21	# shellcheck source=scripts/distribution.sh
    22	. ${TEMPLATE_CONTENT_DIR}/distribution.sh
    23	
    24	if ! [ -f "${INSTALLDIR}/etc/.prepared_base" ]; then
    25	    STAGE_FLAVOR="latest-stage3-amd64-systemd"
    26	    GENTOO_DISTFILES="${GENTOO_DISTFILES:-http://distfiles.gentoo.org}"
    27	
    28	    STAGE_DIR="${CACHE_DIR}/stage"
    29	    PORTAGE_DIR="${CACHE_DIR}/portage"
    30	
    31	    echo "  --> Importing Gentoo keys..."
    32	    gpg $GPG_OPTS --import "${TEMPLATE_CONTENT_DIR}/../keys/gentoo-release.asc.20200704"
    33	
    34	    ## STAGE3
    35	    if ! [ -f "${INSTALLDIR}/etc/.extracted_stage3" ]; then
    36	        # Get info about latest Gentoo stage3
    37	        STAGE_INFO="${GENTOO_DISTFILES}/releases/amd64/autobuilds/${STAGE_FLAVOR}.txt"
    38	        wget -q -N -P "${STAGE_DIR}" "${STAGE_INFO}"
    39	
    40	        # Extract stage3 URL and name
    41	        STAGE_BASEURL="${GENTOO_DISTFILES}/releases/amd64/autobuilds"
    42	        STAGE_URL="${STAGE_BASEURL}/$(sed -n '6p' ${STAGE_DIR}/${STAGE_FLAVOR}.txt | awk '{print $1}')"
    43	        STAGE_FILE="$(basename "${STAGE_URL}")"
    44	
    45	        # Download the stage3
    46	        echo "  --> Downloading Gentoo $DISTRO stage3..."
    47	        wget -q -N -P "${STAGE_DIR}" "${STAGE_URL}"{,.asc}
    48	
    49	        echo "  --> Verifying Gentoo $DISTRO stage3..."
    50	        if ! gpg $GPG_OPTS --verify "${STAGE_DIR}/${STAGE_FILE}.asc" "${STAGE_DIR}/${STAGE_FILE}"; then
    51	            echo "    --> Wrong signature for $STAGE_FILE"
    52	            exit 1
    53	        fi
    54	
    55	        # Extract the stage3
    56	        echo "  --> Extracting Gentoo $DISTRO stage3..."
    57	        tar Jxfp "${STAGE_DIR}/${STAGE_FILE}" -C "${INSTALLDIR}" --xattrs-include='*.*' --numeric-owner
    58	
    59	        touch "${INSTALLDIR}/etc/.extracted_stage3"
    60	    fi
    61	
    62	    ## PORTAGE
    63	    if ! [ -f "${INSTALLDIR}/etc/.extracted_portage" ]; then
    64	        # Download latest Portage
    65	        echo "  --> Downloading latest Portage..."
    66	        # we download the latest archive with a date
    67	        PORTAGE_LATEST="$(curl -s -L http://distfiles.gentoo.org/snapshots/ | grep -o 'portage.*.tar.bz2">' | sed 's/">//g; $d' | tail -1)"
    68	        if [ -z "$PORTAGE_LATEST" ]; then
    69	            echo "    --> Cannot determinate latest Portage date"
    70	            exit 1
    71	        fi
    72	        PORTAGE_URL="${GENTOO_DISTFILES}/snapshots/${PORTAGE_LATEST}"
    73	        wget -q -P "${PORTAGE_DIR}" "${PORTAGE_URL}"{,.gpgsig,.md5sum}
    74	
    75	        echo "  --> Verifying latest Portage..."
    76	        pushd "$PORTAGE_DIR" || exit 1
    77	        if ! gpg $GPG_OPTS --verify "${PORTAGE_LATEST}.gpgsig" "${PORTAGE_LATEST}"; then
    78	            echo "    --> Wrong signature for ${PORTAGE_LATEST}"
    79	            exit 1
    80	        fi
    81	        if ! md5sum -c "${PORTAGE_LATEST}.md5sum"; then
    82	            echo "    --> Wrong checksum for ${PORTAGE_LATEST}"
    83	            exit 1
    84	        fi
    85	        popd
    86	
    87	        # Extract Portage
    88	        echo "  --> Extracting latest Portage..."
    89	        tar xfp "${PORTAGE_DIR}/${PORTAGE_LATEST}" -C "${INSTALLDIR}/usr"
    90	
    91	        # Configure Portage
    92	        echo "  --> Configuring Portage..."
    93	        mkdir -p "${INSTALLDIR}/usr/portage/distfiles"
    94	        mkdir -p "${INSTALLDIR}/usr/portage/packages"
    95	        cat >> "${INSTALLDIR}/etc/portage/make.conf" << EOF
    96	ACCEPT_KEYWORDS="amd64"
    97	ACCEPT_LICENSE="*"
    98	EOF
    99	        touch "${INSTALLDIR}/etc/.extracted_portage"
   100	    fi
   101	
   102	    prepareChroot "${INSTALLDIR}"
   103	    mountCache "${CACHE_DIR}" "${INSTALLDIR}"
   104	
   105	    # Prepare and sync Gentoo overlay
   106	    mkdir -p "${INSTALLDIR}/var/db/repos/gentoo"
   107	    mkdir -p "${INSTALLDIR}/etc/portage/repos.conf"
   108	    cp "${INSTALLDIR}/usr/share/portage/config/repos.conf" "${INSTALLDIR}/etc/portage/repos.conf/gentoo.conf"
   109	    chrootCmd "${INSTALLDIR}" "emerge --sync -q || emerge-webrsync -q"
   110	
   111	    # Setup binary package mirror if requested
   112	    # This is a fragile method as there no built-in Gentoo method
   113	    # for verifying binary packages hosts. It serves only to check
   114	    # mirror owner before adding it into the system. Once added,
   115	    # nothing will prevent emerging a package if the content
   116	    # has changed since the first check.
   117	    # GENTOO_MIRROR=https://gentoo.notset.fr/repo/standard/gnome+9FA64B92F95E706BF28E2CA6484010B5CDC576E2
   118	    if [ -n "${GENTOO_MIRROR}" ]; then
   119	        GENTOO_MIRROR_KEY="$(echo "${GENTOO_MIRROR}"+ | cut -d '+' -f2)"
   120	        GENTOO_MIRROR="$(echo "${GENTOO_MIRROR}"+ | cut -d '+' -f1)"
   121	        if [ -n "${GENTOO_MIRROR_KEY}" ]; then
   122	            if [ -e "${TEMPLATE_CONTENT_DIR}/../keys/${GENTOO_MIRROR_KEY}.asc" ]; then
   123	                gpg $GPG_OPTS --import "${TEMPLATE_CONTENT_DIR}/../keys/${GENTOO_MIRROR_KEY}.asc"
   124	                wget -q -P "${CACHE_DIR}" "${GENTOO_MIRROR}/${FLAVOR}"/Packages{,.gpgsig}
   125	                pushd "${CACHE_DIR}" || exit 1
   126	                if ! gpg $GPG_OPTS --verify Packages.gpgsig Packages; then
   127	                    echo "    --> Wrong signature for ${GENTOO_MIRROR}/${FLAVOR}/Packages"
   128	                    exit 1
   129	                fi
   130	                popd
   131	            else
   132	                echo "Cannot find key ${GENTOO_MIRROR_KEY}.asc in builder-gentoo."
   133	                exit 1
   134	            fi
   135	        fi
   136	        cat >> "${INSTALLDIR}/etc/portage/make.conf" << EOF
   137	FEATURES="\$FEATURES getbinpkg"
   138	PORTAGE_BINHOST="${GENTOO_MIRROR}/${FLAVOR}"
   139	EOF
   140	    fi
   141	
   142	    # See https://forums.gentoo.org/viewtopic-p-8636878.html?sid=abbdb9e370551ba0e1c919fe08a6d5e0#8636878
   143	    chrootCmd "${INSTALLDIR}" 'USE="-truetype" emerge --oneshot freetype harfbuzz'
   144	    chrootCmd "${INSTALLDIR}" 'USE="truetype harfbuzz" emerge --oneshot freetype harfbuzz'
   145	    echo "media-libs/freetype harfbuzz" > "${INSTALLDIR}/etc/portage/package.use/freetype"
   146	
   147	    # Install needed dependencies
   148	    pkgs="fakeroot sudo lsb-release"
   149	    chrootCmd "${INSTALLDIR}" "emerge ${EMERGE_OPTS} -n $pkgs"
   150	
   151	    # Use app-alternatives
   152	    chrootCmd "${INSTALLDIR}" "emerge ${EMERGE_OPTS} app-alternatives/{awk,bc,bzip2,cpio,gzip,lex,sh,tar,yacc}"
   153	
   154	    # Workaround for issue with building sys-apps/groff due to automake version
   155	    echo 'sys-apps/groff' > "${INSTALLDIR}"/etc/portage/package.mask/standard
   156	
   157	    touch "${INSTALLDIR}/etc/.prepared_base"
   158	fi
~~~

## Every gpg, hash, signature and directory-change call in the repository at the reviewed tree

~~~text
prepare-chroot-base:18:GPG_KEYRING="$(readlink -f ${CACHE_DIR}/gentoo-trustedkeys.gpg)"
prepare-chroot-base:32:    gpg $GPG_OPTS --import "${TEMPLATE_CONTENT_DIR}/../keys/gentoo-release.asc.20200704"
prepare-chroot-base:47:        wget -q -N -P "${STAGE_DIR}" "${STAGE_URL}"{,.asc}
prepare-chroot-base:50:        if ! gpg $GPG_OPTS --verify "${STAGE_DIR}/${STAGE_FILE}.asc" "${STAGE_DIR}/${STAGE_FILE}"; then
prepare-chroot-base:73:        wget -q -P "${PORTAGE_DIR}" "${PORTAGE_URL}"{,.gpgsig,.md5sum}
prepare-chroot-base:76:        pushd "$PORTAGE_DIR" || exit 1
prepare-chroot-base:77:        if ! gpg $GPG_OPTS --verify "${PORTAGE_LATEST}.gpgsig" "${PORTAGE_LATEST}"; then
prepare-chroot-base:81:        if ! md5sum -c "${PORTAGE_LATEST}.md5sum"; then
prepare-chroot-base:85:        popd
prepare-chroot-base:122:            if [ -e "${TEMPLATE_CONTENT_DIR}/../keys/${GENTOO_MIRROR_KEY}.asc" ]; then
prepare-chroot-base:123:                gpg $GPG_OPTS --import "${TEMPLATE_CONTENT_DIR}/../keys/${GENTOO_MIRROR_KEY}.asc"
prepare-chroot-base:124:                wget -q -P "${CACHE_DIR}" "${GENTOO_MIRROR}/${FLAVOR}"/Packages{,.gpgsig}
prepare-chroot-base:125:                pushd "${CACHE_DIR}" || exit 1
prepare-chroot-base:126:                if ! gpg $GPG_OPTS --verify Packages.gpgsig Packages; then
prepare-chroot-base:130:                popd
prepare-chroot-base:132:                echo "Cannot find key ${GENTOO_MIRROR_KEY}.asc in builder-gentoo."
scripts/distribution.sh:157:sync-openpgp-key-path = /usr/share/openpgp-keys/9FA64B92F95E706BF28E2CA6484010B5CDC576E2.asc
scripts/distribution.sh:166:    cp "${TEMPLATE_CONTENT_DIR}/../keys/9FA64B92F95E706BF28E2CA6484010B5CDC576E2.asc" "${CHROOT_DIR}/usr/share/openpgp-keys/9FA64B92F95E706BF28E2CA6484010B5CDC576E2.asc"
scripts/packages_qubes_gnome.list:7:app-emulation/qubes-gpg-split
scripts/packages_qubes_xfce.list:7:app-emulation/qubes-gpg-split
~~~

## The same in qubes-builder-archlinux (sibling template builder), main 02f6d3b

~~~text
template_archlinux/00_prepare.sh:29:wget -N -P "$CACHE_DIR" "${BOOTSTRAP_URL}.sig"
template_archlinux/00_prepare.sh:38:gpg --keyring "${CACHE_DIR}/gpghome/pubring.gpg" --verify "${CACHE_DIR}/${BOOTSTRAP_TARBALL}.sig" "${CACHE_DIR}/${BOOTSTRAP_TARBALL}" || exit
~~~

## Proof page for this tree (README of the proof folder)

# QubesOS/qubes-builder-gentoo#15: the stage3 is checked against its detached signature

An attacker on the download path could make the Gentoo template build extract a stage3 of their own as root. The build checked the signature of the stage3 hash file, `.DIGESTS`, but it also trusted hash lines appended after the signature. The fix checks the tarball against the detached signature that Gentoo publishes next to it. These runs, from 16 Dec 2026, show the bypass on `main`, the fix refusing five forged variants, and the bypass coming back when the fix is reverted. They also show that Gentoo's real stage3 still verifies with the fix, from distfiles.gentoo.org and from a mirror.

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

The fix also verifies and extracts the stage3 from a mirror, `GENTOO_DISTFILES=https://gentoo.osuosl.org` ([live-runs.sh](scripts/live-runs.sh), [log](logs/mirror-fix-osuosl.log)). It then stops at the same step.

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

The qb runs ([main](logs/qb-main-new-container.log), [fix](logs/qb-fix-new-container.log)) and the attack runs [A1](logs/attack-A1-main-new-container.log) and [A2](logs/attack-A2-fix-new-container.log) stop there, before anything is extracted. That's why the runs above create the GnuPG home of root first, as on a system where root has used gpg before. Ubuntu's gpg doesn't turn keyboxd on, so there the check works without it.

## Not covered

- The Qubes executor (a disposable).
- A full template build: on `main` every build stops at the Portage snapshot download.
- An older stage3 that Gentoo signed, served with its own `.asc`: the fix accepts it, like any detached-signature check. `02_install_groups.sh` then updates all packages (`emerge --update --deep @world`).

Written with AI assistance: an AI agent ran these tests and wrote this page, and no step was checked by hand.

## Scope decisions (DECISION.md)

# PR #15: decision

QubesOS/qubes-builder-gentoo#15, head `5c2610a7e874e20bcc5ab2759721cc1f8283ed2c` on `fix/gentoo-digests-gpg-decrypt`, base `main` at `c668a7141f33dcf48314ce69541f9b95260cad68` (read from the GitHub snapshot of 2026-12-16T03:03:15Z; `main` checked in a fresh clone at 03:36 UTC, unchanged since 2023-11-01). Open, not a draft, no review, no labels. Two comments: DemiMarie, 14 Dec 16:53 UTC, "Should Sequoia be used instead?"; ours, 14 Dec 19:20 UTC, which said yes and asked her to choose between moving both checks to `sqv` (new key file plus a qubes-builderv2 change) and keeping `gpg` on the stage3 detached signature. No answer since.

## Decision: rewrite

1. Provenance. RESUBMIT-ATTRIB/attribution.json (entry for this PR, updated by DEEP-ATTRIB) gives the patch to Gemini 4 Neon (0.667) and Gemini 4 Carbon (0.333), session "Expanding Qubes security lab and verification passes", 11 Dec. The force-push of 12 Dec 11:32 UTC (`bc829d15` to `5c2610a7`, the Portage regex) came from lane L8, whose messages are 99.8% Gemini 4 Carbon; the log row names no session. No Claude lane wrote any of it, so every line is written again here.
2. Scope. The one commit does four things and its message names two: HTTPS, `gpg --decrypt` parsing, a new refusal of `GENTOO_MIRROR` without a key, and a new Portage snapshot regex. One logical change per commit (C1.6) and nothing beyond the bug (C3.3).
3. Design. Both answers we offered DemiMarie verify the tarball against Gentoo's detached signature and drop the `.DIGESTS` parsing. The same function already verifies the Portage snapshot that way (`gpg $GPG_OPTS --verify "${PORTAGE_LATEST}.gpgsig" "${PORTAGE_LATEST}"`, line 83) and the binhost `Packages` file (line 132). The rewrite takes the option that needs nothing outside this repository; the `sqv` option stays a question to her (PLAN.md).

## Owner note (C1.2)

1. Owner: the stage3 block of `prepare-chroot-base` (lines 35-66 on `main`), which downloads the tarball and its signature file, checks them and extracts the tarball as root. The state the bug is about is "which bytes Gentoo signed"; with a detached signature, gpg's result covers the tarball itself.
2. Existing pattern: the Portage block's `wget ... "${PORTAGE_URL}"{,.gpgsig,.md5sum}` plus `gpg $GPG_OPTS --verify <sig> <file>` (lines 79, 83); the binhost block (lines 130-132); qubes-builder-archlinux `template_archlinux/00_prepare.sh` line 38 (`gpg --verify tarball.sig tarball`). Searched: `git grep -n -E 'gpg|DIGESTS|sha512sum|md5sum'` in the repository; `DIGESTS` and `sha512sum` occur only in lines 47-55.
3. Sibling entry points: the Portage snapshot and the binhost index both use a detached signature and no parsing.
4. Places this patch will change: `prepare-chroot-base` line 47 (the download) and lines 50-59 (the directory change, the check and the hash check).

Duplication count (C3.7): `gpg $GPG_OPTS --verify`: 3 places on base (stage3 `.DIGESTS` line 51, Portage line 83, binhost line 132), 3 on head (the stage3 call now takes the detached signature and the tarball, like the other two). Hash parsing (`awk`/`sha512sum`): 1 place on base, 0 on head. No logic added, so no second place does the same job.

## Dropped from the PR, each a tracker note

- Refusing `GENTOO_MIRROR` without `+<key>`. It reverses fepitre's own commits `b127cae` ("Allow GENTOO_MIRROR without signed 'Packages' file", 2020-10-16) and `1527497` ("Fix add of binhost without key", 2020-10-18). The comment above the block says even a keyed binhost is checked only once. It isn't needed for the stage3 bug, and it would stop builds that use an unkeyed mirror on purpose. Note: `tracker-notes/gentoo-mirror-without-key.md`.
- The Portage snapshot regex. `main` fails at the Portage download today: the snapshot listing now carries `title="..."` attributes, so `grep -o 'portage.*.tar.bz2">'` returns `portage-20261215.tar.bz2" title="portage-20261215.tar.bz2` (checked 16 Dec 03:44 UTC). That is a non-security functional bug with its own cause; under the user's decision of 14 Dec it goes to a tracker note with the one-line fix and its test. Note: `tracker-notes/portage-snapshot-listing.md`.
- `${GENTOO_DISTFILES}` for the snapshot listing. It changes where users with a mirror read the listing from.
- HTTPS for distfiles.gentoo.org, dropped after the plan round (round-1/RESPONSES.md, non-blocking point 2). With the fix, an on-path attacker can only replay an older Gentoo-signed stage3, and the build updates `@world` afterwards. Note: `tracker-notes/https-distfiles.md`.

Found while re-proving, also a tracker note: in a new qubes-builderv2 Fedora executor container the stage3 check fails for every stage3 on `main` and with the fix, because gpg 2.4 there switches to keyboxd and ignores `--keyring` (`tracker-notes/gpg-keyboxd-fresh-home.md`). It fails closed, it is a separate bug, and it is non-security, so it stays out of this PR. It narrows who can be attacked: the bypass needs a build where the stage3 check works at all (root's GnuPG home existing before the build, or a gpg without the keyboxd default such as Ubuntu's). FACTS.md states that precondition.

## Kept

- The stage3 fix, written again as the detached-signature check.

## Shape round 1: dash names (blocking, fixed)

The shape critic, Gemini 4 Neon, found that the first rewrite (tree `3d495b3`) passed bare file names to gpg after `pushd`. The stage3 name comes from line 6 of the stage3 list, which the build doesn't verify. A list naming the stage3 `-h` or `--help` made gpg print its help and exit 0, and the dummy tarball was extracted (lane logs D3 and D4). Outcome (a), fixed in the owner: the gpg line takes `"${STAGE_DIR}/${STAGE_FILE}.asc" "${STAGE_DIR}/${STAGE_FILE}"`, the form of the tar line below it and of the archlinux sibling. `pushd`/`popd` are gone, since nothing in the block uses the working directory any more. The Portage name can't start with a dash: the `grep` that finds it requires a leading `portage`. On `main` the dash name is another route into the same bypass (log D1). Answers: `COUNCIL/RESUBMIT-V3-builder-gentoo-PR-15-shape/round-1/RESPONSES.md`.

## Commits and tests

One commit: `prepare-chroot-base: verify the stage3 detached signature` (`b13bab7`, tree `b6937a1adf93d5292b611e054cf9538627e04ef4`), ending `Fixes QubesOS/qubes-issues#11386`.

The repository has no unit tests and no lint job (`.gitlab-ci.yml` includes only the r4.1 Gentoo chroot and template-build jobs), so there are no test commits. The commit is checked with `bash -n`, `shellcheck` (9 findings on base, the same 9 on head) and the end-to-end arms in the proof folder.

## Size

`git diff --shortstat` against `main`: before (PR head `5c2610a`) `2 files changed, 13 insertions(+), 5 deletions(-)`; first rewrite (`5ef679a`/`e8f26a1`, tree `3d495b3`) `1 file changed, 2 insertions(+), 6 deletions(-)`; final (`b13bab7`) `1 file changed, 2 insertions(+), 8 deletions(-)`. The two extra lines are the deleted `pushd`/`popd`; no line was added.

## Where the brief was read as a suggestion

The brief's rule for Gemini-written code says to keep the behaviour, the tests and the commit layout. The behaviour kept is the one the PR exists for: a stage3 Gentoo didn't sign is not extracted. The mechanism changes for the reasons in point 3, and the commit layout changes because the old single commit held four changes.
