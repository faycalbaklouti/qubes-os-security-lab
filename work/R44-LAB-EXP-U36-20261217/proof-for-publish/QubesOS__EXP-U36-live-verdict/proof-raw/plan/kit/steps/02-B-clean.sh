. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
hdr "02-B cleanup"
run qvm-features --unset e2e-u36v-dvm2 preload-dispvm-max
for d in $(dispvms | awk -F'|' '$4 == "e2e-u36v-dvm1" || $4 == "e2e-u36v-dvm2" {print $1}'); do
    run qvm-kill $d
    run qvm-remove -f $d
done
for q in e2e-u36v-src e2e-u36v-dvm2 e2e-u36v-dvm1; do
    if qvm-check -q $q 2>/dev/null; then
        down $q
        run qvm-remove -f $q
    fi
done
python3 $H/xmlcheck.py
qubesd_restart 02-final
dispvms
echo "# END 02-B cleanup"
