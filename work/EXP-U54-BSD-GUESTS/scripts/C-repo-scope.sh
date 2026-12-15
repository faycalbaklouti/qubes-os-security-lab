#!/bin/bash
set -u
L=/root/completion-20261212/EXP-U54-BSD-GUESTS
cd "$L" || exit 1
say() { echo; echo "### $*"; }
run() { echo "\$ $*"; "$@"; echo "[rc=$?]"; }
UPD=e2e-u54-upd
RF=$L/u54-thirdparty.repo

say "environment"
run cat /proc/sys/kernel/random/boot_id
run date -u
run rpm -q qubes-core-admin-client
run qvm-ls --raw-data --fields NAME,STATE,CLASS fedora-44-xfce
run qvm-features fedora-44-xfce template-name
run qvm-features fedora-44-xfce template-version
run qvm-features fedora-44-xfce template-release
run qvm-features fedora-44-xfce template-reponame

say "a throwaway repository with one dummy package named like an official template, signed with a throwaway key"
cat > "$RF" <<EOF
[u54-thirdparty]
name=EXP-U54 throwaway third-party template repository
baseurl=file:///home/user/repo/
enabled=1
gpgcheck=1
repo_gpgcheck=0
gpgkey=file://$L/RPM-GPG-KEY-u54-demo
metadata_expire=0
EOF
run cat "$RF"
run gpg --show-keys "$L/RPM-GPG-KEY-u54-demo"
run rpm -qp --nosignature --qf '%{NAME}-%{VERSION}-%{RELEASE}.%{ARCH} size=%{SIZE}\n' repo/qubes-template-fedora-44-xfce-99.0-1.noarch.rpm
run rpm -qpl --nosignature repo/qubes-template-fedora-44-xfce-99.0-1.noarch.rpm

say "a throwaway qube serves as the update qube for these commands only (--updatevm); the repository lives inside it"
run qvm-create --class AppVM --template fedora-44-xfce --label red $UPD
run qvm-prefs $UPD memory 500
run qvm-prefs $UPD maxmem 500
run qvm-prefs $UPD qrexec_timeout 900
run qvm-start $UPD
qvm-check -q --running $UPD || { echo "ABORT: the helper qube did not start (busy lab host)"; qvm-remove -f $UPD; echo "C-RESULT abort-helper"; exit 1; }
tar -C "$L" -cf - repo | qvm-run -p $UPD 'tar -C /home/user -xf - && ls -la /home/user/repo'; echo "[rc=$?]"

say "what dom0 is offered for the installed official template once the extra repository file is in use"
run qvm-template --updatevm $UPD --repo-files "$RF" info --available fedora-44-xfce
run qvm-template --updatevm $UPD --repo-files "$RF" list --upgrades
run qvm-template --updatevm $UPD list --upgrades

say "download only (nothing is installed): dom0 checks the package with the key of the repository the update qube names"
rm -rf dl && mkdir dl
run qvm-template --updatevm $UPD --repo-files "$RF" download --downloaddir "$L/dl" fedora-44-xfce
run ls -la dl
say "the same package checked against the official Qubes template key (must fail)"
rm -rf chkdb && mkdir chkdb
run rpmkeys --dbpath="$L/chkdb" --import /etc/qubes/repo-templates/keys/RPM-GPG-KEY-qubes-4.3-primary
for f in dl/*.rpm; do run rpmkeys --dbpath="$L/chkdb" --define '_pkgverify_level all' --define '_pkgverify_flags 0x0' --checksig "$f"; done

say "the installed template is untouched"
run qvm-features fedora-44-xfce template-version
run qvm-features fedora-44-xfce template-release
run qvm-features fedora-44-xfce template-reponame
run qvm-remove -f $UPD
rm -rf chkdb
echo "C-RESULT done"
