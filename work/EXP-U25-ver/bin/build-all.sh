#!/bin/bash
set -euo pipefail
W=/srv/qubes-lab/runs/EXP-U25-ver
mkdir -p $W/build/admin-linux $W/build/dist-upgrade $W/blobs $W/patches
echo "## host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"

# 1. Fetch official signed qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm and verify signature
cd $W/build/admin-linux
if [ ! -s qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm ]; then
  curl -sS --retry 3 -fL -o qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm \
    https://yum.qubes-os.org/r4.3/current/dom0/fc41/qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm
fi
if [ ! -s qubes-dist-upgrade-4.2.5-1.fc37.noarch.rpm ]; then
  curl -sS --retry 3 -fL -o qubes-dist-upgrade-4.2.5-1.fc37.noarch.rpm \
    https://yum.qubes-os.org/r4.2/current/dom0/fc37/rpm/qubes-dist-upgrade-4.2.5-1.fc37.noarch.rpm || true
fi
if [ ! -s qubes-dist-upgrade-4.2.5-1.fc41.noarch.rpm ]; then
  curl -sS --retry 3 -fL -o qubes-dist-upgrade-4.2.5-1.fc41.noarch.rpm \
    https://yum.qubes-os.org/r4.3/current/dom0/fc41/qubes-dist-upgrade-4.2.5-1.fc41.noarch.rpm || true
fi
sha256sum *.rpm

# 2. Prepare clean patches in $W/patches/
# Patch A: qubes-core-admin-linux (#7000) - exact 3-line patch from EXP-U25, verified on v4.3.26 and main
cat > $W/patches/0001-udev-drop-the-export-of-a-loop-device-when-it-is-det.patch <<'PATCH_A'
From 0000000000000000000000000000000000000000 Mon Sep 17 00:00:00 2001
From: faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>
Date: Sun, 13 Dec 2026 15:40:00 +0000
Subject: [PATCH] udev: drop the export of a loop device when it is detached

After `losetup -d`, the change event of the loop device no longer has a
loop/backing_file attribute, so the ATTR{} match never sets
QUBES_EXPORT_BLOCK_DEVICE, 99-qubes-block.rules skips the device, and
udev-block-add-change never removes it from QubesDB. qvm-block then
keeps listing the detached device, and when a qube's file-backed volume
later gets the same loop number, the stale entry stands for that volume.

Let a whole loop device without a backing file through, so that
udev-block-add-change takes its "empty loop device" branch and removes
the entry.

Fixes QubesOS/qubes-issues#7000
---
 system-config/00-qubes-ignore-devices.rules | 3 +++
 1 file changed, 3 insertions(+)

diff --git a/system-config/00-qubes-ignore-devices.rules b/system-config/00-qubes-ignore-devices.rules
index 9918818..e798f32 100644
--- a/system-config/00-qubes-ignore-devices.rules
+++ b/system-config/00-qubes-ignore-devices.rules
@@ -18,6 +18,9 @@ ATTR{dm/name}=="loop*p*", ENV{DM_UDEV_DISABLE_DISK_RULES_FLAG}="1"
 GOTO="qubes-ignore-devices-end"
 
 LABEL="qubes-devices-check-export"
+# A detached loop device has no backing file; let udev-block-add-change
+# remove it from the exported devices
+ENV{DEVTYPE}=="disk", TEST!="loop/backing_file", ENV{QUBES_EXPORT_BLOCK_DEVICE}="1", GOTO="qubes-ignore-devices-end"
 ATTR{loop/backing_file}!="*/appvms/*/*.img*|*/vm-templates/*/*.img*", ENV{QUBES_EXPORT_BLOCK_DEVICE}="1"
 
 LABEL="qubes-ignore-devices-end"
-- 
2.47.0
PATCH_A

# Patch B: qubes-dist-upgrade (EXP-U25-01, maintainer-refined with --devicesfile "" --noheadings on vgs
# so stage 5 emits no spurious "Please remove the lvm.conf global_filter" warning and scans the exact
# same device set as vgimportdevices --all)
cat > $W/patches/0001-r4.3-build-the-LVM-devices-file-only-from-devices-R4.patch <<'PATCH_B'
From 0000000000000000000000000000000000000000 Mon Sep 17 00:00:00 2001
From: faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>
Date: Sun, 13 Dec 2026 15:40:00 +0000
Subject: [PATCH] r4.3: build the LVM devices file only from devices R4.2 used

