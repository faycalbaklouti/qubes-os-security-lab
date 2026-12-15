#!/bin/bash
set -u
L=/root/e2e/exp-u66
cd "$L" || exit 1
exec > "$L/B2-appvm-drop2.log" 2>&1
say() { echo; echo "### $*"; }
run() { echo "\$ $*"; "$@" </dev/null 2>&1; echo "[rc=$?]"; }

say "environment"
run hostname
run cat /proc/sys/kernel/random/boot_id
run date -u
run xl info free_memory

say "create throwaway isolated netvm (e2e-exp-u66-fw), Linux reference AppVM (e2e-exp-u66-lin), and OpenBSD drop 2 AppVM (e2e-exp-u66-obsd)"
for q in e2e-exp-u66-obsd e2e-exp-u66-lin e2e-exp-u66-fw; do qvm-remove -f "$q" 2>/dev/null || true; done
run qvm-create --class AppVM --template fedora-44-xfce --label orange e2e-exp-u66-fw
run qvm-prefs e2e-exp-u66-fw provides_network True
run qvm-prefs e2e-exp-u66-fw netvm ""
run qvm-prefs e2e-exp-u66-fw memory 400
run qvm-prefs e2e-exp-u66-fw maxmem 400

run qvm-create --class AppVM --template fedora-44-xfce --label blue e2e-exp-u66-lin
run qvm-prefs e2e-exp-u66-lin netvm e2e-exp-u66-fw
run qvm-prefs e2e-exp-u66-lin memory 450
run qvm-prefs e2e-exp-u66-lin maxmem 450

run qvm-create --class AppVM --template openbsd-8 --label green e2e-exp-u66-obsd
run qvm-prefs e2e-exp-u66-obsd netvm e2e-exp-u66-fw
run qvm-prefs e2e-exp-u66-obsd memory 1024
run qvm-prefs e2e-exp-u66-obsd maxmem 1024
run qvm-prefs e2e-exp-u66-obsd qrexec_timeout 600

run qvm-start e2e-exp-u66-fw
run qvm-start e2e-exp-u66-lin
T1=$(date +%s)
run qvm-start e2e-exp-u66-obsd
echo "e2e-exp-u66-obsd start took $(( $(date +%s) - T1 )) s"

run qvm-run -p -u root e2e-exp-u66-obsd '
i=0; while [ ! -f /var/run/qubes/qubes-late.done ] && [ $i -lt 90 ]; do sleep 1; i=$((i+1)); done
echo "late.done after ${i}s: $(cat /var/run/qubes/qubes-late.done 2>/dev/null || echo MISSING)"
echo "=== AppVM sockets, pf, ra6_pf, doas, update-check, audio, gui, xterm check ==="
ifconfig xnf0
netstat -ln -f inet; netstat -ln -f inet6
echo "--- pfctl -sr ---"
pfctl -sr 2>&1 || true
echo "--- /var/run/qubes-ra6-pf.conf ---"
cat /var/run/qubes-ra6-pf.conf 2>&1 || echo NO_RA6_PF
echo "--- /etc/doas.conf ---"
ls -la /etc/doas.conf 2>&1 || true
cmp -s /etc/doas.conf /usr/local/share/qubes/doas.conf.qubes && echo "doas.conf MATCHES reference" || echo "doas.conf MISMATCH/ABSENT"
echo "--- /etc/ssh host key fingerprint (compare with template!) ---"
sha256 /etc/ssh/ssh_host_ed25519_key.pub 2>&1 || true
echo "--- qubes-late.log ---"
cat /var/log/qubes/qubes-late.log 2>&1 || true
echo "--- qubes-rw.log ---"
cat /var/log/qubes-rw.log 2>&1 || true
echo "--- gui-session.log & ps check (no auto xterm!) ---"
cat /var/log/qubes/gui-session.log 2>&1 || true
ps ax -o pid,user,comm,args | grep -E "qubes|xterm|sshd|sndio|Xorg|sleep|icon" | grep -v grep
echo "--- /var/log/messages qubes entries ---"
grep -E "qubes-icon-sender|qubes-setup-network|qubes-user-calls|qubes-update-check" /var/log/messages /var/log/daemon 2>/dev/null | tail -n 30
echo "--- /tmp/sndio socket permissions ---"
ls -laR /tmp/sndio* 2>&1 || true
echo "--- /etc/profile proxy in AppVM (must be empty!) ---"
su -l user -c "echo appvm-login http_proxy=[\$http_proxy] https_proxy=[\$https_proxy]"
echo "--- doas negative security checks as user ---"
su -l user -c "doas -n /bin/ksh -c id" 2>&1; echo "doas_ksh_rc=$?"
su -l user -c "doas -n /usr/local/libexec/qubes/qubes-user-filecopy qubes.VMShell" 2>&1; echo "doas_badsvc_rc=$?"
su -l user -c "doas -n /usr/local/libexec/qubes/qubes-user-openinvm \"foo;id\"" 2>&1; echo "doas_badtgt1_rc=$?"
su -l user -c "doas -n /usr/local/libexec/qubes/qubes-user-openinvm -h" 2>&1; echo "doas_badtgt2_rc=$?"
su -l user -c "doas -n /usr/local/libexec/qubes/qubes-user-openinvm @dispvm:" 2>&1; echo "doas_badtgt3_rc=$?"
su -l user -c "doas -n /usr/local/bin/qrexec-client-vm @default qubes.GetDate" 2>&1; echo "doas_getdate_rc=$?"
echo "--- update check default-off verification ---"
qubesdb-read /qubes-service/qubes-update-check 2>&1; echo "appvm_qdb_rc=$?"
pgrep -lf qubes-update-check-loop 2>&1; echo "appvm_pgrep_rc=$?"
'

