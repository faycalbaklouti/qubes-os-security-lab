. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
hdr "02-B path 1: dom0 asks for a disposable of a running disposable template with a pending template change"
D=e2e-u36v-dvm1
echo "== P1-0: baseline"
run qvm-create --class AppVM --template fedora-44-xfce --label red --property netvm= --property maxmem=1500 --property template_for_dispvms=True $D
python3 $H/xmlcheck.py
qubesd_restart P1-0-baseline
echo "== P1-1: start $D and change its template while it runs"
up $D
run qvm-prefs $D template debian-13-xfce
st $D P1-1
dispvms | cut -d'|' -f1 | sort > $L/02-p1-before.txt
echo "== P1-2: ask for a new disposable of $D"
t=$(mark)
run timeout 420 qvm-run -p --no-gui --dispvm=$D 'grep -E ^ID= /etc/os-release'
sleep 10
dispvms | cut -d'|' -f1 | sort > $L/02-p1-after.txt
echo "new disposables: $(comm -13 $L/02-p1-before.txt $L/02-p1-after.txt | tr '\n' ' ')"
for d in $(comm -13 $L/02-p1-before.txt $L/02-p1-after.txt); do
    st $d P1-2-new
done
jqd $t 'AttributeError|Traceback|Start failed|template_for_dispvms|get_feat_preload|disp[0-9]'
echo "== P1-3: what qubesd stored"
python3 $H/xmlcheck.py
echo "== P1-4: qubesd restart"
qubesd_restart P1-4
echo "# END 02-B path 1 (if qubesd is not active now, run 02-B-recover.sh before anything else)"
