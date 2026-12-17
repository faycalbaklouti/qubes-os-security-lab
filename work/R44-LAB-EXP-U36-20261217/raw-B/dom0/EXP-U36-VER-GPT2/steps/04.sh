. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
hdr "04: vm-config feature values of 3,071 bytes and more"

setval() {
    local q=$1 name=$2 n=$3 v
    v=$(head -c "$n" /dev/zero | tr '\0' a)
    echo "\$ qvm-features $q vm-config.$name <value of $n bytes>"
    qvm-features "$q" "vm-config.$name" "$v" 2>&1
    echo "(rc=$?)"
    echo "stored by qubesd: $(qvm-features "$q" "vm-config.$name" 2>/dev/null | tr -d '\n' | wc -c) bytes"
}

settle() {
    local i
    for i in $(seq 1 24); do
        [ "$(qvm-ls --raw-data --fields STATE "$1")" = Halted ] && return 0
        sleep 5
    done
    return 1
}

new() {
    run qvm-create --class AppVM --template fedora-44-xfce --label gray --property netvm= --property maxmem=1000 "$1"
}

echo "== 04-1: running qube, values of 3071, 3072 and 4096 bytes"
Q=e2e-u36v-cfga
new $Q
up $Q
for n in 3071 3072 4096; do
    t=$(mark)
    setval $Q v$n $n
    g $Q root "printf 'in the qube QubesDB: '; qubesdb-read /vm-config/v$n 2>&1 | tr -d '\n' | wc -c"
    jqd $t 'qubesdb|rror|nhandled|Traceback|vm-config'
done
down $Q
run qvm-remove -f $Q

echo "== 04-2: halted qube, a 4096-byte value, then qvm-start"
Q=e2e-u36v-cfgb
new $Q
setval $Q big 4096
t=$(mark)
run timeout 400 qvm-start $Q
settle $Q
st $Q 04-2-after-start
run bash -c "xl list | grep -E '^Name|$Q'"
run virsh -c xen:/// domstate $Q
jqd $t "$Q|qubesdb|Task exception|kill|Cancelling|Traceback|rror"
echo "== 04-3: qvm-kill"
run qvm-kill $Q
settle $Q
st $Q 04-3-after-kill
run bash -c "xl list | grep -E '^Name|$Q'"
if xl domid $Q > /dev/null 2>&1; then
    run xl destroy $Q
    settle $Q
    st $Q 04-3-after-xl-destroy
fi
run qvm-remove -f $Q

echo "== 04-4: control A, 3071 bytes set while halted, then qvm-start"
Q=e2e-u36v-cfgc
new $Q
setval $Q ok 3071
up $Q
g $Q root "printf 'in the qube QubesDB: '; qubesdb-read /vm-config/ok | tr -d '\n' | wc -c"
down $Q
run qvm-remove -f $Q

echo "== 04-5: control B, a start that fails for another reason (qrexec_timeout 1)"
Q=e2e-u36v-cfgd
new $Q
run qvm-prefs $Q qrexec_timeout 1
t=$(mark)
run timeout 400 qvm-start $Q
settle $Q
st $Q 04-5-after-start
run bash -c "xl list | grep -E '^Name|$Q'"
jqd $t "$Q|Task exception|kill|Cancelling|Traceback|rror"
if xl domid $Q > /dev/null 2>&1; then
    run qvm-kill $Q
    settle $Q
fi
run qvm-remove -f $Q
echo "# END 04"
