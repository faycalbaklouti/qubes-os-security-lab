set -e
L=/srv/qubes-lab/runs/completion-20261212/EXP-U1
mkdir -p $L/ctr && cd $L/ctr
cp $L/src/qubes-repo-templates/../qubes-core-admin-linux/dom0-updates/qubes-cached.repo . 2>/dev/null || true
cat > qubes-dom0.repo <<'R'
[qubes-dom0-current]
name = Qubes Host Repository (updates)
baseurl = https://yum.qubes-os.org/r4.3/current/host/fc41
enabled = 1
gpgcheck = 1
gpgkey = file:///etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary
[qubes-dom0-security-testing]
name = Qubes Host Repository (security-testing)
baseurl = https://yum.qubes-os.org/r4.3/security-testing/host/fc41
enabled = 1
gpgcheck = 1
gpgkey = file:///etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary
[qubes-dom0-current-testing]
name = Qubes Host Repository (current-testing)
baseurl = https://yum.qubes-os.org/r4.3/current-testing/host/fc41
enabled = 0
gpgcheck = 1
gpgkey = file:///etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary
R
curl -fsSL -o RPM-GPG-KEY-qubes-4.3-primary https://raw.githubusercontent.com/QubesOS/qubes-qubes-release/main/RPM-GPG-KEY-qubes-4.3-primary || curl -fsSL -o RPM-GPG-KEY-qubes-4.3-primary https://keys.qubes-os.org/keys/qubes-release-4.3-signing-key.asc
gpg --show-keys RPM-GPG-KEY-qubes-4.3-primary 2>&1 | head -5
cat > Containerfile <<'C'
FROM registry.fedoraproject.org/fedora:41
COPY RPM-GPG-KEY-qubes-4.3-primary /etc/pki/rpm-gpg/
COPY qubes-dom0.repo /etc/yum.repos.d/
RUN dnf -y --setopt=install_weak_deps=False upgrade && \
    dnf -y --setopt=install_weak_deps=False install rpm rpm-build rpm-sign rpm-libs rpm-sequoia dnf5 createrepo_c libsolv gnupg2 python3 python3-rpm tar gzip xz zstd cpio strace gcc make procps-ng util-linux findutils diffutils file libarchive bsdtar hostname which less sudo qubes-rpm-oxide qubes-utils-libs && \
    dnf clean all
C
podman build -q -t expu1-fc41 . 2>&1 | tail -3
podman run --rm expu1-fc41 rpm -q rpm rpm-sequoia dnf5 libdnf5 createrepo_c libsolv qubes-rpm-oxide qubes-utils-libs libarchive tar librepo
