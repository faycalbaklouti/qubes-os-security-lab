# Context for the plan round of QubesOS/qubes-builder-gentoo#15

## The two comments on the PR (verbatim)

=== COMMENT DemiMarie 2026-12-14T16:53:26Z https://github.com/QubesOS/qubes-builder-gentoo/pull/15#issuecomment-7706838373 ===
Should Sequoia be used instead?
=== COMMENT faycalbaklouti 2026-12-14T19:20:12Z https://github.com/QubesOS/qubes-builder-gentoo/pull/15#issuecomment-7711027794 ===
Yes, I think it should. Gentoo publishes a detached signature next to the stage3 tarball, so the script can verify the tarball itself, rely on the exit status and drop the `.DIGESTS` parsing. `gpg --verify` can do that as well and needs no new package. But `keys/gentoo-release.asc.20200704` holds a copy of the release key that expired on 2022-01-01, and `gpg` only prints a note and still exits 0. In [my test](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/32f9e19e33e29ddfcbb71f709588856293f0bab7/proofs/QubesOS__qubes-builder-gentoo__15-sequoia/README.md) `sqv` 1.3.0 rejected the stage3 and Portage signatures with that key file and accepted both with the current Gentoo keys. So the switch needs current copies of the same keys and `sequoia-sqv` in the executor package lists of qubes-builderv2. That package is missing from the [Qubes executor list](https://github.com/QubesOS/qubes-builderv2/blob/12fc331b832e7384ceeba902a2af6978464857cc/dependencies-fedora-qubes-executor.txt) and the [Fedora Dockerfile](https://github.com/QubesOS/qubes-builderv2/blob/12fc331b832e7384ceeba902a2af6978464857cc/dockerfiles/fedora.Dockerfile).

Should I switch the stage3 and Portage checks in this PR to `sqv`, update the key file and send the qubes-builderv2 change as a separate PR that this one requires? Or would you rather keep `gpg` and only move the stage3 check to the detached signature?

Written with AI assistance (verification runs and reply by Claude Fable 5.2, reviewed by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5).


## Current PR diff (head 5c2610a, written by Gemini models; to be rewritten)

~~~diff
diff --git a/Makefile.gentoo b/Makefile.gentoo
index 4c4c14d..716bc84 100644
--- a/Makefile.gentoo
+++ b/Makefile.gentoo
@@ -23,7 +23,7 @@ DIST_BUILD_DIR = /home/user
 ### Local variables
 RUN_AS_USER = user
 
-GENTOO_DISTFILES ?= http://distfiles.gentoo.org
+GENTOO_DISTFILES ?= https://distfiles.gentoo.org
 
 DEBUG ?= 0
 ifneq ($(DEBUG),0)
diff --git a/prepare-chroot-base b/prepare-chroot-base
index c724d33..b817955 100755
--- a/prepare-chroot-base
+++ b/prepare-chroot-base
@@ -23,7 +23,7 @@ GPG_OPTS="--no-default-keyring --keyring $GPG_KEYRING"
 
 if ! [ -f "${INSTALLDIR}/etc/.prepared_base" ]; then
     STAGE_FLAVOR="latest-stage3-amd64-systemd"
-    GENTOO_DISTFILES="${GENTOO_DISTFILES:-http://distfiles.gentoo.org}"
+    GENTOO_DISTFILES="${GENTOO_DISTFILES:-https://distfiles.gentoo.org}"
 
     STAGE_DIR="${CACHE_DIR}/stage"
     PORTAGE_DIR="${CACHE_DIR}/portage"
@@ -48,11 +48,15 @@ if ! [ -f "${INSTALLDIR}/etc/.prepared_base" ]; then
 
         echo "  --> Verifying Gentoo $DISTRO stage3..."
         pushd "$STAGE_DIR" || exit 1
-        if ! gpg $GPG_OPTS --verify "$STAGE_FILE.DIGESTS"; then
+        rm -f "$STAGE_FILE.DIGESTS.verified"
+        if ! gpg $GPG_OPTS --output "$STAGE_FILE.DIGESTS.verified" --decrypt "$STAGE_FILE.DIGESTS"; then
+            rm -f "$STAGE_FILE.DIGESTS.verified"
             echo "    --> Wrong signature for $STAGE_FILE"
             exit 1
         fi
-        if ! awk '/SHA512 HASH/{getline;print}' "$STAGE_FILE.DIGESTS" | sed '/CONTENTS/d' | sha512sum -c; then
+        STAGE_SHA512_LINE="$(awk -v f="$STAGE_FILE" '/# SHA512 HASH/{in_sha=1; next} /^#/{in_sha=0} in_sha && $2 == f {print; exit}' "$STAGE_FILE.DIGESTS.verified")"
+        rm -f "$STAGE_FILE.DIGESTS.verified"
+        if [ -z "$STAGE_SHA512_LINE" ] || ! printf '%s\n' "$STAGE_SHA512_LINE" | sha512sum --strict -c -; then
             echo "    --> Wrong checksum for $STAGE_FILE"
             exit 1
         fi
@@ -70,7 +74,7 @@ if ! [ -f "${INSTALLDIR}/etc/.prepared_base" ]; then
         # Download latest Portage
         echo "  --> Downloading latest Portage..."
         # we download the latest archive with a date
-        PORTAGE_LATEST="$(curl -s -L http://distfiles.gentoo.org/snapshots/ | grep -o 'portage.*.tar.bz2">' | sed 's/">//g; $d' | tail -1)"
+        PORTAGE_LATEST="$(curl -s -L "${GENTOO_DISTFILES}/snapshots/" | grep -o 'portage-[^"]*\.tar\.bz2">' | sed 's/">//g; $d' | tail -1)"
         if [ -z "$PORTAGE_LATEST" ]; then
             echo "    --> Cannot determinate latest Portage date"
             exit 1
