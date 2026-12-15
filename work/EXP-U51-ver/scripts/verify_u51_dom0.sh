#!/bin/bash
set -u
LOG=/root/exp-u51-ver/verify-dom0.log
mkdir -p /root/exp-u51-ver
exec > >(tee "$LOG") 2>&1

echo "=== EXP-U51-ver live verification $(date -u +%FT%TZ) ==="
echo "hostname=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "kernel=$(uname -r) ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo n/a) (nested lab on e2e1, KSM on at L0)"
xl info | grep -E 'xen_version|total_memory|free_memory'
rpm -q qubes-core-dom0 qubes-core-qrexec-dom0 qubes-mgmt-salt-dom0-virtual-machines qubes-mgmt-salt qubes-core-admin-client qubes-core-dom0-linux

PIL=/srv/pillar/base/qvm/sys-gui.sls
cp "$PIL" /root/exp-u51-ver/sys-gui.sls.orig
cp /etc/qubes/policy.d/50-config-input.policy /root/exp-u51-ver/50-config-input.policy.orig 2>/dev/null || true

echo "=== PART 0: Finding 03 verification (leftover tops vs clean default tops) ==="
echo "--- initial /srv/salt/_tops/base/ ---"
ls -la /srv/salt/_tops/base/
echo "--- initial 50-config-input.policy ---"
cat /etc/qubes/policy.d/50-config-input.policy 2>/dev/null || true

printf 'qubes.InputKeyboard\t*\tsys-usb\t@adminvm\tdeny\nqubes.InputMouse\t*\tsys-usb\t@adminvm\tdeny\nqubes.InputTablet\t*\tsys-usb\t@adminvm\tdeny\n' > /etc/qubes/policy.d/50-config-input.policy
echo "--- 0a before highstate (qvm.sys-usb.top enabled) ---"
cat /etc/qubes/policy.d/50-config-input.policy
qubesctl state.highstate >/root/exp-u51-ver/0a-highstate.log 2>&1 || true
echo "--- 0a after highstate (qvm.sys-usb.top enabled) ---"
cat /etc/qubes/policy.d/50-config-input.policy

qubesctl top.enable qvm.usb-keyboard pillar=True >/dev/null 2>&1 || true
printf 'qubes.InputKeyboard\t*\tsys-usb\t@adminvm\tdeny\nqubes.InputMouse\t*\tsys-usb\t@adminvm\tdeny\nqubes.InputTablet\t*\tsys-usb\t@adminvm\tdeny\n' > /etc/qubes/policy.d/50-config-input.policy
qubesctl state.highstate >/root/exp-u51-ver/0b-highstate.log 2>&1 || true
echo "--- 0b after highstate (qvm.sys-usb.top + pillar.qvm.usb-keyboard enabled) ---"
cat /etc/qubes/policy.d/50-config-input.policy
qubesctl top.disable qvm.usb-keyboard pillar=True >/dev/null 2>&1 || true

for t in qvm.anon-whonix qvm.default-dispvm qvm.personal qvm.sys-firewall qvm.sys-net qvm.sys-usb qvm.sys-whonix qvm.untrusted qvm.vault qvm.work; do
  qubesctl top.disable "$t" >/dev/null 2>&1 || true
done
echo "--- 0c /srv/salt/_tops/base/ after disabling initial-setup tops ---"
ls -la /srv/salt/_tops/base/
printf 'qubes.InputKeyboard\t*\tsys-usb\t@adminvm\tdeny\nqubes.InputMouse\t*\tsys-usb\t@adminvm\tdeny\nqubes.InputTablet\t*\tsys-usb\t@adminvm\tdeny\n' > /etc/qubes/policy.d/50-config-input.policy
qubesctl top.enable qvm.sys-gui >/dev/null 2>&1
qubesctl top.enable qvm.sys-gui pillar=True >/dev/null 2>&1
qubesctl state.highstate >/root/exp-u51-ver/0c-gui-highstate.log 2>&1
HS_RC=$?
qubesctl top.disable qvm.sys-gui >/dev/null 2>&1
echo "0c gui highstate rc=$HS_RC"
echo "--- 0c 50-config-input.policy after gui-domain highstate on clean default tops ---"
cat /etc/qubes/policy.d/50-config-input.policy

