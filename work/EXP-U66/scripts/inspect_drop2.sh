#!/bin/bash
set -u
IMG=/srv/lanes/EXP-U66/work/drop2-extracted/root.img
X=/srv/lanes/EXP-U66/work/drop2-extracted/ufs
BODY=/srv/lanes/EXP-U66/work/drop2-extracted/fls.body
SRC=/srv/lanes/EXP-U66/work/qubes-bsd-guests
OFF=532544
say() { echo; echo "### $*"; }
run() { echo "\$ $*"; "$@" 2>&1; echo "[rc=$?]"; }

say "repomd.xml checksum + open-checksum exact verification"
python3 - <<'PY'
import xml.etree.ElementTree as ET, urllib.request, hashlib, subprocess
base = "https://nio692001.github.io/qubes-bsd-guests/templates/r4.3"
repomd = urllib.request.urlopen(f"{base}/repodata/repomd.xml", timeout=30).read()
root = ET.fromstring(repomd)
for data in root:
    if not data.tag.endswith("data"): continue
    dtype = data.attrib.get("type")
    loc = csum = ocsum = None
    for ch in data:
        tag = ch.tag.split("}")[-1]
        if tag == "location": loc = ch.attrib.get("href")
        elif tag == "checksum": csum = ch.text.strip()
        elif tag == "open-checksum": ocsum = ch.text.strip()
    b = urllib.request.urlopen(f"{base}/{loc}", timeout=30).read()
    got_c = hashlib.sha256(b).hexdigest()
    u = subprocess.check_output(["zstd", "-dc"], input=b)
    got_o = hashlib.sha256(u).hexdigest()
    print(f"repodata {dtype}: compressed_ok={got_c==csum} open_ok={got_o==ocsum} ({loc})")
PY

cd "$X" || exit 1
say "accounts & SSH"
awk -F: '$1 == "root" || $1 == "user" || $10 !~ /nologin/ {print $1 ":" (length($2) > 1 ? "HASH" : $2) ":" $3 ":" $4 ":" $9 ":" $10}' etc/master.passwd
echo "accounts with a password hash: $(awk -F: 'length($2) > 1' etc/master.passwd | wc -l)"
ls -la etc/ssh
echo "authorized_keys files:"; awk -F'|' '$2 ~ /authorized_keys/ {print $7, $2}' "$BODY"

say "rc.conf.local, rc.local, pf.conf, profile, kshrc, root/.profile"
for f in etc/rc.conf.local etc/rc.local etc/pf.conf etc/profile etc/ksh.kshrc root/.profile home/user/.profile etc/myname etc/boot.conf etc/fstab etc/installurl etc/inetd.conf.qubes-updates etc/qubes/pkg-repo.conf; do
    if [ -f "$f" ]; then echo "--- /$f ---"; cat "$f"; else echo "--- /$f (ABSENT) ---"; fi
done
echo "doas.conf present: $(ls -la etc/doas.conf 2>&1 || true)"

say "installed packages (var/db/pkg)"
ls -la var/db/pkg

say "base patches (/var/syspatch) and file mtimes"
echo "entries under /var/syspatch: $(awk -F'|' '$2 ~ /^\/var\/syspatch\//' "$BODY" | wc -l)"
ls -la var/syspatch 2>&1 || true
echo "mtimes in /bin /sbin /usr/bin /usr/sbin /usr/lib /usr/libexec:"
awk -F'|' '$4 ~ /^r\/r/ && $2 ~ /^\/(usr\/(bin|sbin|lib|libexec)|sbin|bin)\// {print strftime("%F", $9, 1)}' "$BODY" | sort | uniq -c
echo "mtimes in /usr/X11R6/bin and /usr/X11R6/lib:"
awk -F'|' '$4 ~ /^r\/r/ && $2 ~ /^\/usr\/X11R6\/(bin|lib)\// {print strftime("%F", $9, 1)}' "$BODY" | sort | uniq -c
for f in /usr/lib/libc.so.104.0 /usr/lib/libz.so.7.2 /usr/lib/libssl.so.60.2 /usr/X11R6/bin/Xorg /usr/X11R6/lib/libX11.so.19.0 /usr/X11R6/lib/libXpm.so.10.0 /usr/sbin/sshd; do
    awk -F'|' -v f="$f" '$2 == f {print strftime("%F", $9, 1), $7, $2}' "$BODY"
done
sha256sum usr/lib/libc.so.104.0 usr/lib/libz.so.7.2 usr/X11R6/bin/Xorg usr/X11R6/lib/libXpm.so.10.0 2>&1 || true

