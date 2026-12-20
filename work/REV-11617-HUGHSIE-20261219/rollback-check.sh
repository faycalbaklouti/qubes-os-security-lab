#!/bin/sh
# What fwupd's own metadata check (fu_engine_update_metadata, reached by
# "fwupdtool refresh FILE JCAT REMOTE" like "fwupdmgr refresh") does with the
# files qubes-fwupdmgr update-heads works with. Runs in a throwaway container.
set -u
echo "uname: $(uname -r)  host boot_id: $(cat /proc/sys/kernel/random/boot_id)"
date -u
dnf -y -q install fwupd curl >/dev/null 2>&1
echo "dnf exit=$?"
rpm -q fwupd
mkdir -p /tmp/data && cd /tmp/data || exit 1
B=https://fwupd.org/downloads
C=https://cdn.fwupd.org/downloads
H=firmware-3c81bfdc9db5c8a42c09d38091944bc1a05b27b0.xml.gz
for u in "$C/firmware.xml.zst" "$C/firmware.xml.zst.jcat" \
	"$B/firmware.xml.xz" "$B/firmware.xml.xz.jcat" "$B/$H" "$B/$H.jcat"; do
	curl -fsSL -o "$(basename "$u")" "$u" || echo "download failed: $u"
done
ls -l
cp -p /tmp/data/* /work/data/ 2>/dev/null

stored() {
	find /var/lib/fwupd /var/cache/fwupd -path '*lvfs*' -type f -printf '  stored: %p %s bytes\n' 2>/dev/null
}

refresh() {
	echo
	echo "\$ fwupdtool refresh $1 $1.jcat lvfs"
	fwupdtool refresh "$1" "$1.jcat" lvfs >/tmp/refresh.out 2>&1
	rc=$?
	grep -v -E 'coldplug backend|Idle|UEFI ESP|esp-not-found' /tmp/refresh.out | tail -n 3
	echo "exit=$rc"
	stored
}

echo
echo "== A: lvfs holds the stable feed (what qubes-fwupdmgr refresh stores)"
refresh firmware.xml.zst
refresh "$H"
refresh firmware.xml.xz
refresh firmware.xml.zst

echo
echo "== B: lvfs empty, then the 3mdeb Heads metadata"
stored | sed 's/^  stored: \([^ ]*\) .*/\1/' | xargs -r rm -f
stored
refresh "$H"
zcat -f "$(stored | sed -n 's/^  stored: \([^ ]*firmware[^ ]*\) .*/\1/p' | head -n 1)" 2>/dev/null | grep -c '<component '
