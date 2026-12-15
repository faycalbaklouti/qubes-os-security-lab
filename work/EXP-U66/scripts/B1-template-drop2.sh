#!/bin/bash
set -u
L=/root/e2e/exp-u66
cd "$L" || exit 1
exec > "$L/B1-template-drop2.log" 2>&1
say() { echo; echo "### $*"; }
run() { echo "\$ $*"; "$@" </dev/null 2>&1; echo "[rc=$?]"; }

say "environment"
run hostname
run cat /proc/sys/kernel/random/boot_id
run date -u
run qvm-ls --raw-data --fields NAME,STATE,CLASS,MEMORY,VIRT_MODE openbsd-8 e2e-exp-u66-upd

say "install updates-proxy observer on e2e-exp-u66-upd (removing dangling /dev/tcp symlink first)"
qvm-run -p -u root e2e-exp-u66-upd 'rm -f /etc/qubes-rpc/qubes.UpdatesProxy
cat > /etc/qubes-rpc/qubes.UpdatesProxy << "PY"
#!/usr/bin/python3
import sys, time
data = sys.stdin.buffer.read(512)
with open("/tmp/updates-proxy-seen.log", "a") as f:
    f.write(f"{time.time():.1f} GOT {data!r}\n")
sys.stdout.buffer.write(b"HTTP/1.0 503 EXP-U66-OBSERVER\r\nContent-Length: 0\r\n\r\n")
sys.stdout.buffer.flush()
PY
chmod 755 /etc/qubes-rpc/qubes.UpdatesProxy
rm -f /tmp/updates-proxy-seen.log
ls -la /etc/qubes-rpc/qubes.UpdatesProxy' </dev/null 2>&1

cat > /etc/qubes/policy.d/29-e2e-exp-u66.policy << 'POL'
qubes.UpdatesProxy * openbsd-8 @default allow target=e2e-exp-u66-upd
POL

say "wait for qubes-late.done in openbsd-8"
run qvm-run -p -u root openbsd-8 '
i=0; while [ ! -f /var/run/qubes/qubes-late.done ] && [ $i -lt 60 ]; do sleep 1; i=$((i+1)); done
echo "late.done after ${i}s: $(cat /var/run/qubes/qubes-late.done 2>/dev/null || echo MISSING)"
echo "=== uname / packages ==="
uname -a
pkg_info -q | grep "^qubes-"
echo "=== /var/run/qubes-rc-done & /var/log/qubes-rw.log ==="
cat /var/run/qubes-rc-done 2>&1 || true
cat /var/log/qubes-rw.log 2>&1 || true
echo "=== /etc/qubes-root-trim ==="
ls -la /etc/qubes-root-trim 2>&1 || true
echo "=== /var/syspatch & syspatch -l ==="
syspatch -l 2>&1; echo "syspatch_l_rc=$?"
ls -la /var/syspatch 2>&1 || true
echo "=== /etc/ssh host keys generated on template first boot ==="
ls -la /etc/ssh
echo "=== /etc/doas.conf in TemplateVM (must be absent) ==="
ls -la /etc/doas.conf 2>&1 || true
echo "=== listening sockets (netstat -ln) ==="
netstat -ln -f inet; netstat -ln -f inet6
echo "=== fstat :8082 and :22 ==="
fstat | grep -E ":8082|\*:22" | head -n 15
echo "=== pfctl -sr ==="
pfctl -sr 2>&1 || true
echo "=== qubes-update-check state under dom0 default check_updates_vm=True ==="
qubesdb-read /qubes-service/qubes-update-check 2>&1; echo "qdb_rc=$?"
pgrep -lf qubes-update-check-loop 2>&1; echo "pgrep_rc=$?"
echo "--- /var/log/qubes/qubes-late.log ---"
cat /var/log/qubes/qubes-late.log 2>&1 || true
echo "--- /var/log/qubes/qubes-readvertise.log ---"
cat /var/log/qubes/qubes-readvertise.log 2>&1 || true
echo "=== /etc/profile proxy check: non-login vs login (su -l) ==="
echo "non-login http_proxy=[${http_proxy:-}] https_proxy=[${https_proxy:-}]"
su -l root -c "echo login-root http_proxy=[\$http_proxy] https_proxy=[\$https_proxy]"
su -l user -c "echo login-user http_proxy=[\$http_proxy] https_proxy=[\$https_proxy]"
echo "=== test pkg_add -u via su -l (login shell -> /etc/profile proxy -> observer) ==="
timeout 20 su -l root -c "pkg_add -u -n -I bzip2" 2>&1 | head -n 20; echo "login_pkg_rc=$?"
echo "=== test syspatch -c via su -l (login shell -> /etc/profile proxy -> observer) ==="
timeout 20 su -l root -c "syspatch -c" 2>&1 | head -n 20; echo "login_sp_rc=$?"
echo "=== test pkg_add -u via non-login shell (no /etc/profile!) ==="
timeout 15 pkg_add -u -n -I bzip2 2>&1 | head -n 20; echo "nonlogin_pkg_rc=$?"
echo "=== test qubes.UpdatesProxy on TemplateVM (must refuse!) ==="
/etc/qubes-rpc/qubes.UpdatesProxy </dev/null 2>&1; echo "tmpl_upx_rc=$?"
'

say "observer log on e2e-exp-u66-upd"
run qvm-run -p -u root e2e-exp-u66-upd 'cat /tmp/updates-proxy-seen.log 2>&1 || echo NO_REQUESTS_SEEN'

say "dom0 features on openbsd-8 after boot"
run qvm-features openbsd-8

say "also test qvm-run openbsd-8 with update-check left default: updates-available must stay absent"
run qvm-features openbsd-8 updates-available

say "shutdown openbsd-8 and remove e2e-exp-u66-upd"
rm -f /etc/qubes/policy.d/29-e2e-exp-u66.policy
run qvm-shutdown --wait openbsd-8
run qvm-shutdown --wait e2e-exp-u66-upd
run qvm-remove -f e2e-exp-u66-upd
echo "B1-TEMPLATE-DONE"
