#!/bin/bash
# drop2-02-image-check.sh WORKDIR
#
# Reads the recovered drop 2 image (root/ and body.txt as drop2-01-fetch-and-extract.sh leaves them)
# and prints, finding by finding, the values that the drop 1 audit was about. It only reads files.
# The drop 1 hashes and OpenBSD's patched hashes below are the ones the drop 1 file comparison logged
# (proofs/Nio692001__qubes-bsd-guests__openbsd-drop1-base-errata/logs/second-run-02-file-comparison.log).
set -u
WORK=${1:?usage: $0 WORKDIR}
BODY=$WORK/body.txt
cd "$WORK/root" || exit 1

say() { printf '\n### %s\n' "$*"; }
run() { printf '$ %s\n' "$*"; "$@" 2>&1; echo "[rc=$?]"; }
listed() { want="$1" awk -F'|' '$2 ~ ENVIRON["want"] {print $4, $7 " bytes", $2}' "$BODY"; }

declare -A DROP1=(
	[usr/lib/libc.so.104.0]=71b42e896a5b8c7edb7513d26e3a1e28db152a4deb772fd2a287f91c622bb39c
	[usr/lib/libz.so.7.2]=2e31a93681362b560f789a605bbc0e64a512ccccdfff0b28f7a8cf881d5b8b67
	[usr/X11R6/lib/libXpm.so.10.0]=3a7904185606cdb32a74240afcc6c6c5234523f83419c25b98c268c183c2d416
	[usr/X11R6/lib/libX11.so.19.0]=97a716400e2bf438d4ac8dff9df905bf3265a02706f4f6d733666434df3092a4
	[usr/X11R6/bin/Xorg]=dc8edd6c700bd0a4bf1edd3c68bd6060513654494ad56ff16070e0a45033c0bf
	[usr/local/libexec/qubes/qubes-img-rgba]=ec53fe3ef5f470f7d4b3e425238e271e39d6401af3a0a1ca09d9e95e23564446
	[usr/local/libexec/qubes/qubes-set-monitor-layout]=ff659b9ca5a3ff6948d3098900ff65d55587c014f37eee074cb4f10cdbe3545d
	[usr/local/libexec/qubes/qgui-xwin]=464e2b037ac9f8c354f932fc2de4eea5fd4cc5ea5af5c981cbc63a9953dca7d1
	[usr/local/share/qubes/kernel/bsd.xen]=3ae4605e200fe126a8b30376ba036c22eb1ec7bbe524a669cf9f4fab9259190b
)
declare -A PATCHED=(
	[usr/lib/libc.so.104.0]=ed1f2917998052608623e8ef32cac4dda66a33206e9d002e73ee3018c14c6b65
	[usr/lib/libz.so.7.2]=4ec3a37d702ad9907467659d27bce472c53ec41c6b43d5d129877d3d1e48faed
	[usr/X11R6/lib/libXpm.so.10.0]=5f74302e535b04302b65dcaff1e7cea46818cd46b1ddc0d21bb662d6de302aeb
	[usr/X11R6/lib/libX11.so.19.0]=7c36aea15c3055796ffa5b5876c1e981331b037d9b9fe48f6f74e71b6f32eecf
	[usr/X11R6/bin/Xorg]=26866ef0c6990b0ae8937388272604a1a30bdeee483edf22422fd40cdd021bd8
)

say "finding 1: patches recorded in the image, and modification dates of the base files"
echo "entries under /var/syspatch in the listing: $(awk -F'|' '$2 ~ /^\/var\/syspatch\// ' "$BODY" | wc -l)"
echo "regular files in /bin /sbin /usr/bin /usr/sbin /usr/lib /usr/libexec by modification date:"
awk -F'|' '$4 ~ /^r\/r/ && $2 ~ /^\/(bin|sbin|usr\/(bin|sbin|lib|libexec))\// {print strftime("%F", $9, 1)}' "$BODY" | sort | uniq -c
echo "regular files in /usr/X11R6/bin and /usr/X11R6/lib by modification date:"
awk -F'|' '$4 ~ /^r\/r/ && $2 ~ /^\/usr\/X11R6\/(bin|lib)\// {print strftime("%F", $9, 1)}' "$BODY" | sort | uniq -c

