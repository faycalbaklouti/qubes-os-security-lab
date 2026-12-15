# common setup: test signing key (stands in for any key already in dom0's rpmdb), dom0-like dnf config
set -e
export GNUPGHOME=/root/gnupg; mkdir -p $GNUPGHOME; chmod 700 $GNUPGHOME
if ! gpg --list-keys testkey >/dev/null 2>&1; then
cat > /tmp/keyparams <<K
%no-protection
Key-Type: RSA
Key-Length: 3072
Name-Real: testkey
Name-Email: testkey@example.invalid
Expire-Date: 0
K
gpg --batch --gen-key /tmp/keyparams 2>/dev/null
fi
gpg --export -a testkey > /etc/pki/rpm-gpg/RPM-GPG-KEY-test
rpmkeys --import /etc/pki/rpm-gpg/RPM-GPG-KEY-test
cat > /root/.rpmmacros <<M
%_gpg_name testkey
%_topdir /root/rpmbuild
M
mkpkg() { # name version release [extra spec lines]
  local n=$1 v=$2 r=$3 extra="$4"
  mkdir -p /root/rpmbuild/SPECS
  cat > /root/rpmbuild/SPECS/$n-$v.spec <<S
Name: $n
Version: $v
Release: $r
Summary: test package $n $v
License: MIT
BuildArch: noarch
$extra
%description
test
%install
mkdir -p %{buildroot}/usr/share/$n
echo "$n-$v-$r" > %{buildroot}/usr/share/$n/version
%files
/usr/share/$n
S
  rpmbuild -bb --quiet /root/rpmbuild/SPECS/$n-$v.spec >/dev/null 2>&1
  rpmsign --addsign /root/rpmbuild/RPMS/noarch/$n-$v-$r.noarch.rpm >/dev/null 2>&1
  echo /root/rpmbuild/RPMS/noarch/$n-$v-$r.noarch.rpm
}
# dom0-like dnf configuration (files copied verbatim from qubes-core-dom0-linux 4.3.26)
mkdir -p /etc/yum.real.repos.d /usr/share/dnf5/libdnf.conf.d /var/lib/qubes/updates/rpm
cp /work/20-qubes-dom0.conf /usr/share/dnf5/libdnf.conf.d/
cp /work/qubes-cached.repo /etc/yum.real.repos.d/
