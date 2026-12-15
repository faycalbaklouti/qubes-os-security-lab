#!/bin/bash
exec > /root/completion-20261212/EXP-U51/logs/22-gui-arms.log 2>&1
echo "=== EXP-U51 22-gui-arms $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"

set -u
L=/root/completion-20261212/EXP-U51
PIL=/srv/pillar/base/qvm/sys-gui.sls
decide() { python3 - <<'PY' 2>&1 | grep -v compat-4.0
from qrexec.policy.parser import FilePolicy, Request
from qrexec.utils import get_system_info
p = FilePolicy(); si = get_system_info()
for svc, arg, src, dst in [("admin.vm.List", "+", "sys-gui", "dom0"), ("admin.vm.Create.AppVM", "+fedora-44-xfce", "sys-gui", "dom0"), ("admin.property.Set", "+stats_interval", "sys-gui", "dom0")]:
    if src not in si["domains"]:
        print(f"{svc}{arg} {src} -> {dst}: no qube named {src}"); continue
    try:
        r = p.evaluate(Request(svc, arg, src, dst, system_info=si))
        print(f"{svc}{arg} {src} -> {dst}: {type(r).__name__.replace('Resolution','').upper()} [{r.rule.filepath.name}:{r.rule.lineno}]")
    except Exception as e:
        print(f"{svc}{arg} {src} -> {dst}: DENY ({e})")
PY
}
mkq() { qvm-check -q sys-gui 2>/dev/null || { qvm-create -t fedora-44-xfce -l black sys-gui; qvm-prefs sys-gui netvm ''; qvm-prefs sys-gui memory 600; qvm-prefs sys-gui maxmem 0; qvm-prefs sys-gui qrexec_timeout 600; }; }
live() {
  qvm-start sys-gui >/dev/null 2>&1 || true
  echo "live: admin.vm.List from sys-gui -> $(timeout 600 qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.vm.List 2>&1 | tr "\\0\\n" "  " | cut -c1-70')"
  echo "live: admin.vm.Create.AppVM+fedora-44-xfce 'name=e2e-exp-u51-guimade label=red' from sys-gui -> $(timeout 600 qvm-run -p --no-gui sys-gui 'printf "name=e2e-exp-u51-guimade label=red" | qrexec-client-vm dom0 admin.vm.Create.AppVM+fedora-44-xfce 2>&1 | tr "\\0" "0" | cut -c1-60')"
  if qvm-check -q e2e-exp-u51-guimade 2>/dev/null; then echo "dom0: e2e-exp-u51-guimade EXISTS (created by sys-gui)"; qvm-remove -f e2e-exp-u51-guimade >/dev/null; else echo "dom0: no qube created"; fi
}
page_cmds() { qubesctl top.enable qvm.sys-gui >/dev/null 2>&1; qubesctl top.enable qvm.sys-gui pillar=True >/dev/null 2>&1; qubesctl state.highstate > $L/logs/22-arm-highstate.log 2>&1; echo "page commands (dom0 half): highstate rc=$?"; qubesctl top.disable qvm.sys-gui >/dev/null 2>&1; }
incl() { for f in admin-global-rwx admin-global-ro admin-local-rwx; do echo "  $f: $(grep -c '^sys-gui ' /etc/qubes/policy.d/include/$f) sys-gui line(s)"; done; }
echo "##### P1: page as written: GUI domain set up with the shipped pillar (rwx), then 'adjusted to ro' in the pillar and the page's commands run again (arms A+B)"
grep admin-global $PIL; mkq; incl; decide; live
echo "##### P2: patched page: delete the GUI domain's lines from include/admin-global-rwx, keep 'ro', run the page's commands"
sed -i '/^sys-gui /d' /etc/qubes/policy.d/include/admin-global-rwx; page_cmds; incl; decide; live
echo "##### P3: page as written again: pillar back to rwx and applied, then 'adjusted to ro' and applied"
sed -i "s/admin-global-permissions: 'ro'/admin-global-permissions: 'rwx'/" $PIL; page_cmds
sed -i "s/admin-global-permissions: 'rwx'/admin-global-permissions: 'ro'/" $PIL; page_cmds; grep admin-global $PIL; incl; decide; live
echo "##### R2: patched 'Reverting' section: also delete the policy that names the GUI domain"
qubes-prefs default_guivm dom0; qvm-shutdown --wait sys-gui >/dev/null 2>&1; qvm-remove -f sys-gui
echo "+ grep -rl sys-gui /etc/qubes/policy.d/"; grep -rl sys-gui /etc/qubes/policy.d/
rm -f /etc/qubes/policy.d/50-gui-sys-gui.policy; sed -i '/^sys-gui /d' /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro /etc/qubes/policy.d/include/admin-local-rwx
echo "after: $(grep -rl sys-gui /etc/qubes/policy.d/ | wc -l) file(s) name sys-gui"; incl
echo "a qube created later with the same name:"; mkq; decide; live
echo "##### R3: page 'Reverting' as written again (GUI domain set up by the page's commands first)"
qvm-shutdown --wait sys-gui >/dev/null 2>&1; qvm-remove -f sys-gui
sed -i "s/admin-global-permissions: 'ro'/admin-global-permissions: 'rwx'/" $PIL; page_cmds; incl
qubes-prefs default_guivm dom0; qvm-remove -f sys-gui; echo "after page revert: $(grep -rl sys-gui /etc/qubes/policy.d/ | wc -l) file(s) name sys-gui"; incl
echo "a qube created later with the same name:"; mkq; decide; live
echo "##### cleanup: remove the test qube and the GUI-domain policy; restore the shipped pillar"
qvm-shutdown --wait sys-gui >/dev/null 2>&1; qvm-remove -f sys-gui
rm -f /etc/qubes/policy.d/50-gui-sys-gui.policy /usr/share/xsessions/sys-gui.desktop; sed -i '/^sys-gui /d' /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro /etc/qubes/policy.d/include/admin-local-rwx
cp $L/sys-gui.sls.orig $PIL; grep admin-global $PIL; qubesctl top.enabled 2>/dev/null | grep -c sys-gui

echo "=== END 22-gui-arms $(date -u +%FT%TZ)"
touch /root/completion-20261212/EXP-U51/logs/22-gui-arms.done
