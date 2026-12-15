#!/bin/bash
# Usage: inspect-image.sh ROOT_IMG EXTRACT_DIR FLS_BODY SOURCE_TREE
# Reads the shipped root image without mounting or booting it (sleuthkit: mmls, fsstat, fls, tsk_recover).
set -u
IMG=${1:?root.img}; X=${2:?dir made by tsk_recover -a}; BODY=${3:?fls -r -m / listing}; SRC=${4:?source tree}
OFF=532544
say() { echo; echo "### $*"; }
run() { echo "\$ $*"; "$@" 2>&1; echo "[rc=$?]"; }
say "image and partitions"
run sha256sum "$IMG"
run mmls "$IMG"
run mmls -t bsd -o $OFF "$IMG"
echo "\$ fsstat -o $OFF root.img (head)"; fsstat -o $OFF "$IMG" 2>&1 | head -14
say "top of the root file system"
echo "\$ fls -o $OFF root.img"; fls -o $OFF "$IMG" 2>&1
cd "$X" || exit 1
say "accounts: password field and shell (hashes would show as HASH)"
awk -F: '$1 == "root" || $1 == "user" || $10 !~ /nologin/ {print $1 ":" (length($2) > 1 ? "HASH" : $2) ":" $3 ":" $4 ":" $9 ":" $10}' etc/master.passwd
echo "accounts with a password hash: $(awk -F: 'length($2) > 1' etc/master.passwd | wc -l)"
grep -E '^(wheel|operator|users|user):' etc/group
say "SSH material in the image"
run ls -la etc/ssh
echo "authorized_keys files and sizes:"; awk -F'|' '$2 ~ /authorized_keys/ {print $7, $2}' "$BODY"
say "services: /etc/rc.conf.local, and the defaults of sshd, ntpd, pf in the stock /etc/rc.conf"
run cat etc/rc.conf.local
grep -n -E '^(sshd_flags|ntpd_flags|smtpd_flags|inetd_flags|sndiod_flags|pf|slaacd_flags|dhcpleased_flags|resolvd_flags|xenodm_flags|unwind_flags)=' etc/rc.conf
say "/etc/rc.local"
run cat etc/rc.local
say "/etc/pf.conf"
run cat etc/pf.conf
say "other defaults"
run cat etc/installurl
echo "\$ grep -v '^#' etc/ntpd.conf"; grep -v -E '^\s*(#|$)' etc/ntpd.conf
run cat etc/inetd.conf.qubes-updates
run cat etc/qubes/pkg-repo.conf
run cat etc/boot.conf
run cat etc/fstab
run cat etc/myname
echo "doas.conf present: $(ls etc/doas.conf 2>/dev/null || echo no)"
echo "\$ ls etc/signify | grep -v '^openbsd-'  (keys that are not OpenBSD's)"; ls etc/signify | grep -v '^openbsd-'; echo "[none above means only OpenBSD keys]"
echo "root's crontab (non-comment lines):"; grep -v -E '^\s*(#|$)' var/cron/tabs/root
say "qrexec services and their configuration"
awk -F'|' '$2 ~ /^\/etc\/qubes(-rpc)?\// {print $4, $5 ":" $6, $7, $2}' "$BODY"
say "installed packages"
ls var/db/pkg
say "setuid and setgid files outside the OpenBSD base sets"
awk -F'|' '$4 ~ /s/ && $4 !~ /^d/ && $2 ~ /^\/usr\/local\// {print $4, $5 ":" $6, $7, $2}' "$BODY"
say "Xen device nodes"
awk -F'|' '$2 ~ /^\/dev\/xen/ {print $4, $5 ":" $6, $2}' "$BODY"
say "base patches recorded in the image (/var/syspatch) and build dates of base files"
echo "entries under /var/syspatch: $(awk -F'|' '$2 ~ /^\/var\/syspatch\// ' "$BODY" | wc -l)"
echo "modification dates of regular files in /bin /sbin /usr/bin /usr/sbin /usr/lib /usr/libexec:"
awk -F'|' '$4 ~ /^r\/r/ && $2 ~ /^\/(usr\/(bin|sbin|lib|libexec)|sbin|bin)\// {print strftime("%F", $9, 1)}' "$BODY" | sort | uniq -c
echo "modification dates of regular files in /usr/X11R6/bin and /usr/X11R6/lib:"
awk -F'|' '$4 ~ /^r\/r/ && $2 ~ /^\/usr\/X11R6\/(bin|lib)\// {print strftime("%F", $9, 1)}' "$BODY" | sort | uniq -c
for f in /usr/lib/libc.so.104.0 /usr/lib/libz.so.7.2 /usr/lib/libssl.so.60.2 /usr/X11R6/bin/Xorg /usr/X11R6/lib/libX11.so.19.0 /usr/X11R6/lib/libXpm.so.10.0 /usr/sbin/sshd; do
	awk -F'|' -v f="$f" '$2 == f {print strftime("%F", $9, 1), $7, $2}' "$BODY"
