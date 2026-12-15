set +e
export LC_ALL=C
mkdir -p /root/completion-20261212/EXP-U28/logs; cd /root/completion-20261212/EXP-U28
qvm-run() { timeout ${QTMO:-300} /usr/bin/qvm-run "$@"; }
qvm-start() { timeout 600 /usr/bin/qvm-start "$@"; }
qvm-shutdown() { timeout 300 /usr/bin/qvm-shutdown "$@"; }
ready() { for q in "$@"; do qvm-start --skip-if-running $q; QTMO=400 qvm-run -p $q 'echo "$(hostname) ready, boot_id=$(cat /proc/sys/kernel/random/boot_id), $(free -m | awk "/Mem/{print \$2}") MiB"' < /dev/null || echo "NOT READY: $q"; done; }

exec > >(tee logs/L8-misc.log) 2>&1
echo "== L8 misc page claims $(date -u +%FT%TZ) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
S=e2e-u28-a; T=e2e-u28-b
for q in $S $T; do qvm-check -q $q 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label orange $q; qvm-prefs $q maxmem 0; qvm-prefs $q memory 800; qvm-prefs $q qrexec_timeout 600; done; ready $S $T
echo; echo "######## how-to-use-block-storage-devices.rst 'Attaching a File' + read-only option"
qvm-run -p -u root $S 'truncate -s 64M /home/user/u28disk.img && mkfs.ext4 -q -F /home/user/u28disk.img && sha256sum /home/user/u28disk.img && losetup -f --show /home/user/u28disk.img' < /dev/null
sleep 3; qvm-block list $S
DEV=$(qvm-block list $S | awk '/loop/{print $1; exit}'); echo "device: $DEV"
echo "-- page: qvm-block a targetVM sourceVM:loop0 --ro"
qvm-block attach --ro $T $DEV; qvm-block list $S
qvm-run -p -u root $T 'lsblk -o NAME,SIZE,RO /dev/xvdi; blockdev --getro /dev/xvdi; mkdir -p /mnt/u28; mount /dev/xvdi /mnt/u28 2>&1; touch /mnt/u28/written-by-target 2>&1; dd if=/dev/zero of=/dev/xvdi bs=4k count=1 oflag=direct 2>&1 | tail -1; umount /mnt/u28 2>/dev/null; true' < /dev/null
qvm-block detach $T $DEV
qvm-run -p -u root $S 'sync; sha256sum /home/user/u28disk.img' < /dev/null
echo "-- control: same device attached without --ro, so a write is visible when it happens"
qvm-block attach $T $DEV
qvm-run -p -u root $T 'blockdev --getro /dev/xvdi; dd if=/dev/urandom of=/dev/xvdi bs=4k count=1 seek=100 oflag=direct 2>&1 | tail -1; sync' < /dev/null
qvm-block detach $T $DEV
qvm-run -p -u root $S 'sync; sha256sum /home/user/u28disk.img; losetup -D; rm -f /home/user/u28disk.img' < /dev/null
echo; echo "######## standalones-and-hvms.rst 'Cloning HVMs': 'Note that the MAC addresses differ'"
qvm-check -q e2e-u28-sa 2>/dev/null || qvm-create --class StandaloneVM --label green --property virt_mode=hvm --property kernel='' e2e-u28-sa
qvm-clone e2e-u28-sa e2e-u28-sa-copy
for q in e2e-u28-sa e2e-u28-sa-copy; do echo "$q mac=$(qvm-prefs $q mac) ip=$(qvm-prefs $q ip)"; done
qvm-remove -f e2e-u28-sa-copy e2e-u28-sa
echo; echo "######## config-files.rst /etc/qubes/guid.conf (#9306)"
ls -l /etc/qubes/guid.conf 2>&1; rpm -qf /etc/qubes/guid.conf 2>&1
for b in /usr/bin/qubes-guid /usr/bin/qvm-start-daemon; do echo "$b mentions guid.conf: $(grep -c 'guid.conf' $b 2>/dev/null)"; done
python3 -c "import qubesadmin.tools.qvm_start_daemon as m, inspect; s=inspect.getsource(m); print('qvm_start_daemon mentions guid.conf:', 'guid.conf' in s); import re; print('gui features it maps:', sorted(set(re.findall(r'gui-[a-z-]+', s)))[:30])"
ps -eo args | grep -E '^/usr/bin/qubes-guid' | head -3

