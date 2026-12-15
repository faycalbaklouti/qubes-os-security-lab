#!/bin/bash
set -u
LOG=/root/exp-u51-ver/verify-dom0-part2.log
mkdir -p /root/exp-u51-ver
exec > >(tee "$LOG") 2>&1

echo "=== EXP-U51-ver live verification part 2 $(date -u +%FT%TZ) ==="
echo "hostname=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
PIL=/srv/pillar/base/qvm/sys-gui.sls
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
  local NEW_VAL=$((ORIG_STATS + 3))
  timeout 60 qvm-run -p --no-gui sys-gui "python3 - $NEW_VAL" <<'PY'
import subprocess, sys
new_val = sys.argv[1]
tests = [
    ("admin.vm.List", "admin.vm.List", b""),
    ("admin.property.Get+default_kernel", "admin.property.Get+default_kernel", b""),
    ("admin.vm.Create.AppVM+fedora-44-xfce", "admin.vm.Create.AppVM+fedora-44-xfce", b"name=created-by-gui label=red"),
    (f"admin.property.Set+stats_interval={new_val}", "admin.property.Set+stats_interval", new_val.encode()),
]
for label, svc, payload in tests:
    r = subprocess.run(["qrexec-client-vm", "dom0", svc], input=payload, capture_output=True, timeout=20)
    out = r.stdout.replace(b"\x00", b"|").decode("utf-8", errors="replace").splitlines()
    err = r.stderr.decode("utf-8", errors="replace").strip()
    head = (out[0][:90] if out else "")
    print(f"  live {label}: rc={r.returncode} out={head!r} err={err!r}")
PY
  if qvm-check -q created-by-gui 2>/dev/null; then
    echo "  dom0 check: created-by-gui EXISTS (created by sys-gui)"
    qvm-remove -f created-by-gui >/dev/null
  else
    echo "  dom0 check: created-by-gui absent"
  fi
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

echo "--- 1C live calls (reverted per page, then fresh 'ro' setup) ---"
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
print("Applied feasibility test edit to template-gui.jinja in disposable u51v")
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
echo "--- sys-gui-gpu show_sls file paths (Finding 01 revert completeness) ---"
qubesctl state.show_sls qvm.sys-gui-gpu 2>&1 | grep -E "name:|/etc/qubes/" | head -n 30

echo "=== PART 3: Live spot checks for Finding 04 & Finding 09 ==="
qvm-shutdown --wait sys-gui >/dev/null 2>&1 || true
qvm-remove -f sys-gui >/dev/null 2>&1 || true
echo "--- Finding 04: fedora-44-xfce netvm and updates proxy ---"
echo "netvm=$(qvm-prefs fedora-44-xfce netvm)"
qvm-prefs fedora-44-xfce memory 600
qvm-prefs fedora-44-xfce maxmem 0
qvm-prefs fedora-44-xfce vcpus 1
qvm-start fedora-44-xfce
timeout 60 qvm-run -p --no-gui fedora-44-xfce 'echo "direct: $(curl -sS -o /dev/null -w "%{http_code}" --max-time 10 https://example.com/ 2>&1; echo rc=$?)"; echo "proxy: $(curl -sS -x http://127.0.0.1:8082 -o /dev/null -w "%{http_code}" --max-time 15 https://example.com/ 2>&1; echo rc=$?)"' </dev/null
qvm-shutdown --wait fedora-44-xfce >/dev/null 2>&1 || true

echo "--- Finding 09: qubes-dom0-update --action=list pvgrub2-pvh vs grub2-xen-pvh ---"
qubes-dom0-update --action=list pvgrub2-pvh 2>&1 | tail -n 10; echo "pvgrub2-pvh rc=${PIPESTATUS[0]}"
qubes-dom0-update --action=list grub2-xen grub2-xen-pvh 2>&1 | tail -n 15; echo "grub2-xen* rc=${PIPESTATUS[0]}"

echo "=== DONE_PART2 $(date -u +%FT%TZ) ==="
