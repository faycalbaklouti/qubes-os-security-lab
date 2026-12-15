set +e
export LC_ALL=C
mkdir -p /root/completion-20261212/EXP-U28/logs; cd /root/completion-20261212/EXP-U28
qvm-run() { timeout ${QTMO:-300} /usr/bin/qvm-run "$@"; }
qvm-start() { timeout 600 /usr/bin/qvm-start "$@"; }
qvm-shutdown() { timeout 300 /usr/bin/qvm-shutdown "$@"; }
ready() { for q in "$@"; do qvm-start --skip-if-running $q; QTMO=400 qvm-run -p $q 'echo "$(hostname) ready, boot_id=$(cat /proc/sys/kernel/random/boot_id), $(free -m | awk "/Mem/{print \$2}") MiB"' < /dev/null || echo "NOT READY: $q"; done; }

exec > >(tee logs/L6b-mfa.log) 2>&1
echo "== L6b mfa.rst TOTP login, second pass $(date -u +%FT%TZ) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
P=/root/completion-20261212/EXP-U28/u28pam.py
authselect current | head -1; rpm -q google-authenticator
echo "######## page step 2: google-authenticator as user (time-based, disallow reuse, default window, no rate limit)"
runuser -u user -- env HOME=/home/user google-authenticator -t -f -d -w 3 -u -Q NONE -q < /dev/null; echo "[rc=$?]"
ls -l /home/user/.google_authenticator; sed -n '2,5p' /home/user/.google_authenticator
echo "######## page: authselect steps (profile 'mfa' from the first pass is reused; same edit)"
[ -d /etc/authselect/custom/mfa ] || authselect create-profile mfa --base-on sssd
grep -q pam_google_authenticator /etc/authselect/custom/mfa/system-auth || sed -i '/^auth.*pam_faildelay.so delay=2000000/a auth        required                                     pam_google_authenticator.so' /etc/authselect/custom/mfa/system-auth
authselect select custom/mfa 2>&1 | tail -2; authselect current | head -1
echo; echo "######## AFTER: answers are given in prompt order (the module asks 'Verification code' first)"
for svc in lightdm xfce4-screensaver login; do
  echo "== $svc"
  python3 $P $svc user WRONGTOTP 'U28-dom0-pass'
  python3 $P $svc user TOTP 'wrong-pass'
  python3 $P $svc user '' 'U28-dom0-pass'
  python3 $P $svc user TOTP 'U28-dom0-pass'
  sleep 31
done
echo "-- same code used twice inside 30 s ('disallow multiple uses' answered yes):"
python3 $P lightdm user TOTP 'U28-dom0-pass'; python3 $P lightdm user TOTP 'U28-dom0-pass'
echo; echo "######## page Troubleshooting: 'sudo authselect select sssd'"
authselect select sssd 2>&1 | tail -2; authselect current | head -1
for svc in lightdm login; do python3 $P $svc user 'U28-dom0-pass'; python3 $P $svc user 'wrong-pass'; done
echo "-- pam_sss.so present? $(ls /usr/lib64/security/pam_sss.so 2>&1)"
echo "######## restoring the stock 4.3.2 profile"
authselect select local with-silent-lastlog --force 2>&1 | tail -1; authselect current | head -2
python3 $P lightdm user 'U28-dom0-pass'

echo '[[SCRIPT-END L6b-mfa]]'
