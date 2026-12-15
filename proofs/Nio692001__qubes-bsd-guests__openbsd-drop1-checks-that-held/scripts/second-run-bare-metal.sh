#!/bin/bash
set -u
LOG=/tmp/openbsd-check/bm-ver.log
exec > "$LOG" 2>&1

cleanup() {
  echo "=== CLEANUP ==="
  rm -f /etc/qubes/policy.d/29-test.policy
  for q in obsd-net obsd-test-2 obsd-test linux-test net-test openbsd-8; do
    if qvm-check --quiet "$q" 2>/dev/null; then
      qvm-prefs "$q" netvm '' 2>/dev/null || true
      qvm-shutdown --wait --timeout 60 "$q" 2>/dev/null || qvm-kill "$q" 2>/dev/null || true
      qvm-remove -f "$q" 2>/dev/null || true
    fi
  done
  qvm-ls --raw-list | grep -E 'obsd-|linux-test|net-test|openbsd-8' || echo "CLEAN_QVM_LS"
  ls -la /etc/qubes/repo-templates /etc/qubes/repo-templates/keys
  echo "BM_VER_FINISHED"
}
trap cleanup EXIT

echo "=== ENV ==="
date -u
hostname
cat /proc/sys/kernel/random/boot_id
uname -r
rpm -q qubes-core-dom0 qubes-core-admin-client xen-hypervisor
xl info | grep -E 'xen_version|total_memory|free_memory|nr_cpus'
echo "ksm_run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo none)"
echo "check_updates_vm=$(qubes-prefs check_updates_vm)"
echo "default_qrexec_timeout=$(qubes-prefs default_qrexec_timeout)"
sha256sum /tmp/openbsd-check/qubes-template-openbsd-8-8.0.1-1.noarch.rpm /tmp/openbsd-check/RPM-GPG-KEY-qubes-bsd-guests
rpm -qa gpg-pubkey | sort > /tmp/openbsd-check/gpg-before.txt

echo "=== TEST 1: LOCAL RPM INSTALL WITH STOCK TIMEOUT (60s) ON BARE METAL ==="
T0=$(date +%s)
qvm-template --keyring /tmp/openbsd-check/RPM-GPG-KEY-qubes-bsd-guests install --name openbsd-8 /tmp/openbsd-check/qubes-template-openbsd-8-8.0.1-1.noarch.rpm
IRC=$?
T1=$(date +%s)
echo "install_rc=$IRC elapsed=$((T1-T0))s"
[ "$IRC" -eq 0 ] || exit 1
rpm -q qubes-template-openbsd-8 2>&1 || true
rpm -qa gpg-pubkey | sort > /tmp/openbsd-check/gpg-after.txt
diff -u /tmp/openbsd-check/gpg-before.txt /tmp/openbsd-check/gpg-after.txt && echo "GPG_RPMDB_UNCHANGED"
echo "--- features right after install ---"
qvm-features openbsd-8
journalctl -u qubesd --since "@$T0" --no-pager | grep -E 'openbsd-8' | tail -20 || true

qvm-prefs openbsd-8 memory 2048
qvm-prefs openbsd-8 qrexec_timeout 240
if ! qvm-features openbsd-8 qrexec >/dev/null 2>&1; then
  echo "QREXEC_DROPPED_ON_BARE_METAL_60S"
  qvm-start openbsd-8
  timeout 20 qvm-run -p -u root openbsd-8 uname -a 2>&1; echo "qvm_run_without_qrexec_rc=$?"
  qvm-shutdown --wait --timeout 120 openbsd-8 || qvm-kill openbsd-8
  qvm-features openbsd-8 qrexec 1
else
  echo "QREXEC_KEPT_ON_BARE_METAL_60S"
fi

