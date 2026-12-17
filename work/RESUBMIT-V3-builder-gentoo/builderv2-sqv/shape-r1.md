# Shape review: new PR to QubesOS/qubes-builderv2, final tree

TREE_HASH c73edfb3137a0aaf46b981693fb4743871b6f672 (base main a2cc57b)

```
commit 3cc781773c2f1f77f4021543c3384c6fe8a08a61
tree c73edfb3137a0aaf46b981693fb4743871b6f672
Author: faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>

Install 'sequoia-sqv' in build container

The Gentoo template build needs sqv inside the executor to verify the
stage3 and Portage snapshot signatures
(QubesOS/qubes-builder-gentoo#15). The host dependency lists already
have it, but it is missing from the Fedora executor images and from
the package list for the Qubes executor.

QubesOS/qubes-issues#11386


 dependencies-fedora-qubes-executor.txt | 1 +
 dockerfiles/fedora-mock.Dockerfile     | 1 +
 dockerfiles/fedora.Dockerfile          | 1 +
 3 files changed, 3 insertions(+)
```

```diff
diff --git a/dependencies-fedora-qubes-executor.txt b/dependencies-fedora-qubes-executor.txt
index e689437..14f6737 100644
--- a/dependencies-fedora-qubes-executor.txt
+++ b/dependencies-fedora-qubes-executor.txt
@@ -27,6 +27,7 @@ reprepro
 rpm-build
 rpmdevtools
 rsync
+sequoia-sqv
 systemd-udev
 tree
 wget
diff --git a/dockerfiles/fedora-mock.Dockerfile b/dockerfiles/fedora-mock.Dockerfile
index b9cb95c..e4cc2cf 100644
--- a/dockerfiles/fedora-mock.Dockerfile
+++ b/dockerfiles/fedora-mock.Dockerfile
@@ -37,6 +37,7 @@ RUN dnf -y update && \
         rpm-build \
         rpmdevtools \
         rsync  \
+        sequoia-sqv \
         systemd-udev \
         sudo \
         tree \
diff --git a/dockerfiles/fedora.Dockerfile b/dockerfiles/fedora.Dockerfile
index ec0834b..3d8c874 100644
--- a/dockerfiles/fedora.Dockerfile
+++ b/dockerfiles/fedora.Dockerfile
@@ -33,6 +33,7 @@ RUN dnf -y update && \
         rpm-build \
         rpmdevtools \
         rsync  \
+        sequoia-sqv \
         systemd-udev \
         tree \
         wget \
```

## dockerfiles/fedora.Dockerfile on the branch (whole file)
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
        sequoia-sqv \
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

## dockerfiles/fedora-mock.Dockerfile on the branch (whole file)
```
FROM scratch
LABEL org.opencontainers.image.authors="Frédéric Pierret <frederic@invisiblethingslab.com>"

# Use Mock chroot
ADD cache.tar.gz /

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
        dosfstools \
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
        sequoia-sqv \
        systemd-udev \
        sudo \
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
RUN chown -R user /builder

USER user
```

## dependencies-fedora-qubes-executor.txt on the branch (whole file)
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
sequoia-sqv
systemd-udev
tree
wget
which
zstd
```

Ansible copies (symlinks, unchanged):
```
120000 05f378bc06e3f8d74ce4492a6899ce321d0d3351 0	ansible/roles/builder-executor-template/files/dependencies-fedora-qubes-executor.txt
120000 05f378bc06e3f8d74ce4492a6899ce321d0d3351 0	ansible/roles/builder-qube-template/files/dependencies-fedora-qubes-executor.txt
100644 14f67375a794b125a54535d2cb247db1fe0ca696 0	dependencies-fedora-qubes-executor.txt
```

Host lists (unchanged, already carry sqv):
```
dependencies-fedora.txt:24:sequoia-chameleon-gnupg
dependencies-fedora.txt:25:sequoia-sq
dependencies-fedora.txt:26:sequoia-sqv
dependencies-debian.txt:19:sqv
```