echo "=== PART 1: Finding 01 live verification ==="
ORIG_STATS=$(qubes-prefs stats_interval)
echo "Original stats_interval=$ORIG_STATS"

eval_policy() {
  python3 - <<'PY' 2>&1 | grep -v compat-4.0
from qrexec.policy.parser import FilePolicy, Request
from qrexec.utils import get_system_info
p = FilePolicy()
si = get_system_info()
for svc, arg, src, dst in [
    ("admin.vm.List", "+", "sys-gui", "dom0"),
    ("admin.property.Get", "+default_kernel", "sys-gui", "dom0"),
    ("admin.vm.Create.AppVM", "+fedora-44-xfce", "sys-gui", "dom0"),
    ("admin.property.Set", "+stats_interval", "sys-gui", "dom0"),
    ("admin.property.Set", "+updatevm", "sys-gui", "dom0"),
    ("admin.property.Set", "+default_netvm", "sys-gui", "dom0"),
]:
    if src not in si["domains"]:
        print(f"  policy {svc}{arg}: no qube {src}")
        continue
    try:
        r = p.evaluate(Request(svc, arg, src, dst, system_info=si))
        print(f"  policy {svc}{arg}: {type(r).__name__.replace('Resolution','').upper()} [{r.rule.filepath.name}:{r.rule.lineno}]")
    except Exception as e:
        print(f"  policy {svc}{arg}: DENY ({e})")
PY
}

show_policy_counts() {
  for f in admin-global-rwx admin-global-ro admin-local-rwx; do
    echo "  include/$f: $(grep -c '^sys-gui ' /etc/qubes/policy.d/include/$f) sys-gui line(s)"
  done
  echo "  policy files matching sys-gui: $(grep -rl 'sys-gui' /etc/qubes/policy.d/ | tr '\n' ' ')"
}

ensure_sys_gui_running() {
  if ! qvm-check -q sys-gui 2>/dev/null; then
    qvm-create -t fedora-44-xfce -l black sys-gui
    qvm-prefs sys-gui netvm ''
  fi
  qvm-prefs sys-gui memory 600
  qvm-prefs sys-gui maxmem 0
  qvm-prefs sys-gui vcpus 1
  qvm-prefs sys-gui qrexec_timeout 300
  if ! qvm-check -q --running sys-gui 2>/dev/null; then
    qvm-start sys-gui
  fi
}

run_live_calls() {
  ensure_sys_gui_running
  echo "  live admin.vm.List: $(timeout 120 qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.vm.List 2>&1 | tr "\0\n" "  " | cut -c1-80')"
  echo "  live admin.property.Get+default_kernel: $(timeout 120 qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.property.Get+default_kernel 2>&1 | tr "\0\n" "  " | cut -c1-80')"
  echo "  live admin.vm.Create.AppVM+fedora-44-xfce: $(timeout 120 qvm-run -p --no-gui sys-gui 'printf "name=created-by-gui label=red" | qrexec-client-vm dom0 admin.vm.Create.AppVM+fedora-44-xfce 2>&1 | tr "\0\n" "0 " | cut -c1-80')"
  if qvm-check -q created-by-gui 2>/dev/null; then
    echo "  dom0 check: created-by-gui EXISTS (created by sys-gui)"
    qvm-remove -f created-by-gui >/dev/null
  else
    echo "  dom0 check: created-by-gui absent"
  fi
  local NEW_VAL=$((ORIG_STATS + 3))
  echo "  live admin.property.Set+stats_interval=$NEW_VAL: $(timeout 120 qvm-run -p --no-gui sys-gui "printf '$NEW_VAL' | qrexec-client-vm dom0 admin.property.Set+stats_interval 2>&1 | tr '\0\n' '0 ' | cut -c1-80")"
  local CUR_VAL=$(qubes-prefs stats_interval)
  echo "  dom0 check: stats_interval=$CUR_VAL (was $ORIG_STATS)"
  if [ "$CUR_VAL" != "$ORIG_STATS" ]; then
    qubes-prefs stats_interval "$ORIG_STATS"
  fi
}

apply_gui_dom0() {
  qubesctl top.enable qvm.sys-gui >/dev/null 2>&1
  qubesctl top.enable qvm.sys-gui pillar=True >/dev/null 2>&1
  qubesctl state.highstate >/root/exp-u51-ver/last-highstate.log 2>&1
  local rc=$?
  qubesctl top.disable qvm.sys-gui >/dev/null 2>&1
  echo "  apply qvm.sys-gui (dom0 highstate) rc=$rc"
}

