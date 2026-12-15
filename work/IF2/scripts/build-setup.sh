#!/bin/bash
set -e
B=/srv/e2e/if2/build; mkdir -p $B/out $B/logs
exec > >(tee -a $B/logs/container-setup.log) 2>&1
echo "## $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
timeout 120 /srv/e2e/if2/d0 'cat /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary' > $B/RPM-GPG-KEY-qubes-4.3-primary
sha256sum $B/RPM-GPG-KEY-qubes-4.3-primary
gpg --show-keys --with-fingerprint $B/RPM-GPG-KEY-qubes-4.3-primary 2>/dev/null | head -4
cat > $B/qubes-vm-r4.3.repo <<'EOF'
[qubes-vm-r4.3-current]
name=Qubes OS 4.3 VM repository (fc44, current)
baseurl=https://yum.qubes-os.org/r4.3/current/vm/fc44
gpgkey=file:///etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary
gpgcheck=1
enabled=1
EOF
podman rm -f if2-f44-build >/dev/null 2>&1 || true
podman run -d --name if2-f44-build -v $B:/build registry.fedoraproject.org/fedora:44 sleep infinity
podman exec if2-f44-build bash -c 'cp /build/RPM-GPG-KEY-qubes-4.3-primary /etc/pki/rpm-gpg/ && cp /build/qubes-vm-r4.3.repo /etc/yum.repos.d/ && dnf -y -q install rpm-build rpmdevtools "dnf-command(builddep)" git make gcc >/dev/null && rpm -q rpm-build gcc && cat /etc/fedora-release'
echo SETUP_DONE
