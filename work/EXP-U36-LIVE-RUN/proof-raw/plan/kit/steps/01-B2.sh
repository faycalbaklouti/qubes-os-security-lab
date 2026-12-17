. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
hdr "01-B2: later steps of case A, then cases B, K and N"
KS=e2e-u36v-kstpl
if ! qvm-check -q $KS 2>/dev/null; then
    KS=$(for t in $(qvm-ls --raw-data --fields NAME,CLASS | awk -F'|' '$2 == "TemplateVM" {print $1}'); do
        [ "$(qvm-features "$t" kicksecure 2>/dev/null)" = 1 ] && echo "$t"
    done | head -1)
fi
echo "template used for case K: $KS"
Q=e2e-u36v-ws
echo "== 01-A4: qubesd restart while the change is pending"
qubesd_restart A4
st $Q A4
t=$(mark)
matrix01 $Q
calls01 $Q
jpol $t $Q
echo "== 01-A5: second change while it runs: -> debian-13-xfce"
run qvm-prefs $Q template debian-13-xfce
st $Q A5
matrix01 $Q
echo "== 01-A6: change back to the template it runs: -> whonix-workstation-18"
run qvm-prefs $Q template whonix-workstation-18
st $Q A6
matrix01 $Q
echo "== 01-A7: first change again: -> fedora-44-xfce"
run qvm-prefs $Q template fedora-44-xfce
st $Q A7
t=$(mark)
matrix01 $Q
calls01 $Q
jpol $t $Q
echo "== 01-A8: shutdown"
down $Q
st $Q A8
run qvm-volume info $Q:root source
echo "== 01-A9: next start"
up $Q
st $Q A9
ident $Q
t=$(mark)
matrix01 $Q
calls01 $Q
jpol $t $Q
echo "== 01-A10: restore the original template while halted"
down $Q
run qvm-prefs $Q template whonix-workstation-18
st $Q A10

Q=e2e-u36v-fed
echo "== 01-B1: $Q running on fedora-44-xfce"
up $Q
st $Q B1
ident $Q
t=$(mark)
matrix01 $Q
calls01 $Q
jpol $t $Q
echo "== 01-B2: first template change while it runs: fedora-44-xfce -> whonix-workstation-18"
run qvm-prefs $Q template whonix-workstation-18
st $Q B2
ident $Q
t=$(mark)
matrix01 $Q
calls01 $Q
jpol $t $Q
g sys-whonix root "journalctl --no-pager -o short-iso --since -10min | grep -E '$Q' | tail -20"
echo "== 01-B3: change back while it runs: -> fedora-44-xfce"
run qvm-prefs $Q template fedora-44-xfce
st $Q B3
matrix01 $Q
echo "== 01-B4: shutdown"
down $Q
st $Q B4

Q=e2e-u36v-ks
kpol() {
    python3 "$H/pol.py" $Q sys-whonix sdwdate-gui.ConnectCheck $Q sys-whonix sdwdate-gui.Connect
    gcall $Q sys-whonix sdwdate-gui.ConnectCheck 20
}
echo "== 01-K1: $Q running on fedora-44-xfce"
up $Q
st $Q K1
ident $Q
kpol
echo "== 01-K2: first change while it runs: -> $KS"
run qvm-prefs $Q template "$KS"
st $Q K2
ident $Q
kpol
echo "== 01-K3: shutdown, then start on $KS"
down $Q
st $Q K3
up $Q
st $Q K4
ident $Q
kpol
echo "== 01-K5: first change while it runs: -> fedora-44-xfce"
run qvm-prefs $Q template fedora-44-xfce
st $Q K5
ident $Q
kpol
echo "== 01-K6: shutdown"
down $Q
st $Q K6

Q=e2e-u36v-wsnd
echo "== 01-N1: named disposable $Q running on e2e-u36v-wsdvm"
up $Q
st $Q N1
ident $Q
t=$(mark)
matrix01 $Q
calls01 $Q
jpol $t $Q
echo "== 01-N2: first change while it runs: -> e2e-u36v-fdvm"
run qvm-prefs $Q template e2e-u36v-fdvm
st $Q N2
ident $Q
t=$(mark)
matrix01 $Q
calls01 $Q
jpol $t $Q
echo "== 01-N3: shutdown"
down $Q
st $Q N3
echo "# END 01-B2"