echo "--- 1A: Page as written: initial rwx already applied in 0c; now switch pillar to 'ro' and re-run ---"
sed -i "s/admin-global-permissions: 'rwx'/admin-global-permissions: 'ro'/" "$PIL"
grep admin-global "$PIL"
apply_gui_dom0
show_policy_counts
eval_policy
run_live_calls

echo "--- 1B: marmarek #11323 case: remove/disable admin-global-permissions from pillar and re-run ---"
sed -i "/admin-global-permissions:/d" "$PIL"
cat "$PIL"
apply_gui_dom0
show_policy_counts
eval_policy
run_live_calls

echo "--- 1C: Revert per page as written (qvm-remove -f sys-gui), then fresh 'ro' setup ---"
qubes-prefs default_guivm dom0
qvm-shutdown --wait sys-gui >/dev/null 2>&1 || true
qvm-remove -f sys-gui
echo "  after page revert:"
show_policy_counts
cp /root/exp-u51-ver/sys-gui.sls.orig "$PIL"
sed -i "s/admin-global-permissions: 'rwx'/admin-global-permissions: 'ro'/" "$PIL"
apply_gui_dom0
show_policy_counts
eval_policy
run_live_calls

echo "--- 2 (Patched doc): remove ^sys-gui lines from include/admin-global-rwx, keep 'ro', re-run ---"
sed -i '/^sys-gui /d' /etc/qubes/policy.d/include/admin-global-rwx
apply_gui_dom0
show_policy_counts
eval_policy
run_live_calls

echo "--- 3 (Reverted back to page as written): rwx -> ro again ---"
cp /root/exp-u51-ver/sys-gui.sls.orig "$PIL"
apply_gui_dom0
sed -i "s/admin-global-permissions: 'rwx'/admin-global-permissions: 'ro'/" "$PIL"
apply_gui_dom0
show_policy_counts
eval_policy
run_live_calls

echo "--- R1: Page revert + plain AppVM created later named sys-gui ---"
qvm-shutdown --wait sys-gui >/dev/null 2>&1 || true
qvm-remove -f sys-gui
show_policy_counts
run_live_calls

echo "--- R2: Patched revert (delete 50-gui-sys-gui.policy and ^sys-gui lines from include/*) + plain AppVM ---"
qvm-shutdown --wait sys-gui >/dev/null 2>&1 || true
qvm-remove -f sys-gui
rm -f /etc/qubes/policy.d/50-gui-sys-gui.policy /usr/share/xsessions/sys-gui.desktop
sed -i '/^sys-gui /d' /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro /etc/qubes/policy.d/include/admin-local-rwx
show_policy_counts
run_live_calls

echo "--- R3: Page revert again after fresh rwx setup + plain AppVM ---"
qvm-shutdown --wait sys-gui >/dev/null 2>&1 || true
qvm-remove -f sys-gui
cp /root/exp-u51-ver/sys-gui.sls.orig "$PIL"
apply_gui_dom0
qvm-shutdown --wait sys-gui >/dev/null 2>&1 || true
qvm-remove -f sys-gui
show_policy_counts
run_live_calls

