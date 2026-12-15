#!/bin/bash
# QubesOS/qubes-issues#8701, last part: the step the 4.3 upgrade guide gives for restored templates, on the template from 41c-f03-mainlab.sh.
# Shared lab: runs under the lab lock, lists every other qube in --keep-running so the tool shuts nothing else down,
# and takes the qubes-dist-upgrade package out of dom0 again at the end.
set -u
D=/root/completion-20261212/EXP-U28-ver
T=debian-13-minimal
hdr() { echo; echo "######## $*"; }
in_template() { timeout 600 qvm-run -p --no-gui -u root $T "$1" </dev/null 2>&1; }
show_repos_and_agent() {
  qvm-start --skip-if-running $T; echo "--- inside $T (started rc=$?): active lines of qubes-r4.list, installed Qubes packages, where apt would get qubes-core-agent from"
  in_template 'grep -h -v -E "^\s*(#|$)" /etc/apt/sources.list.d/qubes-r4.list; dpkg-query -W qubes-core-agent qubes-gui-agent qubes-core-qrexec 2>/dev/null; apt-cache policy qubes-core-agent 2>/dev/null | sed -n 1,6p' | sed -e 's/^/    /'
  qvm-shutdown --wait --timeout 300 $T; echo "    [shutdown rc=$?]"
}
echo "== dom0 hostname=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
qvm-check -q $T || { echo "ABORT: $T does not exist"; exit 3; }
TOOL_LOG=/var/log/qubes-dist-upgrade.log; TOOL_LOG_EXISTED=no; [ -e $TOOL_LOG ] && TOOL_LOG_EXISTED=yes
rpm -qa | sort > $D/out/dom0-packages-before.txt; echo "dom0 packages before: $(wc -l < $D/out/dom0-packages-before.txt), sha256 $(sha256sum < $D/out/dom0-packages-before.txt | cut -c1-16)"
echo "$(date -u +%FT%TZ) EXP-U28-ver START install qubes-dist-upgrade in dom0, run its template stage on own template $T only (--keep-running lists every other qube), then remove the package" >> /root/e2e/SWAP.log

hdr "6. the step the 4.3 upgrade guide gives for restored templates"
echo "--- [user@dom0] $ sudo qubes-dom0-update qubes-dist-upgrade"
timeout 3000 qubes-dom0-update -y qubes-dist-upgrade </dev/null > $D/out/f03-dom0-install.txt 2>&1; echo "[qubes-dom0-update exit $?]"; tail -4 $D/out/f03-dom0-install.txt | cut -c1-160 | sed -e 's/^/    /'
rpm -q qubes-dist-upgrade || { echo "ABORT: the tool was not installed"; echo "$(date -u +%FT%TZ) EXP-U28-ver END (package was not installed; nothing changed)" >> /root/e2e/SWAP.log; exit 3; }
echo "--- features before: $(qvm-features $T qubes-agent-version 2>/dev/null | sed -e 's/^/qubes-agent-version=/')"
KEEP=$(qvm-ls --raw-list | grep -v -x -e "$T" -e dom0 | paste -sd,)
RUNNING_BEFORE=$(qvm-ls --running --raw-list | sort | tr '\n' ' ')
echo "--- [user@dom0] $ sudo qubes-dist-upgrade --releasever=4.3 --template-standalone-upgrade   (run with --only-update $T --assumeyes and --keep-running <every other qube of this shared lab>)"
timeout 5400 qubes-dist-upgrade --releasever=4.3 --template-standalone-upgrade --only-update $T --keep-running "$KEEP" --assumeyes </dev/null > $D/out/f03-distupgrade.txt 2>&1; echo "[qubes-dist-upgrade exit $? $(date -u +%T)]"
grep -v -E '^\s*$' $D/out/f03-distupgrade.txt | grep -E "^(--->|---->|INFO|WARNING|ERROR)|Skipping|Upgrading|\+ sed|\+ cp|\+ apt-get (update|dist-upgrade)|upgraded,|deb.qubes-os.org" | cut -c1-200 | head -40 | sed -e 's/^/    /'
echo "--- qubes running before: $RUNNING_BEFORE"
echo "--- qubes running after:  $(qvm-ls --running --raw-list | sort | tr '\n' ' ')"
show_repos_and_agent
echo "--- features after: $(qvm-features $T qubes-agent-version 2>/dev/null | sed -e 's/^/qubes-agent-version=/')"

hdr "7. the lab is put back"
dnf -y remove qubes-dist-upgrade > $D/out/f03-dom0-remove.txt 2>&1; echo "[dnf remove exit $?]"; rpm -q qubes-dist-upgrade
[ $TOOL_LOG_EXISTED = no ] && rm -f $TOOL_LOG
rpm -qa | sort > $D/out/dom0-packages-after.txt
diff $D/out/dom0-packages-before.txt $D/out/dom0-packages-after.txt > /dev/null && echo "dom0 package list is identical to the one taken before" || { echo "dom0 package list differs:"; diff $D/out/dom0-packages-before.txt $D/out/dom0-packages-after.txt | head; }
qvm-kill $T >/dev/null 2>&1; qvm-remove -f $T; echo "[removed $T rc=$?]"
rm -rf $D/bk3
echo "left: $(qvm-ls --raw-list | grep -c -x $T) template(s) called $T"
echo "$(date -u +%FT%TZ) EXP-U28-ver END qubes-dist-upgrade removed from dom0 (rpm -q: $(rpm -q qubes-dist-upgrade 2>&1 | tr '\n' ' ')), template $T removed" >> /root/e2e/SWAP.log
tail -2 /root/e2e/SWAP.log | cut -c1-220
echo "[[F03b-END $(date -u +%FT%TZ)]]"
