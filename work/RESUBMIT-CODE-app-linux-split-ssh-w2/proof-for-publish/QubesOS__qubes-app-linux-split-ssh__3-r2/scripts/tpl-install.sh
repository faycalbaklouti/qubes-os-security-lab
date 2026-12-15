#!/bin/bash
# Install one build of qubes-split-ssh into a template: tpl-install.sh <template> <stock|eonly|fix> <label>
. /root/proof/scripts/lib.sh
T=$1; VAR=$2; LABEL=$3; F=$(pkgfile $T $VAR)
{
hdr "install: template $T, build $VAR"
waitq
names $T; timeout 300 qvm-shutdown --wait $V $C 2>/dev/null
qvm-check -q --running $T 2>/dev/null || timeout 600 qvm-start $T
vrun -u root $T "mkdir -p /root/pkgs && cat > /root/pkgs/$F" < $D/pkgs/$F
case $T in
  fedora*) vrun -u root $T "cd /root/pkgs && sha256sum $F && echo '\$ rpm -K $F' && rpm -K $F; rpm -Uvh --oldpackage --force $F 2>&1 | tail -1; rpm -q qubes-split-ssh; getenforce; ls -Z /usr/lib/split-ssh/start-agent" ;;
  debian*) vrun -u root $T "cd /root/pkgs && sha256sum $F && dpkg -i $F 2>&1 | tail -1; dpkg-query -W qubes-split-ssh" ;;
esac
echo "the option-file test in the installed scripts:"
vrun -u root $T "grep -n 'ssh-add-option\" \\]' /usr/lib/split-ssh/start-agent /usr/bin/split-ssh"
timeout 300 qvm-shutdown --wait $T
echo "$VAR $F" > $D/state.$T
hdr "install done"
} 2>&1 | tee $D/logs/install-$T-$LABEL.log
