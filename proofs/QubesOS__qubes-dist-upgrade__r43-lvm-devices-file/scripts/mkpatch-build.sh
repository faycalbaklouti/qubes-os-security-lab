#!/bin/bash
# EXP-U25-ver: produce the two patches as git commits on the shipped tags and build stock + patched RPMs
# (release 1.1.u25ver so rpm -q tells them apart from the official builds).
set -euo pipefail
W=/srv/qubes-lab/runs/EXP-U25-ver
echo "## where: host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
export GIT_AUTHOR_NAME=faycalbaklouti GIT_AUTHOR_EMAIL=133955468+faycalbaklouti@users.noreply.github.com
export GIT_COMMITTER_NAME=$GIT_AUTHOR_NAME GIT_COMMITTER_EMAIL=$GIT_AUTHOR_EMAIL
rm -rf $W/work && mkdir -p $W/work $W/patches $W/build/patched $W/build/rebuilt-stock

# ---- qubes-dist-upgrade: main 2e50777 (release 4.2.5) ----
git clone -q $W/src/qubes-dist-upgrade $W/work/dist-upgrade
cd $W/work/dist-upgrade
git checkout -q 2e5077735aaba6dd9bdceba331f6406ff14805f5
git checkout -q -b fix/lvm-devices-file
python3 $W/bin/edit-dist-upgrade.py scripts/qubes-dist-upgrade-r4.3.sh
bash -n scripts/qubes-dist-upgrade-r4.3.sh
git commit -q -a -F $W/bin/msg-dist-upgrade.txt
git format-patch -1 --stdout > $W/patches/qubes-dist-upgrade-0001-r4.3-lvm-devices-file.patch
git show --stat --format='%H %an <%ae>%n%s' HEAD | head -8

# ---- qubes-core-admin-linux: tag v4.3.26 ----
git clone -q $W/src/qubes-core-admin-linux $W/work/admin-linux
cd $W/work/admin-linux
git checkout -q v4.3.26
git checkout -q -b fix/7000-detached-loop
python3 $W/bin/edit-admin-linux.py system-config/00-qubes-ignore-devices.rules
git commit -q -a -F $W/bin/msg-admin-linux.txt
git format-patch -1 --stdout > $W/patches/qubes-core-admin-linux-0001-udev-detached-loop.patch
git show --stat --format='%H %an <%ae>%n%s' HEAD | head -8
git -C $W/src/qubes-core-admin-linux fetch -q origin 2>/dev/null || true
MAIN=$(git -C $W/src/qubes-core-admin-linux rev-parse origin/main)
git -C $W/work/admin-linux fetch -q $W/src/qubes-core-admin-linux $MAIN 2>/dev/null || true
git -C $W/work/admin-linux checkout -q --detach $MAIN && git -C $W/work/admin-linux apply --check $W/patches/qubes-core-admin-linux-0001-udev-detached-loop.patch && echo "admin-linux patch applies to main $MAIN"
git -C $W/work/admin-linux checkout -q fix/7000-detached-loop

cp $W/bin/inner-build.sh $W/work/inner.sh; chmod +x $W/work/inner.sh
rm -f $W/build/patched/*.rpm $W/build/rebuilt-stock/*.rpm
podman run --rm -v "$W:/work:z" registry.fedoraproject.org/fedora:41 /work/work/inner.sh
echo "### built"; ls -la $W/build/patched $W/build/rebuilt-stock; sha256sum $W/build/patched/*.rpm $W/build/rebuilt-stock/*.rpm $W/build/official/*.rpm
echo "### shellcheck warning counts stock/patched: $(cat $W/logs/shellcheck-count-stock.txt) / $(cat $W/logs/shellcheck-count-patched.txt)"; cat $W/logs/shellcheck-new-lines.txt
f=./usr/lib/qubes/qubes-dist-upgrade-r4.3.sh
x() { rpm2cpio "$1" | cpio -i --quiet --to-stdout $f; }
O41=$W/build/official/qubes-dist-upgrade-4.2.5-1.fc41.noarch.rpm; O37=$W/build/official/qubes-dist-upgrade-4.2.5-1.fc37.noarch.rpm
cmp <(x $O41) <(x $O37) && echo "official fc37 and fc41 packages ship the same r4.3 script"
cmp <(x $O41) <(x $W/build/rebuilt-stock/qubes-dist-upgrade-4.2.5-1.0.u25ver.stock.fc41.noarch.rpm) && echo "official fc41 and my stock rebuild ship the same r4.3 script"
echo "changed lines official vs patched: $(diff <(x $O41) <(x $W/build/patched/qubes-dist-upgrade-4.2.5-1.1.u25ver.fc41.noarch.rpm) | grep -c '^[<>]')"
diff <(rpm -qpl $W/build/official/qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm | sort) <(rpm -qpl $W/build/patched/qubes-core-dom0-linux-4.3.26-1.1.u25ver.fc41.x86_64.rpm | sort) && echo "core-dom0-linux: same file list"
echo MKPATCH_BUILD_DONE