say "test qvm-copy as normal user (default-on doas in drop 2!) and qvm-open-in-vm URL as root vs user"
cat > /etc/qubes/policy.d/29-e2e-exp-u66.policy << 'POL'
qubes.Filecopy * e2e-exp-u66-obsd @default allow target=e2e-exp-u66-lin
qubes.Filecopy * e2e-exp-u66-lin e2e-exp-u66-obsd allow
qubes.OpenURL * e2e-exp-u66-obsd e2e-exp-u66-lin allow
qubes.OpenInVM * e2e-exp-u66-lin e2e-exp-u66-obsd allow
qubes.OpenURL * e2e-exp-u66-lin e2e-exp-u66-obsd allow
POL
run qvm-run -p -u user e2e-exp-u66-obsd 'echo "DROP2-USER-QVM-COPY-OK" > /home/user/u66-test.txt && qvm-copy --without-progress /home/user/u66-test.txt'
run qvm-run -p -u user e2e-exp-u66-lin 'cat /home/user/QubesIncoming/e2e-exp-u66-obsd/u66-test.txt'
echo "--- Verify OpenInVM / OpenURL absent on OpenBSD ---"
run qvm-run -p -u user e2e-exp-u66-lin 'qrexec-client-vm e2e-exp-u66-obsd qubes.OpenInVM </dev/null'
run qvm-run -p -u user e2e-exp-u66-lin 'qrexec-client-vm e2e-exp-u66-obsd qubes.OpenURL </dev/null'
echo "--- Verify qvm-open-in-vm URL as root vs user (testing root doas bug!) ---"
qvm-run -p -u root e2e-exp-u66-lin 'rm -f /tmp/openurl-seen.txt; cat > /etc/qubes-rpc/qubes.OpenURL << "SH"
#!/bin/sh
cat > /tmp/openurl-seen.txt
SH
chmod 755 /etc/qubes-rpc/qubes.OpenURL' </dev/null 2>&1
run qvm-run -p -u root e2e-exp-u66-obsd '/usr/local/bin/qvm-open-in-vm e2e-exp-u66-lin https://example.com/from-root'
run qvm-run -p -u user e2e-exp-u66-obsd '/usr/local/bin/qvm-open-in-vm e2e-exp-u66-lin https://example.com/from-user'
run qvm-run -p -u root e2e-exp-u66-lin 'cat /tmp/openurl-seen.txt 2>&1 || echo NO_URL'

say "network inbound exposure probe from net qube e2e-exp-u66-fw into e2e-exp-u66-obsd vs e2e-exp-u66-lin"
OB_IP=$(qvm-prefs e2e-exp-u66-obsd ip)
LIN_IP=$(qvm-prefs e2e-exp-u66-lin ip)
echo "OB_IP=$OB_IP LIN_IP=$LIN_IP"
qvm-run -u user e2e-exp-u66-obsd 'nohup sh -c "printf OBSD-LISTENER-OK\\n | nc -l 8001" >/dev/null 2>&1 &' </dev/null
qvm-run -u user e2e-exp-u66-lin 'nohup python3 -c "import socket; s=socket.socket(); s.setsockopt(1,2,1); s.bind((\"0.0.0.0\",8001)); s.listen(1); c,_=s.accept(); c.sendall(b\"LIN-LISTENER-OK\n\"); c.close()" >/dev/null 2>&1 &' </dev/null
sleep 2
run qvm-run -p -u root e2e-exp-u66-fw "python3 - <<PY
import socket
for label, ip, port in [
    ('OBSD:22 (sshd)', '$OB_IP', 22),
    ('OBSD:8001 (user listener)', '$OB_IP', 8001),
    ('LIN:22 (control)', '$LIN_IP', 22),
    ('LIN:8001 (control listener)', '$LIN_IP', 8001),
]:
    s = socket.socket()
    s.settimeout(3)
    try:
        s.connect((ip, port))
        try:
            data = s.recv(128)
        except Exception as e:
            data = repr(e).encode()
        print(f'{label} ({ip}:{port}): CONNECTED banner={data!r}')
        s.close()
    except Exception as e:
        print(f'{label} ({ip}:{port}): BLOCKED/ERR {e}')
PY"

say "check dom0 windows & audio streams for e2e-exp-u66-obsd (confirm no auto-xterm!)"
DISPLAY=:0 XAUTHORITY=/run/lightdm/root/:0 xdotool search --name "e2e-exp-u66-obsd" 2>&1 | while read w; do echo "WIN $w: $(DISPLAY=:0 XAUTHORITY=/run/lightdm/root/:0 xdotool getwindowname "$w" 2>/dev/null)"; done || true
su - user -c 'XDG_RUNTIME_DIR=/run/user/1000 wpctl status' </dev/null 2>&1 | head -n 45

rm -f /etc/qubes/policy.d/29-e2e-exp-u66.policy
echo "B2-APPVM-DONE"