echo; echo "######## vm-sudo.rst: what 'remove the package using standard packaging tools' (dnf remove) removed in the template clone"
ready e2e-u28-tpl
qvm-run -p -u root e2e-u28-tpl 'dnf -C history list 2>/dev/null | head -4; dnf -C history info last 2>/dev/null | grep -E "^ *(Removed|Dependency removed|Reason|Command line)|Removed  " | head -100' < /dev/null
qvm-run -p -u root e2e-u28-tpl 'for p in qubes-core-agent-networking qubes-core-agent-network-manager qubes-usb-proxy qubes-input-proxy-sender qubes-gpg-split qubes-core-agent-dom0-updates qubes-vm-recommended qubes-core-agent; do printf "%-40s %s\n" $p "$(rpm -q $p 2>&1 | tail -1)"; done' < /dev/null
qvm-shutdown --wait e2e-u28-tpl
echo; echo "######## split-gpg.rst: legacy /etc/qubes-rpc/policy/qubes.Gpg line, and where 4.3 ships the default"
rpm -ql qubes-gpg-split-dom0 | grep -E "policy" ; grep -h -n "qubes.Gpg" /etc/qubes/policy.d/*.policy | head -5
printf 'work-email  work-gpg  allow\n' > /etc/qubes-rpc/policy/qubes.Gpg
for q in work-email work-gpg; do qvm-check -q $q 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label green $q; done
python3 /root/completion-20261212/EXP-U28/u28pol.py 'qubes.Gpg + work-email work-gpg' 'qubes.Gpg + untrusted work-gpg' 'qubes.Gpg + work-email @default' 2>/dev/null
rm -f /etc/qubes-rpc/policy/qubes.Gpg
echo; echo "######## split-gpg-2.rst: 'qubes.Gpg2 + client-qube @default allow target=server-qube'"
printf 'qubes.Gpg2 + work-email @default allow target=work-gpg\n' > /etc/qubes/policy.d/30-user-gpg2.policy; qubes-policy-lint /etc/qubes/policy.d/30-user-gpg2.policy && echo LINT_OK
python3 /root/completion-20261212/EXP-U28/u28pol.py 'qubes.Gpg2 + work-email @default' 'qubes.Gpg2 + work-email work-gpg' 'qubes.Gpg2 + untrusted @default' 'qubes.Gpg2 +x work-email @default' 2>/dev/null
rm -f /etc/qubes/policy.d/30-user-gpg2.policy; qvm-remove -f work-email work-gpg
echo; echo "######## disposable-customization.rst: 'qubes.OpenURL * email @dispvm:net-dvm allow'"
for q in email net-dvm; do qvm-check -q $q 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label red $q; done; qvm-prefs net-dvm template_for_dispvms True
printf 'qubes.OpenURL  *  email  @dispvm:net-dvm  allow\n' > /etc/qubes/policy.d/30-user.policy
python3 /root/completion-20261212/EXP-U28/u28pol.py 'qubes.OpenURL + email @dispvm:net-dvm' 'qubes.OpenURL + untrusted @dispvm:net-dvm' 'qubes.OpenURL + email @dispvm' 'qubes.OpenURL + email @dispvm:default-dvm' 2>/dev/null
rm -f /etc/qubes/policy.d/30-user.policy; qvm-prefs net-dvm template_for_dispvms False; qvm-remove -f email net-dvm
echo; echo "######## how-to-copy-from-dom0.rst: qvm-copy-to-vm <target_vm> <file>"
echo "dom0 test file $(date -u +%FT%TZ)" > /root/completion-20261212/EXP-U28/u28-from-dom0.txt
qvm-copy-to-vm e2e-u28-b /root/completion-20261212/EXP-U28/u28-from-dom0.txt; echo "[qvm-copy-to-vm exit $?]"
qvm-run -p e2e-u28-b 'ls -l /home/user/QubesIncoming/dom0/; cat /home/user/QubesIncoming/dom0/u28-from-dom0.txt' < /dev/null

echo; echo "######## rpc-policy.rst: service name used by qvm-copy / qvm-move inside a qube (fedora-44-xfce)"
qvm-run -p e2e-u28-b 'rpm -q qubes-core-agent; for f in /usr/bin/qvm-copy /usr/bin/qvm-move /usr/lib/qubes/qvm-copy-to-vm.gnome /usr/lib/qubes/qvm-actions.sh; do [ -e $f ] && printf "%s: %s\n" $f "$(grep -o -E "qubes\.File[cC]opy" $f | sort -u | tr "\n" " ")"; done; ls /etc/qubes-rpc/ | grep -i -E "^qubes\.file"' < /dev/null
grep -n "qubes.Filecopy" /etc/qubes/policy.d/90-default.policy

echo '[[SCRIPT-END L8-misc]]'
