# Patch for review: QubesOS/qubes-builder-gentoo#15 (2 commits on main c668a71)

Key file changes are summarized below the script diffs: the added file is Gentoo's own file, byte for byte (provenance log attached as context).

```
commit b311d1520fe664813d1e8a85c34861f917e06e2f
Author: faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>

prepare-chroot-base: verify stage3 and Portage with sqv

Anyone who can change the plain-HTTP download could make the build
extract a stage3 tarball of their own as root. The stage3 check
verified the signature of the clearsigned .DIGESTS file, but then took
SHA512 lines from the whole file, so a hash line appended after the
signature was trusted.

Verify the tarball against the detached signature that Gentoo
publishes next to it, as the script already does for the Portage
snapshot, and check both signatures with sqv. sqv refuses expired and
weak keys, which gpg accepts. It also needs no GnuPG home: in a new
builder container, gpg 2.4 creates root's home on its first call and
then ignores its keyring option. Mark the end of the options before
the file names, which come from unverified listings.

Fixes QubesOS/qubes-issues#11386


 prepare-chroot-base | 15 ++++-----------
 1 file changed, 4 insertions(+), 11 deletions(-)
commit bdb4065ddd8b580745c568d958e8f63a64c86eb4
Author: faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>

keys: update the Gentoo release keys

The copies in gentoo-release.asc.20200704 expired in 2020 and 2022.
Take version 20260125 of the same file from Gentoo's
sec-keys/openpgp-keys-gentoo-release package. Its hash matches the
Manifest in the Gentoo repository, and its keys expire on 2028-07-01.


 keys/gentoo-release.asc.20200704 | 421 ---------------------------------------
 keys/gentoo-release.asc.20260125 | 313 +++++++++++++++++++++++++++++
 prepare-chroot-base              |   2 +-
 3 files changed, 314 insertions(+), 422 deletions(-)
```

```diff
From bdb4065ddd8b580745c568d958e8f63a64c86eb4 Mon Sep 17 00:00:00 2001
From: faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>
Date: Thu, 17 Dec 2026 01:05:23 +0000
Subject: [PATCH 1/2] keys: update the Gentoo release keys

The copies in gentoo-release.asc.20200704 expired in 2020 and 2022.
Take version 20260125 of the same file from Gentoo's
sec-keys/openpgp-keys-gentoo-release package. Its hash matches the
Manifest in the Gentoo repository, and its keys expire on 2028-07-01.
---
 prepare-chroot-base | 2 +-
 1 file changed, 1 insertion(+), 1 deletion(-)

diff --git a/prepare-chroot-base b/prepare-chroot-base
index c724d33..cf8c605 100755
--- a/prepare-chroot-base
+++ b/prepare-chroot-base
@@ -29,7 +29,7 @@ if ! [ -f "${INSTALLDIR}/etc/.prepared_base" ]; then
     PORTAGE_DIR="${CACHE_DIR}/portage"
 
     echo "  --> Importing Gentoo keys..."
-    gpg $GPG_OPTS --import "${TEMPLATE_CONTENT_DIR}/../keys/gentoo-release.asc.20200704"
+    gpg $GPG_OPTS --import "${TEMPLATE_CONTENT_DIR}/../keys/gentoo-release.asc.20260125"
 
     ## STAGE3
     if ! [ -f "${INSTALLDIR}/etc/.extracted_stage3" ]; then
-- 
2.43.0


From b311d1520fe664813d1e8a85c34861f917e06e2f Mon Sep 17 00:00:00 2001
From: faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>
Date: Thu, 17 Dec 2026 01:06:30 +0000
Subject: [PATCH 2/2] prepare-chroot-base: verify stage3 and Portage with sqv

Anyone who can change the plain-HTTP download could make the build
extract a stage3 tarball of their own as root. The stage3 check
verified the signature of the clearsigned .DIGESTS file, but then took
SHA512 lines from the whole file, so a hash line appended after the
signature was trusted.

Verify the tarball against the detached signature that Gentoo
publishes next to it, as the script already does for the Portage
snapshot, and check both signatures with sqv. sqv refuses expired and
weak keys, which gpg accepts. It also needs no GnuPG home: in a new
builder container, gpg 2.4 creates root's home on its first call and
then ignores its keyring option. Mark the end of the options before
the file names, which come from unverified listings.

Fixes QubesOS/qubes-issues#11386
---
 prepare-chroot-base | 15 ++++-----------
 1 file changed, 4 insertions(+), 11 deletions(-)

diff --git a/prepare-chroot-base b/prepare-chroot-base
index cf8c605..b814900 100755
--- a/prepare-chroot-base
+++ b/prepare-chroot-base
@@ -28,8 +28,7 @@ if ! [ -f "${INSTALLDIR}/etc/.prepared_base" ]; then
     STAGE_DIR="${CACHE_DIR}/stage"
     PORTAGE_DIR="${CACHE_DIR}/portage"
 
-    echo "  --> Importing Gentoo keys..."
-    gpg $GPG_OPTS --import "${TEMPLATE_CONTENT_DIR}/../keys/gentoo-release.asc.20260125"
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
-- 
2.43.0

```

Key files: keys/gentoo-release.asc.20200704 removed (sha256 0fbaf15760f08564fea5f68515ef1627ff6edb2d0aaf390b046e2023024fc38c); keys/gentoo-release.asc.20260125 added (sha256 47a5e5a7bc0a983c247a7eddf000f1449ae30d11f517f9aaa8c54d25268c7b1e, equal to the unpacked distfile gentoo-release.asc.20260125.gz whose SHA512 matches the Gentoo repository Manifest).
