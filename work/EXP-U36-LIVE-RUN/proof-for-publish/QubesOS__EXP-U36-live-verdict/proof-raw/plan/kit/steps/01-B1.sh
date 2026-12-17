. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
hdr "01-B1: tags of a running qube after its template is changed (setup and first change)"
echo "== 01-0: preconditions"
qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE,NETVM | grep -E 'whonix|fedora-44-xfce|debian-13-xfce|sys-|kicksecure'
c=$(qubes-prefs clockvm)
echo "clockvm=$c state=$(qvm-ls --raw-data --fields STATE "$c" 2>&1)"
grep -n -E 'GetDate|OpenURL|OpenInVM|StartApp|sdwdate|whonix' /etc/qubes/policy.d/*.policy
up sys-whonix
KS=""
for t in $(qvm-ls --raw-data --fields NAME,CLASS | awk -F'|' '$2 == "TemplateVM" {print $1}'); do
    if [ "$(qvm-features "$t" kicksecure 2>/dev/null)" = 1 ]; then
        KS=$t
    fi
done
if [ -z "$KS" ]; then
    run qvm-clone debian-13-xfce e2e-u36v-kstpl
    run qvm-features e2e-u36v-kstpl kicksecure 1
    KS=e2e-u36v-kstpl
fi
echo "template used for case K: $KS"
run qvm-create --class AppVM --template whonix-workstation-18 --label purple e2e-u36v-ws
run qvm-create --class AppVM --template fedora-44-xfce --label green --property netvm= --property maxmem=1500 e2e-u36v-fed
run qvm-create --class AppVM --template fedora-44-xfce --label blue --property netvm= --property maxmem=1500 e2e-u36v-peer
run qvm-create --class AppVM --template fedora-44-xfce --label orange --property netvm= --property maxmem=1500 e2e-u36v-ks
run qvm-create --class AppVM --template whonix-workstation-18 --label purple --property template_for_dispvms=True e2e-u36v-wsdvm
run qvm-create --class AppVM --template fedora-44-xfce --label red --property netvm= --property maxmem=1500 --property template_for_dispvms=True e2e-u36v-fdvm
run qvm-create --class DispVM --template e2e-u36v-wsdvm --label purple e2e-u36v-wsnd
for q in e2e-u36v-ws e2e-u36v-fed e2e-u36v-peer e2e-u36v-ks e2e-u36v-wsdvm e2e-u36v-fdvm e2e-u36v-wsnd; do
    st $q 01-0-created
done
Q=e2e-u36v-ws
echo "== 01-A1: $Q running on its original template"
up $Q
st $Q A1
ident $Q
t=$(mark)
matrix01 $Q
calls01 $Q
jpol $t $Q
echo "== 01-A2: first template change while it runs: whonix-workstation-18 -> fedora-44-xfce"
run qvm-prefs $Q template fedora-44-xfce
st $Q A2
ident $Q
t=$(mark)
matrix01 $Q
calls01 $Q
jpol $t $Q
echo "# END 01-B1 (leave $Q running; next: 01-B-prompt1.sh, or 01-B2.sh if the dialog check is skipped)"