R4.2 dom0 relies on the default global_filter of the Qubes lvm2 package
to keep LVM away from devices that qubes control. R4.3 uses Fedora's
lvm2 and the devices file instead, which stage 5 creates with
`vgimportdevices --all`. That imports every PV LVM can see at that
moment, including one a running qube wrote onto its encrypted volatile
volume or onto a loop-backed volume, and the entry stays: dom0 LVM and
qubesd then read that qube's metadata on every call. Until stage 5 runs,
nothing filters at all.

Import with the R4.2 default filter, unless the user set their own
global_filter, and do it right after the dom0 distro-sync in stage 3 so
that the first R4.3 boot already has the devices file. Pass
`--devicesfile ""` to the `vgs` check so it inspects the same unfiltered
candidate set as `vgimportdevices` without printing a spurious warning
when the devices file already exists in stage 5.
---
 scripts/qubes-dist-upgrade-r4.3.sh | 28 +++++++++++++++++++++++-----
 1 file changed, 23 insertions(+), 5 deletions(-)

diff --git a/scripts/qubes-dist-upgrade-r4.3.sh b/scripts/qubes-dist-upgrade-r4.3.sh
index e8de43a..c1d58c3 100755
--- a/scripts/qubes-dist-upgrade-r4.3.sh
+++ b/scripts/qubes-dist-upgrade-r4.3.sh
@@ -11,6 +11,12 @@ fi
 scriptsdir=/usr/lib/qubes
 boot_backup_path=/boot/qubes42upgrade-backup
 
