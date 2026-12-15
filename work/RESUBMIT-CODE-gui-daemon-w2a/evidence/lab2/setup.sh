#!/bin/bash
set -u
R=/root/e2e/GDW2A; T=gdw2a-tpl; A=gdw2a-src; Bq=gdw2a-dst
mkdir -p $R/logs
exec > >(tee -a $R/logs/setup.log) 2>&1
sl(){ echo "$(date -u +%FT%TZ) RESUBMIT-CODE-gui-daemon-w2a $*" >> /root/e2e/SWAP.log; }
echo "== $(date -u +%FT%TZ) setup on $(hostname), boot_id $(cat /proc/sys/kernel/random/boot_id), $(cat /etc/qubes-release), Xen $(xl info | awk '/xen_version/{print $3}'), dom0 kernel $(uname -r)"
sl "NOTE START: throwaway qubes $T (clone of fedora-44-xfce, GUI agent 4.4.2 built from qubes-gui-agent-linux main 2ff799ab), $A and $Bq (AppVMs of $T, no netvm) for the qubes-gui-daemon#190 paste test; no dom0 package change in this step (boot_id $(cat /proc/sys/kernel/random/boot_id))"
echo "-- dom0 GUI packages compared with the official 4.3.20 RPMs"
bash $R/pkg.sh check $R/stock '^qubes-(gui|audio)' | sed 's/^/   /'
qvm-clone fedora-44-xfce $T || { echo "clone failed"; exit 1; }
qvm-prefs $T netvm ''
qvm-start $T || { echo "template start failed"; exit 1; }
for f in $R/agent/*.rpm; do
    n=$(rpm -qp --qf '%{NAME}' "$f")
    if qvm-run -p -u root $T "rpm -q $n" > /dev/null 2>&1; then
        qvm-run -p -u root $T "cat > /tmp/$(basename "$f")" < "$f" && echo "   copied $(basename "$f")"
    fi
done
qvm-run -p -u root $T 'cd /tmp && rpm -Uvh --oldpackage ./*.gamain.*.rpm 2>&1 | grep -vE "^\s*$" | tail -12; rpm -q qubes-gui-agent qubes-gui-agent-xfce pipewire-qubes pulseaudio-qubes; rm -f /tmp/*.gamain.*.rpm' | sed 's/^/   /'
qvm-shutdown --wait $T
for v in $A:green $Bq:blue; do
    n=${v%%:*}; l=${v##*:}
    qvm-create --class AppVM --template $T --label "$l" "$n" && qvm-prefs "$n" netvm '' && qvm-prefs "$n" memory 600 && qvm-prefs "$n" maxmem 1500
done
qvm-ls --raw-data --fields NAME,CLASS,TEMPLATE,LABEL,NETVM,MEMORY,MAXMEM $T $A $Bq
echo SETUP-DONE