say "finding 1: libraries, X server, static GUI helpers and the Xen kernel against drop 1 and against OpenBSD's patched files"
for f in usr/lib/libc.so.104.0 usr/lib/libz.so.7.2 usr/X11R6/lib/libXpm.so.10.0 usr/X11R6/lib/libX11.so.19.0 usr/X11R6/bin/Xorg \
	usr/local/libexec/qubes/qubes-img-rgba usr/local/libexec/qubes/qubes-set-monitor-layout usr/local/libexec/qubes/qgui-xwin \
	usr/local/share/qubes/kernel/bsd.xen; do
	h=$(sha256sum "$f" | cut -d' ' -f1)
	if [ "$h" = "${DROP1[$f]}" ]; then state="same as drop 1 as shipped"
	elif [ "$h" = "${PATCHED[$f]:-}" ]; then state="same as OpenBSD's patched file"
	else state="differs from drop 1 as shipped"; fi
	echo "$h  /$f  ($state)"
done

say "finding 1, erratum 015: the bound in unpack_dname (0x402 in the unpatched libc, 0x100 in the patched one)"
for f in usr/lib/libc.so.104.0 usr/local/libexec/qubes/qubes-img-rgba usr/local/libexec/qubes/qubes-set-monitor-layout; do
	printf '$ objdump -d --disassemble=unpack_dname /%s | grep -E "0x402|0x401|0x100"\n' "$f"
	objdump -d --disassemble=unpack_dname "$f" 2>&1 | grep -E '0x402|0x401|0x100'; echo "[rc=$?]"
done

say "finding 1, erratum 011: the branch before the call to inflate_fast in zlib (jb in the unpatched library, ja in the patched one)"
printf '$ objdump -d --disassemble=inflate /usr/lib/libz.so.7.2 | grep -B 10 "call.*inflate_fast" | grep -E "^\\s+[0-9a-f]+:.*j[ab] " | tail -1\n'
objdump -d --disassemble=inflate usr/lib/libz.so.7.2 2>&1 | grep -B 10 'call.*inflate_fast' | grep -E '^\s+[0-9a-f]+:.*j[ab] ' | tail -1; echo "[rc=$?]"

say "finding 1: the kernels in the image and the kernel package's build record"
run sha256sum bsd.xen usr/local/share/qubes/kernel/bsd.xen
for k in bsd.xen bsd.xen.prev bsd.xen.t13 bsd; do
	[ -f "$k" ] && echo "/$k: $(stat -c %s "$k") bytes: $(strings -n 8 "$k" | grep -m1 -E '^OpenBSD 8\.[0-9] \(GENERIC')"
done
run cat usr/local/share/qubes/kernel/BUILD.txt
echo "errata named in the kernel package: $(wc -l < usr/local/share/qubes/kernel/ERRATA) ($(head -1 usr/local/share/qubes/kernel/ERRATA) to $(tail -1 usr/local/share/qubes/kernel/ERRATA))"
run cat etc/boot.conf
echo "keys under /etc/signify (names only; the audit did not compare them with an OpenBSD copy):"
ls etc/signify
run ls var/db/pkg

say "finding 2: the condition under which the update check starts"
printf '$ grep -n qubes-update-check etc/rc.d/qubes_update_check usr/local/libexec/qubes/qubes-late-start\n'
grep -n 'qubes-update-check' etc/rc.d/qubes_update_check usr/local/libexec/qubes/qubes-late-start; echo "[rc=$?]"