+# Default global_filter of the R4.2 lvm2 package: it keeps LVM away from
+# devices that qubes can write, like loop-backed volumes and encrypted
+# volatile volumes. R4.3 relies on the devices file instead, so only devices
+# this filter accepts go into it (see import_lvm_devices).
+r42_lvm_filter='devices/global_filter=["a|^/dev/disk/by-id/dm-uuid-CRYPT-LUKS[12]-|","a|^/dev/nvme[0-9]+n[0-9]+(p[0-9]+)?$|","a|^/dev/sd[a-z]+[0-9]*$|","a|^/dev/md[0-9]+(p[0-9]+)?$|","r|^/dev/disk/by-id/dm-uuid-CRYPT-PLAIN-qubes|","r|^/dev/disk/by-id/dm-uuid-CRYPT-PLAIN-vm|","r|^/dev/disk/by-id/dm-uuid-CRYPT-PLAIN-.*@crypt$|","a|^/dev/disk/by-id/dm-uuid-CRYPT-PLAIN-trusted-crypt-|","a|^/dev/loop[0-9]+p[0-9]+$|","r|.*|"]'
+
 #-----------------------------------------------------------------------------#
 
 usage() {
@@ -153,6 +159,19 @@ has_updated_qubes_version() {
     rpm -q qubes-core-qrexec-dom0 | grep -qF 4.3 || return 1
 }
 
+import_lvm_devices() {
+    local opts=()
+    # keep a global_filter the user set; otherwise apply the R4.2 default
+    if [ "$(lvmconfig --typeconfig full devices/global_filter)" = 'global_filter=["a|.*|"]' ]; then
+        opts=(--config "$r42_lvm_filter")
+    fi
+    if [ -n "$(vgs --noheadings --devicesfile '' "${opts[@]}")" ]; then
+        vgimportdevices --all "${opts[@]}"
+    else
+        lvmdevices --refresh --update
+    fi
+}
+
 boot_backup() {
     if [ -d "$boot_backup_path" ]; then
         echo "INFO: $boot_backup_path already exists, not creating new backup"
@@ -446,6 +465,9 @@ if [ "$assumeyes" == "1" ] || confirm "-> Launch upgrade process?"; then
                     systemctl enable $autostart_before
                 fi
 
+                echo "---> (STAGE 3) Creating LVM devices cache"
+                import_lvm_devices
+
                 # Replace xscreensaver with xfce4-screensaver
                 if [ "$assumeyes" == 1 ]; then
                     dnf swap --allowerasing -y xscreensaver-base xfce4-screensaver
@@ -562,11 +584,7 @@ if [ "$assumeyes" == "1" ] || confirm "-> Launch upgrade process?"; then
         runuser -u "$user" -- qvm-appmenus --all --update
 
         echo "---> (STAGE 5) Creating LVM devices cache"
-        if [ -n "$(vgs)" ]; then
-            vgimportdevices --all
-        else
-            lvmdevices --refresh --update
-        fi
+        import_lvm_devices
 
         echo "---> (STAGE 5) Updating PCI device IDs"
         "$scriptsdir/qubes-dist-upgrade-r4.3-pci.py"
-- 
2.47.0
PATCH_B

# 3. Verify git apply cleanly on both upstream repos in $W/src
echo "=== Testing git apply on upstream repos ==="
git -C $W/src/qubes-core-admin-linux checkout -q v4.3.26
git -C $W/src/qubes-core-admin-linux apply --check $W/patches/0001-udev-drop-the-export-of-a-loop-device-when-it-is-det.patch
echo "admin-linux v4.3.26 apply --check: OK"
git -C $W/src/qubes-core-admin-linux checkout -q origin/main
git -C $W/src/qubes-core-admin-linux apply --check $W/patches/0001-udev-drop-the-export-of-a-loop-device-when-it-is-det.patch
echo "admin-linux main apply --check: OK"
git -C $W/src/qubes-dist-upgrade checkout -q 2e5077735aaba6dd9bdceba331f6406ff14805f5
git -C $W/src/qubes-dist-upgrade apply --check $W/patches/0001-r4.3-build-the-LVM-devices-file-only-from-devices-R4.patch
echo "dist-upgrade 4.2.5/main apply --check: OK"

# 4. Build both patched RPMs inside fedora:41 podman container
cat > $W/build/build-rpms.sh <<'INNER'
#!/bin/bash
set -euo pipefail
dnf -q -y install rpm-build gcc make git python3-devel python3-setuptools python3-wheel \
  python3-pip systemd-rpm-macros ShellCheck pandoc 2>&1 | tail -5

# Install qubes-utils-devel from R4.3 current repo for qubes-core-admin-linux build
rpm --import /work/keys/qubes-release-4.3-signing-key.asc
cat > /etc/yum.repos.d/qubes-r4.3.repo <<'REPO'
[qubes-dom0-r4.3]
name=Qubes Dom0 R4.3
baseurl=https://yum.qubes-os.org/r4.3/current/dom0/fc41/
enabled=1
gpgcheck=1
gpgkey=file:///work/keys/qubes-release-4.3-signing-key.asc
REPO
dnf -q -y install qubes-utils-devel 2>&1 | tail -5

# Verify official RPM signatures
rpm -K /work/build/admin-linux/qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm

# Build patched qubes-core-dom0-linux from v4.3.26
rm -rf /tmp/b1 && mkdir -p /tmp/b1/rpmbuild/{SOURCES,SPECS,BUILD,RPMS,SRPMS}
cp -a /work/src/qubes-core-admin-linux /tmp/b1/src
cd /tmp/b1/src
git checkout -q v4.3.26
git apply /work/patches/0001-udev-drop-the-export-of-a-loop-device-when-it-is-det.patch
VER=$(cat version)
git archive --format=tar.gz --prefix="qubes-core-dom0-linux-$VER/" HEAD >/dev/null # sanity
tar czf "/tmp/b1/rpmbuild/SOURCES/qubes-core-dom0-linux-$VER.tar.gz" --transform "s|^.|qubes-core-dom0-linux-$VER|" --exclude=.git .
sed "s/@VERSION@/$VER/g; s/@REL@/1.1.u25ver/g" rpm_spec/core-dom0-linux.spec.in > /tmp/b1/rpmbuild/SPECS/core-dom0-linux.spec
rpmbuild --define "_topdir /tmp/b1/rpmbuild" -bb /tmp/b1/rpmbuild/SPECS/core-dom0-linux.spec > /work/logs/build-admin-linux.log 2>&1
cp /tmp/b1/rpmbuild/RPMS/x86_64/qubes-core-dom0-linux-*.rpm /work/build/admin-linux/
echo "Built admin-linux RPM:"
ls -la /work/build/admin-linux/qubes-core-dom0-linux-*.rpm

# Build patched qubes-dist-upgrade from 4.2.5 (main 2e50777)
rm -rf /tmp/b2 && mkdir -p /tmp/b2/rpmbuild/{SOURCES,SPECS,BUILD,RPMS,SRPMS}
cp -a /work/src/qubes-dist-upgrade /tmp/b2/src
cd /tmp/b2/src
git checkout -q 2e5077735aaba6dd9bdceba331f6406ff14805f5
bash -n scripts/qubes-dist-upgrade-r4.3.sh
shellcheck -S warning scripts/qubes-dist-upgrade-r4.3.sh > /work/logs/shellcheck-dist-upgrade-stock.txt 2>&1 || true
git apply /work/patches/0001-r4.3-build-the-LVM-devices-file-only-from-devices-R4.patch
bash -n scripts/qubes-dist-upgrade-r4.3.sh
shellcheck -S warning scripts/qubes-dist-upgrade-r4.3.sh > /work/logs/shellcheck-dist-upgrade-patched.txt 2>&1 || true
VER=$(cat version)
tar czf "/tmp/b2/rpmbuild/SOURCES/qubes-dist-upgrade-$VER.tar.gz" --transform "s|^.|qubes-dist-upgrade-$VER|" --exclude=.git .
sed "s/@VERSION@/$VER/g; s/@REL@/1.1.u25ver/g" qubes-dist-upgrade.spec.in > /tmp/b2/rpmbuild/SPECS/qubes-dist-upgrade.spec
rpmbuild --define "_topdir /tmp/b2/rpmbuild" -bb /tmp/b2/rpmbuild/SPECS/qubes-dist-upgrade.spec > /work/logs/build-dist-upgrade.log 2>&1
cp /tmp/b2/rpmbuild/RPMS/noarch/qubes-dist-upgrade-*.rpm /work/build/dist-upgrade/
echo "Built dist-upgrade RPM:"
ls -la /work/build/dist-upgrade/qubes-dist-upgrade-*.rpm
INNER
chmod +x $W/build/build-rpms.sh

podman run --rm -v "$W:/work:z" registry.fedoraproject.org/fedora:41 /work/build/build-rpms.sh
sha256sum $W/build/admin-linux/*.rpm $W/build/dist-upgrade/*.rpm

# 5. Build clean benign test LVM PV/VG metadata blobs inside a scratch container/loop (no host lvm archive pollution)
cd $W/blobs
mkpv() {
  local vg=$1 lv=$2 out=$3
  rm -f "$out.full" "$out"
  truncate -s 64M "$out.full"
  local L
  L=$(sudo losetup -f --show "$out.full")
  sudo pvcreate --config 'devices/use_devicesfile=0 backup/archive=0 backup/backup=0' -ff -y "$L"
  sudo vgcreate --config 'devices/use_devicesfile=0 backup/archive=0 backup/backup=0' "$vg" "$L"
  sudo lvcreate --config 'devices/use_devicesfile=0 backup/archive=0 backup/backup=0' -an -Zn -n "$lv" -L 8M "$vg"
  sudo vgs --config 'devices/use_devicesfile=0' -o vg_name,vg_uuid,pv_count,lv_count "$vg"
  sudo vgchange --config 'devices/use_devicesfile=0' -an "$vg"
  sudo losetup -d "$L"
  head -c 2097152 "$out.full" > "$out"
  rm -f "$out.full"
}
mkpv ver_guestvg vm-test-private pv-ver-guestvg.img
mkpv ver_secpool poolhd0 pv-ver-secpool.img
mkpv qubes_dom0 root pv-ver-qubes-dom0.img
sha256sum *.img
echo "ALL_BUILDS_DONE"
