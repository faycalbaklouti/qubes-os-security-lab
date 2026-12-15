#!/bin/bash
set -euo pipefail
L=/root/e2e/EXP-U62-ver
V=/var/tmp/exp-u62-ver
SA=e2e-exp-u62-ver-sa
TM=e2e-exp-u62-ver-tm
mkdir -p "$L/logs" "$L/captures"
exec > >(tee -a "$L/logs/01-setup.log") 2>&1

echo "== setup $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm=$(cat /sys/kernel/mm/ksm/run)"
rpm -q qubes-core-dom0-linux qubes-desktop-linux-manager qubes-core-dom0 \
    qubes-core-admin-client python3-tqdm python3-gobject python3
rpm -V qubes-core-dom0-linux qubes-desktop-linux-manager qubes-core-admin-client && echo RPMV_CLEAN
xl info | grep -E 'xen_version'
uname -r

qvm-check -q "$TM" 2>/dev/null || qvm-clone fedora-44-xfce "$TM"
qvm-check -q "$SA" 2>/dev/null || qvm-create --class StandaloneVM --template fedora-44-xfce --label red "$SA"
for q in "$SA" "$TM"; do
    qvm-prefs "$q" memory 400
    qvm-prefs "$q" maxmem 900
    qvm-prefs "$q" vcpus 1
    qvm-prefs "$q" netvm ''
done

cat > /etc/qubes/policy.d/29-e2e-exp-u62-ver.policy <<'EOF'
qubes.UpdatesProxy * e2e-exp-u62-ver-sa @default deny
qubes.UpdatesProxy * e2e-exp-u62-ver-tm @default deny
EOF

for q in "$SA" "$TM"; do
    qvm-start --skip-if-running "$q"
    qvm-run --pass-io -u root "$q" 'cat > /root/u62v_agent.py && chmod 0755 /root/u62v_agent.py' < "$V/u62v_agent.py"
    qvm-run --pass-io -u root "$q" 'sh -s' < "$V/install_wrapper_in_qube.sh"
done
qvm-run --pass-io -u root "$TM" "printf 'ok\n' > /root/u62v_mode"
qvm-ls --raw-data --fields NAME,CLASS,STATE,NETVM,MEMORY,MAXMEM "$SA" "$TM"
echo "== setup done $(date -u +%FT%TZ)"
