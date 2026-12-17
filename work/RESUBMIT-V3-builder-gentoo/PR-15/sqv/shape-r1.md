# Shape review: QubesOS/qubes-builder-gentoo#15, final tree

TREE_HASH 017814670ccb40beff6083983e95e02f91ef5033 (git rev-parse HEAD^{tree} of the branch that ships; base main c668a71)

```
commit 70ce1fc14146dd4d0fa7e05ec947c700673049bf
tree 017814670ccb40beff6083983e95e02f91ef5033
Author: faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>

prepare-chroot-base: verify stage3 and Portage with sqv

A network attacker could make a Gentoo template build extract a stage3
tarball of their own as root. The script verifies the signature of the
clearsigned .DIGESTS file but takes SHA512 lines from the whole file,
including lines appended after the signed part.

Verify the tarball against the detached signature that Gentoo
publishes next to it, as the script already does for the Portage
snapshot, and check both signatures with sqv. Unlike gpg, sqv rejects
the Gentoo signatures when given the expired 2020 key copies, and with
the default Fedora policy it rejects DSA-1024 signatures. It also
needs no GnuPG directory: in a new Fedora builder container, GnuPG 2.4
turns on keyboxd for root and then ignores the keyring option. Mark
the end of the options before the file names, which come from
unverified listings.

Fixes QubesOS/qubes-issues#11386


 prepare-chroot-base | 15 ++++-----------
 1 file changed, 4 insertions(+), 11 deletions(-)
commit 6ae2679f8cd725019c4b878e137466bc526087de
tree 0aada69cda2a7634b375e9e3cddf881db304a240
Author: faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>

keys: update the Gentoo release keys

The copies in gentoo-release.asc.20200704 expired in 2020 and 2022.
Take version 20260125 of the same file from Gentoo's
sec-keys/openpgp-keys-gentoo-release package. The SHA512 of its
distfile, gentoo-release.asc.20260125.gz, matches the Manifest in the
Gentoo repository. Its keys expire on 2028-07-01.


 keys/gentoo-release.asc.20200704 | 421 ---------------------------------------
 keys/gentoo-release.asc.20260125 | 313 +++++++++++++++++++++++++++++
 prepare-chroot-base              |   2 +-
 3 files changed, 314 insertions(+), 422 deletions(-)
```

## Diff of prepare-chroot-base against main

```diff
diff --git a/prepare-chroot-base b/prepare-chroot-base
index c724d33..b814900 100755
--- a/prepare-chroot-base
+++ b/prepare-chroot-base
@@ -28,8 +28,7 @@ if ! [ -f "${INSTALLDIR}/etc/.prepared_base" ]; then
     STAGE_DIR="${CACHE_DIR}/stage"
     PORTAGE_DIR="${CACHE_DIR}/portage"
 
-    echo "  --> Importing Gentoo keys..."
-    gpg $GPG_OPTS --import "${TEMPLATE_CONTENT_DIR}/../keys/gentoo-release.asc.20200704"
+    GENTOO_KEYRING="${TEMPLATE_CONTENT_DIR}/../keys/gentoo-release.asc.20260125"
 
     ## STAGE3
     if ! [ -f "${INSTALLDIR}/etc/.extracted_stage3" ]; then
@@ -44,19 +43,13 @@ if ! [ -f "${INSTALLDIR}/etc/.prepared_base" ]; then
 
         # Download the stage3
         echo "  --> Downloading Gentoo $DISTRO stage3..."
-        wget -q -N -P "${STAGE_DIR}" "${STAGE_URL}"{,.DIGESTS}
+        wget -q -N -P "${STAGE_DIR}" "${STAGE_URL}"{,.asc}
 
         echo "  --> Verifying Gentoo $DISTRO stage3..."
-        pushd "$STAGE_DIR" || exit 1
-        if ! gpg $GPG_OPTS --verify "$STAGE_FILE.DIGESTS"; then
+        if ! sqv --keyring "$GENTOO_KEYRING" -- "${STAGE_DIR}/${STAGE_FILE}.asc" "${STAGE_DIR}/${STAGE_FILE}"; then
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
@@ -80,7 +73,7 @@ if ! [ -f "${INSTALLDIR}/etc/.prepared_base" ]; then
 
         echo "  --> Verifying latest Portage..."
         pushd "$PORTAGE_DIR" || exit 1
-        if ! gpg $GPG_OPTS --verify "${PORTAGE_LATEST}.gpgsig" "${PORTAGE_LATEST}"; then
+        if ! sqv --keyring "$GENTOO_KEYRING" -- "${PORTAGE_LATEST}.gpgsig" "${PORTAGE_LATEST}"; then
             echo "    --> Wrong signature for ${PORTAGE_LATEST}"
             exit 1
         fi
```