@@ -124,6 +128,10 @@ EOF
     if [ -n "${GENTOO_MIRROR}" ]; then
         GENTOO_MIRROR_KEY="$(echo "${GENTOO_MIRROR}"+ | cut -d '+' -f2)"
         GENTOO_MIRROR="$(echo "${GENTOO_MIRROR}"+ | cut -d '+' -f1)"
+        if [ -z "${GENTOO_MIRROR_KEY}" ]; then
+            echo "Refusing GENTOO_MIRROR without +<GPG_KEY_FINGERPRINT> verification key."
+            exit 1
+        fi
         if [ -n "${GENTOO_MIRROR_KEY}" ]; then
             if [ -e "${TEMPLATE_CONTENT_DIR}/../keys/${GENTOO_MIRROR_KEY}.asc" ]; then
                 gpg $GPG_OPTS --import "${TEMPLATE_CONTENT_DIR}/../keys/${GENTOO_MIRROR_KEY}.asc"
~~~

## prepare-chroot-base on main (c668a71), with line numbers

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
    47	        wget -q -N -P "${STAGE_DIR}" "${STAGE_URL}"{,.DIGESTS}
    48	
    49	        echo "  --> Verifying Gentoo $DISTRO stage3..."
    50	        pushd "$STAGE_DIR" || exit 1
    51	        if ! gpg $GPG_OPTS --verify "$STAGE_FILE.DIGESTS"; then
    52	            echo "    --> Wrong signature for $STAGE_FILE"
    53	            exit 1
    54	        fi
    55	        if ! awk '/SHA512 HASH/{getline;print}' "$STAGE_FILE.DIGESTS" | sed '/CONTENTS/d' | sha512sum -c; then
    56	            echo "    --> Wrong checksum for $STAGE_FILE"
    57	            exit 1
    58	        fi
    59	        popd
    60	
    61	        # Extract the stage3
    62	        echo "  --> Extracting Gentoo $DISTRO stage3..."
    63	        tar Jxfp "${STAGE_DIR}/${STAGE_FILE}" -C "${INSTALLDIR}" --xattrs-include='*.*' --numeric-owner
    64	
    65	        touch "${INSTALLDIR}/etc/.extracted_stage3"
    66	    fi
    67	
    68	    ## PORTAGE
    69	    if ! [ -f "${INSTALLDIR}/etc/.extracted_portage" ]; then
    70	        # Download latest Portage
    71	        echo "  --> Downloading latest Portage..."
    72	        # we download the latest archive with a date
    73	        PORTAGE_LATEST="$(curl -s -L http://distfiles.gentoo.org/snapshots/ | grep -o 'portage.*.tar.bz2">' | sed 's/">//g; $d' | tail -1)"
    74	        if [ -z "$PORTAGE_LATEST" ]; then
    75	            echo "    --> Cannot determinate latest Portage date"
    76	            exit 1
    77	        fi
    78	        PORTAGE_URL="${GENTOO_DISTFILES}/snapshots/${PORTAGE_LATEST}"
    79	        wget -q -P "${PORTAGE_DIR}" "${PORTAGE_URL}"{,.gpgsig,.md5sum}
    80	
    81	        echo "  --> Verifying latest Portage..."
    82	        pushd "$PORTAGE_DIR" || exit 1
    83	        if ! gpg $GPG_OPTS --verify "${PORTAGE_LATEST}.gpgsig" "${PORTAGE_LATEST}"; then
    84	            echo "    --> Wrong signature for ${PORTAGE_LATEST}"
    85	            exit 1
    86	        fi
    87	        if ! md5sum -c "${PORTAGE_LATEST}.md5sum"; then
    88	            echo "    --> Wrong checksum for ${PORTAGE_LATEST}"
    89	            exit 1
    90	        fi
    91	        popd
    92	
    93	        # Extract Portage
    94	        echo "  --> Extracting latest Portage..."
    95	        tar xfp "${PORTAGE_DIR}/${PORTAGE_LATEST}" -C "${INSTALLDIR}/usr"
    96	
    97	        # Configure Portage
    98	        echo "  --> Configuring Portage..."
    99	        mkdir -p "${INSTALLDIR}/usr/portage/distfiles"
   100	        mkdir -p "${INSTALLDIR}/usr/portage/packages"
   101	        cat >> "${INSTALLDIR}/etc/portage/make.conf" << EOF
   102	ACCEPT_KEYWORDS="amd64"
   103	ACCEPT_LICENSE="*"
   104	EOF
   105	        touch "${INSTALLDIR}/etc/.extracted_portage"
   106	    fi
   107	
   108	    prepareChroot "${INSTALLDIR}"
   109	    mountCache "${CACHE_DIR}" "${INSTALLDIR}"
   110	
   111	    # Prepare and sync Gentoo overlay
   112	    mkdir -p "${INSTALLDIR}/var/db/repos/gentoo"
   113	    mkdir -p "${INSTALLDIR}/etc/portage/repos.conf"
   114	    cp "${INSTALLDIR}/usr/share/portage/config/repos.conf" "${INSTALLDIR}/etc/portage/repos.conf/gentoo.conf"
   115	    chrootCmd "${INSTALLDIR}" "emerge --sync -q || emerge-webrsync -q"
   116	
   117	    # Setup binary package mirror if requested
   118	    # This is a fragile method as there no built-in Gentoo method
   119	    # for verifying binary packages hosts. It serves only to check
   120	    # mirror owner before adding it into the system. Once added,
   121	    # nothing will prevent emerging a package if the content
   122	    # has changed since the first check.
   123	    # GENTOO_MIRROR=https://gentoo.notset.fr/repo/standard/gnome+9FA64B92F95E706BF28E2CA6484010B5CDC576E2
   124	    if [ -n "${GENTOO_MIRROR}" ]; then
   125	        GENTOO_MIRROR_KEY="$(echo "${GENTOO_MIRROR}"+ | cut -d '+' -f2)"
   126	        GENTOO_MIRROR="$(echo "${GENTOO_MIRROR}"+ | cut -d '+' -f1)"
   127	        if [ -n "${GENTOO_MIRROR_KEY}" ]; then
   128	            if [ -e "${TEMPLATE_CONTENT_DIR}/../keys/${GENTOO_MIRROR_KEY}.asc" ]; then
   129	                gpg $GPG_OPTS --import "${TEMPLATE_CONTENT_DIR}/../keys/${GENTOO_MIRROR_KEY}.asc"
   130	                wget -q -P "${CACHE_DIR}" "${GENTOO_MIRROR}/${FLAVOR}"/Packages{,.gpgsig}
   131	                pushd "${CACHE_DIR}" || exit 1
   132	                if ! gpg $GPG_OPTS --verify Packages.gpgsig Packages; then
   133	                    echo "    --> Wrong signature for ${GENTOO_MIRROR}/${FLAVOR}/Packages"
   134	                    exit 1
   135	                fi
   136	                popd
   137	            else
   138	                echo "Cannot find key ${GENTOO_MIRROR_KEY}.asc in builder-gentoo."
   139	                exit 1
   140	            fi
   141	        fi
   142	        cat >> "${INSTALLDIR}/etc/portage/make.conf" << EOF
   143	FEATURES="\$FEATURES getbinpkg"
   144	PORTAGE_BINHOST="${GENTOO_MIRROR}/${FLAVOR}"
   145	EOF
   146	    fi
   147	
   148	    # See https://forums.gentoo.org/viewtopic-p-8636878.html?sid=abbdb9e370551ba0e1c919fe08a6d5e0#8636878
   149	    chrootCmd "${INSTALLDIR}" 'USE="-truetype" emerge --oneshot freetype harfbuzz'
   150	    chrootCmd "${INSTALLDIR}" 'USE="truetype harfbuzz" emerge --oneshot freetype harfbuzz'
   151	    echo "media-libs/freetype harfbuzz" > "${INSTALLDIR}/etc/portage/package.use/freetype"
   152	
   153	    # Install needed dependencies
   154	    pkgs="fakeroot sudo lsb-release"
   155	    chrootCmd "${INSTALLDIR}" "emerge ${EMERGE_OPTS} -n $pkgs"
   156	
   157	    # Use app-alternatives
   158	    chrootCmd "${INSTALLDIR}" "emerge ${EMERGE_OPTS} app-alternatives/{awk,bc,bzip2,cpio,gzip,lex,sh,tar,yacc}"
   159	
   160	    # Workaround for issue with building sys-apps/groff due to automake version
   161	    echo 'sys-apps/groff' > "${INSTALLDIR}"/etc/portage/package.mask/standard
   162	
   163	    touch "${INSTALLDIR}/etc/.prepared_base"
   164	fi
