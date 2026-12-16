#!/bin/bash
set -u
L=.
cd "$L" || exit 1
exec > "$L/B2-appvm-drop2.log" 2>&1
say() { echo; echo "### $*"; }
run() { echo "\$ $*"; "$@" </dev/null 2>&1; echo "[rc=$?]"; }

say "environment"
run hostname
run cat /proc/sys/kernel/random/boot_id
run date -u
run xl info free_memory

say "create throwaway isolated netvm (test-net), Linux reference AppVM (linux-app), and OpenBSD drop 2 AppVM (obsd-app)"
for q in obsd-app linux-app test-net; do qvm-remove -f "$q" 2>/dev/null || true; done
run qvm-create --class AppVM --template fedora-44-xfce --label orange test-net
run qvm-prefs test-net provides_network True
run qvm-prefs test-net netvm ""
run qvm-prefs test-net memory 400
run qvm-prefs test-net maxmem 400

run qvm-create --class AppVM --template fedora-44-xfce --label blue linux-app
run qvm-prefs linux-app netvm test-net
run qvm-prefs linux-app memory 450
run qvm-prefs linux-app maxmem 450

run qvm-create --class AppVM --template openbsd-8 --label green obsd-app
run qvm-prefs obsd-app netvm test-net
run qvm-prefs obsd-app memory 1024
run qvm-prefs obsd-app maxmem 1024
run qvm-prefs obsd-app qrexec_timeout 600

run qvm-start test-net
run qvm-start linux-app
T1=$(date +%s)
run qvm-start obsd-app
echo "obsd-app start took $(( $(date +%s) - T1 )) s"

run qvm-run -p -u root obsd-app '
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
cat > /etc/qubes/policy.d/29-test.policy << 'POL'
qubes.Filecopy * obsd-app @default allow target=linux-app
qubes.Filecopy * linux-app obsd-app allow
qubes.OpenURL * obsd-app linux-app allow
qubes.OpenInVM * linux-app obsd-app allow
qubes.OpenURL * linux-app obsd-app allow
POL
run qvm-run -p -u user obsd-app 'echo "DROP2-USER-QVM-COPY-OK" > /home/user/copy-test.txt && qvm-copy --without-progress /home/user/copy-test.txt'
run qvm-run -p -u user linux-app 'cat /home/user/QubesIncoming/obsd-app/copy-test.txt'
echo "--- Verify OpenInVM / OpenURL absent on OpenBSD ---"
run qvm-run -p -u user linux-app 'qrexec-client-vm obsd-app qubes.OpenInVM </dev/null'
run qvm-run -p -u user linux-app 'qrexec-client-vm obsd-app qubes.OpenURL </dev/null'
echo "--- Verify qvm-open-in-vm URL as root vs user (testing root doas bug!) ---"
qvm-run -p -u root linux-app 'rm -f /tmp/openurl-seen.txt; cat > /etc/qubes-rpc/qubes.OpenURL << "SH"
#!/bin/sh
cat > /tmp/openurl-seen.txt
SH
chmod 755 /etc/qubes-rpc/qubes.OpenURL' </dev/null 2>&1
run qvm-run -p -u root obsd-app '/usr/local/bin/qvm-open-in-vm linux-app https://example.com/from-root'
run qvm-run -p -u user obsd-app '/usr/local/bin/qvm-open-in-vm linux-app https://example.com/from-user'
run qvm-run -p -u root linux-app 'cat /tmp/openurl-seen.txt 2>&1 || echo NO_URL'

say "network inbound exposure probe from net qube test-net into obsd-app vs linux-app"
OB_IP=$(qvm-prefs obsd-app ip)
LIN_IP=$(qvm-prefs linux-app ip)
echo "OB_IP=$OB_IP LIN_IP=$LIN_IP"
qvm-run -u user obsd-app 'nohup sh -c "printf OBSD-LISTENER-OK\\n | nc -l 8001" >/dev/null 2>&1 &' </dev/null
qvm-run -u user linux-app 'nohup python3 -c "import socket; s=socket.socket(); s.setsockopt(1,2,1); s.bind((\"0.0.0.0\",8001)); s.listen(1); c,_=s.accept(); c.sendall(b\"LIN-LISTENER-OK\n\"); c.close()" >/dev/null 2>&1 &' </dev/null
sleep 2
run qvm-run -p -u root test-net "python3 - <<PY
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

say "check dom0 windows & audio streams for obsd-app (confirm no auto-xterm!)"
DISPLAY=:0 XAUTHORITY=/run/lightdm/root/:0 xdotool search --name "obsd-app" 2>&1 | while read w; do echo "WIN $w: $(DISPLAY=:0 XAUTHORITY=/run/lightdm/root/:0 xdotool getwindowname "$w" 2>/dev/null)"; done || true
su - user -c 'XDG_RUNTIME_DIR=/run/user/1000 wpctl status' </dev/null 2>&1 | head -n 45

rm -f /etc/qubes/policy.d/29-test.policy
echo "B2-APPVM-DONE"
