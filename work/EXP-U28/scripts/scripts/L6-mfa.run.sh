set +e
export LC_ALL=C
mkdir -p /root/completion-20261212/EXP-U28/logs; cd /root/completion-20261212/EXP-U28

exec > >(tee logs/L6-mfa.log) 2>&1
echo "== L6 mfa.rst TOTP login $(date -u +%FT%TZ) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
P=/root/completion-20261212/EXP-U28/u28pam.py
rpm -q authselect pam lightdm xfce4-screensaver
echo "-- page step 1: sudo qubes-dom0-update google-authenticator (with -y here)"
rpm -q google-authenticator || qubes-dom0-update -y google-authenticator 2>&1 | tail -12
rpm -q google-authenticator || { echo "INSTALL FAILED"; exit 1; }
echo 'user:<redacted>' | chpasswd && echo "lab-only: set dom0 user password for the PAM tests"
echo; echo "######## BASELINE: stock profile $(authselect current | head -1)"
for svc in lightdm xfce4-screensaver login; do python3 $P $svc user 'U28-dom0-pass'; python3 $P $svc user 'wrong-pass'; done
echo; echo "######## page step 2: google-authenticator as user (answers: update file y, disallow reuse y, bigger window n, rate limit n)"
runuser -u user -- google-authenticator -t -f -d -w 3 -Q NONE -q && ls -l ~user/.google_authenticator && sed -n '2,6p' ~user/.google_authenticator
echo; echo "######## page: authselect steps 1-3"
authselect create-profile mfa --base-on sssd; echo "[create-profile rc=$?]"
sed -i '/^auth.*pam_faildelay.so delay=2000000/a auth        required                                     pam_google_authenticator.so' /etc/authselect/custom/mfa/system-auth
sed -n '1,8p' /etc/authselect/custom/mfa/system-auth
authselect select custom/mfa; echo "[select rc=$?]"
authselect current
echo "-- resulting /etc/pam.d/system-auth auth+account lines:"; grep -E '^(auth|account)' /etc/pam.d/system-auth
ls /usr/lib64/security/pam_sss.so 2>&1
echo; echo "######## AFTER: right/wrong second factor per service"
for svc in lightdm xfce4-screensaver login; do
  echo "== $svc"
  python3 $P $svc user WRONGTOTP 'U28-dom0-pass'
  python3 $P $svc user TOTP 'wrong-pass'
  python3 $P $svc user 'U28-dom0-pass' 'U28-dom0-pass'
  sleep 31
  python3 $P $svc user TOTP 'U28-dom0-pass'
done
echo "-- PAM errors logged meanwhile:"; journalctl --since "-6min" -o cat | grep -i -E "pam_sss|dlopen|google_authenticator|pam_unix\(.*fail" | sort | uniq -c | tail -12
echo; echo "######## page Troubleshooting: 'sudo authselect select sssd' (revert)"
authselect select sssd; echo "[rc=$?]"; authselect current | head -1
for svc in lightdm xfce4-screensaver; do python3 $P $svc user 'U28-dom0-pass'; python3 $P $svc user 'wrong-pass'; done
echo "-- original profile on 4.3.2 was 'local'; restoring it for the remaining lab work"
authselect select local with-silent-lastlog --force; authselect current
python3 $P lightdm user 'U28-dom0-pass'

echo '[[SCRIPT-END L6-mfa]]'