echo "=== PART 2: Owning-layer Salt formula feasibility check (template-gui.jinja) ==="
JINJA=/srv/formulas/base/virtual-machines-formula/qvm/template-gui.jinja
cp "$JINJA" /root/exp-u51-ver/template-gui.jinja.orig
python3 - <<'PY'
from pathlib import Path
p = Path("/srv/formulas/base/virtual-machines-formula/qvm/template-gui.jinja")
src = p.read_text()
old = """# GuiVM (AdminVM) with global 'ro' permissions
{% if salt['pillar.get']('qvm:' + vmname + ':admin-global-permissions') == 'ro' %}
{{ vmname }}-admin-global-ro:
  file.append:
    - name: /etc/qubes/policy.d/include/admin-global-ro
    - text: |
        {{ vmname }} @adminvm allow target=dom0
        {{ vmname }} @tag:guivm-{{ vmname }} allow target=dom0
        {{ vmname }} {{ vmname }} allow target=dom0
{% endif %}

{% if salt['pillar.get']('qvm:' + vmname + ':admin-global-permissions') == 'rwx' %}
# GuiVM (AdminVM) with global 'rwx' permissions
{{ vmname }}-admin-global-rwx:
  file.append:
    - name: /etc/qubes/policy.d/include/admin-global-rwx
    - text: |
        {{ vmname }} @adminvm allow target=dom0
        {{ vmname }} @tag:guivm-{{ vmname }} allow target=dom0
        {{ vmname }} {{ vmname }} allow target=dom0
{% endif %}"""
new = """# GuiVM (AdminVM) with global 'ro' permissions
{% if salt['pillar.get']('qvm:' + vmname + ':admin-global-permissions') == 'ro' %}
{{ vmname }}-admin-global-ro:
  file.append:
    - name: /etc/qubes/policy.d/include/admin-global-ro
    - text: |
        {{ vmname }} @adminvm allow target=dom0
        {{ vmname }} @tag:guivm-{{ vmname }} allow target=dom0
        {{ vmname }} {{ vmname }} allow target=dom0
{% else %}
{% for target in ['@adminvm', '@tag:guivm-' + vmname, vmname] %}
{{ vmname }}-admin-global-ro-absent-{{ loop.index }}:
  file.line:
    - name: /etc/qubes/policy.d/include/admin-global-ro
    - mode: delete
    - match: "^{{ vmname }} {{ target }} allow target=dom0$"
{% endfor %}
{% endif %}

{% if salt['pillar.get']('qvm:' + vmname + ':admin-global-permissions') == 'rwx' %}
# GuiVM (AdminVM) with global 'rwx' permissions
{{ vmname }}-admin-global-rwx:
  file.append:
    - name: /etc/qubes/policy.d/include/admin-global-rwx
    - text: |
        {{ vmname }} @adminvm allow target=dom0
        {{ vmname }} @tag:guivm-{{ vmname }} allow target=dom0
        {{ vmname }} {{ vmname }} allow target=dom0
{% else %}
{% for target in ['@adminvm', '@tag:guivm-' + vmname, vmname] %}
{{ vmname }}-admin-global-rwx-absent-{{ loop.index }}:
  file.line:
    - name: /etc/qubes/policy.d/include/admin-global-rwx
    - mode: delete
    - match: "^{{ vmname }} {{ target }} allow target=dom0$"
{% endfor %}
{% endif %}"""
assert old in src, "Expected block not found in template-gui.jinja"
p.write_text(src.replace(old, new, 1))
print("Patched template-gui.jinja in private disposable lab u51v for feasibility test")
PY

echo "--- S1a: Salt formula test rwx -> ro ---"
cp /root/exp-u51-ver/sys-gui.sls.orig "$PIL"
apply_gui_dom0
sed -i "s/admin-global-permissions: 'rwx'/admin-global-permissions: 'ro'/" "$PIL"
apply_gui_dom0
show_policy_counts
eval_policy
run_live_calls

echo "--- S1b: Salt formula test ro -> disabled ---"
sed -i "/admin-global-permissions:/d" "$PIL"
apply_gui_dom0
show_policy_counts
eval_policy
run_live_calls

echo "--- S1c: Salt formula test disabled -> rwx -> disabled ---"
cp /root/exp-u51-ver/sys-gui.sls.orig "$PIL"
apply_gui_dom0
show_policy_counts
sed -i "/admin-global-permissions:/d" "$PIL"
apply_gui_dom0
show_policy_counts
eval_policy

cp /root/exp-u51-ver/template-gui.jinja.orig "$JINJA"
echo "--- Check sys-gui-gpu show_sls files (Finding 01 completeness) ---"
qubesctl state.show_sls qvm.sys-gui-gpu 2>&1 | grep -E "name:|/etc/qubes/" | head -n 30

echo "=== PART 3: Quick spot-check Finding 04 (templates updates proxy) & Finding 09 (pvgrub2-pvh) ==="
echo "--- Finding 04: template netvm and proxy ---"
qvm-prefs fedora-44-xfce netvm || true
grep -E "qubes\.UpdatesProxy" /etc/qubes/policy.d/* 2>/dev/null | head -n 15

echo "--- Finding 09: vm-kernels and rpm check ---"
ls -la /var/lib/qubes/vm-kernels/
rpm -q grub2-xen grub2-xen-pvh 2>&1 || true

echo "=== DONE $(date -u +%FT%TZ) ==="