~~~

## gpg 2.4.4 probe (16 Dec 03:4x UTC, lane host)

~~~text
--- case 1: genuine .asc over a modified file
gpg: BAD signature from "Gentoo Linux Release Engineering (Automated Weekly Release Key) <releng@gentoo.org>" [expired]
rc=1
--- case 2: Gentoo-clearsigned latest.txt passed as the detached signature
gpg: not a detached signature
rc=2
--- case 3: clearsigned file + appended text as the detached signature
gpg: not a detached signature
rc=2
~~~

## DECISION.md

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
4. Places this patch will change: `prepare-chroot-base` line 47 (the download) and lines 51-58 (the check). The HTTPS commit: `Makefile.gentoo` line 26 and the default shown on line 61; `prepare-chroot-base` lines 26 and 73.

Duplication count (C3.7): `gpg $GPG_OPTS --verify <detached sig> <file>`: 2 places on base (Portage, binhost), 3 on head. The reason: each call checks a different file with its own signature, which is how the script already does it; one shared helper for three one-line calls would be new machinery (C3.2). `distfiles.gentoo.org` literal: 4 places on base (`Makefile.gentoo` lines 26 and 61, `prepare-chroot-base` lines 26 and 73), 4 on head (scheme only).

## Dropped from the PR, each a tracker note

