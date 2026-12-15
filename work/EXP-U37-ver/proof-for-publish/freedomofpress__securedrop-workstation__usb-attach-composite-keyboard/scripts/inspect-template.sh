#!/bin/bash
set -eu
D=<lab-dir>/tpl
RPM=qubes-template-debian-13-minimal-4.3.0-202607181310.noarch.rpm
mkdir -p "$D"
cd "$D"
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
[ -f "$RPM" ] || curl -sS -m 1800 -O "https://yum.qubes-os.org/r4.3/templates-itl/rpm/$RPM"
sha256sum "$RPM"
rpm -qp --qf '%{NAME}-%{VERSION}-%{RELEASE} built %{BUILDTIME:date}\n' "$RPM" 2>/dev/null || true
mkdir -p x
cd x
[ -e root.img.done ] || {
  rpm2cpio "../$RPM" | cpio -idm --quiet
  img_tar=$(find . -name 'root.img.part.*' | sort | head -1)
  if [ -n "$img_tar" ]; then cat $(find . -name 'root.img.part.*' | sort) | tar -xf - -C . ; else find . -name 'root.img.tar' -exec tar -xf {} -C . \; ; fi
  touch root.img.done
}
IMG=$(find . -name root.img -type f | head -1)
ls -la "$IMG"
PART_OFF=$(/sbin/sfdisk -J "$IMG" 2>/dev/null | python3 -c 'import json,sys; d=json.load(sys.stdin)["partitiontable"]; p=[x for x in d["partitions"] if x.get("type","").lower() in ("0fc63daf-8483-4772-8e79-3d69d8477de4","4f68bce3-e8cd-4db1-96e7-fbcaf984b709","83")]; print(p[0]["start"]*d.get("sectorsize",512) if p else 0)')
echo "root partition offset: $PART_OFF"
dbg() { /sbin/debugfs -R "$1" "$IMG?offset=$PART_OFF" 2>/dev/null || /sbin/debugfs -o offset=$PART_OFF -R "$1" "$IMG" 2>/dev/null; }
echo "--- /etc/shadow (root, user)"
dbg "cat /etc/shadow" | grep -E '^(root|user):' | cut -d: -f1-2 | sed -E 's/:(\$[^:]{6})[^:]*/:\1.../'
echo "--- getty enablement"
dbg "ls -l /etc/systemd/system/getty.target.wants" | grep -o 'getty@[^ ]*' || echo "no getty.target.wants entries"
dbg "ls -l /usr/lib/systemd/system/getty@tty.service.d" | grep -o '30_qubes.conf' || true
echo "--- pam common-auth (pam_unix line)"
dbg "cat /etc/pam.d/common-auth" | grep -E 'pam_unix|pam_succeed_if' || true
echo "--- packages"
dbg "cat /var/lib/dpkg/status" | awk '/^Package: /{p=$2} /^Version: /{if (p ~ /^(qubes-core-agent|qubes-core-agent-passwordless-root|systemd|login|libpam-runtime|xserver-xorg-input-libinput|xserver-xorg-input-evdev|kbd|qubes-gui-agent)$/) print p, $2}'
