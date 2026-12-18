#!/bin/bash
# tpl-install.sh <template> <stock|fix|tests>: install one build of qubes-split-ssh into a template clone
. /root/e2e/REV-SPLITSSH3-DEMI-20261218/scripts/lib.sh
T=$1; VAR=$2; F=$(pkgfile $T $VAR)
{
hdr "install: template $T, build $VAR ($F)"
waitq
names $T; timeout 300 qvm-shutdown --wait $V $C 2>/dev/null
qvm-check -q --running $T 2>/dev/null || timeout 600 qvm-start $T
vrun -u root $T "mkdir -p /root/pkgs && cat > /root/pkgs/$F" < $W/pkgs/$F
case $T in
  $TF) vrun -u root $T "cd /root/pkgs && sha256sum $F && echo '\$ rpm -K $F' && rpm -K $F; rpm -Uvh --oldpackage --force $F 2>&1 | tail -1; rpm -q qubes-split-ssh; echo 'requires:' \$(rpm -q --requires qubes-split-ssh | grep -iE 'python|socat|openssh' | tr '\n' ' '); getenforce; ls -Z /usr/lib/split-ssh/ /usr/bin/split-ssh" ;;
  $TD) vrun -u root $T "cd /root/pkgs && sha256sum $F && dpkg -i $F 2>&1 | tail -1; dpkg-query -W -f '\${Package} \${Version}\nDepends: \${Depends}\n' qubes-split-ssh; ls -l /usr/lib/split-ssh/" ;;
esac
echo "how the installed scripts load keys:"
vrun -u root $T "grep -n 'load-keys\|ssh-add-option\" \]' /usr/lib/split-ssh/start-agent /usr/bin/split-ssh"
timeout 300 qvm-shutdown --wait $T
echo "$VAR $F" > $W/state.$T
hdr "install done"
} 2>&1 | tee $W/logs/install-$T-$VAR.log
