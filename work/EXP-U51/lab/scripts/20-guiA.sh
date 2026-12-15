#!/bin/bash
exec > /root/completion-20261212/EXP-U51/logs/20-guiA.log 2>&1
echo "=== EXP-U51 20-guiA $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"

set -u
L=/root/completion-20261212/EXP-U51
snap() { echo "--- policy snapshot ($1)"; for f in /etc/qubes/policy.d/50-config-input.policy /etc/qubes/policy.d/50-gui-sys-gui.policy /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro /etc/qubes/policy.d/include/admin-local-rwx; do echo "## $f"; grep -v '^##' $f 2>&1 | sed '/^$/d'; done; echo "## default_guivm: $(qubes-prefs default_guivm)"; }
echo "### user setting through Global Config's own code path: USB mouse = deny"
python3 - <<'PY'
import qubesadmin
from qubes_config.global_config.policy_manager import PolicyManager
app = qubesadmin.Qubes()
pm = PolicyManager(app)
rules, token = pm.get_rules_from_filename("50-config-input", "")
new = pm.text_to_rules("qubes.InputKeyboard * sys-usb @adminvm deny\nqubes.InputMouse * sys-usb @adminvm deny\nqubes.InputTablet * sys-usb @adminvm deny")
pm.save_rules("50-config-input", new, token)
print("saved via PolicyManager.save_rules")
PY
snap before-page
echo "### decision for a USB mouse before the page: "; qrexec-policy-daemon --help >/dev/null 2>&1; python3 -c "
from qrexec.policy.parser import FilePolicy
p=FilePolicy(); r=p.evaluate(__import__('qrexec.policy.parser',fromlist=['Request']).Request('qubes.InputMouse','+','sys-usb','@adminvm',system_info=__import__('qrexec.utils',fromlist=['get_system_info']).get_system_info())); print('qubes.InputMouse sys-usb -> dom0:', type(r).__name__, r.rule)
" 2>&1 | tail -2
echo "### page: qubesctl top.enable qvm.sys-gui ; top.enable qvm.sys-gui pillar=True"
date -u +%T; qubesctl top.enable qvm.sys-gui 2>&1 | tail -3; qubesctl top.enable qvm.sys-gui pillar=True 2>&1 | tail -3
echo "### page: qubesctl --all state.highstate"; T0=$(date +%s); date -u +%T
qubesctl --all state.highstate > $L/logs/20-guiA-highstate-full.log 2>&1; echo "highstate rc=$? after $(( $(date +%s) - T0 ))s"
grep -E "^[a-z0-9-]+: (OK|ERROR)" $L/logs/20-guiA-highstate-full.log | head -40; tail -5 $L/logs/20-guiA-highstate-full.log
echo "### page: qubesctl top.disable qvm.sys-gui"; qubesctl top.disable qvm.sys-gui 2>&1 | tail -3
echo "### page: qubes-prefs default_guivm (page: not changed)"; qubes-prefs default_guivm
snap after-page
python3 -c "
from qrexec.policy.parser import FilePolicy, Request
from qrexec.utils import get_system_info
p=FilePolicy(); si=get_system_info()
for svc,src,dst in [('qubes.InputMouse','sys-usb','@adminvm'),('qubes.InputKeyboard','sys-usb','@adminvm'),('admin.vm.Create.AppVM','sys-gui','dom0'),('admin.vm.property.Set','sys-gui','vault'),('admin.vm.Remove','sys-gui','work')]:
    try:
        r=p.evaluate(Request(svc,'+' if not svc.startswith('admin.vm.property') else '+netvm',src,dst,system_info=si)); print(svc,src,'->',dst,':',type(r).__name__, getattr(r,'rule',''))
    except Exception as e: print(svc,src,'->',dst,': exception',type(e).__name__,e)
" 2>&1
echo "### sys-gui prefs/features/services"; qvm-prefs sys-gui | grep -E "^(netvm|guivm|audiovm|autostart|template|label|maxmem) "; qvm-features sys-gui; qvm-service sys-gui
echo "### packages added to the default template fedora-44-xfce"; qvm-run -p --no-gui -u root fedora-44-xfce 'rpm -q qubes-vm-guivm qubes-manager qubes-desktop-linux-manager lightdm-gtk dummy-psu-receiver dummy-backlight-vm; getent shadow root | cut -d: -f2; systemctl is-enabled lightdm' 2>&1; qvm-shutdown --wait fedora-44-xfce
echo "### other enabled tops that the --all highstate re-applied"; qubesctl top.enabled 2>&1 | grep -o "qvm\.[a-z0-9.-]*" | sort -u | tr '\n' ' '; echo

echo "=== END 20-guiA $(date -u +%FT%TZ)"
touch /root/completion-20261212/EXP-U51/logs/20-guiA.done