echo "=== TEST 2: TEMPLATE BOOT ==="
T0=$(date +%s)
qvm-start openbsd-8
T1=$(date +%s)
echo "template_boot_elapsed=$((T1-T0))s"
qvm-run -p -u root openbsd-8 '
echo "uname: $(uname -a)"
echo "syspatch_l_count: $(syspatch -l | wc -l)"
echo "var_syspatch_count: $(ls /var/syspatch 2>/dev/null | wc -l)"
sha256 /usr/lib/libc.so.104.0 /usr/lib/libz.so.7.2 /usr/X11R6/lib/libXpm.so.10.0 /usr/X11R6/bin/Xorg /usr/local/libexec/qubes/qubes-img-rgba /usr/local/libexec/qubes/qubes-set-monitor-layout
ls -la /bsd.xen* /usr/local/libexec/qubes/qrexec-fork-server
echo "myname: $(cat /etc/myname)"
echo "qubes_late_log:"
cat /var/log/qubes/qubes-late.log 2>&1 || true
echo "update_check_proc:"
pgrep -lf qubes-update-check-loop 2>&1; echo "rc=$?"
echo "xnb_net_proc:"
pgrep -lf qubes-xnb-net 2>&1; echo "rc=$?"
echo "readvertise_log:"
cat /var/log/qubes/qubes-readvertise.log 2>&1 || true
echo "openinvm_exists:"
ls -la /etc/qubes-rpc/qubes.OpenInVM /etc/qubes-rpc/qubes.OpenURL 2>&1 || true
'
echo "--- dom0 features after first complete template boot ---"
qvm-features openbsd-8
echo "--- dom0 qubesdb qubes-update-check ---"
qubesdb-read -d openbsd-8 /qubes-service/qubes-update-check 2>&1; echo "rc=$?"
echo "--- GetImageRGBA live check ---"
python3 - << 'PY' | qvm-run -p openbsd-8 '/etc/qubes-rpc/qubes.GetImageRGBA' | head -c 64 | xxd
import zlib, struct
def chunk(t, d):
    return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xffffffff)
ihdr = struct.pack(">IIBBBBB", 2, 2, 8, 2, 0, 0, 0)
raw = b"\x00" + b"\xff\x00\x00\x00\xff\x00" + b"\x00" + b"\x00\x00\xff\xff\xff\xff"
png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b"")
import sys
sys.stdout.buffer.write(b"-\n" + png)
PY
echo ""
qvm-shutdown --wait --timeout 120 openbsd-8

echo "=== TEST 3: APPVMS + LINUX CONTROL ==="
qvm-create --template fedora-44-xfce --label red net-test
qvm-prefs net-test provides_network True
qvm-prefs net-test netvm ''
qvm-prefs net-test memory 512

qvm-create --template fedora-44-xfce --label blue linux-test
qvm-prefs linux-test netvm net-test
qvm-prefs linux-test memory 512

qvm-create --template openbsd-8 --label green obsd-test
qvm-prefs obsd-test netvm net-test
qvm-prefs obsd-test memory 2048
qvm-prefs obsd-test qrexec_timeout 240

qvm-create --template openbsd-8 --label purple obsd-test-2
qvm-prefs obsd-test-2 netvm ''
qvm-prefs obsd-test-2 memory 1024
qvm-prefs obsd-test-2 qrexec_timeout 240

qvm-start net-test
qvm-start linux-test
T0=$(date +%s)
qvm-start obsd-test
T1=$(date +%s)
echo "appvm_boot_elapsed=$((T1-T0))s"

OBSD_IP=$(qvm-prefs obsd-test ip)
LIN_IP=$(qvm-prefs linux-test ip)
NET_IP=$(qvm-prefs net-test ip)
echo "IPs: net=$NET_IP lin=$LIN_IP obsd=$OBSD_IP"

