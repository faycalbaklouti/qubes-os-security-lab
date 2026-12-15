#!/bin/bash
# C1 second review: QubesOS/qubes-builderv2#273 -- runs INSIDE a Fedora container.
# /src = qubes-builderv2 git checkout (read-only), /keys = real Qubes release keys (read-only)
set -uo pipefail
echo "== env"; cat /etc/fedora-release
dnf -y -q install rpm-build rpm-sign gnupg2 createrepo_c make gawk python3-dnf python3-dnf-plugins-core pykickstart python3-jinja2 curl git-core >/dev/null 2>&1
echo "dnf install rc=$?"
rpm -q rpm rpm-sign python3-dnf python3-dnf-plugins-core pykickstart gawk make | sed 's/^/  /'
ls -l /usr/bin/dnf-3 || exit 1

W=/work; mkdir -p $W/keys $W/remote $W/rpmbuild
export GNUPGHOME=$W/gnupg; mkdir -m 700 $GNUPGHOME
for k in qubes-standin fedora-standin attacker; do
    gpg --batch --quiet --passphrase '' --quick-generate-key "$k" rsa4096 sign never 2>/dev/null
    gpg --batch --armor --export "$k" > $W/keys/KEY-$k
done

mkrpm() { # name signer(|none)
    cat > $W/rpmbuild/$1.spec <<EOF
Name: qubes-template-$1
Version: 4.3.0
Release: 1
Summary: test template
License: GPL-2.0-or-later
BuildArch: noarch
%description
test
%install
mkdir -p %{buildroot}/var/lib/qubes/vm-templates/$1
head -c 200000 /dev/urandom > %{buildroot}/var/lib/qubes/vm-templates/$1/root.img
%files
/var/lib/qubes/vm-templates/$1
EOF
    rpmbuild -bb --quiet --define "_topdir $W/rpmbuild" --define "_rpmdir $W/remote" --define "_build_name_fmt %%{NAME}-%%{VERSION}-%%{RELEASE}.%%{ARCH}.rpm" $W/rpmbuild/$1.spec >/dev/null 2>&1 || echo "rpmbuild $1 FAILED"
    f=$W/remote/qubes-template-$1-4.3.0-1.noarch.rpm
    if [ "$2" != none ]; then rpmsign --define "_gpg_name $2" --addsign "$f" >/dev/null 2>&1 || echo "rpmsign $1 FAILED"; fi
}
mkrpm good qubes-standin
mkrpm unsigned none
mkrpm attackerkey attacker
mkrpm fedorakey fedora-standin
mkrpm tampered qubes-standin
# flip one payload byte of the correctly signed "tampered" package (header signature stays valid)
python3 - <<'PY'
p='/work/remote/qubes-template-tampered-4.3.0-1.noarch.rpm'
b=bytearray(open(p,'rb').read()); b[-5000]^=0xff; open(p,'wb').write(b)
PY
createrepo_c -q $W/remote
ls -l $W/remote/*.rpm | awk '{print "  "$5, $9}'

# kickstart shaped like qubes-release conf/iso-online.ks, rendered by the real ksparser
cat > $W/ks.cfg <<EOF
repo --name=fedora --gpgkey=file://$W/keys/KEY-fedora-standin --ignoregroups=true --metalink=https://mirrors.fedoraproject.org/metalink?repo=fedora-41&arch=x86_64
repo --name=fedora-updates --gpgkey=file://$W/keys/KEY-fedora-standin --ignoregroups=true --metalink=https://mirrors.fedoraproject.org/metalink?repo=updates-released-f41&arch=x86_64
repo --name=installer --baseurl=file:///tmp/qubes-installer/yum/installer/
repo --name=qubes-host --baseurl=file:///tmp/qubes-installer/yum/qubes-host/
repo --name=qubes-r4.3 --gpgkey=file://$W/keys/KEY-qubes-standin --baseurl=file://$W/empty --ignoregroups=true
repo --name=qubes-r4.3-templates-itl --gpgkey=file://$W/keys/KEY-qubes-standin --baseurl=file://$W/remote --ignoregroups=true

%packages
%end
EOF
mkdir -p $W/empty; createrepo_c -q $W/empty

run_case() { # ref pkg
    ref=$1; pkg=$2
    B=$W/b-$ref-$pkg; rm -rf $B; mkdir -p $B/plugins $B/repository $B/dnfroot/etc/dnf $B/dnfroot/etc/yum.repos.d $B/dnfroot/tmp $B/sources/qubes-release
    git -C /src archive $ref qubesbuilder/plugins/installer | tar -x -C $B/plugins --strip-components=2
    echo 4.3 > $B/sources/qubes-release/version
    cp $B/plugins/installer/yum/dnf.conf $B/dnfroot/etc/dnf/
    python3 $B/plugins/installer/scripts/ksparser --extract-repo-conf-to $B/dnfroot/etc/yum.repos.d/installer.repo $W/ks.cfg >/dev/null 2>&1 || echo "ksparser FAILED"
    createrepo_c -q $B/repository      # as iso-prepare does
    make -C $B/plugins/installer -o iso-prepare -o iso-parse-kickstart iso-templates-cache \
        BUILDER_DIR=$B DIST=fc41 TEMPLATE_PACKAGES=qubes-template-$pkg > $B/make.log 2>&1
    rc=$?
    got=no; ls $B/repository/templates/qubes-template-$pkg-*.rpm >/dev/null 2>&1 && got=yes
    printf 'ref=%-8s template=%-12s make_rc=%s downloaded_into_cache=%s -> %s\n' "$ref" "$pkg" "$rc" "$got" "$([ $rc = 0 ] && echo ACCEPTED || echo REJECTED)"
    grep -E "rpm: |NOT OK|NOKEY|BAD|digests|Error|error" $B/make.log | sed 's|/work/b-[^/]*/||; s/^/      /' | tail -4
}
echo "== repo conf rendered by the real ksparser"
B=$W/b-show; mkdir -p $B; git -C /src archive pr-273 qubesbuilder/plugins/installer | tar -x -C $B --strip-components=2
python3 $B/installer/scripts/ksparser --extract-repo-conf-to $W/show.repo $W/ks.cfg; cat $W/show.repo
echo "-- key files selected by the BASE sed and the PR awk"
sed -n '/gpgkey *= *file:/{s,.*file://,,;p}' $W/show.repo | sed 's/^/  base: /'
awk '/^\[/{r=$0} r!="[fedora]" && r!="[fedora-updates]" && sub(/^[ \t]*gpgkey *= *file:\/\//,"")' $W/show.repo | sed 's/^/  pr:   /'

