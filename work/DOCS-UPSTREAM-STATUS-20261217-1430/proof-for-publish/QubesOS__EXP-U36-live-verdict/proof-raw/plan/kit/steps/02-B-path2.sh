. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
hdr "02-B path 2: a waiting preloaded disposable is used while its disposable template runs with a pending template change"
echo "== P2-pre: remove what path 1 left"
for d in $(dispvms | awk -F'|' '$4 == "e2e-u36v-dvm1" {print $1}'); do
    run qvm-kill $d
    run qvm-remove -f $d
done
if qvm-check -q e2e-u36v-dvm1 2>/dev/null; then
    down e2e-u36v-dvm1
    st e2e-u36v-dvm1 P2-pre
    run qvm-remove -f e2e-u36v-dvm1
fi
python3 $H/xmlcheck.py
echo "qubesd: $(systemctl is-active qubesd)"
D=e2e-u36v-dvm2
S=e2e-u36v-src
echo "== P2-0: disposable template with one preloaded disposable"
run qvm-create --class AppVM --template fedora-44-xfce --label red --property netvm= --property maxmem=1500 --property template_for_dispvms=True $D
run qvm-create --class AppVM --template fedora-44-xfce --label green --property netvm= --property maxmem=1500 $S
run qvm-prefs $S default_dispvm $D
run qvm-features $D preload-dispvm-max 1
pre=""
for i in $(seq 1 60); do
    for d in $(dispvms | awk -F'|' -v t=$D '$4 == t {print $1}'); do
        if [ "$(qvm-features $d preload-dispvm-completed 2>/dev/null)" = 1 ]; then
            pre=$d
        fi
    done
    [ -n "$pre" ] && break
    sleep 10
done
echo "waiting preloaded disposable: ${pre:-none after 10 min}"
dispvms
echo "== P2-1: start $D and change its template while it runs"
up $D
run qvm-prefs $D template debian-13-xfce
st $D P2-1
up $S
dispvms | cut -d'|' -f1 | sort > $L/02-p2-before.txt
echo "== P2-2: $S uses its @dispvm"
t=$(mark)
g $S user "printf 'grep -E ^ID= /etc/os-release\n' | timeout 180 qrexec-client-vm @dispvm qubes.VMShell; echo guest_rc=\$?"
for i in $(seq 1 12); do
    sleep 10
    dispvms | cut -d'|' -f1 | sort > $L/02-p2-after.txt
    [ -n "$(comm -13 $L/02-p2-before.txt $L/02-p2-after.txt)" ] && break
done
sleep 30
dispvms | cut -d'|' -f1 | sort > $L/02-p2-after.txt
echo "new disposables: $(comm -13 $L/02-p2-before.txt $L/02-p2-after.txt | tr '\n' ' ')"
for d in $(comm -13 $L/02-p2-before.txt $L/02-p2-after.txt); do
    st $d P2-2-new
done
jpol $t $S
jqd $t 'AttributeError|Traceback|Start failed|template_for_dispvms|get_feat_preload|preload|disp[0-9]'
echo "== P2-3: what qubesd stored"
python3 $H/xmlcheck.py
echo "== P2-4: qubesd restart"
qubesd_restart P2-4
echo "# END 02-B path 2 (if qubesd is not active now, run 02-B-recover.sh, then 02-B-clean.sh)"
