#!/bin/bash
set -euo pipefail
W=/srv/qubes-lab/runs/EXP-U25-ver
echo "## where: host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"

rm -rf $W/work/al-v2
git clone -q $W/src/qubes-core-admin-linux $W/work/al-v2
cd $W/work/al-v2
git checkout -q -b fix/7000-detached-loop v4.3.26
python3 $W/bin/edit-admin-linux-v2.py system-config/00-qubes-ignore-devices.rules
git -c user.name="faycalbaklouti" -c user.email="133955468+faycalbaklouti@users.noreply.github.com" \
    commit -q -F $W/bin/msg-admin-linux-v2.txt system-config/00-qubes-ignore-devices.rules
git format-patch -1 --stdout > $W/patches/qubes-core-admin-linux-0001-udev-detached-loop.patch

# Verify clean apply against upstream main as well
git checkout -q origin/main
git apply --check $W/patches/qubes-core-admin-linux-0001-udev-detached-loop.patch
echo "main apply --check: OK (main=$(git rev-parse --short HEAD))"
git checkout -q fix/7000-detached-loop

cat > $W/bin/inner-build-al-v2.sh <<'INNER_EOF'
#!/bin/bash
set -euo pipefail
dnf -q -y install rpm-build gcc make git python3-devel python3-setuptools systemd-rpm-macros pandoc cpio >/dev/null 2>&1
rpm --import /work/keys/qubes-release-4.3-signing-key.asc
printf '[q]\nname=q\nbaseurl=https://yum.qubes-os.org/r4.3/current/dom0/fc41/\nenabled=1\ngpgcheck=1\ngpgkey=file:///work/keys/qubes-release-4.3-signing-key.asc\n' > /etc/yum.repos.d/q.repo
dnf -q -y install qubes-utils-devel >/dev/null 2>&1
git config --global --add safe.directory '*'
src=/work/work/al-v2
ref=fix/7000-detached-loop
specin=rpm_spec/core-dom0-linux.spec.in
name=qubes-core-dom0-linux
rel=1.2.u25ver
ver=$(git -C $src show $ref:version)
t=$(mktemp -d); mkdir -p $t/rpmbuild/SOURCES $t/rpmbuild/SPECS
git -C $src archive --format=tar --prefix="$name-$ver/" $ref | gzip -n > "$t/rpmbuild/SOURCES/$name-$ver.tar.gz"
git -C $src show $ref:$specin | sed "s/@VERSION@/$ver/g; s/^Release:.*/Release:\t$rel%{?dist}/" > $t/rpmbuild/SPECS/x.spec
rpmbuild --define "_topdir $t/rpmbuild" -bb $t/rpmbuild/SPECS/x.spec > /work/logs/rpmbuild-$name-$rel.log 2>&1 || { tail -30 /work/logs/rpmbuild-$name-$rel.log; exit 1; }
find $t/rpmbuild/RPMS -name "$name-[0-9]*.rpm" -exec cp {} /work/build/patched/ \;
rm -rf $t
chown -R 1000:1000 /work/build /work/logs 2>/dev/null || true
INNER_EOF
chmod +x $W/bin/inner-build-al-v2.sh
podman run --rm -v $W:/work:Z fedora:41 bash /work/bin/inner-build-al-v2.sh
sha256sum $W/build/patched/qubes-core-dom0-linux-4.3.26-1.2.u25ver.fc41.x86_64.rpm
echo "AL_V2_BUILD_DONE"
