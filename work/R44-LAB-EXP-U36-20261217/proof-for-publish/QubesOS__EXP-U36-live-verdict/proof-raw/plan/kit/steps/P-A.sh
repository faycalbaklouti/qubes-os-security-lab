. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
hdr "P-A: presence checks for items 01, 02 and 06 on this build"
echo "== P1: template clone used here and by item 05"
qvm-check -q e2e-u36v-tpl 2>/dev/null || run qvm-clone fedora-44-xfce e2e-u36v-tpl
echo "== P2: two throwaway qubes, the second one a disposable template"
run qvm-create --class AppVM --template fedora-44-xfce --label gray --property netvm= --property maxmem=1500 e2e-u36v-g1
run qvm-create --class AppVM --template fedora-44-xfce --label gray --property netvm= --property maxmem=1500 --property template_for_dispvms=True e2e-u36v-g2
echo "active_template lines in 'qvm-prefs e2e-u36v-g1': $(qvm-prefs e2e-u36v-g1 | grep -c '^active_template ')"
up e2e-u36v-g1
up e2e-u36v-g2
echo "== P3: template change while each qube runs"
run qvm-prefs e2e-u36v-g1 template e2e-u36v-tpl
run qvm-prefs e2e-u36v-g2 template e2e-u36v-tpl
st e2e-u36v-g1 P3
st e2e-u36v-g2 P3
echo "== P4: the qubes.Log service in the template"
g e2e-u36v-g1 root 'ls -la /etc/qubes-rpc/qubes.Log /usr/lib/qubes/vm-log; rpm -q qubes-core-agent'
echo "== P5: templates that carry Whonix or Kicksecure features"
for t in $(qvm-ls --raw-data --fields NAME,CLASS | awk -F'|' '$2 == "TemplateVM" {print $1}'); do
    echo "template $t: whonix-ws=$(qvm-features "$t" whonix-ws 2>/dev/null) whonix-gw=$(qvm-features "$t" whonix-gw 2>/dev/null) kicksecure=$(qvm-features "$t" kicksecure 2>/dev/null)"
done
echo "== P6: remove the two qubes (e2e-u36v-tpl stays for item 05)"
down e2e-u36v-g1
down e2e-u36v-g2
run qvm-remove -f e2e-u36v-g1 e2e-u36v-g2
echo "# END P-A"
