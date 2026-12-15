#!/bin/bash
set -u
D=${1:?work dir with the downloaded drop 2 release files}
G=${2:?git clone of Nio692001/qubes-bsd-guests}
SP=$D/syspatch
M=$D/mnt
say() { echo; echo "### $*"; }
run() { echo "\$ $*"; "$@" 2>&1; echo "[rc=$?]"; }

say "environment"
run hostname
run cat /proc/sys/kernel/random/boot_id
run date -u
run gpg --version
run rpm --version
run objdump --version

say "release files: hashes and signatures (key 68A2907FEDF3499F11AC01172B878FCC2AE93423)"
cd "$D" || exit 1
export GNUPGHOME=$D/gnupg
run gpg --batch --with-subkey-fingerprints --list-keys
run gpg --batch --verify SHA256SUMS.asc
run sha256sum qubes-template-openbsd-8-8.0.2-1.noarch.rpm
run rpmkeys --dbpath "$D/rpmdb-empty" --checksig qubes-template-openbsd-8-8.0.2-1.noarch.rpm
run rpmkeys --dbpath "$D/rpmdb-key" --checksig -v qubes-template-openbsd-8-8.0.2-1.noarch.rpm
echo "\$ rpm -qp --scripts --triggers (nokey warnings filtered)"; rpm -qp --scripts --triggers qubes-template-openbsd-8-8.0.2-1.noarch.rpm 2>&1 | grep -v NOKEY; echo "[end]"
echo "\$ rpm -qp --qf %{DESCRIPTION}"; rpm -qp --qf '%{DESCRIPTION}\n' qubes-template-openbsd-8-8.0.2-1.noarch.rpm 2>/dev/null
run cat x/var/lib/qubes/vm-templates/openbsd-8/template.conf

say "OpenBSD's signed syspatch list and erratum 015 (key /etc/signify/openbsd-80-syspatch.pub from the image)"
run cmp "$M/etc/signify/openbsd-80-syspatch.pub" "$SP/openbsd-80-syspatch.pub"
run python3 "$(dirname "$0")/signify_and_errata.py" "$SP"

say "image root (read-only UFS2 mount of the template's root.img)"
cd "$M" || exit 1
run ls -la var/syspatch
run cat etc/qubes-tmplx-tag
run grep -n "^sshd_flags" etc/rc.conf
run cat etc/rc.conf.local
echo "\$ pf.conf without comments"; grep -v -E '^#|^$' etc/pf.conf; echo "[end]"
run ls -la etc/ssh
run head -3 etc/rc.local
run grep -n -E "^t=" usr/local/sbin/qubes-rw-setup
echo "\$ who reads /etc/qubes-root-trim"; grep -rln "qubes-root-trim" etc usr/local 2>/dev/null; echo "[end]"
run cat etc/myname
run ls -la bsd.xen bsd.xen.prev bsd.xen.t13 usr/local/libexec/qubes/qrexec-fork-server
run grep -n "^url=" etc/qubes/pkg-repo.conf
echo "\$ account password fields (shown only as locked or set)"; awk -F: '$1=="root"||$1=="user"{print $1, ($2=="*"?"locked(*)":"HASH-SET")}' etc/master.passwd; echo "[end]"
run ls -la root/.ssh/authorized_keys

say "base libraries and static helpers: sha256 (drop 1 image values from the earlier review: libc 71b42e89..., libz 2e31a936..., libXpm 3a790418..., qubes-img-rgba ec53fe3e..., qubes-set-monitor-layout ff659b9c...)"
run sha256sum usr/lib/libc.so.104.0 usr/lib/libz.so.7.2 usr/X11R6/lib/libXpm.so.10.0 usr/local/libexec/qubes/qubes-img-rgba usr/local/libexec/qubes/qubes-set-monitor-layout bsd.xen
run file usr/local/libexec/qubes/qubes-img-rgba usr/local/libexec/qubes/qubes-set-monitor-layout

