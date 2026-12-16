# Context for the shape round of QubesOS/qubes-builder-gentoo#15

Tree under review: 3d495b31614cbbc18c0e59f12e6aa3ce526c0b1c (commit e8f26a1, unsigned; the judge signs it). Base: main c668a71. The patch was written by Claude Opus 5.5; patch round 2 was clean (GPT 6.3 Astra).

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
    50	        pushd "$STAGE_DIR" || exit 1
    51	        if ! gpg $GPG_OPTS --verify "$STAGE_FILE.asc" "$STAGE_FILE"; then
    52	            echo "    --> Wrong signature for $STAGE_FILE"
    53	            exit 1
    54	        fi
    55	        popd
    56	
    57	        # Extract the stage3
    58	        echo "  --> Extracting Gentoo $DISTRO stage3..."
    59	        tar Jxfp "${STAGE_DIR}/${STAGE_FILE}" -C "${INSTALLDIR}" --xattrs-include='*.*' --numeric-owner
    60	
    61	        touch "${INSTALLDIR}/etc/.extracted_stage3"
    62	    fi
    63	
    64	    ## PORTAGE
    65	    if ! [ -f "${INSTALLDIR}/etc/.extracted_portage" ]; then
    66	        # Download latest Portage
    67	        echo "  --> Downloading latest Portage..."
    68	        # we download the latest archive with a date
    69	        PORTAGE_LATEST="$(curl -s -L http://distfiles.gentoo.org/snapshots/ | grep -o 'portage.*.tar.bz2">' | sed 's/">//g; $d' | tail -1)"
    70	        if [ -z "$PORTAGE_LATEST" ]; then
    71	            echo "    --> Cannot determinate latest Portage date"
    72	            exit 1
    73	        fi
    74	        PORTAGE_URL="${GENTOO_DISTFILES}/snapshots/${PORTAGE_LATEST}"
    75	        wget -q -P "${PORTAGE_DIR}" "${PORTAGE_URL}"{,.gpgsig,.md5sum}
    76	
    77	        echo "  --> Verifying latest Portage..."
    78	        pushd "$PORTAGE_DIR" || exit 1
    79	        if ! gpg $GPG_OPTS --verify "${PORTAGE_LATEST}.gpgsig" "${PORTAGE_LATEST}"; then
    80	            echo "    --> Wrong signature for ${PORTAGE_LATEST}"
    81	            exit 1
    82	        fi
    83	        if ! md5sum -c "${PORTAGE_LATEST}.md5sum"; then
    84	            echo "    --> Wrong checksum for ${PORTAGE_LATEST}"
    85	            exit 1
    86	        fi
    87	        popd
    88	
    89	        # Extract Portage
    90	        echo "  --> Extracting latest Portage..."
    91	        tar xfp "${PORTAGE_DIR}/${PORTAGE_LATEST}" -C "${INSTALLDIR}/usr"
    92	
    93	        # Configure Portage
    94	        echo "  --> Configuring Portage..."
    95	        mkdir -p "${INSTALLDIR}/usr/portage/distfiles"
    96	        mkdir -p "${INSTALLDIR}/usr/portage/packages"
    97	        cat >> "${INSTALLDIR}/etc/portage/make.conf" << EOF
    98	ACCEPT_KEYWORDS="amd64"
    99	ACCEPT_LICENSE="*"
   100	EOF
   101	        touch "${INSTALLDIR}/etc/.extracted_portage"
   102	    fi
   103	
   104	    prepareChroot "${INSTALLDIR}"
   105	    mountCache "${CACHE_DIR}" "${INSTALLDIR}"
   106	
   107	    # Prepare and sync Gentoo overlay
   108	    mkdir -p "${INSTALLDIR}/var/db/repos/gentoo"
   109	    mkdir -p "${INSTALLDIR}/etc/portage/repos.conf"
   110	    cp "${INSTALLDIR}/usr/share/portage/config/repos.conf" "${INSTALLDIR}/etc/portage/repos.conf/gentoo.conf"
   111	    chrootCmd "${INSTALLDIR}" "emerge --sync -q || emerge-webrsync -q"
   112	
   113	    # Setup binary package mirror if requested
   114	    # This is a fragile method as there no built-in Gentoo method
   115	    # for verifying binary packages hosts. It serves only to check
   116	    # mirror owner before adding it into the system. Once added,
   117	    # nothing will prevent emerging a package if the content
   118	    # has changed since the first check.
   119	    # GENTOO_MIRROR=https://gentoo.notset.fr/repo/standard/gnome+9FA64B92F95E706BF28E2CA6484010B5CDC576E2
   120	    if [ -n "${GENTOO_MIRROR}" ]; then
   121	        GENTOO_MIRROR_KEY="$(echo "${GENTOO_MIRROR}"+ | cut -d '+' -f2)"
   122	        GENTOO_MIRROR="$(echo "${GENTOO_MIRROR}"+ | cut -d '+' -f1)"
   123	        if [ -n "${GENTOO_MIRROR_KEY}" ]; then
   124	            if [ -e "${TEMPLATE_CONTENT_DIR}/../keys/${GENTOO_MIRROR_KEY}.asc" ]; then
   125	                gpg $GPG_OPTS --import "${TEMPLATE_CONTENT_DIR}/../keys/${GENTOO_MIRROR_KEY}.asc"
   126	                wget -q -P "${CACHE_DIR}" "${GENTOO_MIRROR}/${FLAVOR}"/Packages{,.gpgsig}
   127	                pushd "${CACHE_DIR}" || exit 1
   128	                if ! gpg $GPG_OPTS --verify Packages.gpgsig Packages; then
   129	                    echo "    --> Wrong signature for ${GENTOO_MIRROR}/${FLAVOR}/Packages"
   130	                    exit 1
   131	                fi
   132	                popd
   133	            else
   134	                echo "Cannot find key ${GENTOO_MIRROR_KEY}.asc in builder-gentoo."
   135	                exit 1
   136	            fi
   137	        fi
   138	        cat >> "${INSTALLDIR}/etc/portage/make.conf" << EOF
   139	FEATURES="\$FEATURES getbinpkg"
   140	PORTAGE_BINHOST="${GENTOO_MIRROR}/${FLAVOR}"
   141	EOF
   142	    fi
   143	
   144	    # See https://forums.gentoo.org/viewtopic-p-8636878.html?sid=abbdb9e370551ba0e1c919fe08a6d5e0#8636878
   145	    chrootCmd "${INSTALLDIR}" 'USE="-truetype" emerge --oneshot freetype harfbuzz'
   146	    chrootCmd "${INSTALLDIR}" 'USE="truetype harfbuzz" emerge --oneshot freetype harfbuzz'
   147	    echo "media-libs/freetype harfbuzz" > "${INSTALLDIR}/etc/portage/package.use/freetype"
   148	
   149	    # Install needed dependencies
   150	    pkgs="fakeroot sudo lsb-release"
   151	    chrootCmd "${INSTALLDIR}" "emerge ${EMERGE_OPTS} -n $pkgs"
   152	
   153	    # Use app-alternatives
   154	    chrootCmd "${INSTALLDIR}" "emerge ${EMERGE_OPTS} app-alternatives/{awk,bc,bzip2,cpio,gzip,lex,sh,tar,yacc}"
   155	
   156	    # Workaround for issue with building sys-apps/groff due to automake version
   157	    echo 'sys-apps/groff' > "${INSTALLDIR}"/etc/portage/package.mask/standard
   158	
   159	    touch "${INSTALLDIR}/etc/.prepared_base"
   160	fi
