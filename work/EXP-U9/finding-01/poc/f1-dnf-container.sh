#!/bin/bash
# Finding 1, supporting test (container, not a Qubes dom0): does dnf5's own gpgcheck on the
# dom0 "qubes-dom0-cached" repository accept a devel-signed package?  It depends only on
# which keys are in the RPM keyring.  Same repo definition as /etc/yum.real.repos.d/qubes-cached.repo.
set -u
L=/srv/qubes-lab/runs/EXP-U9/f1
SRC=/srv/qubes-lab/runs/EXP-U9/src/qubes-qubes-release
P=qubes-release-notes-4.4-0.1.9.fc41.noarch.rpm
W=$L/dnf-container
rm -rf "$W"; mkdir -p "$W/keys" "$W/updates/rpm" "$W/out"
git -C "$SRC" describe --tags
for k in RPM-GPG-KEY-fedora-41-primary RPM-GPG-KEY-qubes-4.3-primary RPM-GPG-KEY-qubes-4.3-templates-community RPM-GPG-KEY-qubes-4.3-unstable RPM-GPG-KEY-qubes-devel-primary; do
  git -C "$SRC" show "v4.3-6:$k" > "$W/keys/$k"
done
sha256sum "$W"/keys/*
cp "$L/rpms/$P" "$W/updates/rpm/"
cat > "$W/qubes-cached.repo" <<'REPO'
[qubes-dom0-cached]
name = Qubes OS Repository for Dom0
baseurl = file:///var/lib/qubes/updates
gpgkey = file:///etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4-primary
gpgcheck = 1
# dom0 creates its own metadata and therefore no signing required.
repo_gpgcheck = 0
metadata_expire = 0
REPO
cat > "$W/inside.sh" <<'INSIDE'
#!/bin/bash
mode=$1
echo "container: $(cat /etc/fedora-release); $(rpm -q dnf5 rpm)"
dnf -q -y install createrepo_c >/dev/null 2>&1
mkdir -p /var/lib/qubes/updates/rpm /etc/yum.real.repos.d
cp /w/updates/rpm/*.rpm /var/lib/qubes/updates/rpm/
createrepo_c -q /var/lib/qubes/updates
cp /w/qubes-cached.repo /etc/yum.real.repos.d/
rpm -e $(rpm -q gpg-pubkey) 2>/dev/null
if [ "$mode" = installer ]; then
  echo "keyring: rpm --import /etc/pki/rpm-gpg/*   (what the R4.3.2 installer runs)"
  rm -f /etc/pki/rpm-gpg/*; cp /w/keys/* /etc/pki/rpm-gpg/
  rpm --import /etc/pki/rpm-gpg/*
else
  echo "keyring: the three keys that qubes-release's %posttrans imports"
  rm -f /etc/pki/rpm-gpg/*; cp /w/keys/* /etc/pki/rpm-gpg/
  rpm --import /etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-primary /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-unstable
fi
rpm -q gpg-pubkey --qf '  %{VERSION}-%{RELEASE}  %{SUMMARY}\n'
echo '$ dnf --setopt=reposdir=/etc/yum.real.repos.d -y install qubes-release-notes'
dnf --setopt=reposdir=/etc/yum.real.repos.d -y install qubes-release-notes 2>&1 | grep -v '^$' | tail -25
echo "dnf exit status: ${PIPESTATUS[0]}"
echo '$ rpm -q qubes-release-notes'
rpm -q qubes-release-notes
INSIDE
chmod +x "$W/inside.sh"
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
for mode in installer intended; do
  echo
  echo "################ keyring = $mode"
  timeout 600 podman run --rm -v "$W:/w:ro" registry.fedoraproject.org/fedora:41 /w/inside.sh "$mode" 2>&1 | tee "$W/out/$mode.log"
done
