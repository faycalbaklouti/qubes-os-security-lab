#!/bin/bash
# QubesOS/qubes-core-admin#1000, second run: two checks the first run could not make.
# 1. An inherited temporary rule on a disposable that is removed before the rule ends. qubesd is not
#    restarted here: the first run restarted it before the rule's end, which dropped the timer.
# 2. A disposable started with qvm-run --dispvm from a template with the default rules (it failed to
#    start in the first patched run, for lack of memory).
. /root/completion-20261212/RESUBMIT-CODE-core-admin/lib.sh
LABEL=$1
D0=e2e-rcca-dvm0 N0=e2e-rcca-named0 DX=e2e-rcca-dvmx AX=e2e-rcca-ax
L=$D/logs/s1000x-$LABEL; rm -rf $L; mkdir -p $L
exec > >(tee -a $L/dom0.log) 2>&1
START=$(date '+%Y-%m-%d %H:%M:%S')
fwxml() { local f=/var/lib/qubes/appvms/$1/firewall.xml; [ -e $f ] && echo "    $1: firewall.xml present ($(stat -c %s $f) bytes)" || echo "    $1: no firewall.xml"; }
unnamed() { local i u; ( qvm-run -q --no-gui --dispvm=$1 'sleep 1200' >/dev/null 2>&1 & ); sleep 5
  for i in $(seq 1 120); do u=$(qvm-ls --raw-data -O name,template | awk -F'|' -v d=$1 '$2==d && $1 ~ /^disp[0-9]+$/ {print $1}' | head -1); [ -n "$u" ] && qvm-check -q --running $u 2>/dev/null && break; sleep 5; done; echo $u; }

say "run $LABEL"
echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"; rpm -q qubes-core-dom0 qubes-core-admin-client xen-runtime; uname -r
P=$(python3 -c 'import qubes,os;print(os.path.dirname(qubes.__file__))')
echo "installed qubes/vm/dispvm.py sha256 $(sha256sum $P/vm/dispvm.py | cut -d' ' -f1); domain-create-on-disk handler lines: $(grep -c 'def on_domain_create_on_disk' $P/vm/dispvm.py)"
echo "qubesd main pid $(systemctl show -p MainPID --value qubesd), active since $(systemctl show -p ActiveEnterTimestamp --value qubesd)"

say "1a. disposable template $DX with a temporary rule (accept icmp, ends in 180 s), then drop; one disposable is created from it and removed"
mk $DX -C AppVM -t $T --prop netvm= --prop template_for_dispvms=True
qvm-firewall $DX add action=accept proto=icmp expire=+180; qvm-firewall $DX add action=drop; qvm-firewall $DX del --rule-no 0
XEND=$(( $(date +%s) + 180 ))
qvm-firewall $DX list
timeout 900 qvm-run -q --no-gui --dispvm=$DX true; echo "    qvm-run --dispvm=$DX true: exit $? at $(ts) (the disposable is removed when the command ends); the rule ends at $(date -u -d @$XEND +%FT%TZ)"
echo "    disposables of $DX left: $(qvm-ls --raw-data -O name,template | awk -F'|' -v d=$DX '$2==d {print $1}' | tr '\n' ' ')"

say "1b. for comparison, existing behaviour: qube $AX with its own temporary rule (ends in 120 s), removed right away"
mk $AX -C AppVM -t $T --prop netvm=
qvm-firewall $AX add --before 0 action=accept proto=icmp expire=+120
AEND=$(( $(date +%s) + 120 ))
qvm-firewall $AX list
qvm-remove -f $AX >/dev/null; echo "    removed at $(ts): $(qvm-check $AX 2>&1); its rule would end at $(date -u -d @$AEND +%FT%TZ)"

say "2. must keep working: disposable template $D0 with the default rules"
mk $D0 -C AppVM -t $T --prop netvm= --prop template_for_dispvms=True
mk $N0 -C DispVM -t $D0 --prop netvm=
fwxml $D0; fwxml $N0
U0=$(unnamed $D0); echo "    disposable started with qvm-run --dispvm=$D0: [$U0] $(qvm-check -q --running "$U0" 2>/dev/null && echo running || echo NOT RUNNING)"; [ -n "$U0" ] && fwxml $U0
[ -n "$U0" ] && { echo "    its rules:"; qvm-firewall $U0 list | sed 's/^/    /'; }

say "1c. qubesd log from the start of this run until 30 s after both rules' ends (same qubesd process: main pid $(systemctl show -p MainPID --value qubesd))"
while [ $(date +%s) -lt $((XEND + 30)) ]; do sleep 5; done
journalctl -u qubesd --since "$START" --no-pager -o short-iso | grep -E 'firewall save error|Exception in callback|Error|exception' | cut -c1-260 | head -16
echo "    (lines with 'firewall save error': $(journalctl -u qubesd --since "$START" --no-pager -o cat | grep -c 'firewall save error'); with 'Exception in callback': $(journalctl -u qubesd --since "$START" --no-pager -o cat | grep -c 'Exception in callback'))"

say "cleanup of this run's qubes"
[ -n "$U0" ] && qvm-kill $U0 >/dev/null 2>&1; sleep 5
for vm in $N0 $D0 $DX $AX; do qvm-kill $vm >/dev/null 2>&1; qvm-remove -f $vm >/dev/null 2>&1; done
qvm-ls --raw-list | grep -E 'e2e-rcca|^disp[0-9]' | tr '\n' ' '; echo
say "end $LABEL"