~~~

## Every gpg, hash and signature call in the repository at the reviewed tree

~~~text
prepare-chroot-base:18:GPG_KEYRING="$(readlink -f ${CACHE_DIR}/gentoo-trustedkeys.gpg)"
prepare-chroot-base:32:    gpg $GPG_OPTS --import "${TEMPLATE_CONTENT_DIR}/../keys/gentoo-release.asc.20200704"
prepare-chroot-base:47:        wget -q -N -P "${STAGE_DIR}" "${STAGE_URL}"{,.asc}
prepare-chroot-base:51:        if ! gpg $GPG_OPTS --verify "$STAGE_FILE.asc" "$STAGE_FILE"; then
prepare-chroot-base:75:        wget -q -P "${PORTAGE_DIR}" "${PORTAGE_URL}"{,.gpgsig,.md5sum}
prepare-chroot-base:79:        if ! gpg $GPG_OPTS --verify "${PORTAGE_LATEST}.gpgsig" "${PORTAGE_LATEST}"; then
prepare-chroot-base:83:        if ! md5sum -c "${PORTAGE_LATEST}.md5sum"; then
prepare-chroot-base:124:            if [ -e "${TEMPLATE_CONTENT_DIR}/../keys/${GENTOO_MIRROR_KEY}.asc" ]; then
prepare-chroot-base:125:                gpg $GPG_OPTS --import "${TEMPLATE_CONTENT_DIR}/../keys/${GENTOO_MIRROR_KEY}.asc"
prepare-chroot-base:126:                wget -q -P "${CACHE_DIR}" "${GENTOO_MIRROR}/${FLAVOR}"/Packages{,.gpgsig}
prepare-chroot-base:128:                if ! gpg $GPG_OPTS --verify Packages.gpgsig Packages; then
prepare-chroot-base:134:                echo "Cannot find key ${GENTOO_MIRROR_KEY}.asc in builder-gentoo."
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

