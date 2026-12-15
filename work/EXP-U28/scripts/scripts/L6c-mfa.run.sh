set +e
export LC_ALL=C
mkdir -p /root/completion-20261212/EXP-U28/logs; cd /root/completion-20261212/EXP-U28
qvm-run() { timeout ${QTMO:-300} /usr/bin/qvm-run "$@"; }
qvm-start() { timeout 600 /usr/bin/qvm-start "$@"; }
qvm-shutdown() { timeout 300 /usr/bin/qvm-shutdown "$@"; }
ready() { for q in "$@"; do qvm-start --skip-if-running $q; QTMO=400 qvm-run -p $q 'echo "$(hostname) ready, boot_id=$(cat /proc/sys/kernel/random/boot_id), $(free -m | awk "/Mem/{print \$2}") MiB"' < /dev/null || echo "NOT READY: $q"; done; }

exec > >(tee logs/L6c-mfa.log) 2>&1
echo "== L6c mfa.rst follow-up $(date -u +%FT%TZ) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
P=/root/completion-20261212/EXP-U28/u28pam.py
echo "######## TOTP: right code + right password, one attempt per 30 s step (custom/mfa selected)"
authselect select custom/mfa 2>&1 | grep -v SSSD | grep -v '^$'; authselect current | head -1
for svc in xfce4-screensaver login lightdm; do sleep 31; python3 $P $svc user TOTP 'U28-dom0-pass'; done
echo "(xfce4-screensaver has no account section, so acct=7 is the same at baseline; auth=0 is the unlock result)"
authselect select local with-silent-lastlog --force 2>&1 | tail -1; authselect current | head -1
echo; echo "######## YubiKey lines, with a stand-in for /usr/bin/yk-auth (exit 0 = dongle answered correctly, 1 = no/wrong dongle)"
cat > /usr/local/bin/u28-yk-auth-stub <<'EOF'
#!/bin/sh
cat > /dev/null
exit $(cat /run/u28-yk-result 2>/dev/null || echo 1)
EOF
chmod 755 /usr/local/bin/u28-yk-auth-stub
echo 'auth [success=done default=ignore] pam_exec.so expose_authtok quiet /usr/local/bin/u28-yk-auth-stub' > /etc/pam.d/u28-yubikey
{ echo 'auth include u28-yubikey'; cat /etc/pam.d/xfce4-screensaver; } > /etc/pam.d/u28-screensaver
echo "-- test service (page step 6: 'auth include yubikey' first in the screensaver file):"; cat /etc/pam.d/u28-screensaver; echo "-- yubikey file as shipped (stand-in path):"; cat /etc/pam.d/u28-yubikey
for r in 0 1; do echo "== optional mode, dongle result $r"; echo $r > /run/u28-yk-result; python3 $P u28-screensaver user 'not-the-login-password'; python3 $P u28-screensaver user 'U28-dom0-pass'; done
echo 'auth [success=done] pam_exec.so expose_authtok quiet /usr/local/bin/u28-yk-auth-stub' > /etc/pam.d/u28-yubikey
echo "-- page 'Enforce YubiKey Login' line:"; cat /etc/pam.d/u28-yubikey
for r in 0 1; do echo "== enforced mode, dongle result $r"; echo $r > /run/u28-yk-result; python3 $P u28-screensaver user 'not-the-login-password'; python3 $P u28-screensaver user 'U28-dom0-pass'; done
rm -f /etc/pam.d/u28-yubikey /etc/pam.d/u28-screensaver /usr/local/bin/u28-yk-auth-stub /run/u28-yk-result
echo "-- cleanup: $(ls /etc/pam.d | grep -c u28) u28 PAM files left; profile $(authselect current | head -1)"

echo '[[SCRIPT-END L6c-mfa]]'