say "resolver bound in unpack_dname (erratum 015 changes it): shipped files vs OpenBSD's signed syspatch 015"
for b in usr/lib/libc.so.104.0 usr/local/libexec/qubes/qubes-img-rgba usr/local/libexec/qubes/qubes-set-monitor-layout; do
  echo "\$ objdump -d --disassemble=unpack_dname $b | grep cmp"; objdump -d --no-show-raw-insn --disassemble=unpack_dname "$b" | grep -E "cmp +.0x[0-9a-f]+,%r"; echo "[end]"
done
run sha256sum "$SP/p015/usr/share/relink/usr/lib/libc.so.104.0.a"
echo "\$ objdump -d --disassemble=unpack_dname (syspatch 015 relink archive) | grep cmp"; objdump -d --no-show-raw-insn --disassemble=unpack_dname "$SP/p015/usr/share/relink/usr/lib/libc.so.104.0.a" 2>/dev/null | grep -E "cmp +.0x[0-9a-f]+,%r"; echo "[end]"

say "shipped kernel bsd.xen: qvhciwrite call order and qvhci_complete list poisoning"
echo "\$ objdump --disassemble=qvhciwrite bsd.xen | grep spl/qvhci calls"; objdump -d --no-show-raw-insn --disassemble=qvhciwrite bsd.xen | grep -E "call.*<(splraise|spllower|qvhci_status|qvhci_complete)>"; echo "[end]"
echo "\$ objdump --disassemble=qvhci_complete bsd.xen | grep movq -1"; objdump -d --no-show-raw-insn --disassemble=qvhci_complete bsd.xen | grep -E "movq +.0xffffffffffffffff"; echo "[end]"

say "source: drop 1 -> drop 2 changes in the files behind each finding (git $G)"
cd "$G" || exit 1
run git rev-parse openbsd-drop1 openbsd-drop2
for f in openbsd/kernel/qvhci/qvhci.c openbsd/kernel-patches/0031-qvhci-usb-host-controller.patch dom0/qubes-bsd-guests.repo openbsd/agent/qubes-vm-agent/files/etc/rc.d/qubes_update_check openbsd/agent/qubes-vm-agent/files/usr/local/libexec/qubes/qubes-late-start; do
  echo "$f: $(git diff openbsd-drop1 openbsd-drop2 -- "$f" | grep -c '^[-+][^-+]') changed lines"
done
run git diff openbsd-drop1 openbsd-drop2 -- openbsd/agent/qubes-vm-agent/files/etc/rc.d/qubes_update_check openbsd/agent/qubes-vm-agent/files/usr/local/libexec/qubes/qubes-late-start
run grep -n -E "qubesdb-read /qubes-service/qubes-update-check" openbsd/agent/qubes-vm-agent/files/etc/rc.d/qubes_update_check openbsd/agent/qubes-vm-agent/files/usr/local/libexec/qubes/qubes-late-start
run grep -n "errata" README.md
run grep -n -E "Network qubes|X and its libraries|Window icons" docs/TESTER-GUIDE.md
run grep -n "bsd.xen.prev" docs/CHANGES-DROP2.md

say "source-to-image parity of the files behind the findings"
for p in files/etc/rc.d/qubes_update_check files/usr/local/libexec/qubes/qubes-late-start files/usr/local/libexec/qubes/qubes-updates-proxy files/etc/qubes-rpc/qubes.UpdatesProxy overlay-0618/usr/local/bin/qvm-open-in-vm overlay-0618/usr/local/share/qubes/doas.conf.qubes overlay-0618/usr/local/libexec/qubes/qubes-user-openurl files/usr/local/sbin/qubes-rw-setup; do
  if cmp -s <(git show "openbsd-drop2:openbsd/agent/qubes-vm-agent/$p") "$M/${p#*/}"; then echo "SAME  $p"; else echo "DIFF  $p"; fi
done
echo "S1-DONE"