## Verification (VERIFY-SUMMARY.md)

# Verification of the revised PR #15 (16 Dec 2026)

Trees: `main` `c668a71` (stock); the fix `5ef679a` (tree `3d495b3`); the fix reverted on top (`6158748`, `prepare-chroot-base` byte-identical to `main`).
Image: qubes-builderv2 `12fc331` `dockerfiles/fedora.Dockerfile` (Fedora 42, gnupg2-2.4.9-2.fc42, wget2-wget-2.2.1-1.fc42), minus the Arch devtools clone (gitlab.archlinux.org answered HTTP 403; Gentoo builds don't use it). Podman 4.9.3, host KSM on (nothing here depends on timing or memory).

## Real entry point: `./qb -t gentoo-minimal template prep` (podman executor, privileged containers, loop-mounted image)

Two test-only image layers: sudo without the PAM account step (`Defaults !pam_acct_mgmt`; in privileged podman containers on this host sudo otherwise fails before any build command), and, for the second pair of runs, root's GnuPG home created before the build (`gpg --list-keys` then `gpgconf --kill keyboxd`).

| root GnuPG home | Tree | Result (live distfiles.gentoo.org) |
|---|---|---|
| none (new container) | stock | `Note: Specified keyrings are ignored due to option "use-keyboxd"`, `Can't check signature: No public key`, `Wrong signature`, nothing extracted |
| none | fix | same, on the `.asc` |
| exists | stock | `Good signature ... [expired]`, `stage3-amd64-systemd-20261213T170451Z.tar.xz: OK`, extracted, stops at "Downloading latest Portage" (`make: Error 8`) |
| exists | fix | `Good signature ... [expired]` on the `.asc`, extracted, stops at the same Portage step (`Error 8`) |

`Error 8` is wget's server-error code for the broken snapshot name on `main` (`0-portage-listing-check.log`: `PORTAGE_LATEST=[portage-20261215.tar.bz2" title="portage-20261215.tar.bz2]`, `wget exit code: 8`). The keyboxd behaviour is reproduced with gpg alone in `0-gpg-home-probe.log`: with no home before the import, 0 keys are visible to the next call; with a home, 4.

## Attack arms (same image, the stage scripts run as `prepare-image` runs them)

`attack-run.sh` starts the container with `--add-host distfiles.gentoo.org:127.0.0.1` and a local HTTP server on port 80, which plays the on-path attacker. It runs `00_prepare.sh` and `01_install_core.sh` as root under `env -i` with the template Makefile's variables. The served stage3 is a dummy tarball holding the file `MODIFIED`. The `.DIGESTS` is Gentoo's real clearsigned `latest-stage3-amd64-systemd.txt` with `# SHA512 HASH` and the dummy's hash appended.

| Arm | Tree | Root GnuPG home | Served as `<stage3>.asc` | Output | `MODIFIED` in the install dir |
|---|---|---|---|---|---|
| B1 | stock | exists | (stock fetches `.DIGESTS`) | `Good signature ... [expired]`, `stage3-...tar.xz: OK`, `Extracting` | present |
| B2 | fix | exists | nothing (404) | wget exit 8 | absent |
| B3 | fix | exists | the clearsigned `.DIGESTS` | `gpg: not a detached signature`, `Wrong signature` | absent |
| B4 | fix | exists | Gentoo's real `.asc` for the real stage3 | `BAD signature from "Gentoo Linux Release Engineering ..."`, `Wrong signature` | absent |
| B5 | reverted | exists | (fetches `.DIGESTS`) | same as B1 | present |
| A1 | stock | none | (fetches `.DIGESTS`) | `No public key`, `Wrong signature` | absent |
| A2 | fix | none | real `.asc` | `No public key`, `Wrong signature` | absent |

## Mirror

L3: the fix with `GENTOO_DISTFILES=https://gentoo.osuosl.org`, privileged container, root GnuPG home existing: `Good signature ... [expired]` on the `.asc` (`Signature made Sun Dec 13 18:21:04 2026 UTC`), `etc/.extracted_stage3` and `etc/gentoo-release` present, then exit 8 at the same Portage step (the snapshot listing comes from the hardcoded `http://distfiles.gentoo.org/snapshots/` on `main`).

## Not covered

The Qubes executor (a disposable); a full template build (stopped on `main` by the Portage listing); an attacker replaying an older Gentoo-signed stage3 with its own `.asc` (accepted by design, as on `main`; `02_install_groups.sh` runs `emerge --update --deep @world` afterwards).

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
4. Places this patch will change: `prepare-chroot-base` line 47 (the download) and lines 51-58 (the check).

Duplication count (C3.7): `gpg $GPG_OPTS --verify`: 3 places on base (stage3 `.DIGESTS` line 51, Portage line 83, binhost line 132), 3 on head (the stage3 call now takes the detached signature and the tarball, like the other two). Hash parsing (`awk`/`sha512sum`): 1 place on base, 0 on head. No logic added, so no second place does the same job.

## Dropped from the PR, each a tracker note

- Refusing `GENTOO_MIRROR` without `+<key>`. It reverses fepitre's own commits `b127cae` ("Allow GENTOO_MIRROR without signed 'Packages' file", 2020-10-16) and `1527497` ("Fix add of binhost without key", 2020-10-18). The comment above the block says even a keyed binhost is checked only once. It isn't needed for the stage3 bug, and it would stop builds that use an unkeyed mirror on purpose. Note: `tracker-notes/gentoo-mirror-without-key.md`.
- The Portage snapshot regex. `main` fails at the Portage download today: the snapshot listing now carries `title="..."` attributes, so `grep -o 'portage.*.tar.bz2">'` returns `portage-20261215.tar.bz2" title="portage-20261215.tar.bz2` (checked 16 Dec 03:44 UTC). That is a non-security functional bug with its own cause; under the user's decision of 14 Dec it goes to a tracker note with the one-line fix and its test. Note: `tracker-notes/portage-snapshot-listing.md`.
- `${GENTOO_DISTFILES}` for the snapshot listing. It changes where users with a mirror read the listing from.
- HTTPS for distfiles.gentoo.org, dropped after the plan round (round-1/RESPONSES.md, non-blocking point 2). With the fix, an on-path attacker can only replay an older Gentoo-signed stage3, and the build updates `@world` afterwards. Note: `tracker-notes/https-distfiles.md`.

Found while re-proving, also a tracker note: in a new qubes-builderv2 Fedora executor container the stage3 check fails for every stage3 on `main` and with the fix, because gpg 2.4 there switches to keyboxd and ignores `--keyring` (`tracker-notes/gpg-keyboxd-fresh-home.md`). It fails closed, it is a separate bug, and it is non-security, so it stays out of this PR. It narrows who can be attacked: the bypass needs a build where the stage3 check works at all (root's GnuPG home existing before the build, or a gpg without the keyboxd default such as Ubuntu's). FACTS.md states that precondition.

## Kept

- The stage3 fix, written again as the detached-signature check.

## Commits and tests

One commit: `prepare-chroot-base: verify the stage3 detached signature` (`5ef679a`, tree `3d495b3`), ending `Fixes QubesOS/qubes-issues#11386`.

The repository has no unit tests and no lint job (`.gitlab-ci.yml` includes only the r4.1 Gentoo chroot and template-build jobs), so there are no test commits. The commit is checked with `bash -n`, `shellcheck` (9 findings on base, the same 9 on head) and the end-to-end arms in the proof folder.

## Size

`git diff --shortstat` against `main`: before (PR head `5c2610a`) `2 files changed, 13 insertions(+), 5 deletions(-)`; after (`5ef679a`) `1 file changed, 2 insertions(+), 6 deletions(-)`.

## Where the brief was read as a suggestion

The brief's rule for Gemini-written code says to keep the behaviour, the tests and the commit layout. The behaviour kept is the one the PR exists for: a stage3 Gentoo didn't sign is not extracted. The mechanism changes for the reasons in point 3, and the commit layout changes because the old single commit held four changes.