echo "== the real Makefile target iso-templates-cache at base (gh-main) and PR head"
for pkg in good unsigned attackerkey fedorakey tampered; do
    for ref in gh-main pr-273; do run_case $ref $pkg; done
done

echo "== why the PR also filters the imported keys: PR check line with the Fedora stand-in key imported as base does"
B=$W/b-pr-273-fedorakey
rpmkeys --root=$B/dnfroot --import $W/keys/KEY-fedora-standin
rpmkeys --root=$B/dnfroot --define '_pkgverify_level all' --define '_pkgverify_flags 0x0' --checksig -- $B/repository/templates/*.rpm; echo "checksig rc=$?"

echo "== plain 'rpmkeys --checksig' (no _pkgverify_level) on the unsigned package, for comparison"
B=$W/b-pr-273-good
rpmkeys --root=$B/dnfroot --checksig -- $W/remote/qubes-template-unsigned-4.3.0-1.noarch.rpm; echo "rc=$?"

echo "== real Qubes keys and real Qubes-signed packages with the PR's exact rpmkeys lines"
R=$W/realroot; mkdir -p $R
rpmkeys --root=$R --import /keys/RPM-GPG-KEY-qubes-4.3-primary /keys/RPM-GPG-KEY-qubes-4.3-templates-community; echo "import real keys rc=$?"
rpm --root=$R -q gpg-pubkey --qf '  %{NAME}-%{VERSION}-%{RELEASE} %{SUMMARY}\n' 2>/dev/null || rpmkeys --root=$R --list 2>/dev/null | sed 's/^/  /'
mkdir -p $W/real; cd $W/real
U=https://yum.qubes-os.org/r4.3/current/host/fc41/rpm
f=$(curl -fsSL $U/ | grep -o 'qubes-release-4\.3[^"<>]*\.noarch\.rpm' | sort -uV | tail -1)
echo "host package: $f"; curl -fsSL -o "$f" "$U/$f"; ls -l "$f" | awk '{print "  size",$5}'
rpmkeys --root=$R --define '_pkgverify_level all' --define '_pkgverify_flags 0x0' --checksig -v -- "$f"; echo "checksig rc=$? (full file, key RPM-GPG-KEY-qubes-4.3-primary)"
for repo in templates-itl templates-community; do
    U=https://yum.qubes-os.org/r4.3/$repo/rpm
    t=$(curl -fsSL $U/ | grep -o 'qubes-template-[^"<>]*\.noarch\.rpm' | sort -uV | tail -1)
    echo "$repo template (first 4 MiB only, so the payload digest cannot match; only the header signature line is meaningful): $t"
    curl -fsSL -r 0-4194303 -o "partial-$repo.rpm" "$U/$t"
    rpmkeys --root=$R --define '_pkgverify_level all' --define '_pkgverify_flags 0x0' --checksig -v -- "partial-$repo.rpm" 2>&1 | grep -iE "Header.*Signature|Header SHA256" | sed 's/^/  /'
done
echo "== done"
