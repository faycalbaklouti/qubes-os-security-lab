. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
hdr "05: system information for a named disposable, and qubes.NotifyUpdates input sizes"
N=e2e-u36v-ndisp

show05() {
    echo "-- $1"
    echo "qvm-prefs: template=$(qvm-prefs $N template) default_dispvm=$(qvm-prefs $N default_dispvm)"
    python3 "$H/sysinfo.py" $N
    python3 "$H/pol.py" $N @dispvm qubes.OpenURL $N @dispvm qubes.VMShell
}

echo "== 05-1: two disposable templates and a named disposable"
for d in e2e-u36v-dvma e2e-u36v-dvmc; do
    run qvm-create --class AppVM --template fedora-44-xfce --label red --property netvm= --property maxmem=1500 --property template_for_dispvms=True $d
    run qvm-features $d vm-config.e2e-origin "${d#e2e-u36v-}"
done
run qvm-create --class DispVM --template e2e-u36v-dvma --label red $N
show05 C0-created-on-dvma
echo "== 05-2: change the template of the halted named disposable"
run qvm-prefs $N template e2e-u36v-dvmc
show05 C1-after-change-to-dvmc
echo "== 05-3: an unrelated tag change on another qube"
run qvm-tags e2e-u36v-dvma add e2e-u36v-probe
run qvm-tags e2e-u36v-dvma del e2e-u36v-probe
show05 C2-after-unrelated-tag-change
echo "== 05-4: change back while halted, then start"
run qvm-prefs $N template e2e-u36v-dvma
show05 C3-after-change-back-to-dvma
up $N
show05 C4-after-start
echo "== 05-5: a @dispvm call from the named disposable"
t=$(mark)
g $N user "printf 'qubesdb-read /name; qubesdb-read /vm-config/e2e-origin\n' | timeout 300 qrexec-client-vm @dispvm qubes.VMShell; echo guest_rc=\$?"
jpol $t $N
down $N
run qvm-remove -f $N

echo "== 05-6: qubes.NotifyUpdates inputs sent from a qube"
qvm-check -q e2e-u36v-tpl 2>/dev/null || run qvm-clone fedora-44-xfce e2e-u36v-tpl
U=e2e-u36v-upd
run qvm-create --class AppVM --template e2e-u36v-tpl --label gray --property netvm= --property maxmem=1000 $U
systemctl show qubesd -p Environment
python3 -c 'import sys; print("dom0 python", sys.version.split()[0], "int_max_str_digits", sys.get_int_max_str_digits())'
up $U

notify() {
    local label=$1 cmd=$2 t
    qvm-features --unset e2e-u36v-tpl updates-available 2> /dev/null
    t=$(mark)
    echo "-- input: $label"
    g $U user "$cmd | timeout 30 qrexec-client-vm dom0 qubes.NotifyUpdates; echo guest_rc=\$?"
    jqd $t 'NotifyUpdates|ValueError|Exceeds|nhandled|Traceback|ProtocolError'
    echo "qubesd: $(systemctl is-active qubesd); e2e-u36v-tpl updates-available: $(qvm-features e2e-u36v-tpl updates-available 2> /dev/null || echo unset)"
}

notify "1" "printf 1"
for n in 4300 4301 4500; do
    notify "$n ASCII digits" "python3 -c \"import sys; sys.stdout.write('1' + '0' * ($n - 1))\""
done
notify "one non-ASCII digit (U+0663, UTF-8 bytes d9 a3)" "printf '\\331\\243'"
down $U
run qvm-remove -f $U
echo "== 05-7: cleanup"
run qvm-remove -f e2e-u36v-dvma e2e-u36v-dvmc
echo "# END 05 (e2e-u36v-tpl is removed by cleanup.sh)"
