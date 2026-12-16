#!/bin/bash
set -euo pipefail
L=/root/e2e/testrun-two
V=/var/tmp/testrun-two
SA=test-standalone-sa
TM=test-template-tmpl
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

cat > /etc/qubes/policy.d/29-e2e-testrun-two.policy <<'EOF'
qubes.UpdatesProxy * test-standalone-sa @default deny
qubes.UpdatesProxy * test-template-tmpl @default deny
EOF

for q in "$SA" "$TM"; do
    qvm-start --skip-if-running "$q"
    qvm-run --pass-io -u root "$q" 'cat > /root/test_agent.py && chmod 0755 /root/test_agent.py' < "$V/test_agent.py"
    qvm-run --pass-io -u root "$q" 'sh -s' < "$V/install_wrapper_in_qube.sh"
done
qvm-run --pass-io -u root "$TM" "printf 'ok\n' > /root/test_mode"
qvm-ls --raw-data --fields NAME,CLASS,STATE,NETVM,MEMORY,MAXMEM "$SA" "$TM"
echo "== setup done $(date -u +%FT%TZ)"