Key files: keys/gentoo-release.asc.20200704 (removed) and keys/gentoo-release.asc.20260125 (added, Gentoo's distfile unpacked, sha256 47a5e5a7bc0a983c247a7eddf000f1449ae30d11f517f9aaa8c54d25268c7b1e). The other files of the repository are unchanged.

## prepare-chroot-base on the branch (whole file)

```bash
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
    31	    GENTOO_KEYRING="${TEMPLATE_CONTENT_DIR}/../keys/gentoo-release.asc.20260125"
    32	
    33	    ## STAGE3
    34	    if ! [ -f "${INSTALLDIR}/etc/.extracted_stage3" ]; then
    35	        # Get info about latest Gentoo stage3
    36	        STAGE_INFO="${GENTOO_DISTFILES}/releases/amd64/autobuilds/${STAGE_FLAVOR}.txt"
    37	        wget -q -N -P "${STAGE_DIR}" "${STAGE_INFO}"
    38	
    39	        # Extract stage3 URL and name
    40	        STAGE_BASEURL="${GENTOO_DISTFILES}/releases/amd64/autobuilds"
    41	        STAGE_URL="${STAGE_BASEURL}/$(sed -n '6p' ${STAGE_DIR}/${STAGE_FLAVOR}.txt | awk '{print $1}')"
    42	        STAGE_FILE="$(basename "${STAGE_URL}")"
    43	
    44	        # Download the stage3
    45	        echo "  --> Downloading Gentoo $DISTRO stage3..."
    46	        wget -q -N -P "${STAGE_DIR}" "${STAGE_URL}"{,.asc}
    47	
    48	        echo "  --> Verifying Gentoo $DISTRO stage3..."
    49	        if ! sqv --keyring "$GENTOO_KEYRING" -- "${STAGE_DIR}/${STAGE_FILE}.asc" "${STAGE_DIR}/${STAGE_FILE}"; then
    50	            echo "    --> Wrong signature for $STAGE_FILE"
    51	            exit 1
    52	        fi
    53	
    54	        # Extract the stage3
    55	        echo "  --> Extracting Gentoo $DISTRO stage3..."
    56	        tar Jxfp "${STAGE_DIR}/${STAGE_FILE}" -C "${INSTALLDIR}" --xattrs-include='*.*' --numeric-owner
    57	
    58	        touch "${INSTALLDIR}/etc/.extracted_stage3"
    59	    fi
    60	
    61	    ## PORTAGE
    62	    if ! [ -f "${INSTALLDIR}/etc/.extracted_portage" ]; then
    63	        # Download latest Portage
    64	        echo "  --> Downloading latest Portage..."
    65	        # we download the latest archive with a date
    66	        PORTAGE_LATEST="$(curl -s -L http://distfiles.gentoo.org/snapshots/ | grep -o 'portage.*.tar.bz2">' | sed 's/">//g; $d' | tail -1)"
    67	        if [ -z "$PORTAGE_LATEST" ]; then
    68	            echo "    --> Cannot determinate latest Portage date"
    69	            exit 1
    70	        fi
    71	        PORTAGE_URL="${GENTOO_DISTFILES}/snapshots/${PORTAGE_LATEST}"
    72	        wget -q -P "${PORTAGE_DIR}" "${PORTAGE_URL}"{,.gpgsig,.md5sum}
    73	
    74	        echo "  --> Verifying latest Portage..."
    75	        pushd "$PORTAGE_DIR" || exit 1
    76	        if ! sqv --keyring "$GENTOO_KEYRING" -- "${PORTAGE_LATEST}.gpgsig" "${PORTAGE_LATEST}"; then
    77	            echo "    --> Wrong signature for ${PORTAGE_LATEST}"
    78	            exit 1
    79	        fi
    80	        if ! md5sum -c "${PORTAGE_LATEST}.md5sum"; then
    81	            echo "    --> Wrong checksum for ${PORTAGE_LATEST}"
    82	            exit 1
    83	        fi
    84	        popd
    85	
    86	        # Extract Portage
    87	        echo "  --> Extracting latest Portage..."
    88	        tar xfp "${PORTAGE_DIR}/${PORTAGE_LATEST}" -C "${INSTALLDIR}/usr"
    89	
    90	        # Configure Portage
    91	        echo "  --> Configuring Portage..."
    92	        mkdir -p "${INSTALLDIR}/usr/portage/distfiles"
    93	        mkdir -p "${INSTALLDIR}/usr/portage/packages"
    94	        cat >> "${INSTALLDIR}/etc/portage/make.conf" << EOF
    95	ACCEPT_KEYWORDS="amd64"
    96	ACCEPT_LICENSE="*"
    97	EOF
    98	        touch "${INSTALLDIR}/etc/.extracted_portage"
    99	    fi
   100	
   101	    prepareChroot "${INSTALLDIR}"
   102	    mountCache "${CACHE_DIR}" "${INSTALLDIR}"
   103	
   104	    # Prepare and sync Gentoo overlay
   105	    mkdir -p "${INSTALLDIR}/var/db/repos/gentoo"
   106	    mkdir -p "${INSTALLDIR}/etc/portage/repos.conf"
   107	    cp "${INSTALLDIR}/usr/share/portage/config/repos.conf" "${INSTALLDIR}/etc/portage/repos.conf/gentoo.conf"
   108	    chrootCmd "${INSTALLDIR}" "emerge --sync -q || emerge-webrsync -q"
   109	
   110	    # Setup binary package mirror if requested
   111	    # This is a fragile method as there no built-in Gentoo method
   112	    # for verifying binary packages hosts. It serves only to check
   113	    # mirror owner before adding it into the system. Once added,
   114	    # nothing will prevent emerging a package if the content
   115	    # has changed since the first check.
   116	    # GENTOO_MIRROR=https://gentoo.notset.fr/repo/standard/gnome+9FA64B92F95E706BF28E2CA6484010B5CDC576E2
   117	    if [ -n "${GENTOO_MIRROR}" ]; then
   118	        GENTOO_MIRROR_KEY="$(echo "${GENTOO_MIRROR}"+ | cut -d '+' -f2)"
   119	        GENTOO_MIRROR="$(echo "${GENTOO_MIRROR}"+ | cut -d '+' -f1)"
   120	        if [ -n "${GENTOO_MIRROR_KEY}" ]; then
   121	            if [ -e "${TEMPLATE_CONTENT_DIR}/../keys/${GENTOO_MIRROR_KEY}.asc" ]; then
   122	                gpg $GPG_OPTS --import "${TEMPLATE_CONTENT_DIR}/../keys/${GENTOO_MIRROR_KEY}.asc"
   123	                wget -q -P "${CACHE_DIR}" "${GENTOO_MIRROR}/${FLAVOR}"/Packages{,.gpgsig}
   124	                pushd "${CACHE_DIR}" || exit 1
   125	                if ! gpg $GPG_OPTS --verify Packages.gpgsig Packages; then
   126	                    echo "    --> Wrong signature for ${GENTOO_MIRROR}/${FLAVOR}/Packages"
   127	                    exit 1
   128	                fi
   129	                popd
   130	            else
   131	                echo "Cannot find key ${GENTOO_MIRROR_KEY}.asc in builder-gentoo."
   132	                exit 1
   133	            fi
   134	        fi
   135	        cat >> "${INSTALLDIR}/etc/portage/make.conf" << EOF
   136	FEATURES="\$FEATURES getbinpkg"
   137	PORTAGE_BINHOST="${GENTOO_MIRROR}/${FLAVOR}"
   138	EOF
   139	    fi
   140	
   141	    # See https://forums.gentoo.org/viewtopic-p-8636878.html?sid=abbdb9e370551ba0e1c919fe08a6d5e0#8636878
   142	    chrootCmd "${INSTALLDIR}" 'USE="-truetype" emerge --oneshot freetype harfbuzz'
   143	    chrootCmd "${INSTALLDIR}" 'USE="truetype harfbuzz" emerge --oneshot freetype harfbuzz'
   144	    echo "media-libs/freetype harfbuzz" > "${INSTALLDIR}/etc/portage/package.use/freetype"
   145	
   146	    # Install needed dependencies
   147	    pkgs="fakeroot sudo lsb-release"
   148	    chrootCmd "${INSTALLDIR}" "emerge ${EMERGE_OPTS} -n $pkgs"
   149	
   150	    # Use app-alternatives
   151	    chrootCmd "${INSTALLDIR}" "emerge ${EMERGE_OPTS} app-alternatives/{awk,bc,bzip2,cpio,gzip,lex,sh,tar,yacc}"
   152	
   153	    # Workaround for issue with building sys-apps/groff due to automake version
   154	    echo 'sys-apps/groff' > "${INSTALLDIR}"/etc/portage/package.mask/standard
   155	
   156	    touch "${INSTALLDIR}/etc/.prepared_base"
   157	fi
```