say "finding 3: sshd, the packet filter, keys and accounts"
run cat etc/rc.conf.local
printf '$ grep -n -E "^(sshd_flags|ntpd_flags|pf)=" etc/rc.conf\n'
grep -n -E '^(sshd_flags|ntpd_flags|pf)=' etc/rc.conf; echo "[rc=$?]"
printf '$ grep -v -E "^\\s*(#|$)" etc/pf.conf\n'
grep -v -E '^\s*(#|$)' etc/pf.conf; echo "[rc=$?]"
printf '$ grep -n -i -E "^(ListenAddress|PermitRootLogin|PasswordAuthentication)" etc/ssh/sshd_config\n'
grep -n -i -E '^(ListenAddress|PermitRootLogin|PasswordAuthentication)' etc/ssh/sshd_config; echo "[rc=$?]"
echo "host keys in /etc/ssh:"; listed '/etc/ssh/ssh_host_'
echo "authorized_keys files:"; listed 'authorized_keys$'
echo "accounts with a login shell and their password field:"
awk -F: '$10 !~ /nologin$/ {print $1, ($2 == "*" || $2 == "" ? "locked (" $2 ")" : "has a hash")}' etc/master.passwd

say "finding 5: user calls through doas"
echo "/etc/doas.conf in the listing:"; listed '^/etc/doas.conf$'
run cat usr/local/share/qubes/doas.conf.qubes
printf '$ grep -n -E "ON by default|0:1\\|2:\\*|service qubes-user-doas" usr/local/libexec/qubes/qubes-user-calls-setup\n'
grep -n -E 'ON by default|0:1\|2:\*|service qubes-user-doas' usr/local/libexec/qubes/qubes-user-calls-setup; echo "[rc=$?]"

say "finding 6: the net qube role in the image"
printf '$ grep -n -E "qubes-firewall|qubes-network" etc/qubes/post-install.d/10-qubes-agent-features.sh\n'
grep -n -E 'qubes-firewall|qubes-network' etc/qubes/post-install.d/10-qubes-agent-features.sh; echo "[rc=$?]"
printf '$ grep -n -E "qubes-setup-network|qubes-xnb-net|provides_network|qubes-netvm" etc/rc.local\n'
grep -n -E 'qubes-setup-network|qubes-xnb-net|provides_network|qubes-netvm' etc/rc.local; echo "[rc=$?]"
echo "net qube programs in the listing:"; listed 'qubes-xnb-net$|qubes-firewall-pf$|xnb-proxyarp$|qubesagent/firewall.py$|qubes-uplink$|qubes-setup-network$'
printf '$ sed -n 1,30p usr/local/lib/qubes-agent/qubes-firewall-pf | grep -n -i ipv6\n'
sed -n 1,30p usr/local/lib/qubes-agent/qubes-firewall-pf | grep -n -i ipv6; echo "[rc=$?]"

say "finding 4: the agent's own package repository setting"
printf '$ grep -v -E "^\\s*#" etc/qubes/pkg-repo.conf\n'
grep -v -E '^\s*#' etc/qubes/pkg-repo.conf; echo "[rc=$?]"

say "finding 8: build leftovers and the old helper path"
echo "text files under etc/ and usr/local/ that name /root/qa:"
grep -r -l -I '/root/qa' etc usr/local 2>/dev/null; echo "[end of list]"
echo "leftovers named in the drop 1 finding, in the listing:"; listed 'ai\.Exec$|ai-exec|qrexec-fork-server|/bsd\.xen\.(prev|t13)$|qubes-adopt-'
echo "/etc/myname: $(cat etc/myname 2>/dev/null)"
echo "/var/mail/root: $(wc -c < var/mail/root 2>/dev/null || echo absent) bytes"
echo "/etc/qubes-tmplx-tag: $(cat etc/qubes-tmplx-tag 2>/dev/null)"
printf '$ grep -n "qubes-updates-proxy (release 2)" etc/profile\n'
grep -n 'qubes-updates-proxy (release 2)' etc/profile; echo "[rc=$?]"
echo "DROP2-02-END"
