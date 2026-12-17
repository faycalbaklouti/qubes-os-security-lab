# Context for plan round 1

## Thread of QubesOS/qubes-builder-gentoo#15 (verbatim, read 17 Dec)

### DemiMarie, 2026-12-14T16:53:26Z

Should Sequoia be used instead?

### faycalbaklouti, 2026-12-14T19:20:12Z

Yes, I think it should. Gentoo publishes a detached signature next to the stage3 tarball, so the script can verify the tarball itself, rely on the exit status and drop the `.DIGESTS` parsing. `gpg --verify` can do that as well and needs no new package. But `keys/gentoo-release.asc.20200704` holds a copy of the release key that expired on 2022-01-01, and `gpg` only prints a note and still exits 0. In [my test](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/32f9e19e33e29ddfcbb71f709588856293f0bab7/proofs/QubesOS__qubes-builder-gentoo__15-sequoia/README.md) `sqv` 1.3.0 rejected the stage3 and Portage signatures with that key file and accepted both with the current Gentoo keys. So the switch needs current copies of the same keys and `sequoia-sqv` in the executor package lists of qubes-builderv2. That package is missing from the [Qubes executor list](https://github.com/QubesOS/qubes-builderv2/blob/12fc331b832e7384ceeba902a2af6978464857cc/dependencies-fedora-qubes-executor.txt) and the [Fedora Dockerfile](https://github.com/QubesOS/qubes-builderv2/blob/12fc331b832e7384ceeba902a2af6978464857cc/dockerfiles/fedora.Dockerfile).

Should I switch the stage3 and Portage checks in this PR to `sqv`, update the key file and send the qubes-builderv2 change as a separate PR that this one requires? Or would you rather keep `gpg` and only move the stage3 check to the detached signature?

Written with AI assistance (verification runs and reply by Claude Fable 5.2, reviewed by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5).


### faycalbaklouti, 2026-12-16T09:11:14Z

I kept gpg and switched the stage3 check from parsing `.DIGESTS` to verifying Gentoo's detached signature, as for the Portage snapshot. I left `sqv` out because it needs current Gentoo keys in `keys/` and `sequoia-sqv` in the qubes-builderv2 executor images. I dropped the HTTPS default and the other two items, leaving only the stage3 change.

Written with AI assistance (reply drafted by Claude Fable 5.1 and cut by GPT 6.3 Astra, change and tests by Claude Opus 5.5).


### DemiMarie, 2026-12-17T00:15:14Z

`sequoia-sqv` in the images is a good idea.

## Current PR diff against main (head b5756ab, tree b6937a1)

```diff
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
```

## prepare-chroot-base on the PR branch (full)

```bash
#!/bin/bash
# vim: set ts=4 sw=4 sts=4 et :

### prepare-chroot-base : create a base chroot instance of Gentoo

set -e
if [ "$VERBOSE" -ge 2 ] || [ "$DEBUG" -gt 0 ]; then
    set -x
fi

INSTALLDIR="$1"
DISTRO="$2"
FLAVOR="${3:-gnome}"

[ -z "${CACHE_DIR}" ] && CACHE_DIR="/tmp"
mkdir -p "${CACHE_DIR}"

GPG_KEYRING="$(readlink -f ${CACHE_DIR}/gentoo-trustedkeys.gpg)"
GPG_OPTS="--no-default-keyring --keyring $GPG_KEYRING"

# shellcheck source=scripts/distribution.sh
. ${TEMPLATE_CONTENT_DIR}/distribution.sh

if ! [ -f "${INSTALLDIR}/etc/.prepared_base" ]; then
    STAGE_FLAVOR="latest-stage3-amd64-systemd"
    GENTOO_DISTFILES="${GENTOO_DISTFILES:-http://distfiles.gentoo.org}"

    STAGE_DIR="${CACHE_DIR}/stage"
    PORTAGE_DIR="${CACHE_DIR}/portage"

    echo "  --> Importing Gentoo keys..."
    gpg $GPG_OPTS --import "${TEMPLATE_CONTENT_DIR}/../keys/gentoo-release.asc.20200704"

    ## STAGE3
    if ! [ -f "${INSTALLDIR}/etc/.extracted_stage3" ]; then
        # Get info about latest Gentoo stage3
        STAGE_INFO="${GENTOO_DISTFILES}/releases/amd64/autobuilds/${STAGE_FLAVOR}.txt"
        wget -q -N -P "${STAGE_DIR}" "${STAGE_INFO}"

        # Extract stage3 URL and name
        STAGE_BASEURL="${GENTOO_DISTFILES}/releases/amd64/autobuilds"
        STAGE_URL="${STAGE_BASEURL}/$(sed -n '6p' ${STAGE_DIR}/${STAGE_FLAVOR}.txt | awk '{print $1}')"
        STAGE_FILE="$(basename "${STAGE_URL}")"

        # Download the stage3
        echo "  --> Downloading Gentoo $DISTRO stage3..."
        wget -q -N -P "${STAGE_DIR}" "${STAGE_URL}"{,.asc}

        echo "  --> Verifying Gentoo $DISTRO stage3..."
        if ! gpg $GPG_OPTS --verify "${STAGE_DIR}/${STAGE_FILE}.asc" "${STAGE_DIR}/${STAGE_FILE}"; then
            echo "    --> Wrong signature for $STAGE_FILE"
            exit 1
        fi

        # Extract the stage3
        echo "  --> Extracting Gentoo $DISTRO stage3..."
        tar Jxfp "${STAGE_DIR}/${STAGE_FILE}" -C "${INSTALLDIR}" --xattrs-include='*.*' --numeric-owner

        touch "${INSTALLDIR}/etc/.extracted_stage3"
    fi

    ## PORTAGE
    if ! [ -f "${INSTALLDIR}/etc/.extracted_portage" ]; then
        # Download latest Portage
        echo "  --> Downloading latest Portage..."
        # we download the latest archive with a date
        PORTAGE_LATEST="$(curl -s -L http://distfiles.gentoo.org/snapshots/ | grep -o 'portage.*.tar.bz2">' | sed 's/">//g; $d' | tail -1)"
        if [ -z "$PORTAGE_LATEST" ]; then
            echo "    --> Cannot determinate latest Portage date"
            exit 1
        fi
        PORTAGE_URL="${GENTOO_DISTFILES}/snapshots/${PORTAGE_LATEST}"
        wget -q -P "${PORTAGE_DIR}" "${PORTAGE_URL}"{,.gpgsig,.md5sum}

        echo "  --> Verifying latest Portage..."
        pushd "$PORTAGE_DIR" || exit 1
        if ! gpg $GPG_OPTS --verify "${PORTAGE_LATEST}.gpgsig" "${PORTAGE_LATEST}"; then
            echo "    --> Wrong signature for ${PORTAGE_LATEST}"
            exit 1
        fi
        if ! md5sum -c "${PORTAGE_LATEST}.md5sum"; then
            echo "    --> Wrong checksum for ${PORTAGE_LATEST}"
            exit 1
        fi
        popd

        # Extract Portage
        echo "  --> Extracting latest Portage..."
        tar xfp "${PORTAGE_DIR}/${PORTAGE_LATEST}" -C "${INSTALLDIR}/usr"

        # Configure Portage
        echo "  --> Configuring Portage..."
        mkdir -p "${INSTALLDIR}/usr/portage/distfiles"
        mkdir -p "${INSTALLDIR}/usr/portage/packages"
        cat >> "${INSTALLDIR}/etc/portage/make.conf" << EOF
ACCEPT_KEYWORDS="amd64"
ACCEPT_LICENSE="*"
EOF
        touch "${INSTALLDIR}/etc/.extracted_portage"
    fi

    prepareChroot "${INSTALLDIR}"
    mountCache "${CACHE_DIR}" "${INSTALLDIR}"

    # Prepare and sync Gentoo overlay
    mkdir -p "${INSTALLDIR}/var/db/repos/gentoo"
    mkdir -p "${INSTALLDIR}/etc/portage/repos.conf"
    cp "${INSTALLDIR}/usr/share/portage/config/repos.conf" "${INSTALLDIR}/etc/portage/repos.conf/gentoo.conf"
    chrootCmd "${INSTALLDIR}" "emerge --sync -q || emerge-webrsync -q"

    # Setup binary package mirror if requested
    # This is a fragile method as there no built-in Gentoo method
    # for verifying binary packages hosts. It serves only to check
    # mirror owner before adding it into the system. Once added,
    # nothing will prevent emerging a package if the content
    # has changed since the first check.
    # GENTOO_MIRROR=https://gentoo.notset.fr/repo/standard/gnome+9FA64B92F95E706BF28E2CA6484010B5CDC576E2
    if [ -n "${GENTOO_MIRROR}" ]; then
        GENTOO_MIRROR_KEY="$(echo "${GENTOO_MIRROR}"+ | cut -d '+' -f2)"
        GENTOO_MIRROR="$(echo "${GENTOO_MIRROR}"+ | cut -d '+' -f1)"
        if [ -n "${GENTOO_MIRROR_KEY}" ]; then
            if [ -e "${TEMPLATE_CONTENT_DIR}/../keys/${GENTOO_MIRROR_KEY}.asc" ]; then
                gpg $GPG_OPTS --import "${TEMPLATE_CONTENT_DIR}/../keys/${GENTOO_MIRROR_KEY}.asc"
                wget -q -P "${CACHE_DIR}" "${GENTOO_MIRROR}/${FLAVOR}"/Packages{,.gpgsig}
                pushd "${CACHE_DIR}" || exit 1
                if ! gpg $GPG_OPTS --verify Packages.gpgsig Packages; then
                    echo "    --> Wrong signature for ${GENTOO_MIRROR}/${FLAVOR}/Packages"
                    exit 1
                fi
                popd
            else
                echo "Cannot find key ${GENTOO_MIRROR_KEY}.asc in builder-gentoo."
                exit 1
            fi
        fi
        cat >> "${INSTALLDIR}/etc/portage/make.conf" << EOF
FEATURES="\$FEATURES getbinpkg"
PORTAGE_BINHOST="${GENTOO_MIRROR}/${FLAVOR}"
EOF
    fi

    # See https://forums.gentoo.org/viewtopic-p-8636878.html?sid=abbdb9e370551ba0e1c919fe08a6d5e0#8636878
    chrootCmd "${INSTALLDIR}" 'USE="-truetype" emerge --oneshot freetype harfbuzz'
    chrootCmd "${INSTALLDIR}" 'USE="truetype harfbuzz" emerge --oneshot freetype harfbuzz'
    echo "media-libs/freetype harfbuzz" > "${INSTALLDIR}/etc/portage/package.use/freetype"

    # Install needed dependencies
    pkgs="fakeroot sudo lsb-release"
    chrootCmd "${INSTALLDIR}" "emerge ${EMERGE_OPTS} -n $pkgs"

    # Use app-alternatives
    chrootCmd "${INSTALLDIR}" "emerge ${EMERGE_OPTS} app-alternatives/{awk,bc,bzip2,cpio,gzip,lex,sh,tar,yacc}"

    # Workaround for issue with building sys-apps/groff due to automake version
    echo 'sys-apps/groff' > "${INSTALLDIR}"/etc/portage/package.mask/standard

    touch "${INSTALLDIR}/etc/.prepared_base"
fi
```

## qubes-builderv2 main a2cc57b: dockerfiles/fedora.Dockerfile

```
FROM docker.io/library/fedora@sha256:3da64cb89971a1cdbc6046e307eeebcb54f7281c0a606ee48d9995473f6b88d5
LABEL org.opencontainers.image.authors="Frédéric Pierret <frederic@invisiblethingslab.com>"

# Install dependencies for Qubes Builder
RUN dnf -y update && \
    dnf install -y \
        arch-install-scripts \
        archlinux-keyring \
        asciidoc \
        createrepo_c \
        debian-keyring \
        debootstrap \
        devscripts \
        dnf-plugins-core \
        dosfstools \
        dpkg-dev \
        e2fsprogs \
        git \
        hostname \
        m4 \
        mock \
        pacman \
        pbuilder \
        perl-Digest-MD5 \
        perl-Digest-SHA \
        psmisc \
        python3-debian \
        python3-jinja2-cli \
        python3-pyyaml \
        python3-sh \
        pykickstart \
        reprepro \
        rpm-build \
        rpmdevtools \
        rsync  \
        systemd-udev \
        tree \
        wget \
        which \
        zstd \
    && dnf clean all

# Install devtools for Archlinux
RUN git clone -n https://gitlab.archlinux.org/fepitre/devtools && \
	cd devtools && \
	git checkout f91a1ac64d96a7cb38dc581eb4bd2ba0118d234c && \
	make install DESTDIR=/ PREFIX=/usr/local && \
	ln -s /usr/local/bin/archbuild /usr/local/bin/qubes-x86_64-build

# Create build user
RUN useradd -m user
RUN usermod -aG wheel user && echo '%wheel ALL=(ALL) NOPASSWD: ALL' > /etc/sudoers.d/wheel

# Create needed folders
RUN mkdir /builder /builder/plugins /builder/build /builder/distfiles /builder/cache /builder/repository /builder/sources
RUN mkdir -p /builder/cache/mock
RUN chown -R user /builder

USER user
```

## qubes-builderv2: dependencies-fedora-qubes-executor.txt

```
arch-install-scripts
archlinux-keyring
asciidoc
createrepo_c
debian-keyring
debootstrap
devscripts
dnf-plugins-core
dosfstools
dpkg-dev
e2fsprogs
git
hostname
m4
mock
pacman
pbuilder
perl-Digest-MD5
perl-Digest-SHA
psmisc
pykickstart
python3-debian
python3-jinja2-cli
python3-pyyaml
python3-sh
reprepro
rpm-build
rpmdevtools
rsync
systemd-udev
tree
wget
which
zstd
```

## qubes-builderv2 precedent commit 3691fd8 (marmarek)

```
3691fd8 Marek Marczykowski-Górecki

Install 'hostname' in build container

pbuilder needs it.


diff --git a/dependencies-fedora-qubes-executor.txt b/dependencies-fedora-qubes-executor.txt
index 1964c49..7f128a7 100644
--- a/dependencies-fedora-qubes-executor.txt
+++ b/dependencies-fedora-qubes-executor.txt
@@ -5,6 +5,7 @@ dnf-plugins-core
 dosfstools
 dpkg-dev
 git
+hostname
 mock
 pbuilder
 perl-Digest-MD5
diff --git a/dockerfiles/fedora-mock.Dockerfile b/dockerfiles/fedora-mock.Dockerfile
index 2825b6c..0987d48 100644
--- a/dockerfiles/fedora-mock.Dockerfile
+++ b/dockerfiles/fedora-mock.Dockerfile
@@ -19,6 +19,7 @@ RUN dnf -y update && \
         dpkg-dev \
         e2fsprogs \
         git \
+        hostname \
         m4 \
         mock \
         pacman \
diff --git a/dockerfiles/fedora.Dockerfile b/dockerfiles/fedora.Dockerfile
index b9d6ef9..04868af 100644
--- a/dockerfiles/fedora.Dockerfile
+++ b/dockerfiles/fedora.Dockerfile
@@ -16,6 +16,7 @@ RUN dnf -y update && \
         dpkg-dev \
         e2fsprogs \
         git \
+        hostname \
         m4 \
         mock \
         pacman \
```

## Gentoo key file versions (gpg --show-keys)

```
shipped keys/gentoo-release.asc.20200704:
pub   rsa4096 2011-11-25 [C] [expired: 2022-01-01]
      DCD05B71EAB94199527F44ACDB6B8C1F96D8BF6D
uid                      Gentoo ebuild repository signing key (Automated Signing Key) <email>
uid                      Gentoo Portage Snapshot Signing Key (Automated Signing Key)
sub   rsa4096 2011-11-25 [S] [expired: 2022-01-01]
pub   dsa1024 2004-07-20 [SC] [expired: 2020-07-01]
      D99EAC7379A850BCE47DA5F29E6438C817072058
uid                      Gentoo Linux Release Engineering (Gentoo Linux Release Signing Key) <email>
sub   elg2048 2004-07-20 [E] [expired: 2020-07-01]
pub   rsa4096 2009-08-25 [SC] [expired: 2022-01-01]
      13EBBDBEDE7A12775DFDB1BABB572E0E2D182910
uid                      Gentoo Linux Release Engineering (Automated Weekly Release Key) <email>
sub   rsa2048 2019-02-23 [S] [expired: 2022-01-01]
pub   rsa4096 2018-05-28 [C] [expired: 2022-01-01]
      EF9538C9E8E64311A52CDEDFA13D0EF1914E7A72
uid                      Gentoo repository mirrors (automated git signing key) <email>
sub   rsa2048 2018-05-28 [S] [expired: 2022-01-01]

Gentoo current gentoo-release.asc.20260125 (sec-keys/openpgp-keys-gentoo-release-20260125, Manifest hash checked):
pub   rsa4096 2018-05-28 [C] [expires: 2028-07-01]
      EF9538C9E8E64311A52CDEDFA13D0EF1914E7A72
uid                      Gentoo repository mirrors (automated git signing key) <email>
sub   rsa2048 2018-05-28 [S] [expires: 2028-07-01]
pub   rsa4096 2011-11-25 [C] [expires: 2028-07-01]
      DCD05B71EAB94199527F44ACDB6B8C1F96D8BF6D
uid                      Gentoo ebuild repository signing key (Automated Signing Key) <email>
uid                      Gentoo Portage Snapshot Signing Key (Automated Signing Key)
sub   rsa4096 2011-11-25 [S] [expires: 2028-07-01]
pub   dsa1024 2004-07-20 [SC] [expires: 2028-07-01]
      D99EAC7379A850BCE47DA5F29E6438C817072058
uid                      Gentoo Linux Release Engineering (Gentoo Linux Release Signing Key) <email>
sub   elg2048 2004-07-20 [E] [expires: 2028-07-01]
pub   rsa4096 2009-08-25 [SC] [expires: 2028-07-01]
      13EBBDBEDE7A12775DFDB1BABB572E0E2D182910
uid                      Gentoo Linux Release Engineering (Automated Weekly Release Key) <email>
sub   rsa2048 2019-02-23 [S] [expires: 2028-07-01]
```