say "binary disassembly check: 015_libcasr (unpack_dname), 011_zlib (inflate/inflateSync), 007_xlibs (xpmParseData/XRenderQueryFormats), XRRGetScreenResources"
echo "--- libc.so.104.0 unpack_dname ---"
objdump -d usr/lib/libc.so.104.0 | awk '/<unpack_dname>:/,/^$/' | grep -E 'cmp\s+\$0x(402|100)' | head -n 10
echo "--- qubes-img-rgba static/dynamic & symbols ---"
for b in usr/local/libexec/qubes/qubes-img-rgba usr/local/libexec/qubes/qubes-set-monitor-layout usr/local/libexec/qubes/qgui-xwin usr/local/bin/qubes-gui usr/local/libexec/qubes/qrexec-agent usr/local/bin/qrexec-client-vm usr/local/sbin/qubesdb-daemon usr/local/libexec/qubes/qubes-audio-agent usr/local/libexec/qubes/qfile-unpacker usr/local/libexec/qubes/qfile-agent usr/local/libexec/qubes/qvhci-import usr/local/libexec/qubes/qubes-fstrim usr/local/libexec/qubes/qubes-gw-arp usr/local/libexec/qubes/xnb-proxyarp usr/local/libexec/qubes/qubes-wifi-key; do
    if [ -f "$b" ]; then
        if readelf -d "$b" 2>/dev/null | grep -q NEEDED; then
            echo "dynamic  /$b ($(stat -c %s "$b")B): $(readelf -d "$b" | awk '/NEEDED/{gsub(/[\[\]]/,"",$5); printf "%s ", $5}')"
        else
            echo "STATIC   /$b ($(stat -c %s "$b")B) sha256=$(sha256sum "$b" | awk '{print $1}')"
        fi
    else
        echo "ABSENT   /$b"
    fi
done
echo "--- qubes-img-rgba unpack_dname ---"
objdump -d usr/local/libexec/qubes/qubes-img-rgba | awk '/<unpack_dname>:/,/^$/' | grep -E 'cmp\s+\$0x(402|100)' | head -n 10
echo "--- qubes-img-rgba inflate (check cmp $0x7 before inflate_fast) ---"
objdump -d usr/local/libexec/qubes/qubes-img-rgba | awk '/<inflate>:/,/^$/' | grep -B 6 -A 2 'call.*inflate_fast' | head -n 20
echo "--- qubes-set-monitor-layout XRRGetScreenResources check ---"
objdump -d usr/local/libexec/qubes/qubes-set-monitor-layout | awk '/<main>:/,/^$/' | grep -E 'XRRGetScreenResources'
echo "--- qubes-set-monitor-layout unpack_dname ---"
objdump -d usr/local/libexec/qubes/qubes-set-monitor-layout | awk '/<unpack_dname>:/,/^$/' | grep -E 'cmp\s+\$0x(402|100)' | head -n 10
echo "--- qubes-gui fresh_server_time / _QUBES_TIMESTAMP check ---"
strings usr/local/bin/qubes-gui | grep -E '_QUBES_TIMESTAMP|fresh_server_time' || echo "NOT FOUND in qubes-gui"

say "kernels and BUILD.txt"
ls -la bsd* 2>&1 || true
sha256sum bsd* usr/local/share/qubes/kernel/bsd.xen 2>&1 || true
for k in bsd.xen bsd.xen.prev bsd.xen.t13; do [ -f "$k" ] && echo "$k: $(strings -n 8 "$k" | grep -m1 -E '^OpenBSD 8\.[0-9] \(GENERIC')"; done
cat usr/local/share/qubes/kernel/BUILD.txt 2>&1 || true
echo "ERRATA: $(tr '\n' ' ' < usr/local/share/qubes/kernel/ERRATA 2>/dev/null)"

say "qrexec services & permissions"
awk -F'|' '$2 ~ /^\/etc\/qubes(-rpc)?\// {print $4, $5 ":" $6, $7, $2}' "$BODY" | sort -k4

say "setuid/setgid under /usr/local"
awk -F'|' '$4 ~ /s/ && $4 !~ /^d/ && $2 ~ /^\/usr\/local\// {print $4, $5 ":" $6, $7, $2}' "$BODY"

say "Xen devices"
awk -F'|' '$2 ~ /^\/dev\/xen/ {print $4, $5 ":" $6, $2}' "$BODY"

say "image against drop 2 published source (files/ + overlay-0618/)"
AF=$SRC/openbsd/agent/qubes-vm-agent/files
same=0; diff=0; miss=0
while read -r f; do
    f=${f#./}
    if [ -f "$X/$f" ]; then
        if cmp -s "$AF/$f" "$X/$f"; then same=$((same+1)); else diff=$((diff+1)); echo "DIFF files/$f"; diff -u "$AF/$f" "$X/$f" | head -n 30; fi
    else
        miss=$((miss+1)); echo "MISSING files/$f"
    fi
done < <(cd "$AF" && find . -type f | sort)
echo "agent files/: $same identical, $diff different, $miss missing"

OV=$SRC/openbsd/agent/qubes-vm-agent/overlay-0618
osame=0; odiff=0; omiss=0
while read -r f; do
    f=${f#./}
    [ "$f" = "MANIFEST" ] && continue
    if [ -f "$X/$f" ]; then
        if cmp -s "$OV/$f" "$X/$f"; then osame=$((osame+1)); else odiff=$((odiff+1)); echo "DIFF overlay/$f"; fi
    else
        omiss=$((omiss+1)); echo "MISSING overlay/$f"
    fi
done < <(cd "$OV" && find . -type f | sort)
echo "agent overlay-0618/: $osame identical, $odiff different, $omiss missing"

say "leftovers check"
awk -F'|' '$2 ~ /ai\.Exec|ai-exec|qrexec-fork-server|\/bsd\.xen\.(prev|t13)$/' "$BODY"
grep -rn '/root/qa/' etc/ usr/local/sbin/ usr/local/bin/ usr/local/libexec/ usr/local/lib/qubes-agent/ 2>/dev/null | head -n 20 || echo "no /root/qa/ hits"
