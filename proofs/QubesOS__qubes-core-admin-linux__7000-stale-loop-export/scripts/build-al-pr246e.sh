#!/bin/bash
set -euo pipefail
W=/srv/qubes-lab/runs/EXP-U25-ver
echo "## where: host_boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
rm -rf $W/work/al-pr246e
git clone -q $W/src/qubes-core-admin-linux $W/work/al-pr246e
cd $W/work/al-pr246e
git checkout -q -b pr246e-on-v4.3.26 v4.3.26
git -c user.name=verifier -c user.email=verifier@localhost am -q $W/patches/qubes-core-admin-linux-pr246-crass.patch
python3 - <<'PY'
p = "system-config/00-qubes-ignore-devices.rules"
s = open(p).read()
old1 = 'ATTR{loop/backing_file}!="*/appvms/*/*.img*|*/vm-templates/*/*.img*", ENV{QUBES_EXPORT_BLOCK_DEVICE}="1"\n'
new1 = 'ATTRS{loop/backing_file}!="*/appvms/*/*.img*|*/vm-templates/*/*.img*", ENV{QUBES_EXPORT_BLOCK_DEVICE}="1"\n'
old2 = 'KERNEL=="loop*", ENV{.LOOP_SETUP}=="", ENV{QUBES_EXPORT_BLOCK_DEVICE}="1"\n'
new2 = 'KERNEL=="loop*", ENV{DEVTYPE}=="disk", ENV{.LOOP_SETUP}=="", ENV{QUBES_EXPORT_BLOCK_DEVICE}="1"\n'
assert s.count(old1) == 1 and s.count(old2) == 1
open(p, "w").write(s.replace(old1, new1).replace(old2, new2))
PY
git -c user.name=verifier -c user.email=verifier@localhost commit -q -am "review suggestion for #246: partitions follow the whole device"
git log --format='%h %an: %s' -3
git diff v4.3.26 -- system-config/00-qubes-ignore-devices.rules > $W/patches/qubes-core-admin-linux-pr246-partitions-follow-parent.diff
git diff pr246e-on-v4.3.26~1 -- system-config/00-qubes-ignore-devices.rules > $W/patches/qubes-core-admin-linux-pr246-suggestion-on-top.diff
cat $W/patches/qubes-core-admin-linux-pr246-suggestion-on-top.diff
sed -e 's|^src=.*|src=/work/work/al-pr246e|' -e 's|^ref=.*|ref=pr246e-on-v4.3.26|' -e 's|^rel=.*|rel=1.5.pr246e|' \
    -e 's|/work/logs/rpmbuild-|/work/build/rpmbuild-|g' -e '/^chown /d' \
    $W/bin/inner-build-al-v2.sh > $W/bin/inner-build-al-pr246e.sh
chmod +x $W/bin/inner-build-al-pr246e.sh
podman run --rm -v $W:/work:Z fedora:41 bash /work/bin/inner-build-al-pr246e.sh
sha256sum $W/build/patched/qubes-core-dom0-linux-4.3.26-1.5.pr246e.fc41.x86_64.rpm
echo "PR246E_BUILD_DONE"
