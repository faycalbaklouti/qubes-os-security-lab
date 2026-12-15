set +e
export LC_ALL=C
mkdir -p /root/completion-20261212/EXP-U28/logs; cd /root/completion-20261212/EXP-U28
qvm-run() { timeout ${QTMO:-300} /usr/bin/qvm-run "$@"; }
qvm-start() { timeout 600 /usr/bin/qvm-start "$@"; }
qvm-shutdown() { timeout 300 /usr/bin/qvm-shutdown "$@"; }
ready() { for q in "$@"; do qvm-start --skip-if-running $q; QTMO=400 qvm-run -p $q 'echo "$(hostname) ready, boot_id=$(cat /proc/sys/kernel/random/boot_id), $(free -m | awk "/Mem/{print \$2}") MiB"' < /dev/null || echo "NOT READY: $q"; done; }

exec > >(tee logs/L5-vmsudo.log) 2>&1
echo "== L5 vm-sudo.rst 'Replacing passwordless root access' $(date -u +%FT%TZ) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
T=e2e-u28-tpl; A=e2e-u28-nosudo; C=e2e-u28-stock
qvm-check -q $T 2>/dev/null || qvm-clone fedora-44-xfce $T
qvm-prefs $T qrexec_timeout 600
qvm-start --skip-if-running $T
qvm-run -p -u root $T 'rpm -q qubes-core-agent-passwordless-root && rpm -ql qubes-core-agent-passwordless-root' < /dev/null
echo "-- page step: remove the package with standard packaging tools"
qvm-run -p -u root $T 'dnf -y -C remove qubes-core-agent-passwordless-root 2>&1 | tail -6 || rpm -e qubes-core-agent-passwordless-root; rpm -q qubes-core-agent-passwordless-root' < /dev/null
qvm-shutdown --wait $T
qvm-check -q $A 2>/dev/null || qvm-create --class AppVM --template $T --label red --prop netvm='' $A
qvm-check -q $C 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label red --prop netvm='' $C
for q in $A $C; do qvm-prefs $q maxmem 0; qvm-prefs $q memory 800; qvm-prefs $q qrexec_timeout 600; done; ready $A $C
cat > /root/completion-20261212/EXP-U28/rootcheck.sh <<'EOF'
echo "id: $(id)"
echo -n "sudo -n id: "; sudo -n id 2>&1 | head -1
echo -n "sudo -S id (empty password): "; echo | timeout 10 sudo -S id 2>&1 | tail -1
echo -n "su -c id root (empty password): "; echo | timeout 10 su -c id root 2>&1 | tail -1
echo -n "pkexec id: "; timeout 10 pkexec --disable-internal-agent id 2>&1 | tail -1
echo -n "run0 id: "; timeout 10 run0 --no-ask-password id 2>&1 | tail -1
echo -n "systemd-run --uid=0 id: "; timeout 10 systemd-run --no-ask-password --uid=0 --wait --pipe id 2>&1 | tail -1
echo "sudoers.d: $(ls /etc/sudoers.d/ 2>&1 | tr '\n' ' ')"
echo "polkit rules: $(ls /etc/polkit-1/rules.d/ /usr/share/polkit-1/rules.d/ 2>/dev/null | tr '\n' ' ')"
echo "root shadow field: $(sudo -n true 2>/dev/null && sudo -n awk -F: '$1=="root"{print $2}' /etc/shadow || echo '(not readable)')"
echo "groups of user: $(id -nG)"
ls -ld /usr/local /usr/local/bin /rw/config /rw/usrlocal /rw/bind-dirs 2>&1
EOF
for q in $C $A; do echo; echo "######## $q (template $(qvm-prefs $q template))"; qvm-run -p -u user $q 'bash -s' < /root/completion-20261212/EXP-U28/rootcheck.sh; done
echo; echo "-- page: root from dom0 still works"
qvm-run -p -u root $A 'id' < /dev/null
echo "-- root password field in the qube (read from dom0 as root): $(qvm-run -p -u root $A "awk -F: '\$1==\"root\"{print \$2}' /etc/shadow" < /dev/null)"
qvm-shutdown --wait $A $C $T

echo '[[SCRIPT-END L5-vmsudo]]'
