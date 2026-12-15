#!/bin/bash
set -euo pipefail
W=/srv/qubes-lab/runs/EXP-U25-ver
echo "## where: host_boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
rm -rf $W/work/al-pr246d
git clone -q $W/src/qubes-core-admin-linux $W/work/al-pr246d
cd $W/work/al-pr246d
git checkout -q -b pr246d-on-v4.3.26 v4.3.26
git -c user.name=verifier -c user.email=verifier@localhost am -q $W/patches/qubes-core-admin-linux-pr246-crass.patch
python3 - <<'PY'
p = "system-config/00-qubes-ignore-devices.rules"
s = open(p).read()
old = 'KERNEL=="loop*", ENV{.LOOP_SETUP}=="", ENV{QUBES_EXPORT_BLOCK_DEVICE}="1"\n'
new = 'KERNEL=="loop*", ENV{DEVTYPE}=="disk", ENV{.LOOP_SETUP}=="", ENV{QUBES_EXPORT_BLOCK_DEVICE}="1"\n'
assert s.count(old) == 1
open(p, "w").write(s.replace(old, new))
PY
git -c user.name=verifier -c user.email=verifier@localhost commit -q -am "review suggestion for #246: only whole loop devices"
git log --format='%h %an: %s' -3
git diff v4.3.26 -- system-config/00-qubes-ignore-devices.rules > $W/patches/qubes-core-admin-linux-pr246-with-disk-check.diff
cat $W/patches/qubes-core-admin-linux-pr246-with-disk-check.diff
sed -e 's|^src=.*|src=/work/work/al-pr246d|' -e 's|^ref=.*|ref=pr246d-on-v4.3.26|' -e 's|^rel=.*|rel=1.4.pr246d|' \
    -e 's|/work/logs/rpmbuild-|/work/build/rpmbuild-|g' -e '/^chown /d' \
    $W/bin/inner-build-al-v2.sh > $W/bin/inner-build-al-pr246d.sh
chmod +x $W/bin/inner-build-al-pr246d.sh
grep -nE '^(src|ref|rel)=|chown|rpmbuild-' $W/bin/inner-build-al-pr246d.sh
podman run --rm -v $W:/work:Z fedora:41 bash /work/bin/inner-build-al-pr246d.sh
ls -la $W/build/patched/ | grep pr246d
sha256sum $W/build/patched/qubes-core-dom0-linux-4.3.26-1.4.pr246d.fc41.x86_64.rpm
ls -ld $W/logs $W/build | awk '{print $3, $4, $9}'
echo "PR246D_BUILD_DONE"