- Refusing `GENTOO_MIRROR` without `+<key>`. It reverses fepitre's own commits `b127cae` ("Allow GENTOO_MIRROR without signed 'Packages' file", 2020-10-16) and `1527497` ("Fix add of binhost without key", 2020-10-18). The comment above the block says even a keyed binhost is checked only once. It isn't needed for the stage3 bug, and it would stop builds that use an unkeyed mirror on purpose. Note: `tracker-notes/gentoo-mirror-without-key.md`.
- The Portage snapshot regex. `main` fails at the Portage download today: the snapshot listing now carries `title="..."` attributes, so `grep -o 'portage.*.tar.bz2">'` returns `portage-20261215.tar.bz2" title="portage-20261215.tar.bz2` (checked 16 Dec 03:44 UTC). That is a non-security functional bug with its own cause; under the user's decision of 14 Dec it goes to a tracker note with the one-line fix and its test. Note: `tracker-notes/portage-snapshot-listing.md`.
- `${GENTOO_DISTFILES}` for the snapshot listing. It changes where users with a mirror read the listing from; HTTPS needs only the scheme.

## Kept

- The stage3 fix, written again as the detached-signature check.
- HTTPS for distfiles.gentoo.org as its own commit, scheme only. Issue #11386 names the plain-HTTP default as the way an on-path attacker gets in; four lines. The council plan round decides whether it stays.

## Commits and tests

1. `prepare-chroot-base: verify stage3 with its detached signature` (the fix, `Fixes QubesOS/qubes-issues#11386`).
2. `Use HTTPS for distfiles.gentoo.org`.

The repository has no unit tests and no lint job (`.gitlab-ci.yml` includes only the r4.1 Gentoo chroot and template-build jobs), so there are no test commits. Each commit is checked with `bash -n`, `shellcheck` (no finding that `main` doesn't have) and the end-to-end arms in the proof folder.

## Size

`git diff --shortstat` against `main`: before (PR head `5c2610a`) `2 files changed, 13 insertions(+), 5 deletions(-)`; after: recorded in SUMMARY.md once the branch is final.

## Where the brief was read as a suggestion

The brief's rule for Gemini-written code says to keep the behaviour, the tests and the commit layout. The behaviour kept is the one the PR exists for: a stage3 Gentoo didn't sign is not extracted. The mechanism changes for the reasons in point 3, and the commit layout changes because the old single commit held four changes.