done
say "kernels"
run sha256sum bsd.xen bsd.xen.prev bsd.xen.t13 usr/local/share/qubes/kernel/bsd.xen
for k in bsd.xen bsd.xen.prev bsd.xen.t13; do echo "$k: $(strings -n 8 $k | grep -m1 -E '^OpenBSD 8\.[0-9] \(GENERIC')"; done
run cat usr/local/share/qubes/kernel/BUILD.txt
echo "errata in the kernel package: $(tr '\n' ' ' < usr/local/share/qubes/kernel/ERRATA)"
say "Qubes binaries: dynamic or static"
for f in usr/local/libexec/qubes/qubes-img-rgba usr/local/libexec/qubes/qubes-set-monitor-layout usr/local/libexec/qubes/qgui-xwin usr/local/bin/qubes-gui usr/local/libexec/qubes/qrexec-agent usr/local/bin/qrexec-client-vm usr/local/sbin/qubesdb-daemon usr/local/libexec/qubes/qubes-audio-agent usr/local/libexec/qubes/qfile-unpacker usr/local/libexec/qubes/qfile-agent usr/local/libexec/qubes/qvhci-import; do
	if readelf -d "$f" 2>/dev/null | grep -q NEEDED; then echo "dynamic  /$f: $(readelf -d "$f" | awk '/NEEDED/{gsub(/[\[\]]/,"",$5); printf "%s ", $5}')"; else echo "STATIC   /$f ($(stat -c %s "$f") bytes)"; fi
done
echo "libraries named inside qubes-img-rgba: $(strings -n 6 usr/local/libexec/qubes/qubes-img-rgba | grep -m1 'libpng version'); libXpm symbols: $(strings -n 6 usr/local/libexec/qubes/qubes-img-rgba | grep -c '^Xpm')"
say "file-receive program: strings from the patched source, and what it imports"
strings -n 6 usr/local/libexec/qubes/qfile-unpacker | grep -E 'nosuid|nodev|Error chroot|restoring root|effective user|Refusing to change'
readelf --dyn-syms usr/local/libexec/qubes/qfile-unpacker | grep -o -E '\b(chroot|setuid|seteuid|setgid|initgroups|statfs|fork)\b' | sort -u | tr '\n' ' '; echo
awk -F'|' '$2 == "/usr/local/libexec/qubes/qfile-unpacker" {print $4, $5 ":" $6, $7, $2}' "$BODY"
say "image against the published source"
AF=$SRC/openbsd/agent/qubes-vm-agent/files
same=0; diff=0; miss=0
while read -r f; do f=${f#./}; if [ -f "$X/$f" ]; then if cmp -s "$AF/$f" "$X/$f"; then same=$((same+1)); else diff=$((diff+1)); echo "DIFF $f"; fi; else miss=$((miss+1)); echo "MISSING $f"; fi; done < <(cd "$AF" && find . -type f | sort)
echo "agent package files: $same identical, $diff different, $miss missing in the image"
cmpf() { if cmp -s "$SRC/$1" "$X/$2"; then echo "SAME  $1 -> /$2"; else echo "DIFF  $1 -> /$2"; fi; }
cmpf openbsd/agent/base/qubes-firewall-pf usr/local/lib/qubes-agent/qubes-firewall-pf
cmpf openbsd/agent/base/qubes-setup-network usr/local/sbin/qubes-setup-network
cmpf openbsd/agent/base/qubes-xnb-net usr/local/sbin/qubes-xnb-net
cmpf openbsd/agent/base/qubesdb.py usr/local/lib/qubes-agent/qubesdb.py
cmpf openbsd/agent/svc/qubes-vmexec usr/local/bin/qubes-vmexec
cmpf openbsd/agent/svc/qubes.WaitForNetworkUplink etc/qubes-rpc/qubes.WaitForNetworkUplink
cmpf openbsd/agent/svc/qubes.WaitForRunningSystem etc/qubes-rpc/qubes.WaitForRunningSystem
cmpf openbsd/agent/time-service/qubes.SetDateTime etc/qubes-rpc/qubes.SetDateTime
cmpf openbsd/agent/time-service/qubes-sync-time usr/local/sbin/qubes-sync-time
cmpf common/audio-sndio/rc/openbsd/qubes_audio etc/rc.d/qubes_audio
echo "the three differing scripts, source against image:"
for p in "openbsd/agent/base/qubes-setup-network usr/local/sbin/qubes-setup-network" "openbsd/agent/base/qubesdb.py usr/local/lib/qubes-agent/qubesdb.py" "openbsd/agent/base/qubes-xnb-net usr/local/sbin/qubes-xnb-net"; do set -- $p; diff -u "$SRC/$1" "$X/$2" | grep -E '^[-+][^-+]' ; done
run sha256sum usr/local/libexec/qubes/vmexec.py usr/local/lib/qubes-agent/qubesagent/firewall.py
say "net qube code that is in the image"
awk -F'|' '$2 ~ /qubes-xnb-net|qubes-firewall-pf|xnb-proxyarp|qubesagent\/firewall.py/ {print $4, $5 ":" $6, $7, $2}' "$BODY"
grep -n -E 'qubes-xnb-net|qubes-firewall' etc/rc.local etc/qubes/post-install.d/10-qubes-agent-features.sh
say "leftovers"
awk -F'|' '$2 ~ /ai\.Exec|ai-exec|qrexec-fork-server|\/bsd\.xen\.(prev|t13)$/ {print $4, $5 ":" $6, $7, $2}' "$BODY"
echo "var/mail/root: $(head -1 var/mail/root | cut -c1-80)"
echo "INSPECT-IMAGE-END"