echo "--- update check comparison ---"
qubesdb-read -d linux-test /qubes-service/qubes-update-check 2>&1; echo "lin_qdb_rc=$?"
qubesdb-read -d obsd-test /qubes-service/qubes-update-check 2>&1; echo "obsd_qdb_rc=$?"
qvm-run -p linux-test 'systemctl is-active qubes-update-check.timer'
qvm-run -p -u root obsd-test 'grep update_check /var/log/qubes/qubes-late.log; pgrep -lf qubes-update-check-loop; echo "obsd_loop_rc=$?"'

echo "--- inbound exposure before fix ---"
qvm-run -p -u root obsd-test '
pfctl -sr
netstat -ln -f inet | grep LISTEN
netstat -ln -f inet6 | grep LISTEN
sshd -T | grep -iE "^(listenaddress|passwordauthentication|permitrootlogin|kbdinteractiveauthentication)"
awk -F: "/^(root|user):/{print \$1\":\"\$2}" /etc/master.passwd
wc -c /home/user/.ssh/authorized_keys /root/.ssh/authorized_keys 2>&1 || true
ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub
'
qvm-run -p obsd-test 'nc -l 8000 </dev/null >/dev/null 2>&1 & sleep 1'
qvm-run -p linux-test 'python3 -m http.server 8000 >/dev/null 2>&1 & sleep 1'
qvm-run -p net-test "
python3 -c '
import socket
for name, host, port in [(\"obsd:22\", \"$OBSD_IP\", 22), (\"obsd:8000\", \"$OBSD_IP\", 8000), (\"lin:8000\", \"$LIN_IP\", 8000)]:
    s = socket.socket()
    s.settimeout(4)
    try:
        s.connect((host, port))
        banner = b\"\"
        if port == 22:
            banner = s.recv(128)
        print(name, \"CONNECTED\", banner)
    except Exception as e:
        print(name, \"FAILED\", type(e).__name__, e)
    finally:
        s.close()
'
ping -c 2 -W 2 $OBSD_IP | tail -2
ping -c 2 -W 2 $LIN_IP | tail -2
"
qvm-run -p -u root linux-test 'nft list chain ip qubes input | grep -E "policy|counter packets"'
qvm-run -p linux-test "timeout 4 bash -c 'exec 3<>/dev/tcp/$OBSD_IP/22 && echo LIN_TO_OBSD_CONNECTED' 2>&1; echo lin_to_obsd_rc=\$?"

echo "--- shared host key across second AppVM ---"
qvm-start obsd-test-2
qvm-run -p -u root obsd-test-2 'ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub'
qvm-shutdown --wait --timeout 120 obsd-test-2

echo "--- runtime fix & outbound check ---"
qvm-run -p -u root net-test 'python3 -m http.server 18080 >/dev/null 2>&1 & sleep 1'
qvm-run -p -u root obsd-test '
printf "set skip on lo\nblock return\npass out\n" | pfctl -f - && pfctl -sr
rcctl stop sshd
netstat -ln -f inet | grep LISTEN
'
qvm-run -p obsd-test 'nc -l 8001 </dev/null >/dev/null 2>&1 & sleep 1'
qvm-run -p net-test "
python3 -c '
import socket
for name, host, port in [(\"obsd:22_after\", \"$OBSD_IP\", 22), (\"obsd:8001_after\", \"$OBSD_IP\", 8001)]:
    s = socket.socket()
    s.settimeout(4)
    try:
        s.connect((host, port))
        print(name, \"CONNECTED\")
    except Exception as e:
        print(name, \"BLOCKED\", type(e).__name__, e)
    finally:
        s.close()
'
"
qvm-run -p obsd-test "ftp -V -o /dev/null http://$NET_IP:18080/ && echo OUTBOUND_HTTP_OK"

echo "--- qvm-copy as user & Clean filecopy ---"
cat > /etc/qubes/policy.d/29-test.policy << 'POL'
qubes.Filecopy * obsd-test @default allow target=linux-test
qubes.Filecopy * linux-test obsd-test allow
qubes.OpenInVM * linux-test obsd-test allow
qubes.OpenURL * linux-test obsd-test allow
POL
qvm-run -p obsd-test 'echo hello-from-obsd > ~/note.txt; qvm-copy --without-progress ~/note.txt; echo "qvm_copy_before_doas_rc=$?"'
qvm-run -p linux-test '
mkdir -p ~/tcopy && echo hi > ~/tcopy/a.txt
qrexec-client-vm obsd-test qubes.Filecopy /usr/lib/qubes/qfile-agent ~/tcopy; echo "lin_to_obsd_copy1_rc=$?"
qrexec-client-vm obsd-test qubes.Filecopy /usr/lib/qubes/qfile-agent ~/tcopy; echo "lin_to_obsd_copy2_oexcl_rc=$?"
qrexec-client-vm obsd-test qubes.OpenInVM </dev/null; echo "openinvm_rc=$?"
qrexec-client-vm obsd-test qubes.OpenURL </dev/null; echo "openurl_rc=$?"
'
qvm-run -p obsd-test 'mount | grep " /rw "; cat ~/QubesIncoming/linux-test/tcopy/a.txt'

echo "--- Enable qubes-user-doas and qubes-update-check, restart obsd ---"
qvm-service obsd-test qubes-user-doas on
qvm-service obsd-test qubes-update-check on
qvm-shutdown --wait --timeout 120 obsd-test
qvm-start obsd-test
qvm-run -p -u root obsd-test 'pgrep -lf qubes-update-check-loop; echo "obsd_loop_after_on_rc=$?"'
qvm-run -p obsd-test '
qvm-copy --without-progress ~/note.txt; echo "qvm_copy_after_doas_rc=$?"
doas -n /bin/ksh -c id 2>&1; echo "doas_shell_rc=$?"
'
qvm-run -p linux-test 'cat ~/QubesIncoming/obsd-test/note.txt'
rm -f /etc/qubes/policy.d/29-test.policy
qvm-shutdown --wait --timeout 120 obsd-test

echo "=== TEST 4: OPENBSD NETVM ROLE ==="
qvm-run -p -u root net-test 'python3 -m http.server 18081 >/dev/null 2>&1 & sleep 1'
qvm-create --template openbsd-8 --label orange obsd-net
qvm-prefs obsd-net provides_network True
qvm-prefs obsd-net netvm net-test
qvm-prefs obsd-net memory 2048
qvm-prefs obsd-net qrexec_timeout 240
qvm-start obsd-net
qvm-prefs linux-test netvm obsd-net
sleep 4
qvm-run -p -u root obsd-net 'sysctl net.inet.ip.forwarding; pgrep -lf qubes-firewall-pf; grep qubes-xnb-net /var/log/messages | tail -4'
qvm-firewall linux-test reset
qvm-firewall linux-test del --rule-no 0
qvm-firewall linux-test add accept dsthost=$NET_IP proto=tcp dstports=18080-18080
qvm-firewall linux-test add drop
sleep 3
qvm-run -p linux-test "
curl -s -o /dev/null -w 'allow_18080=%{http_code}\n' --max-time 4 http://$NET_IP:18080/ ; echo rc1=\$?
curl -s -o /dev/null -w 'block_18081=%{http_code}\n' --max-time 4 http://$NET_IP:18081/ ; echo rc2=\$?
"
qvm-run -p -u root obsd-net 'pkill -f qubes-firewall-pf; echo killed_fw'
qvm-run -p linux-test "curl -s -o /dev/null -w 'during_kill_18080=%{http_code}\n' --max-time 4 http://$NET_IP:18080/ ; echo rc_kill=\$?"
sleep 5
qvm-run -p linux-test "
curl -s -o /dev/null -w 'after_restart_18080=%{http_code}\n' --max-time 4 http://$NET_IP:18080/ ; echo rc_r1=\$?
curl -s -o /dev/null -w 'after_restart_18081=%{http_code}\n' --max-time 4 http://$NET_IP:18081/ ; echo rc_r2=\$?
"
qvm-prefs obsd-net netvm ''
sleep 2
qvm-prefs obsd-net netvm net-test
sleep 3
qvm-run -p -u root obsd-net 'ifconfig xnf0 | head -5; route -n show -inet | grep default || echo NO_DEFAULT_ROUTE; pfctl -a qubes-firewall -sA'
qvm-prefs linux-test netvm net-test
qvm-firewall linux-test reset
qvm-shutdown --wait --timeout 120 obsd-net

echo "=== TEST 5: QVM-TEMPLATE KEY SCOPE WITH --repo-files ==="
qvm-run -p linux-test '
set -e
rm -rf ~/drepo && mkdir -p ~/drepo/rpmbuild/{BUILD,RPMS,SOURCES,SPECS,SRPMS} ~/drepo/gnupg ~/drepo/repo
chmod 700 ~/drepo/gnupg
export GNUPGHOME=~/drepo/gnupg
gpg --batch --passphrase "" --quick-generate-key "Dummy Third Party Key <dummy@example.invalid>" ed25519 sign 1y
gpg --armor --export > ~/drepo/RPM-GPG-KEY-dummy
cat > ~/drepo/rpmbuild/SPECS/dummy.spec << "SPEC"
Name: qubes-template-fedora-44-xfce
Version: 99.0
Release: 1
Summary: dummy template test
License: MIT
BuildArch: noarch
%description
dummy
%install
mkdir -p %{buildroot}/var/lib/qubes/vm-templates/fedora-44-xfce
echo dummy > %{buildroot}/var/lib/qubes/vm-templates/fedora-44-xfce/dummy.txt
%files
/var/lib/qubes/vm-templates/fedora-44-xfce/dummy.txt
SPEC
rpmbuild -bb --define "_topdir $HOME/drepo/rpmbuild" ~/drepo/rpmbuild/SPECS/dummy.spec >/dev/null
cp ~/drepo/rpmbuild/RPMS/noarch/qubes-template-fedora-44-xfce-99.0-1.noarch.rpm ~/drepo/repo/
rpmsign --define "_gpg_name Dummy Third Party Key <dummy@example.invalid>" --define "__gpg_sign_cmd %{__gpg} gpg --batch --no-verbose --no-armor --no-secmem-warning -u \"%{_gpg_name}\" -sbo %{__signature_filename} --digest-algo sha256 %{__plaintext_filename}" --addsign ~/drepo/repo/qubes-template-fedora-44-xfce-99.0-1.noarch.rpm
createrepo_c ~/drepo/repo >/dev/null
ls -la ~/drepo/repo/
'
qvm-run -p linux-test 'cat ~/drepo/RPM-GPG-KEY-dummy' > /tmp/openbsd-check/RPM-GPG-KEY-dummy
cat > /tmp/openbsd-check/dummy.repo << 'REPO'
[dummy-thirdparty]
name=Dummy third-party template repo
baseurl=file:///home/user/drepo/repo/
enabled=1
gpgcheck=1
repo_gpgcheck=0
gpgkey=file:///tmp/openbsd-check/RPM-GPG-KEY-dummy
REPO
qvm-template --updatevm linux-test --repo-files /tmp/openbsd-check/dummy.repo list --upgrades
mkdir -p /tmp/openbsd-check/dl
qvm-template --updatevm linux-test --repo-files /tmp/openbsd-check/dummy.repo download --downloaddir /tmp/openbsd-check/dl fedora-44-xfce
echo "download_rc=$?"
ls -la /tmp/openbsd-check/dl/
rm -rf /tmp/openbsd-check/dl /tmp/openbsd-check/dummy.repo /tmp/openbsd-check/RPM-GPG-KEY-dummy
echo "ALL_BM_TESTS_COMPLETE"
