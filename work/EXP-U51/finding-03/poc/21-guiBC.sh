#!/bin/bash
exec > /root/completion-20261212/EXP-U51/logs/21-guiBC.log 2>&1
echo "=== EXP-U51 21-guiBC $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"

set -u
L=/root/completion-20261212/EXP-U51
show() { for f in 50-config-input.policy include/admin-global-rwx include/admin-global-ro include/admin-local-rwx 50-gui-sys-gui.policy; do echo "## /etc/qubes/policy.d/$f"; grep -v '^##' /etc/qubes/policy.d/$f 2>&1 | sed '/^$/d' | grep -v -E "^(qubes|admin|policy)\.[A-Za-z.]+ +[*+]" ; done; echo "(50-gui-sys-gui.policy service lines omitted; line count: $(grep -c . /etc/qubes/policy.d/50-gui-sys-gui.policy 2>/dev/null))"; }
decide() { python3 - <<'PY' 2>&1 | grep -v compat-4.0
from qrexec.policy.parser import FilePolicy, Request
from qrexec.utils import get_system_info
p = FilePolicy(); si = get_system_info()
for svc, arg, src, dst in [("qubes.InputMouse", "+", "sys-usb", "@adminvm"), ("admin.vm.List", "+", "sys-gui", "dom0"), ("admin.vm.Create.AppVM", "+fedora-44-xfce", "sys-gui", "dom0"), ("admin.property.Set", "+updatevm", "sys-gui", "dom0")]:
    if src not in si["domains"]:
        print(f"{svc}{arg} {src} -> {dst}: source qube does not exist"); continue
    try:
        r = p.evaluate(Request(svc, arg, src, dst, system_info=si))
        print(f"{svc}{arg} {src} -> {dst}: {type(r).__name__.replace('Resolution','').upper()} [{r.rule.filepath.name}:{r.rule.lineno}]")
    except Exception as e:
        print(f"{svc}{arg} {src} -> {dst}: DENY ({type(e).__name__}: {e})")
PY
}
echo "### state left by arm A (page run with the shipped pillar, rwx)"; show; decide
echo "### B1: user sets 'USB mouse: deny' in Qubes Global Config (its own save code, PolicyManager.save_rules)"
python3 - <<'PY'
from qubes_config.global_config.policy_manager import PolicyManager
pm = PolicyManager()
rules, token = pm.get_rules_from_filename("50-config-input", "")
new = pm.text_to_rules("qubes.InputKeyboard * sys-usb @adminvm deny\nqubes.InputMouse * sys-usb @adminvm deny\nqubes.InputTablet * sys-usb @adminvm deny")
pm.save_rules("50-config-input", new, token)
print("saved")
PY
grep -v '^#' /etc/qubes/policy.d/50-config-input.policy; decide
echo "### B2: page: admin permissions 'can be adjusted to ro ... in pillar data ... /srv/pillar/base/qvm/sys-gui.sls'"
cp -n /srv/pillar/base/qvm/sys-gui.sls $L/sys-gui.sls.orig
sed -i "s/admin-global-permissions: 'rwx'/admin-global-permissions: 'ro'/" /srv/pillar/base/qvm/sys-gui.sls; cat /srv/pillar/base/qvm/sys-gui.sls; echo
echo "### B3: the page's commands again (dom0 half of 'qubesctl --all state.highstate')"
qubesctl top.enable qvm.sys-gui >/dev/null 2>&1; qubesctl top.enable qvm.sys-gui pillar=True >/dev/null 2>&1
T0=$(date +%s); qubesctl state.highstate > $L/logs/21-guiB-highstate.log 2>&1; echo "highstate rc=$? after $(( $(date +%s) - T0 ))s"
grep -E "^Succeeded|^Failed" $L/logs/21-guiB-highstate.log
grep -B2 -A8 "50-config-input" $L/logs/21-guiB-highstate.log | grep -E "ID:|Changes|diff|^ *[-+]qubes" | head -12
qubesctl top.disable qvm.sys-gui >/dev/null 2>&1
show; decide
echo "### C: page section 'Reverting sys-gui' (default_guivm dom0, guivm dom0 for qubes using it, qvm-remove -f the GUI domain)"
qubes-prefs default_guivm dom0
for q in $(qvm-ls --raw-data -O name,guivm | awk -F'|' '$2=="sys-gui"{print $1}'); do echo "guivm dom0 for $q"; qvm-prefs $q guivm dom0; done
qvm-remove -f sys-gui; echo "qvm-remove rc=$?"
show; ls -la /usr/share/xsessions/sys-gui.desktop /etc/qubes/policy.d/50-gui-sys-gui.policy 2>&1
echo "### C2: a qube created later under the same name"
qvm-create -t fedora-44-xfce -l black sys-gui; decide
qvm-remove -f sys-gui

echo "=== END 21-guiBC $(date -u +%FT%TZ)"
touch /root/completion-20261212/EXP-U51/logs/21-guiBC.done
